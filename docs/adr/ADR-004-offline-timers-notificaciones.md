# ADR-004 — Persistencia local, timestamps y notificaciones

- Estado: **Aceptada**
- Fecha: 06/11/2026
- Decisores: usuario + equipo de desarrollo

## Contexto

El entrenamiento en vivo debe sobrevivir a cierres forzados, bloqueos de pantalla y ahorro de energía. Los temporizadores no pueden basarse en contadores que el sistema pausa. Las notificaciones de descanso deben dispararse con la app en background.

## Decisión

- **Hive CE** para persistencia local:
  - `active_session_v1`: snapshot completo de la sesión activa.
  - `ghost_cache`: última consulta de Dato Fantasma por ejercicio.
  - `catalog_cache`: catálogo de solo lectura.
  - `prefs`: preferencias locales no sensibles.
- Escritura del snapshot en cada mutación relevante (checkbox, campos, series, descanso); debounce ≤ 300 ms solo para texto.
- **Timestamps Unix (epoch ms)** como fuente de verdad para cronómetro global y descanso. La UI calcula `now - startedAt` y `restEndsAt - now`; no acumula decrementos.
- **flutter_local_notifications** para programar/cancelar notificaciones locales con sonido y vibración.
- IDs de notificación deterministas por `(sessionId, exerciseId, setNumber)` para evitar duplicados y permitir cancelación.
- Fallback in-app al volver al foreground si la notificación no se entregó.
- El snapshot incluye `schemaVersion` para migraciones futuras.

## Consecuencias

### Positivas

- Recuperación íntegra tras cierre forzado.
- Temporizadores correctos con pantalla bloqueada.
- Funcionamiento sin red durante la sesión.

### Negativas / riesgos

- Hive CE es una bifurcación comunitaria; se fija versión y se prueba en CI.
- Las alarmas exactas pueden estar restringidas por el SO; se documenta y se usa fallback.
- El snapshot puede contener datos sensibles locales; se apoya en el almacenamiento privado de la app.

## Alternativas consideradas

- **Isar:** potente pero con mantenimiento incierto; descartado.
- **SQLite/Drift:** robusto, pero más complejo para un snapshot clave-valor.
- **SharedPreferences:** insuficiente para estructuras anidadas y escritura frecuente.
- **Contadores en memoria:** descartados por desfase al suspender el proceso.

## Referencias

- `docs/architecture.md`
