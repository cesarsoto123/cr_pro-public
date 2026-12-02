# ADR-008 — Vinculación coach–cliente administrada por Admin

- Estado: **Propuesta** (validar en Sprint 5)
- Fecha: 06/11/2026
- Decisores: usuario + producto

## Contexto

Las historias del Coach requieren que existan clientes vinculados, pero el documento base no define cómo se crea el vínculo. Sin una decisión, el Sprint 6 no puede implementar el panel del Coach ni probar RLS.

## Decisión propuesta

- En el MVP, **solo un Admin** crea y elimina vínculos coach–cliente mediante las RPC `assign_coach_client` y `remove_coach_client`.
- El Coach no puede auto-asignarse clientes ni modificar el vínculo.
- El cliente puede ver a su Coach (lectura), pero no editarlo.
- La UI de Admin permite seleccionar un Coach y uno o más clientes; valida roles y estado activo.
- Un cliente puede tener más de un Coach si el Admin lo decide; la unicidad es por par `(coach_id, client_id)`.
- Flujo de invitación por parte del Coach queda post-MVP.

## Consecuencias

### Positivas

- Flujo simple, seguro y consistente con el rol Admin.
- No requiere emails, tokens de invitación ni aceptación del cliente.
- Se puede probar con datos de semilla y RLS de 3 roles.

### Negativas / riesgos

- Depende de que el Admin conozca los correos/IDs de coach y cliente.
- No escala a autoservicio; puede generar trabajo operativo.
- Si el producto espera invitaciones del Coach, habrá que migrar el flujo después.

## Alternativas consideradas

- **Invitación del Coach por correo:** mejor autoservicio, pero requiere tokens, expiración, aceptación y notificaciones; fuera del MVP.
- **Código de vinculación del cliente:** simple, pero añade UI y estados.
- **Auto-vinculación por dominio de correo:** descartada por privacidad y casos borde.

## Referencias

- `docs/architecture.md`
- `docs/specs/data-model.md`
