-- CRpro · 0004_rls.sql
-- RLS, políticas y grants de tablas.

-- ============================================================================
-- Habilitar RLS
-- ============================================================================

alter table public.users enable row level security;
alter table public.coach_clients enable row level security;
alter table public.exercises enable row level security;
alter table public.routine_templates enable row level security;
alter table public.routine_exercises enable row level security;
alter table public.routine_target_sets enable row level security;
alter table public.workout_sessions enable row level security;
alter table public.workout_logs enable row level security;

-- ============================================================================
-- Política restrictiva: usuario activo
-- ============================================================================

drop policy if exists require_active_user on public.users;
create policy require_active_user on public.users
  as restrictive for all to authenticated
  using (public.is_active_user())
  with check (public.is_active_user());

drop policy if exists require_active_user on public.coach_clients;
create policy require_active_user on public.coach_clients
  as restrictive for all to authenticated
  using (public.is_active_user())
  with check (public.is_active_user());

drop policy if exists require_active_user on public.exercises;
create policy require_active_user on public.exercises
  as restrictive for all to authenticated
  using (public.is_active_user())
  with check (public.is_active_user());

drop policy if exists require_active_user on public.routine_templates;
create policy require_active_user on public.routine_templates
  as restrictive for all to authenticated
  using (public.is_active_user())
  with check (public.is_active_user());

drop policy if exists require_active_user on public.routine_exercises;
create policy require_active_user on public.routine_exercises
  as restrictive for all to authenticated
  using (public.is_active_user())
  with check (public.is_active_user());

drop policy if exists require_active_user on public.routine_target_sets;
create policy require_active_user on public.routine_target_sets
  as restrictive for all to authenticated
  using (public.is_active_user())
  with check (public.is_active_user());

drop policy if exists require_active_user on public.workout_sessions;
create policy require_active_user on public.workout_sessions
  as restrictive for all to authenticated
  using (public.is_active_user())
  with check (public.is_active_user());

drop policy if exists require_active_user on public.workout_logs;
create policy require_active_user on public.workout_logs
  as restrictive for all to authenticated
  using (public.is_active_user())
  with check (public.is_active_user());

-- ============================================================================
-- users
-- ============================================================================

drop policy if exists users_select on public.users;
create policy users_select on public.users
  for select to authenticated
  using (id = auth.uid() or public.is_admin() or public.is_coach_of(id));

drop policy if exists users_update_own on public.users;
create policy users_update_own on public.users
  for update to authenticated
  using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() or public.is_admin());

-- ============================================================================
-- coach_clients
-- ============================================================================

drop policy if exists coach_clients_select on public.coach_clients;
create policy coach_clients_select on public.coach_clients
  for select to authenticated
  using (coach_id = auth.uid() or client_id = auth.uid() or public.is_admin());

drop policy if exists coach_clients_admin_insert on public.coach_clients;
create policy coach_clients_admin_insert on public.coach_clients
  for insert to authenticated
  with check (public.is_admin());

drop policy if exists coach_clients_admin_update on public.coach_clients;
create policy coach_clients_admin_update on public.coach_clients
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists coach_clients_admin_delete on public.coach_clients;
create policy coach_clients_admin_delete on public.coach_clients
  for delete to authenticated
  using (public.is_admin());

-- ============================================================================
-- exercises
-- ============================================================================

drop policy if exists exercises_select on public.exercises;
create policy exercises_select on public.exercises
  for select to authenticated
  using (public.is_exercise_visible(id));

drop policy if exists exercises_insert on public.exercises;
create policy exercises_insert on public.exercises
  for insert to authenticated
  with check (
    (created_by = auth.uid() and is_custom = true and is_active = true)
    or public.is_admin()
  );

drop policy if exists exercises_update on public.exercises;
create policy exercises_update on public.exercises
  for update to authenticated
  using ((created_by = auth.uid() and is_custom = true) or public.is_admin())
  with check ((created_by = auth.uid() and is_custom = true) or public.is_admin());

drop policy if exists exercises_delete on public.exercises;
create policy exercises_delete on public.exercises
  for delete to authenticated
  using ((created_by = auth.uid() and is_custom = true) or public.is_admin());

-- ============================================================================
-- routine_templates
-- ============================================================================

drop policy if exists routine_templates_select on public.routine_templates;
create policy routine_templates_select on public.routine_templates
  for select to authenticated
  using (user_id = auth.uid() or public.is_admin());

drop policy if exists routine_templates_insert on public.routine_templates;
create policy routine_templates_insert on public.routine_templates
  for insert to authenticated
  with check (user_id = auth.uid() or public.is_admin());

