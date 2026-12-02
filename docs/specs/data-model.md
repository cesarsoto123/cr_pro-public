# Modelo de datos, RLS y RPC — Contrato canónico

> Sprint: 0–6 · Estado: **Aprobado como contrato** · Dependencias: ADR-003, ADR-005, ADR-007, ADR-009.
> El SQL canónico vive en `docs/specs/sql/` y se materializa en `supabase/migrations/` durante la Fase 0.

## 1. Principios

- PostgreSQL 15+ (Supabase). Fechas en `timestamptz` (UTC); pesos canónicos en kg (`numeric(6,2)`).
- RLS habilitado en todas las tablas de negocio; `anon` sin acceso a tablas.
- Escrituras compuestas solo por RPC `SECURITY DEFINER` con `search_path` fijo y validación de `auth.uid()`.
- `workout_sessions` y `workout_logs` son de solo lectura para el cliente; se escriben solo por RPC.
- Soft delete de ejercicios (`is_active`) y FKs `RESTRICT` en referencias históricas.
- Cierre idempotente por `(user_id, client_session_id)`.
- Helpers `SECURITY DEFINER` para evitar recursión de políticas.

## 2. Migraciones

| Archivo | Contenido |
|---|---|
| `sql/0001_extensions_enums.sql` | `pgcrypto`, enums `weight_unit_enum` y `user_role_enum` |
| `sql/0002_tables.sql` | Tablas, constraints, índices y habilitación de RLS |
| `sql/0003_functions_triggers_views.sql` | Helpers, triggers y vista del Coach |
| `sql/0004_rls.sql` | RLS, políticas y grants de tablas |
| `sql/0005_rpcs_core.sql` | Ghost data, guardado de plantilla y cierre |
| `sql/0006_rpcs_admin.sql` | Asignación coach–cliente, roles y suspensión |
| `sql/0007_seed.sql` | 20 ejercicios base |
| `sql/0012_popular_exercises.sql` | 24 ejercicios populares adicionales |
| `sql/0008_get_my_profile.sql` | Lectura del propio perfil para detectar cuentas suspendidas |

Reglas:

- Cada migración se prueba en Supabase dev antes de prod.
- No se edita una migración aplicada; se crea una nueva.
- Las políticas usan `DROP POLICY IF EXISTS`; los triggers usan `DROP TRIGGER IF EXISTS`.
- Las migraciones se ejecutan en orden numérico.

## 3. Resumen de tablas

| Tabla | Propósito | Claves/constraints relevantes |
|---|---|---|
| `users` | Perfil y rol | PK/FK `auth.users(id)`, email único case-insensitive, rol, unidad, `is_active` |
| `coach_clients` | Vínculo coach–cliente | `UNIQUE (coach_id, client_id)`, `coach_id <> client_id` |
| `exercises` | Catálogo global y custom | Global: `created_by IS NULL`; custom: `created_by` + `is_custom`; nombre único por ámbito; `is_active` |
| `routine_templates` | Plantillas | Dueño `user_id`; título obligatorio |
| `routine_exercises` | Ejercicios de plantilla | `UNIQUE (routine_id, sort_order)`, `UNIQUE (routine_id, exercise_id)` |
| `routine_target_sets` | Series objetivo | `UNIQUE (routine_exercise_id, set_number)`; reps/rest > 0; RIR 0–5 |
| `workout_sessions` | Cabecera de sesión | `UNIQUE (user_id, client_session_id)`; `end_time >= start_time` |
| `workout_logs` | Series ejecutadas | `UNIQUE (session_id, exercise_id, set_number)`; peso ≥ 0; reps > 0 |

Notas:

- `exercises.created_by` usa `ON DELETE CASCADE`; `workout_logs.exercise_id` y `routine_exercises.exercise_id` usan `RESTRICT` para no borrar historial. Por eso el borrado de ejercicios es lógico.
- `workout_sessions.routine_id` usa `ON DELETE SET NULL` para conservar historial al borrar una plantilla.
- `users` se crea por trigger `on_auth_user_created`; no se inserta desde el cliente.

## 4. Matriz RLS

Todas las tablas tienen una política restrictiva `require_active_user` (`public.is_active_user()`), por lo que un usuario suspendido no puede leer ni escribir.

| Tabla | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| `users` | Propio, Coach de sus clientes, Admin | Solo trigger de Auth | Propio (columnas de perfil) o Admin | No |
| `coach_clients` | Coach, cliente, Admin | Admin | Admin | Admin |
| `exercises` | Globales, propios, usados en historial propio/del cliente, Admin | Custom propio o Admin | Custom propio o Admin | Custom propio o Admin (soft delete recomendado) |
| `routine_templates` | Dueño, Admin | Dueño, Admin | Dueño, Admin | Dueño, Admin |
| `routine_exercises` | Dueño de la rutina, Admin | Dueño, Admin | Dueño, Admin | Dueño, Admin |
| `routine_target_sets` | Dueño de la rutina, Admin | Dueño, Admin | Dueño, Admin | Dueño, Admin |
| `workout_sessions` | Dueño, Coach, Admin | Solo RPC | No | No |
| `workout_logs` | Dueño, Coach, Admin | Solo RPC | No | No |

