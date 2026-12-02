-- CRpro · 0005_rpcs_core.sql
-- RPCs de lectura, guardado de plantilla y cierre de sesión.

-- ============================================================================
-- Dato Fantasma
-- ============================================================================

create or replace function public.get_last_exercise_logs(
  p_exercise_id uuid,
  p_user_id uuid default null
)
returns table (
  set_number int,
  weight_kg numeric,
  reps_completed int,
  rir_actual int
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_user_id uuid := coalesce(p_user_id, auth.uid());
begin
  if auth.uid() is null then
    raise exception 'No autenticado' using errcode = '42501';
  end if;

  if not public.is_active_user() then
    raise exception 'Cuenta suspendida' using errcode = '42501';
  end if;

  if v_user_id <> auth.uid()
     and not public.is_coach_of(v_user_id)
     and not public.is_admin() then
    raise exception 'Acceso denegado' using errcode = '42501';
  end if;

  return query
  with last_session as (
    select ws.id
    from public.workout_sessions ws
    join public.workout_logs wl on wl.session_id = ws.id
    where ws.user_id = v_user_id
      and wl.exercise_id = p_exercise_id
      and ws.end_time is not null
    order by ws.start_time desc, ws.id desc
    limit 1
  )
  select
    wl.set_number,
    wl.weight_kg,
    wl.reps_completed,
    wl.rir_actual
  from public.workout_logs wl
  where wl.session_id = (select id from last_session)
    and wl.exercise_id = p_exercise_id
  order by wl.set_number asc;
end;
$$;

-- ============================================================================
-- Helpers internos de estructura de plantilla
-- ============================================================================

create or replace function public.apply_structure_to_template(
  p_template_id uuid,
  p_structure jsonb,
  p_require_active boolean default true
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_exercise jsonb;
  v_set jsonb;
  v_exercise_id uuid;
  v_sort_order int := 0;
  v_set_number int;
  v_routine_exercise_id uuid;
begin
  if p_structure is null
     or jsonb_typeof(p_structure) <> 'array'
     or jsonb_array_length(p_structure) = 0 then
    raise exception 'La plantilla debe tener al menos un ejercicio'
      using errcode = 'P0001';
  end if;

  delete from public.routine_exercises where routine_id = p_template_id;

  for v_exercise in select value from jsonb_array_elements(p_structure)
  loop
    v_exercise_id := nullif(v_exercise->>'exercise_id', '')::uuid;

    if v_exercise_id is null or not public.is_exercise_visible(v_exercise_id) then
      raise exception 'Ejercicio no visible' using errcode = '42501';
    end if;

    if p_require_active and not exists (
      select 1
      from public.exercises e
      where e.id = v_exercise_id
        and e.is_active = true
    ) then
      raise exception 'Ejercicio inactivo' using errcode = 'P0001';
    end if;

    if exists (
      select 1
      from public.routine_exercises re
      where re.routine_id = p_template_id
        and re.exercise_id = v_exercise_id
    ) then
      raise exception 'Ejercicio duplicado en la plantilla'
        using errcode = 'P0001';
    end if;

    if v_exercise->'sets' is null
       or jsonb_typeof(v_exercise->'sets') <> 'array'
       or jsonb_array_length(v_exercise->'sets') = 0 then
      raise exception 'Cada ejercicio debe tener al menos una serie'
        using errcode = 'P0001';
    end if;

    v_sort_order := v_sort_order + 1;

    insert into public.routine_exercises (routine_id, exercise_id, sort_order)
    values (p_template_id, v_exercise_id, v_sort_order)
    returning id into v_routine_exercise_id;

    v_set_number := 0;

    for v_set in select value from jsonb_array_elements(v_exercise->'sets')
    loop
      v_set_number := v_set_number + 1;

      if nullif(v_set->>'target_reps', '') is null
         or (v_set->>'target_reps')::int <= 0 then
        raise exception 'target_reps inválido' using errcode = 'P0001';
      end if;

      if nullif(v_set->>'rest_seconds', '') is null
         or (v_set->>'rest_seconds')::int <= 0 then
        raise exception 'rest_seconds inválido' using errcode = 'P0001';
      end if;

      if nullif(v_set->>'target_rir', '') is not null
         and ((v_set->>'target_rir')::int < 0
              or (v_set->>'target_rir')::int > 5) then
        raise exception 'target_rir inválido' using errcode = 'P0001';
      end if;

      if nullif(v_set->>'target_weight_kg', '') is not null
         and (v_set->>'target_weight_kg')::numeric < 0 then
        raise exception 'target_weight_kg inválido' using errcode = 'P0001';
      end if;

      insert into public.routine_target_sets (
        routine_exercise_id,
        set_number,
        target_weight_kg,
        target_reps,
        target_rir,
        rest_seconds
      ) values (
        v_routine_exercise_id,
        v_set_number,
        nullif(v_set->>'target_weight_kg', '')::numeric,
        (v_set->>'target_reps')::int,
        nullif(v_set->>'target_rir', '')::int,
        (v_set->>'rest_seconds')::int
      );
    end loop;
  end loop;

  update public.routine_templates
  set updated_at = now()
  where id = p_template_id;
end;
$$;

create or replace function public.apply_logs_to_template(
  p_template_id uuid,
  p_logs jsonb
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_exercise record;
  v_set record;
  v_sort_order int := 0;
  v_set_number int;
  v_routine_exercise_id uuid;
begin
  if p_logs is null
     or jsonb_typeof(p_logs) <> 'array'
     or jsonb_array_length(p_logs) = 0 then
    raise exception 'La sesión debe tener al menos una serie'
      using errcode = 'P0001';
  end if;

  delete from public.routine_exercises where routine_id = p_template_id;

  for v_exercise in
    select
      (value->>'exercise_id')::uuid as exercise_id,
      min(ord) as first_ord
    from jsonb_array_elements(p_logs) with ordinality as t(value, ord)
    group by (value->>'exercise_id')::uuid
    order by first_ord
  loop
    v_sort_order := v_sort_order + 1;

    insert into public.routine_exercises (routine_id, exercise_id, sort_order)
    values (p_template_id, v_exercise.exercise_id, v_sort_order)
    returning id into v_routine_exercise_id;

    v_set_number := 0;

    for v_set in
      select value as item
      from jsonb_array_elements(p_logs) with ordinality as t(value, ord)
      where (value->>'exercise_id')::uuid = v_exercise.exercise_id
      order by ord
    loop
      v_set_number := v_set_number + 1;

      insert into public.routine_target_sets (
        routine_exercise_id,
        set_number,
        target_weight_kg,
        target_reps,
        target_rir,
        rest_seconds
      ) values (
        v_routine_exercise_id,
        v_set_number,
        (v_set.item->>'weight_kg')::numeric,
        (v_set.item->>'reps_completed')::int,
        nullif(v_set.item->>'rir_actual', '')::int,
        coalesce(nullif((v_set.item->>'rest_seconds_taken')::int, 0), 90)
      );
    end loop;
  end loop;

  update public.routine_templates
  set updated_at = now()
  where id = p_template_id;
end;
$$;

-- ============================================================================
-- Guardado atómico de plantilla
-- ============================================================================

create or replace function public.save_routine_template(
  p_template_id uuid,
  p_title varchar,
  p_exercises jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user_id uuid := auth.uid();
  v_template_id uuid := p_template_id;
begin
  if v_user_id is null then
    raise exception 'No autenticado' using errcode = '42501';
  end if;

  if not public.is_active_user() then
    raise exception 'Cuenta suspendida' using errcode = '42501';
  end if;

  if p_title is null or btrim(p_title) = '' then
    raise exception 'El título es obligatorio' using errcode = 'P0001';
  end if;

  if v_template_id is null then
    insert into public.routine_templates (user_id, title)
    values (v_user_id, btrim(p_title))
    returning id into v_template_id;
  else
    if not exists (
      select 1
      from public.routine_templates rt
      where rt.id = v_template_id
        and (rt.user_id = v_user_id or public.is_admin())
    ) then
      raise exception 'Plantilla no encontrada o sin permiso'
        using errcode = '42501';
    end if;

    update public.routine_templates
    set title = btrim(p_title)
    where id = v_template_id;
  end if;

  perform public.apply_structure_to_template(v_template_id, p_exercises, true);

  return v_template_id;
end;
$$;

-- ============================================================================
-- Cierre atómico e idempotente
-- ============================================================================

create or replace function public.finish_workout_session(
  p_client_session_id uuid,
  p_session_title varchar,
  p_routine_id uuid,
  p_start_time timestamptz,
  p_end_time timestamptz,
  p_duration_seconds int,
  p_logs jsonb,
  p_update_template boolean default false,
  p_save_as_template boolean default false,
  p_template_title varchar default null,
  p_structure jsonb default null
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

  if p_update_template and p_save_as_template then
    raise exception 'Opciones de plantilla incompatibles'
      using errcode = 'P0001';
  end if;

  if p_update_template and p_routine_id is null then
    raise exception 'No se puede actualizar una plantilla sin routine_id'
      using errcode = 'P0001';
  end if;

  if p_save_as_template and p_routine_id is not null then
    raise exception 'Solo se puede guardar como plantilla una sesión libre'
      using errcode = 'P0001';
  end if;

  v_logs_empty := p_logs is null
    or jsonb_typeof(p_logs) <> 'array'
    or jsonb_array_length(p_logs) = 0;

  v_structure_empty := p_structure is null
    or jsonb_typeof(p_structure) <> 'array'
    or jsonb_array_length(p_structure) = 0;

  if v_logs_empty and not (p_save_as_template and not v_structure_empty) then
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

  if p_update_template then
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
  elsif p_save_as_template then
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
-- Grants
-- ============================================================================

revoke all on function public.get_last_exercise_logs(uuid, uuid) from public, anon;
grant execute on function public.get_last_exercise_logs(uuid, uuid) to authenticated;

revoke all on function public.save_routine_template(uuid, varchar, jsonb) from public, anon;
grant execute on function public.save_routine_template(uuid, varchar, jsonb) to authenticated;

revoke all on function public.finish_workout_session(
  uuid, varchar, uuid, timestamptz, timestamptz, int, jsonb, boolean, boolean, varchar, jsonb
) from public, anon;
grant execute on function public.finish_workout_session(
  uuid, varchar, uuid, timestamptz, timestamptz, int, jsonb, boolean, boolean, varchar, jsonb
) to authenticated;

revoke all on function public.apply_structure_to_template(uuid, jsonb, boolean)
  from public, anon, authenticated;
revoke all on function public.apply_logs_to_template(uuid, jsonb)
  from public, anon, authenticated;