drop policy if exists routine_templates_update on public.routine_templates;
create policy routine_templates_update on public.routine_templates
  for update to authenticated
  using (user_id = auth.uid() or public.is_admin())
  with check (user_id = auth.uid() or public.is_admin());

drop policy if exists routine_templates_delete on public.routine_templates;
create policy routine_templates_delete on public.routine_templates
  for delete to authenticated
  using (user_id = auth.uid() or public.is_admin());

-- ============================================================================
-- routine_exercises
-- ============================================================================

drop policy if exists routine_exercises_select on public.routine_exercises;
create policy routine_exercises_select on public.routine_exercises
  for select to authenticated
  using (public.owns_routine(routine_id));

drop policy if exists routine_exercises_insert on public.routine_exercises;
create policy routine_exercises_insert on public.routine_exercises
  for insert to authenticated
  with check (public.owns_routine(routine_id));

drop policy if exists routine_exercises_update on public.routine_exercises;
create policy routine_exercises_update on public.routine_exercises
  for update to authenticated
  using (public.owns_routine(routine_id))
  with check (public.owns_routine(routine_id));

drop policy if exists routine_exercises_delete on public.routine_exercises;
create policy routine_exercises_delete on public.routine_exercises
  for delete to authenticated
  using (public.owns_routine(routine_id));

-- ============================================================================
-- routine_target_sets
-- ============================================================================

drop policy if exists routine_target_sets_select on public.routine_target_sets;
create policy routine_target_sets_select on public.routine_target_sets
  for select to authenticated
  using (public.owns_routine_exercise(routine_exercise_id));

drop policy if exists routine_target_sets_insert on public.routine_target_sets;
create policy routine_target_sets_insert on public.routine_target_sets
  for insert to authenticated
  with check (public.owns_routine_exercise(routine_exercise_id));

drop policy if exists routine_target_sets_update on public.routine_target_sets;
create policy routine_target_sets_update on public.routine_target_sets
  for update to authenticated
  using (public.owns_routine_exercise(routine_exercise_id))
  with check (public.owns_routine_exercise(routine_exercise_id));

drop policy if exists routine_target_sets_delete on public.routine_target_sets;
create policy routine_target_sets_delete on public.routine_target_sets
  for delete to authenticated
  using (public.owns_routine_exercise(routine_exercise_id));

-- ============================================================================
-- workout_sessions / workout_logs: solo lectura
-- ============================================================================

drop policy if exists workout_sessions_select on public.workout_sessions;
create policy workout_sessions_select on public.workout_sessions
  for select to authenticated
  using (public.can_view_session(id));

drop policy if exists workout_logs_select on public.workout_logs;
create policy workout_logs_select on public.workout_logs
  for select to authenticated
  using (public.can_view_session(session_id));

-- ============================================================================
-- Grants de tablas
-- ============================================================================

revoke all on all tables in schema public from anon;

-- users: solo lectura y actualización de perfil
revoke all on public.users from anon, authenticated;
grant select on public.users to authenticated;
grant update (display_name, preferred_unit) on public.users to authenticated;

-- Tablas de negocio con RLS
grant select, insert, update, delete on public.coach_clients to authenticated;
grant select, insert, update, delete on public.exercises to authenticated;
grant select, insert, update, delete on public.routine_templates to authenticated;
grant select, insert, update, delete on public.routine_exercises to authenticated;
grant select, insert, update, delete on public.routine_target_sets to authenticated;

-- Historial y vista: solo lectura; escritura por RPC
revoke all on public.workout_sessions from anon, authenticated;
revoke all on public.workout_logs from anon, authenticated;
revoke all on public.coach_client_overview from anon, authenticated;
grant select on public.workout_sessions to authenticated;
grant select on public.workout_logs to authenticated;
grant select on public.coach_client_overview to authenticated;

-- ============================================================================
-- Grants de helpers usados por políticas
-- ============================================================================

revoke all on function public.current_user_role() from public, anon;
revoke all on function public.is_admin() from public, anon;
revoke all on function public.is_active_user() from public, anon;
revoke all on function public.is_coach_of(uuid) from public, anon;
revoke all on function public.is_exercise_visible(uuid) from public, anon;
revoke all on function public.can_view_session(uuid) from public, anon;
revoke all on function public.owns_routine(uuid) from public, anon;
revoke all on function public.owns_routine_exercise(uuid) from public, anon;

grant execute on function public.current_user_role() to authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_active_user() to authenticated;
grant execute on function public.is_coach_of(uuid) to authenticated;
grant execute on function public.is_exercise_visible(uuid) to authenticated;
grant execute on function public.can_view_session(uuid) to authenticated;
grant execute on function public.owns_routine(uuid) to authenticated;
grant execute on function public.owns_routine_exercise(uuid) to authenticated;
