# tests/ — tests automatizados

**Responsabilidad:** comprobar en headless (sin ventana ni gafas) la lógica de pintura,
evaluación, informes y la coherencia de las fichas de `data/`.

- Framework: **GUT** (se instala en `addons/gut/` con `tools/instalar_dependencias.sh`).
- Cada fichero se llama `test_*.gd` y empieza por `extends GutTest`.
- Cada función de test se llama `test_*`.
- Se ejecutan todos con `tools/check.sh`.

Tests actuales:

| Fichero | Qué comprueba |
|---|---|
| `test_esqueleto.gd` | Que GUT funciona y la configuración básica del proyecto (OpenXR, renderers). |
| `test_event_bus.gd` | Que `EventBus` está registrado y declara todas las señales acordadas. |
| `test_fichas_por_defecto.gd` | Que todas las fichas de `data/` cargan y son coherentes. |
| `test_tipos.gd` | Cálculos y serialización a JSON de los tipos de `core/tipos/`. |
| `evaluacion/test_evaluacion_espesor.gd` | Métricas de espesor por zona con un mapa de manchas conocidas. |
| `evaluacion/test_evaluacion_tecnica.gd` | Distancia, velocidad, ángulo, pasadas, solape y gatillo con telemetría fabricada. |
| `evaluacion/test_evaluacion_defectos.gd` | Que cada defecto fabricado se detecta, en su zona y con la causa correcta. |
| `evaluacion/test_evaluacion_nota.gd` | Nota ponderada, niveles, tope por borde sin cubrir y recomendaciones. |
| `evaluacion/test_evaluacion_informe.gd` | Informe JSON + CSV + PNG, histórico de intentos y colores del mapa de calor. |
| `evaluacion/test_evaluacion_registro.gd` | `RegistroSesion` con `EventBus` y la ficha `data/criterios_evaluacion.tres`. |

`evaluacion/fabrica_sesiones.gd` no es un test: fabrica las fichas, mapas y telemetría
sintéticos que usan los tests de evaluación.
