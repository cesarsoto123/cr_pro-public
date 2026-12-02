# ADR-009 — Soft delete de ejercicios

- Estado: **Aceptada**
- Fecha: 06/11/2026
- Decisores: usuario + equipo de desarrollo

## Contexto

El DDL original usaba `ON DELETE CASCADE` desde `workout_logs.exercise_id` y `routine_exercises.exercise_id`. Si un Admin borraba un ejercicio global, se destruía el historial de todos los usuarios y las plantillas que lo usaban. Eso viola la integridad histórica y la confianza del usuario.

## Decisión

- Añadir `exercises.is_active` (default `true`).
- Los borrados de ejercicios son lógicos: `UPDATE exercises SET is_active = false`.
- Las FKs históricas usan `ON DELETE RESTRICT`:
  - `workout_logs.exercise_id`
  - `routine_exercises.exercise_id`
- El catálogo filtra `is_active = true`; el historial y las plantillas existentes siguen mostrando el nombre del ejercicio inactivo.
- Admin puede desactivar/reactivar ejercicios globales; el dueño puede desactivar sus ejercicios personalizados.
- La UI de Admin no ofrece borrado físico; si se intenta, la FK lo bloquea.
- `is_exercise_visible` no filtra por `is_active` para permitir resolver nombres históricos y accesos de Coach.

## Consecuencias

### Positivas

- El historial nunca se pierde por una acción administrativa.
- Las plantillas existentes siguen siendo válidas.
- La desactivación es reversible.

### Negativas / riesgos

- La tabla acumula ejercicios inactivos; se puede archivar en el futuro.
- Las consultas de catálogo deben recordar filtrar `is_active`.
- Un ejercicio inactivo no se puede agregar a nuevas plantillas (validado en la RPC).

## Alternativas consideradas

- **Borrado físico con `ON DELETE SET NULL`:** dejaría logs sin ejercicio; descartado.
- **Tabla de archivo:** más compleja; post-MVP.
- **Impedir borrar cualquier ejercicio usado:** obliga a mantener nombres incorrectos; el soft delete resuelve ambos.

## Referencias

- `docs/architecture.md`
- `docs/specs/data-model.md`
