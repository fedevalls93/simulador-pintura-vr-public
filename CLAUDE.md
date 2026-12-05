# Simulador de pintura VR — IES Vall d'Alba

Simulador de pintura con pistola aerográfica en realidad virtual para la formación de alumnado de FP aeronáutica. Debe ser **realista visualmente** y, sobre todo, **servir para evaluar** la técnica del alumno con datos objetivos.

## Contexto del responsable

- El responsable (Fede) es profesor de FP. **No sabe programar videojuegos, ni Blender, ni Godot.** Todo el código, la configuración y la documentación los escribe Claude.
- Fede aporta: pruebas con las gafas puestas, errores de consola y el criterio técnico de pintura (valores de espesor, distancias, defectos).
- Las explicaciones para Fede van en español, en lenguaje llano.

## Hardware objetivo

- **Gafas:** 2 × Pico 4 Enterprise (chip XR2 Gen 1, 2160×2160 por ojo).
- **Plataforma principal:** PC Windows con NVIDIA RTX 5070, gafas conectadas por cable USB (streaming PC VR vía OpenXR / SteamVR o Pico Business Streaming). Calidad alta.
- **Plataforma secundaria:** APK Android standalone para las Pico, calidad reducida. Sirve para pruebas en casa y para que la segunda gafa practique sin PC.
- **Equipo de desarrollo:** MacBook Pro (Apple Silicon). Desde el Mac se compila e instala el APK por `adb`. La versión Windows se exporta desde el Mac y se lleva al PC.
- Prácticas de **un alumno a la vez** en el PC.

## Stack

- **Motor:** Godot 4.7 (4.7.2; versión fijada en `tools/comun.sh`). GDScript. Escenas `.tscn` y recursos `.tres` en texto, editables sin abrir el editor.
- **VR:** OpenXR nativo de Godot + plugin oficial *Godot OpenXR Vendors* (para Pico en Android).
- **Renderizado:** Forward+ en PC; Mobile en Android (usar los overrides por plataforma de `rendering/renderer/rendering_method`).
- **Modelado:** Blender (controlado por Claude vía MCP) para la cabina; la pistola se genera por código (`tools/generar_pistola.py`). Formato de intercambio: glTF 2.0 (`.glb`). Solo modelos propios o con licencia que permita redistribuirlos (el repositorio es público).
- **Pintura:** sistema propio en espacio UV. Evaluar antes el addon MIT *GPU Texture Painter* (github.com/maantho/gpu-texture-painter) como base o referencia.
- **Tests:** GUT 9.7.1, ejecutables en headless (`godot --headless`, `tools/check.sh`).

## Principios de diseño

1. **El presupuesto gráfico va a la pieza, la pintura y la pistola.** La cabina es estática, con iluminación horneada; no se ilumina en tiempo real.
2. **El mapa de espesor es la única fuente de verdad.** Color, brillo, piel de naranja, defectos y métricas de evaluación salen todos de él.
3. **Valores físicos en unidades reales:** metros, segundos, micras (µm), mililitros. Escala del mundo 1 unidad = 1 m.
4. **Todo parámetro técnico de pintura es configurable** en ficheros de datos (`.tres` o JSON), nunca fijo en código. Los valores por defecto están marcados `# PENDIENTE VALIDAR (Fede)`.
5. **Modo escritorio obligatorio:** el simulador debe poder ejecutarse sin gafas (ratón y teclado controlan la pistola) para desarrollar y probar en el Mac.
6. **Todo verificable en headless:** la lógica de pintura, evaluación e informes debe tener tests que pasen con `godot --headless`.

## Arquitectura (carpetas)

