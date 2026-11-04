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
| `test_rampa_gatillo.gd` | La rampa que convierte el clic en gatillo analógico (xr/). |
| `test_calculador_velocidad.gd` | El cálculo de la velocidad de la boquilla y su suavizado (gun/). |
| `test_grabacion_telemetria.gd` | La grabación de la telemetría de una sesión y su CSV (gun/). |
| `test_calculos_pistola.gd` | Caudal, abanico, ángulo, vibración, reguladores y gatillo del mando (gun/, xr/). |
| `test_pistola.gd` | La escena de la pistola: telemetría por EventBus, gatillo, reguladores, rayo y grabación por sesión. |
| `test_rig_escritorio.gd` | El rig sin gafas: modo escritorio, clic con rampa, teclas y rueda. |
