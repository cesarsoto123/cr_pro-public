# Features

Cada feature sigue la misma estructura:

```text
feature/
  domain/        Reglas, entidades y contratos. Dart puro.
  data/          Implementaciones: Supabase, Hive, DTOs.
  presentation/  Widgets, providers de Riverpod y estados de UI.
```

Reglas:

- `domain` no importa Flutter, Supabase ni Hive.
- `data` implementa las interfaces de `domain`.
- `presentation` consume los repositorios mediante Riverpod.
- Lo transversal vive en `lib/core/`; la composición de la app, en `lib/app/`.
