-- CRpro · 0003_functions_triggers_views.sql
-- Helpers de autorización, triggers y vista del Coach.

-- ============================================================================
-- updated_at
-- ============================================================================

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists users_set_updated_at on public.users;
create trigger users_set_updated_at
  before update on public.users
  for each row execute function public.set_updated_at();

drop trigger if exists exercises_set_updated_at on public.exercises;
create trigger exercises_set_updated_at
  before update on public.exercises
  for each row execute function public.set_updated_at();

drop trigger if exists routine_templates_set_updated_at on public.routine_templates;
create trigger routine_templates_set_updated_at
  before update on public.routine_templates
  for each row execute function public.set_updated_at();

-- ============================================================================
-- Helpers de autorización (SECURITY DEFINER, sin recursión de RLS)
-- ============================================================================

create or replace function public.current_user_role()
returns public.user_role_enum
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select role from public.users where id = auth.uid();
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(public.current_user_role() = 'admin', false);
$$;

create or replace function public.is_active_user()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(
    (select u.is_active from public.users u where u.id = auth.uid()),
    false
  );
$$;

create or replace function public.is_coach_of(p_client_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.coach_clients cc
    where cc.coach_id = auth.uid()
      and cc.client_id = p_client_id
  );
$$;

create or replace function public.is_exercise_visible(p_exercise_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.exercises e
    where e.id = p_exercise_id
      and (
        e.created_by is null
        or e.created_by = auth.uid()
        or public.is_admin()
        or exists (
          select 1
          from public.workout_logs wl
          join public.workout_sessions ws on ws.id = wl.session_id
          where wl.exercise_id = e.id
            and (ws.user_id = auth.uid() or public.is_coach_of(ws.user_id))
        )
      )
  );
$$;

create or replace function public.can_view_session(p_session_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.workout_sessions ws
    where ws.id = p_session_id
      and (
        ws.user_id = auth.uid()
        or public.is_coach_of(ws.user_id)
        or public.is_admin()
      )
  );
$$;

create or replace function public.owns_routine(p_routine_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.routine_templates rt
    where rt.id = p_routine_id
      and (rt.user_id = auth.uid() or public.is_admin())
  );
$$;

create or replace function public.owns_routine_exercise(p_routine_exercise_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.routine_exercises re
    join public.routine_templates rt on rt.id = re.routine_id
    where re.id = p_routine_exercise_id
      and (rt.user_id = auth.uid() or public.is_admin())
  );
$$;

-- ============================================================================
-- Alta automática de perfil al registrarse en Supabase Auth
-- ============================================================================

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  insert into public.users (id, email, display_name)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(
      nullif(btrim(new.raw_user_meta_data->>'full_name'), ''),
      nullif(btrim(new.raw_user_meta_data->>'name'), ''),
      split_part(coalesce(new.email, 'usuario'), '@', 1)
    )
  )
  on conflict (id) do update
    set email = excluded.email,
        updated_at = now();

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ============================================================================
-- Protección de rol y estado
-- ============================================================================

create or replace function public.guard_user_privileges()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  -- Permite scripts administrativos (SQL editor) y service_role.
  if auth.role() = 'service_role'
     or (auth.uid() is null and auth.role() is null) then
    return new;
  end if;

  if new.role is distinct from old.role
     or new.is_active is distinct from old.is_active then

    if not public.is_admin() then
      raise exception 'Solo un administrador puede cambiar rol o estado'
        using errcode = '42501';
    end if;

    if new.id = auth.uid() and new.is_active = false then
      raise exception 'No puedes suspender tu propia cuenta'
        using errcode = 'P0001';
    end if;

    if old.role = 'admin'
       and (new.role <> 'admin' or new.is_active = false) then
      if not exists (
        select 1
        from public.users u
        where u.role = 'admin'
          and u.is_active = true
          and u.id <> old.id
      ) then
        raise exception 'No se puede degradar o suspender al último administrador activo'
          using errcode = 'P0001';
      end if;
    end if;

    -- Al cambiar de rol, se limpian vínculos incompatibles.
    if new.role is distinct from old.role then
      if new.role <> 'coach' then
        delete from public.coach_clients where coach_id = old.id;
      end if;

      if new.role <> 'client' then
        delete from public.coach_clients where client_id = old.id;
      end if;
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists users_guard_privileges on public.users;
create trigger users_guard_privileges
  before update on public.users
  for each row execute function public.guard_user_privileges();

-- ============================================================================
-- Validación de vínculo coach–cliente
-- ============================================================================

create or replace function public.validate_coach_client()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if new.coach_id = new.client_id then
    raise exception 'Un usuario no puede ser coach de sí mismo'
      using errcode = 'P0001';
  end if;

  if not exists (
    select 1
    from public.users u
    where u.id = new.coach_id
      and u.role = 'coach'
  ) then
    raise exception 'El coach no existe o no tiene rol coach'
      using errcode = 'P0001';
  end if;

  if not exists (
    select 1
    from public.users u
    where u.id = new.client_id
      and u.role = 'client'
  ) then
    raise exception 'El cliente no existe o no tiene rol client'
      using errcode = 'P0001';
  end if;

  return new;
end;
$$;

drop trigger if exists coach_clients_validate on public.coach_clients;
create trigger coach_clients_validate
  before insert or update on public.coach_clients
  for each row execute function public.validate_coach_client();

-- ============================================================================
-- Vista de clientes del Coach (respeta RLS del invocador)
-- ============================================================================

create or replace view public.coach_client_overview
with (security_invoker = true)
as
select
  cc.coach_id,
  cc.client_id,
  u.display_name,
  u.email,
  max(ws.start_time) filter (
    where ws.end_time is not null
      and exists (
        select 1
        from public.workout_logs wl
        where wl.session_id = ws.id
      )
  ) as last_workout_at,
  count(ws.id) filter (
    where ws.end_time is not null
      and exists (
        select 1
        from public.workout_logs wl
        where wl.session_id = ws.id
      )
  ) as session_count
from public.coach_clients cc
join public.users u on u.id = cc.client_id
left join public.workout_sessions ws on ws.user_id = cc.client_id
group by cc.coach_id, cc.client_id, u.display_name, u.email;
