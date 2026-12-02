-- CRpro · 0011_progress.sql
-- Previous-set comparison for the session detail (Plan 2 / Progreso).
-- Read-only RPC scoped to the authenticated user's sessions.

create or replace function public.get_session_comparison(p_session_id uuid)
returns table (
  exercise_id uuid,
  exercise_name text,
  set_number int,
  weight_kg numeric,
  reps_completed int,
  rir_actual int,
  previous_weight_kg numeric,
  previous_reps int,
  previous_rir int,
  previous_completed_at timestamptz
)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  with current_session as (
    select ws.id, ws.user_id, ws.start_time
    from public.workout_sessions ws
    where ws.id = p_session_id
      and ws.user_id = auth.uid()
      and ws.end_time is not null
      and public.is_active_user()
  ),
  current_logs as (
    select
      wl.exercise_id,
      e.name as exercise_name,
      wl.set_number,
      wl.weight_kg,
      wl.reps_completed,
      wl.rir_actual,
      cs.start_time
    from public.workout_logs wl
    join current_session cs on cs.id = wl.session_id
    join public.exercises e on e.id = wl.exercise_id
  )
  select
    cl.exercise_id,
    cl.exercise_name,
    cl.set_number,
    cl.weight_kg,
    cl.reps_completed,
    cl.rir_actual,
    prev.weight_kg as previous_weight_kg,
    prev.reps_completed as previous_reps,
    prev.rir_actual as previous_rir,
    prev.completed_at as previous_completed_at
  from current_logs cl
  left join lateral (
    select pl.weight_kg, pl.reps_completed, pl.rir_actual, pl.completed_at
    from public.workout_logs pl
    join public.workout_sessions ps on ps.id = pl.session_id
    where ps.user_id = auth.uid()
      and ps.end_time is not null
      and ps.start_time < cl.start_time
      and pl.exercise_id = cl.exercise_id
      and pl.set_number = cl.set_number
    order by ps.start_time desc
    limit 1
  ) prev on true
  order by cl.exercise_id, cl.set_number;
$$;

revoke all on function public.get_session_comparison(uuid) from public, anon;
grant execute on function public.get_session_comparison(uuid) to authenticated;
