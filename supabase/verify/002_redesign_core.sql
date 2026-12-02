-- ============================================================================
-- CRpro · Verificación 002 — Redesign core
-- Ejecutar en el SQL Editor DESPUÉS de aplicar la migración
-- supabase/migrations/20261128000010_redesign_core.sql.
-- Todas las consultas ejecutables son de solo lectura.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Columna users.weekly_goal (esperado: int, default 4, NOT NULL)
-- ----------------------------------------------------------------------------
select column_name, data_type, column_default, is_nullable
from information_schema.columns
where table_schema = 'public'
  and table_name = 'users'
  and column_name = 'weekly_goal';

-- Grant de escritura de la columna para el usuario autenticado
-- (esperado: has_update = true)
select has_column_privilege(
  'authenticated',
  'public.users',
  'weekly_goal',
  'UPDATE'
) as has_update;

-- ----------------------------------------------------------------------------
-- 2. Restricción de rango (esperado: weekly_goal between 1 and 7)
-- ----------------------------------------------------------------------------
select conname, pg_get_constraintdef(oid) as definition
from pg_constraint
where conrelid = 'public.users'::regclass
  and conname = 'users_weekly_goal_range';

-- ----------------------------------------------------------------------------
-- 3. Funciones de la migración (esperado: prosecdef = true, search_path fijo)
-- ----------------------------------------------------------------------------
select p.proname,
       pg_get_function_identity_arguments(p.oid) as arguments,
       p.prosecdef as security_definer,
       p.proconfig as config
from pg_proc p
where p.pronamespace = 'public'::regnamespace
  and p.proname in (
    'get_exercise_bests',
    'apply_values_to_template',
    'finish_workout_session_v2'
  )
order by p.proname;

-- ----------------------------------------------------------------------------
-- 4. Firma del RPC v2 (esperado: has_template_mode = true)
-- ----------------------------------------------------------------------------
select p.proname,
       'p_template_mode' = any(p.proargnames) as has_template_mode,
       pg_get_function_identity_arguments(p.oid) as arguments
from pg_proc p
where p.pronamespace = 'public'::regnamespace
  and p.proname = 'finish_workout_session_v2';

-- ----------------------------------------------------------------------------
-- 5. Grants efectivos (esperado: solo owner en apply_values_to_template;
--    authenticated en finish_workout_session_v2 y get_exercise_bests)
-- ----------------------------------------------------------------------------
select p.proname,
       case
         when a.grantee = 0 then 'PUBLIC'
         else a.grantee::regrole::text
       end as grantee,
       a.privilege_type
from pg_proc p
cross join lateral aclexplode(
  coalesce(p.proacl, acldefault('f', p.proowner))
) a
where p.pronamespace = 'public'::regnamespace
  and p.proname in (
    'get_exercise_bests',
    'apply_values_to_template',
    'finish_workout_session_v2'
  )
order by p.proname, grantee, a.privilege_type;

