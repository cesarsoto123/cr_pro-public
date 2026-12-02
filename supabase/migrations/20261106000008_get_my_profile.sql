-- CRpro · 0008_get_my_profile.sql
-- Permite al usuario autenticado leer su propio perfil incluso si está suspendido.
-- La app usa este RPC para detectar is_active = false y cerrar la sesión con
-- el mensaje de cuenta suspendida.

create or replace function public.get_my_profile()
returns table (
  id uuid,
  email varchar,
  display_name varchar,
  role public.user_role_enum,
  preferred_unit public.weight_unit_enum,
  is_active boolean
)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select
    u.id,
    u.email,
    u.display_name,
    u.role,
    u.preferred_unit,
    u.is_active
  from public.users u
  where u.id = auth.uid();
$$;

revoke all on function public.get_my_profile() from public, anon;
grant execute on function public.get_my_profile() to authenticated;
