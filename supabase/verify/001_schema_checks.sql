-- ============================================================================
-- CRpro Â· VerificaciÃ³n del esquema en Supabase dev
-- Ejecutar en el SQL Editor DESPUÃ‰S de aplicar las 8 migraciones.
-- Todas las consultas son de solo lectura.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Tablas y RLS (esperado: 8 tablas, rowsecurity = true en todas)
-- ----------------------------------------------------------------------------
select tablename, rowsecurity
from pg_tables
where schemaname = 'public'
  and tablename in (
    'users',
    'coach_clients',
    'exercises',
    'routine_templates',
    'routine_exercises',
    'routine_target_sets',
    'workout_sessions',
    'workout_logs'
  )
order by tablename;

-- ----------------------------------------------------------------------------
-- 2. PolÃ­ticas por tabla (esperado: 32 en total)
-- ----------------------------------------------------------------------------
select tablename, count(*) as policies,
       string_agg(policyname, ', ' order by policyname) as policy_names
from pg_policies
where schemaname = 'public'
group by tablename
order by tablename;

-- ----------------------------------------------------------------------------
-- 3. Funciones de negocio (esperado: prosecdef = true y search_path fijo)
-- ----------------------------------------------------------------------------
select p.proname,
       pg_get_function_identity_arguments(p.oid) as arguments,
       p.prosecdef,
       p.proconfig
from pg_proc p
where p.pronamespace = 'public'::regnamespace
  and p.proname in (
    'get_last_exercise_logs',
    'save_routine_template',
    'finish_workout_session',
    'get_my_profile',
    'assign_coach_client',
    'remove_coach_client',
    'admin_set_user_role',
    'admin_set_user_active',
    'is_admin',
    'is_active_user',
    'is_coach_of',
    'can_view_session',
    'is_exercise_visible',
    'owns_routine',
    'owns_routine_exercise'
  )
order by p.proname;

-- ----------------------------------------------------------------------------
-- 4. Triggers (esperado: 3 de updated_at, on_auth_user_created,
--    users_guard_privileges y coach_clients_validate)
-- ----------------------------------------------------------------------------
select n.nspname as schema_name,
       c.relname as table_name,
       t.tgname as trigger_name
from pg_trigger t
join pg_class c on c.oid = t.tgrelid
join pg_namespace n on n.oid = c.relnamespace
where not t.tgisinternal
  and t.tgname in (
    'users_set_updated_at',
    'exercises_set_updated_at',
    'routine_templates_set_updated_at',
    'on_auth_user_created',
    'users_guard_privileges',
    'coach_clients_validate'
  )
order by n.nspname, c.relname, t.tgname;

-- ----------------------------------------------------------------------------
-- 5. Vista del coach
-- ----------------------------------------------------------------------------
select table_name
from information_schema.views
where table_schema = 'public'
  and table_name = 'coach_client_overview';

-- ----------------------------------------------------------------------------
-- 6. Semilla (esperado: 20 ejercicios base activos)
-- ----------------------------------------------------------------------------
select count(*) as ejercicios_base
from public.exercises
where created_by is null
  and is_active = true;

-- ----------------------------------------------------------------------------
-- 7. Permisos: anon no debe tener acceso a tablas de public
--    (esperado: 0 filas)
-- ----------------------------------------------------------------------------
select table_name, privilege_type
from information_schema.role_table_grants
where grantee = 'anon'
  and table_schema = 'public';

-- ----------------------------------------------------------------------------
-- 8. Sesiones/logs: authenticated solo SELECT (escritura exclusiva por RPC)
-- ----------------------------------------------------------------------------
select table_name, privilege_type
from information_schema.role_table_grants
where grantee = 'authenticated'
  and table_schema = 'public'
  and table_name in ('workout_sessions', 'workout_logs')
order by table_name, privilege_type;

-- ----------------------------------------------------------------------------
-- 9. Resumen OK / REVISAR
-- ----------------------------------------------------------------------------
with expected_tables(name) as (
  values
    ('users'),
    ('coach_clients'),
    ('exercises'),
    ('routine_templates'),
    ('routine_exercises'),
    ('routine_target_sets'),
    ('workout_sessions'),
    ('workout_logs')
),
checks as (
  select 'Tablas creadas (8)' as check_name,
         (select count(*) from pg_tables
          where schemaname = 'public'
            and tablename in (select name from expected_tables)) as actual,
         8 as expected
  union all
  select 'Tablas con RLS (8)',
         (select count(*) from pg_tables
          where schemaname = 'public'
            and rowsecurity = true
            and tablename in (select name from expected_tables)),
         8
  union all
  select 'PolÃ­ticas (32)',
         (select count(*) from pg_policies where schemaname = 'public'),
         32
  union all
  select 'Ejercicios base (20)',
         (select count(*) from public.exercises where created_by is null),
         20
  union all
  select 'Triggers esperados (6)',
         (select count(*) from pg_trigger t
          join pg_class c on c.oid = t.tgrelid
          join pg_namespace n on n.oid = c.relnamespace
          where not t.tgisinternal
            and t.tgname in (
              'users_set_updated_at',
              'exercises_set_updated_at',
              'routine_templates_set_updated_at',
              'on_auth_user_created',
              'users_guard_privileges',
              'coach_clients_validate'
            )),
         6
  union all
  select 'RPC de perfil (1)',
         (select count(*) from pg_proc
          where pronamespace = 'public'::regnamespace
            and proname = 'get_my_profile'),
          1
  union all
  select 'Política exercises_select con dueño directo (1)',
         (select count(*) from pg_policies
          where schemaname = 'public'
            and tablename = 'exercises'
            and policyname = 'exercises_select'
            and qual like '%created_by = auth.uid()%'),
          1
)
select check_name,
       actual,
       expected,
       case when actual = expected then 'OK' else 'REVISAR' end as result
from checks
order by check_name;
