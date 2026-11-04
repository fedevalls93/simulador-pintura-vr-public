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
| `test_calidad.gd` | Presets de calidad, elección por plataforma, autoload `Calidad` y monitor de rendimiento. |
| `test_cabina.gd` | Cabina: medidas, preparación para el horneado, reflejos, puntos de pieza/alumno y calidad. |