Helpers:

- `current_user_role()`, `is_admin()`, `is_active_user()`.
- `is_coach_of(client_id)`, `can_view_session(session_id)`.
- `is_exercise_visible(exercise_id)`, `owns_routine(routine_id)`, `owns_routine_exercise(id)`.

Todos son `SECURITY DEFINER`, `STABLE` y con `search_path = public, pg_temp`.

> **Nota (20/11/2026):** la política SELECT de `exercises` combina comprobaciones
> directas (`created_by is null`, `created_by = auth.uid()`, `is_admin()`) con
> `is_exercise_visible(id)`. Las comprobaciones directas son necesarias para que
> `INSERT ... RETURNING` funcione: el helper `STABLE` no ve la fila recién
> creada en el snapshot del statement. Ver `sql/0009_fix_exercises_returning.sql`.

## 5. Contratos RPC

### 5.1 `get_last_exercise_logs`

```sql
get_last_exercise_logs(
  p_exercise_id uuid,
  p_user_id uuid default null
) returns table (
  set_number int,
  weight_kg numeric,
  reps_completed int,
  rir_actual int
)
```

- `p_user_id = NULL` usa `auth.uid()`.
- Permite propio, cliente de un Coach vinculado o cualquier usuario si es Admin.
- Solo considera sesiones con `end_time IS NOT NULL`.
- Devuelve la última sesión por `start_time DESC, id DESC`.
- Valida cuenta activa y `search_path`.

### 5.2 `save_routine_template`

```sql
save_routine_template(
  p_template_id uuid,
  p_title varchar,
  p_exercises jsonb
) returns uuid
```

- `p_template_id = NULL` crea; si viene, actualiza solo si es del usuario o Admin.
- `p_exercises`: `[{ exercise_id, sets: [{ target_weight_kg, target_reps, target_rir, rest_seconds }] }]`.
- Requiere al menos un ejercicio y una serie por ejercicio; ejercicios visibles y activos.
- Reemplaza la estructura en una transacción; devuelve el id.

### 5.3 `finish_workout_session`

```sql
finish_workout_session(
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
) returns table (session_id uuid, template_id uuid)
```

- Idempotente: si existe `(user_id, client_session_id)`, devuelve la sesión existente sin duplicar.
- Inserta sesión y logs en una transacción.
- `p_update_template`: actualiza la plantilla desde `p_structure` o, si es nulo, desde los logs.
- `p_save_as_template`: crea una plantilla nueva (solo sesión libre, `p_routine_id IS NULL`).
- `p_structure`: estructura configurada para guardar/actualizar plantilla; permite guardar una sesión sin series completadas como plantilla.
- `p_logs` puede ser vacío solo si `p_save_as_template = true` y `p_structure` tiene contenido. En ese caso se crea la sesión sin logs (oculta del historial) para conservar la idempotencia.
- Valida tiempos, títulos, ejercicios visibles, pesos, reps, RIR y descansos.
- Devuelve `template_id = NULL` si no se creó/actualizó plantilla.

### 5.4 RPCs administrativas

| RPC | Regla |
|---|---|
| `assign_coach_client(p_coach_id, p_client_id)` | Solo Admin activo; valida rol `coach`/`client` y que sean distintos |
| `remove_coach_client(p_coach_id, p_client_id)` | Solo Admin activo |
| `admin_set_user_role(p_user_id, p_role)` | Solo Admin activo; el trigger protege último admin y limpia vínculos incompatibles |
| `admin_set_user_active(p_user_id, p_is_active)` | Solo Admin activo; prohíbe auto-suspensión y suspender al último admin |

### 5.5 `get_my_profile`

```sql
get_my_profile() returns table (
  id uuid,
  email varchar,
  display_name varchar,
  role user_role_enum,
  preferred_unit weight_unit_enum,
  is_active boolean
)
```

- `SECURITY DEFINER` con `search_path = public, pg_temp`.
- Devuelve solo la fila de `auth.uid()`.
- Permite que un usuario suspendido lea su propio perfil para que la app detecte `is_active = false` y cierre la sesión con el mensaje correspondiente.
- No expone datos de otros usuarios.

## 6. Semilla

44 ejercicios globales: 20 en `sql/0007_seed.sql` y 24 populares en `sql/0012_popular_exercises.sql`.

Pecho (6), Hombros (7), Espalda (8), Bíceps (3), Tríceps (2), Cuádriceps (4), Isquiotibiales (3), Glúteos (4), Pantorrillas (2), Core (5).

