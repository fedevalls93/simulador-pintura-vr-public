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
| `paint/test_modelo_pulverizacion.gd` | Modelo de depósito con valores conocidos: tasa en el centro, simetría, integral = eficiencia, coseno, 1/z², subpasos. |
| `paint/test_mapa_geometria.gd` | Horneado de la malla en espacio UV: posiciones, normales, áreas, relleno. |
| `paint/test_superficie_pintable.gd` | Pieza completa (motor de CPU): 1 s parado a 15 cm, pasada a 0,45 m/s, overspray, reinicio, guardar/cargar, datos para evaluation/, descuelgues, bus de eventos. |
| `paint/test_motor_gpu.gd` | El motor de GPU da lo mismo que el de CPU. Necesita GPU: en headless queda pendiente (ver `paint/README.md`). |

`paint/ayudas_pintura.gd` no es un test: son utilidades compartidas por los de paint/.
