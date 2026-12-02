-- ============================================================================
-- CRpro · Verificación 003 — Progreso
-- Ejecutar en el SQL Editor DESPUÉS de aplicar la migración
-- supabase/migrations/20261129000011_progress.sql.
-- Todas las consultas son de solo lectura.
-- ============================================================================

-- 1. La función existe con la firma esperada.
select p.proname,
       pg_get_function_identity_arguments(p.oid) as arguments,
       p.prosecdef as security_definer,
       p.proconfig as config
from pg_proc p
where p.pronamespace = 'public'::regnamespace
  and p.proname = 'get_session_comparison';

-- 2. Solo authenticated puede ejecutarla (sin PUBLIC ni anon).
select coalesce(r.rolname, 'PUBLIC') as grantee,
       a.privilege_type
from pg_proc p
cross join lateral aclexplode(
  coalesce(p.proacl, acldefault('f', p.proowner))
) a
left join pg_roles r on r.oid = a.grantee
where p.pronamespace = 'public'::regnamespace
  and p.proname = 'get_session_comparison'
order by grantee, a.privilege_type;

-- 3. La función filtra por usuario activo y dueño de la sesión.
select position('auth.uid()' in pg_get_functiondef(p.oid)) > 0 as scopes_user,
       position('is_active_user' in pg_get_functiondef(p.oid)) > 0 as checks_active
from pg_proc p
where p.pronamespace = 'public'::regnamespace
  and p.proname = 'get_session_comparison';