-- ----------------------------------------------------------------------------
-- 6. Resumen OK / REVISAR
-- ----------------------------------------------------------------------------
with checks as (
  select 'users.weekly_goal existe' as check_name,
         (select count(*)
          from information_schema.columns
          where table_schema = 'public'
            and table_name = 'users'
            and column_name = 'weekly_goal') as actual,
         1 as expected
  union all
  select 'weekly_goal actualizable por authenticated',
         (select count(*)
          from information_schema.columns
          where table_schema = 'public'
            and table_name = 'users'
            and column_name = 'weekly_goal'
            and has_column_privilege(
              'authenticated',
              'public.users',
              'weekly_goal',
              'UPDATE'
            )),
         1
  union all
  select 'users_weekly_goal_range existe',
         (select count(*)
          from pg_constraint
          where conrelid = 'public.users'::regclass
            and conname = 'users_weekly_goal_range'),
         1
  union all
  select 'get_exercise_bests existe',
         (select count(*)
          from pg_proc
          where pronamespace = 'public'::regnamespace
            and proname = 'get_exercise_bests'),
         1
  union all
  select 'get_exercise_bests valida usuario activo',
         (select count(*)
          from pg_proc
          where pronamespace = 'public'::regnamespace
            and proname = 'get_exercise_bests'
            and prosrc ilike '%is_active_user%'),
         1
  union all
  select 'get_exercise_bests ejecutable por authenticated',
         (select count(*)
          from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname = 'get_exercise_bests'
            and has_function_privilege('authenticated', p.oid, 'EXECUTE')),
         1
  union all
  select 'apply_values_to_template existe',
         (select count(*)
          from pg_proc
          where pronamespace = 'public'::regnamespace
            and proname = 'apply_values_to_template'),
         1
  union all
  select 'apply_values_to_template no expuesta a authenticated',
         (select count(*)
          from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname = 'apply_values_to_template'
            and has_function_privilege('authenticated', p.oid, 'EXECUTE')),
         0
  union all
  select 'finish_workout_session_v2 existe',
         (select count(*)
          from pg_proc
          where pronamespace = 'public'::regnamespace
            and proname = 'finish_workout_session_v2'),
         1
  union all
  select 'finish_workout_session_v2 tiene p_template_mode',
         (select count(*)
          from pg_proc
          where pronamespace = 'public'::regnamespace
            and proname = 'finish_workout_session_v2'
            and 'p_template_mode' = any(proargnames)),
         1
  union all
  select 'finish_workout_session_v2 ejecutable por authenticated',
         (select count(*)
          from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname = 'finish_workout_session_v2'
            and has_function_privilege('authenticated', p.oid, 'EXECUTE')),
         1
  union all
  select 'finish_workout_session_v2 no expuesta a anon',
         (select count(*)
          from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname = 'finish_workout_session_v2'
            and has_function_privilege('anon', p.oid, 'EXECUTE')),
         0
)
select check_name,
       actual,
       expected,
       case when actual = expected then 'OK' else 'REVISAR' end as result
from checks
order by check_name;

-- ============================================================================
-- Caso manual: la actualización solo-valores conserva lo no realizado
-- ============================================================================
-- Este archivo no modifica datos. Para comprobar el comportamiento en dev,
-- ejecutar el siguiente fixture dentro de una transacción con rollback
-- (sustituir los UUID de ejemplo por valores reales; nunca en producción):
--
-- begin;
--
-- insert into public.routine_templates (id, user_id, title)
-- values ('<TEMPLATE_ID>', '<USER_ID>', 'Fixture values-only');
--
-- insert into public.routine_exercises (id, routine_id, exercise_id, sort_order)
-- values ('<ROUTINE_EXERCISE_A>', '<TEMPLATE_ID>', '<EXERCISE_A>', 1),
--        ('<ROUTINE_EXERCISE_B>', '<TEMPLATE_ID>', '<EXERCISE_B>', 2);
--
-- insert into public.routine_target_sets (
--   routine_exercise_id, set_number, target_weight_kg, target_reps,
--   target_rir, rest_seconds
-- ) values
--   ('<ROUTINE_EXERCISE_A>', 1, 40, 8, 2, 90),
--   ('<ROUTINE_EXERCISE_B>', 1, 50, 10, 1, 120);
--
-- select public.apply_values_to_template(
--   '<TEMPLATE_ID>',
--   jsonb_build_array(
--     jsonb_build_object(
--       'exercise_id', '<EXERCISE_A>',
--       'set_number', 1,
--       'weight_kg', 45,
--       'reps_completed', 9,
--       'rir_actual', 1
--     )
--   )
-- );
--
-- select re.exercise_id,
--        rts.set_number,
--        rts.target_weight_kg,
--        rts.target_reps,
--        rts.target_rir
-- from public.routine_exercises re
-- join public.routine_target_sets rts on rts.routine_exercise_id = re.id
-- where re.routine_id = '<TEMPLATE_ID>'
-- order by re.sort_order, rts.set_number;
--
-- Esperado:
--   - Ejercicio A, serie 1: 45 kg × 9 @ RIR 1 (actualizado).
--   - Ejercicio B, serie 1: 50 kg × 10 @ RIR 1 (intacto, no se saltó).
--   - No aparecen ejercicios ni series nuevas.
--   - routine_templates.updated_at cambió.
--
-- rollback;
