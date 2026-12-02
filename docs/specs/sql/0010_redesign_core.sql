-- CRpro · 0010_redesign_core.sql
-- Meta semanal (1–7) en el perfil y RPC get_my_profile actualizado.

alter table public.users
  add column if not exists weekly_goal int not null default 4;

alter table public.users drop constraint if exists users_weekly_goal_range;
alter table public.users
  add constraint users_weekly_goal_range check (weekly_goal between 1 and 7);

-- Los grants por columna son aditivos: se conserva el grant existente de
-- display_name/preferred_unit y se añade weekly_goal para que el usuario
-- autenticado pueda guardar su meta desde el perfil.
grant update (weekly_goal) on public.users to authenticated;

-- El RPC añade weekly_goal a su tipo de retorno. Postgres no permite cambiar
-- el row type con create or replace, así que se recrea la función.
drop function if exists public.get_my_profile();

create or replace function public.get_my_profile()
returns table (
  id uuid, email varchar, display_name varchar,
  role public.user_role_enum, preferred_unit public.weight_unit_enum,
  weekly_goal int, is_active boolean
)
language sql stable security definer set search_path = public, pg_temp
as $$
  select u.id, u.email, u.display_name, u.role, u.preferred_unit,
         u.weekly_goal, u.is_active
  from public.users u
  where u.id = auth.uid();
$$;

revoke all on function public.get_my_profile() from public, anon;
grant execute on function public.get_my_profile() to authenticated;

-- ============================================================================
-- Task 13 · Actualización de plantilla solo con los valores realizados
-- ============================================================================

