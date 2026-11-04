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
| `test_zonas_evaluacion.gd` | Zonas de evaluación: puntos UV, máscaras, validación y uso desde la ficha. |
| `test_generadores_piezas.gd` | Piezas generadas: medidas, UV sin solapes y con densidad de texel uniforme, triángulos bien orientados, remaches y bordes dentro de sus zonas. |
| `test_puesto_pieza.gd` | Caballete: altura, cambio de pieza, mapa de calor y zonas críticas como ayuda. |
| `test_gestor_sesion.gd` | Flujo de la práctica (cuenta atrás, pintar, evaluar, repetir, cancelar) e historial. |
| `test_panel_menu_3d.gd` | Paneles 3D: cálculo del rayo y clic simulado que llega a los botones. |
| `test_flujo_menus.gd` | Recorre los menús reales de principio a fin (nombre → resultados → repetir). |
| `test_monitor_y_recomendaciones.gd` | Indicadores en directo, recomendaciones y formato de números en español. |
| `test_calidad.gd` | Presets de calidad, elección por plataforma, autoload `Calidad` y monitor de rendimiento. |
| `test_cabina.gd` | Cabina: medidas, preparación para el horneado, reflejos, puntos de pieza/alumno y calidad. |

GUT hace fallar un test si aparece un error (`push_error`) o un aviso del motor que el
test no espera; los avisos esperados se declaran con `assert_engine_error` / `assert_push_error`.
