# ADR-006 — Coach y Admin dentro del MVP

- Estado: **Aceptada**
- Fecha: 06/11/2026
- Decisores: usuario

## Contexto

La planificación original declaraba fuera del alcance la vinculación entrenador/alumno, pero incluía historias de Coach y Admin en las secciones 8–9. El usuario decidió incluirlos en el MVP para evitar una segunda fase incierta.

## Decisión

- Coach y Admin forman parte del MVP.
- Se añaden dos sprints:
  - **Sprint 5 (Admin):** ejercicios globales, usuarios/roles, suspensión y vinculación coach–cliente.
  - **Sprint 6 (Coach):** panel de clientes, historial de solo lectura y progresión.
- El orden Admin → Coach se debe a que el Coach necesita roles y vínculos creados por Admin.
- El cronograma pasa de ~8 semanas a ~12 semanas + hardening (13–14).
- El alcance del MVP queda congelado; cualquier adición requiere un ADR nuevo.

## Consecuencias

### Positivas

- Producto completo para entrenadores y administradores en una sola fase.
- Se evita deuda de “fase 2” y se valida la seguridad jerárquica antes de beta.

### Negativas / riesgos

- Aumenta ~50 % el tiempo del MVP.
- RLS jerárquica y suspensión añaden complejidad y pruebas.
- La vinculación coach–cliente necesita una decisión de producto (ADR-008).

## Alternativas consideradas

- **Mantener Fase 2:** menor tiempo al MVP, pero deja historias sin resolver y retrasa la validación de roles.
- **Solo Admin en el MVP:** el Coach no tendría caso de uso; descartado.

## Referencias

- `docs/architecture.md`
- `docs/specs/data-model.md`
