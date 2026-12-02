# ADR-005 — Unidades y redondeo kg/lb

- Estado: **Aceptada**
- Fecha: 06/11/2026
- Decisores: usuario + equipo de desarrollo

## Contexto

El usuario puede operar en kg o lb, pero el backend debe almacenar una sola unidad para comparar histórico, ghost data y tonelaje. Sin una regla de redondeo única, los valores “bailan” al convertir de ida y vuelta.

## Decisión

- **Unidad canónica:** kilogramos, `numeric(6,2)` (0.01 kg de precisión).
- **Factor:** `1 kg = 2.20462 lb`.
- **Entrada en lb:** `kg = lb / 2.20462`, redondeo half-up a 2 decimales al almacenar.
- **Visualización en lb:** `lb = kg * 2.20462`, redondeo half-up a 1 decimal; se eliminan ceros finales.
- **Visualización en kg:** hasta 2 decimales, sin ceros finales.
- **Nunca** se convierte un valor ya redondeado para volver a almacenarlo; se conserva el kg canónico.
- **Ghost data:** se consulta en kg y se convierte solo para mostrar.
- **Tonelaje:** `Σ(weight_kg × reps)` en kg, redondeo a 2 decimales; se convierte para mostrar.
- **RIR:** entero 0–5 o nulo; no se convierte.
- **Series objetivo:** `target_weight_kg` puede ser nulo; si existe, sigue la misma regla.
- La regla se implementa en un único módulo de dominio (`WeightConverter`) y se cubre con tests de ida y vuelta.

## Consecuencias

### Positivas

- Histórico y comparaciones consistentes.
- Una sola fuente de verdad para redondeo.
- Evita diferencias entre dispositivos.

### Negativas / riesgos

- Un usuario que escribe 135 lb verá 61.23 kg al cambiar de unidad (no 61.235).
- Los discos reales en lb pueden no coincidir exactamente con la conversión; es una decisión de precisión, no de inventario.

## Alternativas consideradas

- **Almacenar en la unidad del usuario:** descartado; complica ghost data y comparaciones.
- **Almacenar texto original:** descartado; no permite cálculos.
- **Sin redondeo (float):** descartado; introduce errores de comparación.

## Referencias

- `docs/architecture.md`
- `docs/specs/data-model.md`