-- Función interna: actualiza únicamente las filas de la plantilla cuyo
-- ejercicio y número de serie coinciden con una serie completada. No agrega ni
-- elimina ejercicios o series; los saltados conservan sus objetivos.
create or replace function public.apply_values_to_template(
  p_template_id uuid,
  p_logs jsonb
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_log jsonb;
  v_exercise_id uuid;
  v_set_number int;
begin
  if p_template_id is null then
    raise exception 'Plantilla obligatoria' using errcode = 'P0001';
  end if;

  if p_logs is null or jsonb_typeof(p_logs) <> 'array' then
    raise exception 'Logs inválidos' using errcode = 'P0001';
  end if;

  for v_log in select value from jsonb_array_elements(p_logs)
  loop
    v_exercise_id := nullif(v_log->>'exercise_id', '')::uuid;
    v_set_number := nullif(v_log->>'set_number', '')::int;

    update public.routine_target_sets rts
    set target_weight_kg = nullif(v_log->>'weight_kg', '')::numeric,
        target_reps = nullif(v_log->>'reps_completed', '')::int,
        target_rir = nullif(v_log->>'rir_actual', '')::int
    from public.routine_exercises re
    where rts.routine_exercise_id = re.id
      and re.routine_id = p_template_id
      and re.exercise_id = v_exercise_id
      and rts.set_number = v_set_number;
  end loop;

  update public.routine_templates
  set updated_at = now()
  where id = p_template_id;
end;
$$;

-- ============================================================================
-- Task 13 · Cierre v2 con resolución explícita del modo de plantilla
-- ============================================================================

create or replace function public.finish_workout_session_v2(
  p_client_session_id uuid,
  p_session_title varchar,
  p_routine_id uuid,
  p_start_time timestamptz,
  p_end_time timestamptz,
  p_duration_seconds int,
  p_logs jsonb,
  p_structure jsonb default null,
  p_template_title varchar default null,
  p_template_mode text default 'none'
)
returns table (session_id uuid, template_id uuid)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user_id uuid := auth.uid();
  v_session_id uuid;
  v_template_id uuid;
  v_existing_session_id uuid;
  v_duration int := p_duration_seconds;
  v_log jsonb;
  v_exercise_id uuid;
  v_set_number int;
  v_weight numeric;
  v_reps int;
  v_rir int;
  v_rest int;
  v_completed_at timestamptz;
  v_logs_empty boolean;
  v_structure_empty boolean;
begin
  if v_user_id is null then
    raise exception 'No autenticado' using errcode = '42501';
  end if;

  if not public.is_active_user() then
    raise exception 'Cuenta suspendida' using errcode = '42501';
  end if;

  if p_client_session_id is null then
    raise exception 'client_session_id es obligatorio' using errcode = 'P0001';
  end if;

  select ws.id into v_existing_session_id
  from public.workout_sessions ws
  where ws.user_id = v_user_id
    and ws.client_session_id = p_client_session_id;

  if v_existing_session_id is not null then
    return query select v_existing_session_id, null::uuid;
    return;
  end if;

  if p_template_mode is null
     or p_template_mode not in ('none', 'full', 'values', 'new') then
    raise exception 'Modo de plantilla inválido' using errcode = 'P0001';
  end if;

  if p_start_time is null
     or p_end_time is null
     or p_end_time < p_start_time then
    raise exception 'Rango de tiempo inválido' using errcode = 'P0001';
  end if;

  if v_duration is null then
    v_duration := greatest(
      0,
      extract(epoch from (p_end_time - p_start_time))::int
    );
  end if;

  if v_duration < 0 then
    raise exception 'Duración inválida' using errcode = 'P0001';
  end if;

  if p_session_title is null or btrim(p_session_title) = '' then
    raise exception 'El título es obligatorio' using errcode = 'P0001';
  end if;

  if p_template_mode in ('full', 'values') and p_routine_id is null then
    raise exception 'No se puede actualizar una plantilla sin routine_id'
      using errcode = 'P0001';
  end if;

  if p_template_mode = 'new' and p_routine_id is not null then
    raise exception 'Solo se puede guardar como plantilla una sesión libre'
      using errcode = 'P0001';
  end if;

  v_logs_empty := p_logs is null
    or jsonb_typeof(p_logs) <> 'array'
    or jsonb_array_length(p_logs) = 0;

  v_structure_empty := p_structure is null
    or jsonb_typeof(p_structure) <> 'array'
    or jsonb_array_length(p_structure) = 0;

  if v_logs_empty and not (p_template_mode = 'new' and not v_structure_empty) then
    raise exception 'La sesión debe tener al menos una serie'
      using errcode = 'P0001';
  end if;

  if p_routine_id is not null then
    if not exists (
      select 1
      from public.routine_templates rt
      where rt.id = p_routine_id
        and rt.user_id = v_user_id
    ) then
      raise exception 'Plantilla no encontrada o sin permiso'
        using errcode = '42501';
    end if;
  end if;

  if not v_logs_empty then
    for v_log in select value from jsonb_array_elements(p_logs)
    loop
      v_exercise_id := nullif(v_log->>'exercise_id', '')::uuid;
      v_set_number := nullif(v_log->>'set_number', '')::int;
      v_weight := nullif(v_log->>'weight_kg', '')::numeric;
      v_reps := nullif(v_log->>'reps_completed', '')::int;
      v_rir := nullif(v_log->>'rir_actual', '')::int;
      v_rest := nullif(v_log->>'rest_seconds_taken', '')::int;

      if v_exercise_id is null
         or not public.is_exercise_visible(v_exercise_id) then
        raise exception 'Ejercicio no visible' using errcode = '42501';
      end if;

      if v_set_number is null or v_set_number <= 0 then
        raise exception 'set_number inválido' using errcode = 'P0001';
      end if;

      if v_weight is null or v_weight < 0 then
        raise exception 'weight_kg inválido' using errcode = 'P0001';
      end if;

      if v_reps is null or v_reps <= 0 then
        raise exception 'reps_completed inválido' using errcode = 'P0001';
      end if;

      if v_rir is not null and (v_rir < 0 or v_rir > 5) then
        raise exception 'rir_actual inválido' using errcode = 'P0001';
      end if;

      if v_rest is not null and v_rest < 0 then
        raise exception 'rest_seconds_taken inválido' using errcode = 'P0001';
      end if;
    end loop;
  end if;

  insert into public.workout_sessions (
    client_session_id,
    user_id,
    routine_id,
    session_title,
    start_time,
    end_time,
    duration_seconds
  ) values (
    p_client_session_id,
    v_user_id,
    p_routine_id,
    btrim(p_session_title),
    p_start_time,
    p_end_time,
    v_duration
  )
  returning id into v_session_id;

  if not v_logs_empty then
    for v_log in select value from jsonb_array_elements(p_logs)
    loop
      v_completed_at := coalesce(
        nullif(v_log->>'completed_at', '')::timestamptz,
        p_end_time
      );

      insert into public.workout_logs (
        session_id,
        exercise_id,
        set_number,
        weight_kg,
        reps_completed,
        rir_actual,
        rest_seconds_taken,
        completed_at
      ) values (
        v_session_id,
        (v_log->>'exercise_id')::uuid,
        (v_log->>'set_number')::int,
        (v_log->>'weight_kg')::numeric,
        (v_log->>'reps_completed')::int,
        nullif(v_log->>'rir_actual', '')::int,
        nullif(v_log->>'rest_seconds_taken', '')::int,
        v_completed_at
      );
    end loop;
  end if;

  if p_template_mode = 'full' then
    v_template_id := p_routine_id;

    if not v_structure_empty then
      perform public.apply_structure_to_template(
        v_template_id,
        p_structure,
        false
      );
    else
      perform public.apply_logs_to_template(v_template_id, p_logs);
    end if;
  elsif p_template_mode = 'values' then
    v_template_id := p_routine_id;
    perform public.apply_values_to_template(v_template_id, p_logs);
  elsif p_template_mode = 'new' then
    insert into public.routine_templates (user_id, title)
    values (
      v_user_id,
      btrim(coalesce(nullif(p_template_title, ''), p_session_title))
    )
    returning id into v_template_id;

    if not v_structure_empty then
      perform public.apply_structure_to_template(
        v_template_id,
        p_structure,
        false
      );
    else
      perform public.apply_logs_to_template(v_template_id, p_logs);
    end if;
  end if;

  return query select v_session_id, v_template_id;
exception
  when unique_violation then
    select ws.id into v_existing_session_id
    from public.workout_sessions ws
    where ws.user_id = v_user_id
      and ws.client_session_id = p_client_session_id;

    if v_existing_session_id is not null then
      return query select v_existing_session_id, null::uuid;
      return;
    end if;

    raise;
end;
$$;

-- ============================================================================
-- Task 12 review hardening · get_exercise_bests solo para cuentas activas
-- ============================================================================

create or replace function public.get_exercise_bests(p_exercise_ids uuid[])
returns table (
  exercise_id uuid,
  max_weight_kg numeric,
  reps_at_max_weight int,
  max_reps int,
  weight_at_max_reps numeric
)
language sql stable security definer set search_path = public, pg_temp
as $$
  with logs as (
    select wl.exercise_id, wl.weight_kg, wl.reps_completed
    from public.workout_logs wl
    join public.workout_sessions ws on ws.id = wl.session_id
    where ws.user_id = auth.uid()
      and public.is_active_user()
      and wl.exercise_id = any(p_exercise_ids)
  ),
  mw as (select exercise_id, max(weight_kg) as weight_kg from logs group by exercise_id),
  mr as (select exercise_id, max(reps_completed) as reps from logs group by exercise_id)
  select mw.exercise_id, mw.weight_kg,
    (select max(l.reps_completed) from logs l where l.exercise_id = mw.exercise_id and l.weight_kg = mw.weight_kg),
    mr.reps,
    (select max(l.weight_kg) from logs l where l.exercise_id = mr.exercise_id and l.reps_completed = mr.reps)
  from mw join mr using (exercise_id);
$$;

-- ============================================================================
-- Grants
-- ============================================================================

revoke all on function public.apply_values_to_template(uuid, jsonb)
  from public, anon, authenticated;

revoke all on function public.get_exercise_bests(uuid[]) from public, anon;
grant execute on function public.get_exercise_bests(uuid[]) to authenticated;

revoke all on function public.finish_workout_session_v2(
  uuid, varchar, uuid, timestamptz, timestamptz, int, jsonb, jsonb, varchar, text
) from public, anon;
grant execute on function public.finish_workout_session_v2(
  uuid, varchar, uuid, timestamptz, timestamptz, int, jsonb, jsonb, varchar, text
) to authenticated;
