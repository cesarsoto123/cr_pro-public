# Arquitectura — CRpro

CRpro es una app Flutter Android-first para registrar entrenamientos de fuerza. La UI es deliberadamente compacta para usarse entre series; el backend concentra la autorización y la integridad de los datos.

## Capas

```text
presentation  Flutter, Riverpod, go_router, widgets
data          Supabase, Hive, notificaciones, mappers
domain        entidades, reglas, Result<T>, contratos
```

- `domain` no depende de Flutter, Supabase ni Hive.
- `data` implementa los repositorios y traduce errores de Supabase a errores de dominio.
- `presentation` usa `Notifier`/`AsyncNotifier` y estado optimista para la sesión activa.

La decisión completa está en [`adr/ADR-002-arquitectura-stack.md`](adr/ADR-002-arquitectura-stack.md).

## Módulos

| Módulo | Responsabilidad |
|---|---|
| `auth` | Sesión, login email/Google, perfil, rol y unidad |
| `exercises` | Catálogo base y ejercicios personalizados |
| `routines` | Plantillas, ejercicios objetivo, series y descanso |
| `workout` | Sesión activa, sets, RIR, timer, notificaciones y cierre |
| `history` | Sesiones, récords, tonelaje y progreso |
| `coach` | Clientes vinculados e historial de solo lectura |
| `admin` | Ejercicios globales, usuarios, roles y suspensión |
| `profile` | Preferencias y cuenta |

## Flujo de entrenamiento

1. El usuario elige una plantilla o empieza una sesión vacía.
2. La sesión activa vive en Hive (`active_session_v1`) para sobrevivir al cierre de la app.
3. Cada serie se edita en local: peso, reps, RIR y descanso.
4. Al marcar una serie se guarda el estado y se programa el descanso.
5. Al finalizar se envía un único payload al RPC `finish_workout_session_v2`.
6. El RPC inserta la sesión y los logs de forma atómica, y aplica la actualización de plantilla elegida.

El cierre es idempotente por `client_session_id`: reintentar no duplica la sesión.

## Backend y seguridad

- Postgres con **RLS en todas las tablas de negocio**.
- Roles: `client`, `coach`, `admin`; el rol se guarda en `public.users` y se valida en políticas/RPC.
- La app usa solo la `anon`/publishable key. La `service_role`/secret key nunca se usa en el cliente.
- Las operaciones sensibles (cierre, plantillas, admin, coach) pasan por RPC `security definer` con `search_path` fijo.
- El modelo y las políticas están en [`specs/data-model.md`](specs/data-model.md) y [`specs/sql/`](specs/sql/).

Más detalle: [`adr/ADR-003-supabase-rls-rpc.md`](adr/ADR-003-supabase-rls-rpc.md).

## Estado local, descanso y offline

- Hive guarda la sesión activa, la caché del catálogo, la caché de ghost data y la home.
- El descanso se calcula por timestamp (`restEndsAtMs`), no por un contador en memoria.
- Las notificaciones son locales; se cancelan al completar otra serie, saltar el descanso o finalizar.
- El modo offline es **parcial**: home/catálogo pueden venir de caché y la sesión activa se conserva, pero finalizar requiere Supabase. Una cola de cierre offline está planificada, no implementada.

Más detalle: [`adr/ADR-004-offline-timers-notificaciones.md`](adr/ADR-004-offline-timers-notificaciones.md).

## Unidades y redondeo

- La base guarda kilogramos.
- La UI convierte a lb si el perfil lo prefiere.
- El redondeo se centraliza en `WeightConverter`; no se hacen conversiones ad hoc en widgets.

Más detalle: [`adr/ADR-005-unidades-redondeo.md`](adr/ADR-005-unidades-redondeo.md).

## Testing

- Tests de dominio y controladores con `flutter_test`.
- Widget tests para home, rutinas, entrenamiento y cierre.
- `integration_test/` para auth E2E cuando hay un entorno configurado.
- `tool/rls_matrix.dart` prueba aislamiento entre dos usuarios reales.
- `supabase/verify/*.sql` valida tablas, RLS, RPC y semilla.

## Límites conocidos

- Android-first; no hay proyecto iOS.
- Sin cola offline para cerrar entrenamientos.
- La build release del repo usa firma debug; no es una build de distribución.
- No hay integración de pagos, salud ni wearables.
