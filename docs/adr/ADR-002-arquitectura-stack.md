# ADR-002 — Clean Architecture feature-first + Riverpod + go_router

- Estado: **Aceptada**
- Fecha: 06/11/2026
- Decisores: usuario + equipo de desarrollo

## Contexto

La app tiene reglas de dominio no triviales (temporizadores por timestamp, ghost mapping, conversión kg/lb, detección de cambios, tonelaje) y múltiples fuentes de datos (Supabase, Hive, notificaciones). La UI debe ser rápida y testeable, y la lógica no debe depender de Flutter ni de Supabase.

## Decisión

### Capas

- `domain`: entidades, value objects, reglas y contratos de repositorio. Dart puro, sin Flutter/Supabase/Hive.
- `data`: implementaciones de repositorios, DTOs, clientes Supabase y Hive.
- `presentation`: widgets, providers de Riverpod, navegación y estados de UI.

### Estructura

```text
lib/
  main_dev.dart
  main_prod.dart
  app/
    app.dart
    router.dart
    theme.dart
  core/
    config/
    errors/
    result/
    utils/
    widgets/
  features/
    auth/{domain,data,presentation}
    exercises/
    routines/
    workout/
    history/
    coach/
    admin/
    profile/
```

### Estado y navegación

- **Riverpod** para estado, inyección de dependencias y testabilidad sin `BuildContext`.
- `Notifier`/`AsyncNotifier` para sesión, catálogo, plantillas, sesión activa e historial.
- **go_router** con guards por sesión y rol (`client`, `coach`, `admin`).
- La UI usa estado optimista y selectores para evitar reconstrucciones masivas.

### Errores

- `Result<T>` sellado en dominio (`Ok`/`Failure`) para errores esperados.
- Excepciones solo para fallos inesperados; se mapean a mensajes de usuario en presentación.
- Los errores de Supabase se traducen a un enum de dominio (`AuthError`, `NetworkError`, `ValidationError`, `PermissionError`).

## Consecuencias

### Positivas

- Dominio testeable con `package:test` sin emulador.
- UI desacoplada y reemplazable.
- Navegación declarativa y guards de rol.

### Negativas / riesgos

- Más archivos y boilerplate que un enfoque por capas global.
- Curva de aprendizaje de Riverpod/go_router para contributors nuevos.

## Alternativas consideradas

- **Bloc:** predecible pero más boilerplate para formularios y timers.
- **Provider:** simple pero insuficiente para el tamaño y la testabilidad requerida.
- **Arquitectura por capas global:** dificulta aislar features y escalar.

## Referencias

- `docs/architecture.md`
- `docs/specs/data-model.md`
