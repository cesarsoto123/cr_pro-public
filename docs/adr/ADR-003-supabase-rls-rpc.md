# ADR-003 — Supabase, migraciones, RLS y RPC

- Estado: **Aceptada**
- Fecha: 06/11/2026
- Decisores: usuario + equipo de desarrollo

## Contexto

Se necesita autenticación (correo/Google), base relacional, aislamiento por usuario y operaciones atómicas para cierre de entrenamientos y guardado de plantillas. El equipo no quiere operar un servidor propio.

## Decisión

- Usar **Supabase** como backend único: Auth + PostgreSQL + RLS + RPC.
- Versionar el esquema en migraciones SQL (`supabase/migrations/`) y mantener el contrato canónico en `docs/specs/sql/`.
- RLS habilitado en todas las tablas de negocio, con políticas explícitas por operación y rol.
- Las escrituras compuestas se hacen por RPC `SECURITY DEFINER` con `search_path = public, pg_temp`.
- Las tablas `workout_sessions` y `workout_logs` son de solo lectura para el cliente; se escriben solo por RPC.
- La app usa solo `SUPABASE_URL` y `SUPABASE_ANON_KEY`; la `service_role` nunca se incluye en el cliente.
- Los helpers de autorización (`is_admin`, `is_coach_of`, `is_active_user`, etc.) son `SECURITY DEFINER` para evitar recursión de políticas.
- Las RPC validan `auth.uid()`, la cuenta activa y la propiedad del recurso; no confían en IDs enviados por el cliente.

## Consecuencias

### Positivas

- Menos infraestructura y despliegue.
- Seguridad a nivel de fila y atomicidad en la base.
- Esquema reproducible y auditable.

### Negativas / riesgos

- Dependencia de Supabase y sus límites (JWT, notificaciones, Edge Functions).
- Las políticas RLS son fáciles de romper; requieren pruebas con 3 roles en cada cambio.
- `SECURITY DEFINER` mal escrita puede escalar privilegios; se revisa en cada sprint.

## Alternativas consideradas

- **Backend propio (Node/Go):** más control, pero más operación y tiempo.
- **Firebase:** buen Auth, pero el modelo relacional y las RPC transaccionales encajan mejor en Postgres.
- **Supabase con escrituras directas:** descartado por atomicidad y seguridad.

## Referencias

- `docs/architecture.md`
- `docs/specs/data-model.md`
- `docs/specs/sql/`