```
project.godot
addons/                  # plugins (OpenXR vendors, tests…)
core/                    # arranque, gestor de sesión, configuración global
xr/                      # rig XR, mandos, modo escritorio
gun/                     # pistola: entrada, parámetros, cono de pulverización, telemetría
paint/                   # sistema de pintura: mapa de espesor, shaders, material de acabado
evaluation/              # métricas, detección de defectos, nota, informes
pieces/                  # sistema de piezas: definiciones, generadores procedurales, modelos
booth/                   # cabina de pintura (escena estática)
ui/                      # menús VR y de escritorio
tutorial/                # tutorial por pasos para principiantes y guías visuales
rutina/                  # rutina física de preparación: mesa con latas, vaso y copa (mezclar, medir la viscosidad) con las manos
feria/                   # modo feria (ferias y exposiciones): flujo espera → reto → nota, sin menús avanzados
data/                    # fichas: productos, pistolas, piezas, criterios de evaluación
assets/                  # modelos .glb, texturas, HDRI
tests/                   # tests automatizados
docs/                    # documentación para Fede
export/                  # presets de exportación Android y Windows
```

Cada módulo expone una interfaz clara y se comunica por señales. Ningún módulo accede a los nodos internos de otro.

## Modelo de pulverización (base)

- Cono elíptico (abanico) definido por: diámetro de boquilla, anchura de abanico a la distancia de referencia, caudal (ml/min), sólidos en volumen (%), eficiencia de transferencia base.
- Distribución de depósito dentro del abanico: gaussiana elíptica (referencia: estudios de Kwok 1991 sobre distribución de pistolas de pintura).
- Espesor depositado por texel en cada frame según: caudal, tiempo, distancia (ley inversa al cuadrado atenuada), ángulo entre eje de la pistola y normal de la superficie (coseno), y posición dentro del abanico.
- Eficiencia de transferencia: fracción de la pintura emitida que impacta en la pieza. El resto es overspray.

## Valores por defecto (PENDIENTE VALIDAR por Fede)

- Pistola HVLP de gravedad, boquilla 1,3 mm.
- Distancia óptima 10–15 cm; aceptable 8–20 cm (libro de pintura, ud. 3, pp. 91–92; ud. 13, p. 379).
- Velocidad de pasada: **no es un valor fijo**. Es la que deposita el espesor objetivo del producto por mano con el
  equipo de la práctica (`core/velocidad_correcta.gd`; con la pistola de serie sale 0,3–0,6 m/s según el producto) y
  la ventana óptima es esa velocidad ± un % según el nivel de dificultad (`data/dificultad/`).
- Solape entre pasadas 50 %.
- Ángulo respecto a la normal: perpendicular ±10°.
- Imprimación epoxi: espesor seco objetivo 20 µm (tolerancia 15–23 µm, hoja técnica).
- Acabado poliuretano (esmalte monocapa): espesor seco objetivo 60 µm (tolerancia 51–76 µm, hoja técnica).
- Los demás productos (wash primer, aparejo, base bicapa, barniz) y sus fuentes: `docs/docente/valores-pendientes-validar.md`.
- Descuelgue: espesor húmedo por encima de ~2× el objetivo en una zona.

## Evaluación (lo que mide el simulador)

- Espesor por zona (µm) frente a especificación de la pieza; mapa de calor al terminar.
- Uniformidad (desviación estándar del espesor), % de superficie dentro de tolerancia, zonas sin cubrir, zonas sobrecargadas.
- Técnica: distancia media y su variación, velocidad de pasada, ángulo, solape, arranque/parada del gatillo fuera de la pieza.
- Eficiencia de transferencia y pintura gastada (ml).
- Defectos con su causa probable (p. ej. "descuelgue: te paraste 1,5 s a 12 cm").
- Nota final configurable por pesos en `data/`.
- Informe exportable: JSON + CSV + imagen PNG del mapa de calor (PDF en una fase posterior).

## Flujo de trabajo

- Ramas por tarea; Pull Request a `main` al terminar.
- Cada PR incluye: qué hace, cómo probarlo en modo escritorio y qué falta probar con gafas.
- No dejar código muerto ni TODOs sin explicar. Los TODO llevan motivo.
- Si algo solo se puede validar con las gafas, se documenta en `docs/pruebas-pendientes-gafas.md`.

## Cosas a NO hacer

- No usar post-procesado pesado en la versión Android.
- No calcular la pintura con partículas físicas ni raycasts por partícula: todo en GPU, en espacio UV.
- No meter valores técnicos de pintura en el código.
- No añadir dependencias sin indicarlo en `docs/dependencias.md` con el motivo y cómo instalarlas.