## 7. Resolución de hallazgos

| # | Hallazgo | Resolución |
|---|---|---|
| 1 | `finish_workout_session` incompleta | Reinserta estructura desde `p_structure` o logs; devuelve `session_id` y `template_id` |
| 2 | RLS solo de lectura | Políticas completas por operación y rol |
| 3 | Tablas hijas sin RLS | RLS + políticas en `routine_exercises` y `routine_target_sets` |
| 4 | `users` sin políticas | Políticas propias/Coach/Admin + helpers sin recursión |
| 5 | `coach_clients` sin políticas | Lectura Coach/cliente/Admin; escritura Admin; trigger de validación |
| 6 | Sin fila en `users` tras registro | Trigger `on_auth_user_created` + FK a `auth.users` |
| 7 | `get_last_exercise_logs` insegura | Valida `auth.uid()`, Coach/Admin y cuenta activa; `search_path` fijo |
| 8 | Sin regla de redondeo kg/lb | kg `numeric(6,2)`; lb 1 decimal; factor 2.20462 (ADR-005) |
| 9 | Sin trigger de `updated_at` | Trigger en `users`, `exercises`, `routine_templates` |
| 10 | Revocación JWT no nativa | `is_active` + política restrictiva + JWT corto (ADR-007) |
| 11 | Contradicción Coach/Admin | Resuelta: dentro del MVP (ADR-006) |
| 12 | Sin unicidad en `routine_target_sets` | `UNIQUE (routine_exercise_id, set_number)` |
| 13 | Borrado de ejercicio destruiría historial | Soft delete + FK `RESTRICT` |
| 14 | Reintento de cierre duplica sesiones | `UNIQUE (user_id, client_session_id)` + RPC idempotente |
| 15 | Guardado de plantilla parcial | `save_routine_template` + helpers transaccionales |
| 16 | RLS recursiva en `users` | Helpers `SECURITY DEFINER` |

## 8. Limitaciones conocidas

- **Suspensión:** un access token ya emitido sigue siendo válido hasta expirar. RLS bloquea el acceso a datos, y la app cierra sesión al refrescar el perfil. Se recomienda expiración de JWT de 15 min y, opcionalmente, una Edge Function que llame a `auth.admin.signOut`.
- **Borrado de usuarios:** no se expone en el MVP. Si se borra un usuario con ejercicios custom usados en logs, las FKs `RESTRICT` pueden bloquear la eliminación. Usar suspensión (`is_active = false`).
- **Edición concurrente de plantillas:** última escritura gana. El versionado queda post-MVP.
- **Plantilla eliminada durante la sesión:** si la app no puede cargar la plantilla, ofrece “Guardar solo el entrenamiento” y cierra con `p_routine_id = NULL` (modo `none`). La RPC sigue rechazando un `p_routine_id` inexistente para proteger actualizaciones accidentales.
- **Historial:** las sesiones sin logs no se muestran (solo existen para idempotencia de plantillas vacías).

## 9. Pruebas de seguridad

### 9.1 Verificar RLS, políticas y funciones

```sql
select tablename, rowsecurity
from pg_tables
where schemaname = 'public'
order by tablename;

select tablename, policyname, cmd, roles
from pg_policies
where schemaname = 'public'
order by tablename, policyname;

select proname, prosecdef, proconfig
from pg_proc
where pronamespace = 'public'::regnamespace
order by proname;
```

### 9.2 Simular usuario en SQL

```sql
set local role authenticated;
select set_config(
  'request.jwt.claims',
  '{"sub":"<uuid-usuario>","role":"authenticated"}',
  true
);
select * from public.workout_sessions;
```

### 9.3 Matriz mínima

| Actor | Debe poder | No debe poder |
|---|---|---|
| Cliente A | Leer/editar su perfil, sus plantillas, sus sesiones, sus logs | Leer datos de B; crear globales; cambiar su rol |
| Cliente B | Lo mismo que A | Leer datos de A |
| Coach | Leer perfil, sesiones y logs de sus clientes vinculados; leer sus ejercicios custom usados | Editar datos del cliente; ver clientes no vinculados; crear plantillas del cliente |
| Admin | CRUD global de ejercicios, gestionar roles/estado, asignar coach–cliente, leer todo | Auto-suspender; degradar al último admin |
| Suspendido | Nada | Leer/escribir cualquier tabla o RPC |

## 10. Cómo aplicar en Fase 0

1. Copiar `docs/specs/sql/*.sql` a `supabase/migrations/` conservando el orden.
2. Ejecutar en Supabase dev con `supabase db push` o el SQL editor.
3. Verificar RLS, políticas y funciones con las consultas de la sección 9.
4. Cargar la semilla y comprobar los 44 ejercicios.
5. Ejecutar la prueba de humo de auth y la matriz de 3 roles.
6. Registrar los resultados en el issue/PR de verificación correspondiente.
