-- CRpro · 0006_rpcs_admin.sql
-- RPCs administrativas (solo Admin activo).

create or replace function public.assign_coach_client(
  p_coach_id uuid,
  p_client_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid;
begin
  if not public.is_admin() or not public.is_active_user() then
    raise exception 'Solo un administrador activo puede asignar clientes'
      using errcode = '42501';
  end if;

  if p_coach_id = p_client_id then
    raise exception 'Un usuario no puede ser coach de sí mismo'
      using errcode = 'P0001';
  end if;

  if not exists (
    select 1
    from public.users u
    where u.id = p_coach_id
      and u.role = 'coach'
      and u.is_active = true
  ) then
    raise exception 'Coach inválido o inactivo' using errcode = 'P0001';
  end if;

  if not exists (
    select 1
    from public.users u
    where u.id = p_client_id
      and u.role = 'client'
      and u.is_active = true
  ) then
    raise exception 'Cliente inválido o inactivo' using errcode = 'P0001';
  end if;

  insert into public.coach_clients (coach_id, client_id)
  values (p_coach_id, p_client_id)
  on conflict (coach_id, client_id) do update
    set assigned_at = now()
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.remove_coach_client(
  p_coach_id uuid,
  p_client_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if not public.is_admin() or not public.is_active_user() then
    raise exception 'Solo un administrador activo puede quitar clientes'
      using errcode = '42501';
  end if;

  delete from public.coach_clients
  where coach_id = p_coach_id
    and client_id = p_client_id;
end;
$$;

create or replace function public.admin_set_user_role(
  p_user_id uuid,
  p_role public.user_role_enum
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if not public.is_admin() or not public.is_active_user() then
    raise exception 'Solo un administrador activo puede cambiar roles'
      using errcode = '42501';
  end if;

  if not exists (select 1 from public.users where id = p_user_id) then
    raise exception 'Usuario no encontrado' using errcode = 'P0001';
  end if;

  update public.users
  set role = p_role
  where id = p_user_id;
end;
$$;

create or replace function public.admin_set_user_active(
  p_user_id uuid,
  p_is_active boolean
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if not public.is_admin() or not public.is_active_user() then
    raise exception 'Solo un administrador activo puede suspender cuentas'
      using errcode = '42501';
  end if;

  if p_user_id = auth.uid() and p_is_active = false then
    raise exception 'No puedes suspender tu propia cuenta'
      using errcode = 'P0001';
  end if;

  if not exists (select 1 from public.users where id = p_user_id) then
    raise exception 'Usuario no encontrado' using errcode = 'P0001';
  end if;

  update public.users
  set is_active = p_is_active
  where id = p_user_id;
end;
$$;

-- ============================================================================
-- Grants
-- ============================================================================

revoke all on function public.assign_coach_client(uuid, uuid) from public, anon;
grant execute on function public.assign_coach_client(uuid, uuid) to authenticated;

revoke all on function public.remove_coach_client(uuid, uuid) from public, anon;
grant execute on function public.remove_coach_client(uuid, uuid) to authenticated;

revoke all on function public.admin_set_user_role(uuid, public.user_role_enum)
  from public, anon;
grant execute on function public.admin_set_user_role(uuid, public.user_role_enum)
  to authenticated;

revoke all on function public.admin_set_user_active(uuid, boolean)
  from public, anon;
grant execute on function public.admin_set_user_active(uuid, boolean)
  to authenticated;
