# ADRs — CRpro

Registro de decisiones de arquitectura. Cada ADR es inmutable una vez aceptado; si cambia la decisión, se crea uno nuevo que reemplaza al anterior.

## Índice

| ADR | Decisión | Estado | Fecha |
|---|---|---|---|
| `ADR-002-arquitectura-stack.md` | Clean Architecture + Riverpod + go_router | Aceptada | 06/11/2026 |
| `ADR-003-supabase-rls-rpc.md` | Supabase, migraciones, RLS y RPC | Aceptada | 06/11/2026 |
| `ADR-004-offline-timers-notificaciones.md` | Hive CE, timestamps y notificaciones | Aceptada | 06/11/2026 |
| `ADR-005-unidades-redondeo.md` | kg canónico y regla de redondeo | Aceptada | 06/11/2026 |
| `ADR-006-coach-admin-en-mvp.md` | Coach/Admin dentro del MVP | Aceptada | 06/11/2026 |
| `ADR-007-suspension-cuentas.md` | Suspensión con `is_active` + RLS | Aceptada | 06/11/2026 |
| `ADR-008-vinculacion-coach-cliente.md` | Vinculación administrada por Admin | Propuesta | 06/11/2026 |
| `ADR-009-soft-delete-ejercicios.md` | Soft delete de ejercicios | Aceptada | 06/11/2026 |

## Plantilla

```markdown
# ADR-XXX — Título

- Estado: Propuesta / Aceptada / Rechazada / Reemplazada por ADR-YYY
- Fecha: DD/MM/AAAA
- Decisores: ...

## Contexto
## Decisión
## Consecuencias
### Positivas
### Negativas / riesgos
## Alternativas consideradas
## Referencias
```
