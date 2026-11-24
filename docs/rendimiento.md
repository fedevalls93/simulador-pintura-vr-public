# Rendimiento y robustez

Objetivo: **90 FPS estables en el PC (RTX 5070, gafas por cable)** y **72 FPS en las Pico
standalone**, sin tirones en ningún momento de la clase.

## Presupuesto

| | PC (`pc_alta`) | Pico (`pico_standalone`) |
|---|---|---|
| Frame | 11,1 ms (90 Hz) | 13,9 ms (72 Hz) |
| **Tirón** (se cuenta y se avisa) | frame > 16,7 ms | frame > 20,8 ms |
| Trabajo repartido entre frames, por frame | 2 ms | 2 ms |
| Redibujado del panel de menú 3D | cada frame | 36 veces/s |
| Vista en directo del profesor | 30 veces/s | (no hay) |
| Escala de resolución de render | 1,0 | 1,0 (era 0,8; subida tras la primera prueba) |
| Luces en tiempo real / sonda de reflejos | 6 focos con sombra / sí | 1 direccional sin sombra / no |

Todos los valores están en `data/calidad/*.tres` (marcados PENDIENTE VALIDAR con gafas).

**Regla:** nada que tarde más de ~2 ms va en el hilo principal (el que dibuja las gafas).
Lo que es solo cálculo va a otro hilo (`TareaSegundoPlano`); lo que tiene que tocar nodos o
la GPU se reparte entre frames (`TrabajoRepartido`).

## Cómo se mide

- **Contador de tirones** (autoload `Rendimiento`): cada frame que se pasa del umbral se
  escribe en la consola con la fase y los sistemas que trabajaron en ese frame, p. ej.
  `[rendimiento] Tirón de 45 ms (presupuesto 11,1 ms) durante: pintando (pistola, …)`.
  El resumen sale en la ventana del profesor («Rendimiento: sin tirones») y en el monitor F3.
- **Monitores del depurador de Godot** (`simulador/tirones`, `simulador/peor_frame_ms`,
  `simulador/<sistema>_max_ms`): pestaña *Monitores* con depuración remota, también en las Pico.
- **Tests** que miden el coste en el hilo principal: `tests/rendimiento/test_sin_tirones.gd`.

## Medidas (nube, CPU x86 de 4 núcleos, headless, 5 nov 2026)

| Sistema | Antes (hilo principal) | Ahora (hilo principal) | Dónde va ahora |
|---|---|---|---|
| Evaluación al terminar (mapa 256 × 128, 60 s de telemetría) | **~165 ms** | **0,06 ms** | otro hilo |
| Guardado del informe (JSON + CSV + PNG) | ~10 ms | 0 (va con la evaluación) | otro hilo |
| Guardado del historial (1000 intentos) | **~15 ms** | **0,07 ms** | otro hilo |
| Guardado automático del intento (cada 1 s) | — (no existía) | < 0,1 ms | otro hilo |
| Tabla del historial del profesor (1000 intentos) | se rehacía entera en cada nota | una fila | — |
| Cifras en directo (panel y profesor) | cada frame | 15 y 10 veces/s | — |
| **Horneado de la pieza al empezar** (paint/) | **~850 ms** (mapa 1024), **~2800 ms** (2048) | **0** al empezar | otro hilo, al montar la pieza |
| Mapa de espesor al terminar (paint/, → 256) | **50–100 ms** (CPU 256), **700–3300 ms** (GPU 1024–2048, software) | **0,1–0,2 ms** | otro hilo + lectura asíncrona |
| Montar la pieza al elegirla en el menú (pieces/) | ~75 ms | 0 (otro hilo, 8 nov) | *Práctica larga* |

En las Pico el procesador es bastante más lento: hay que multiplicar estos tiempos.
Las medidas de GPU (render de cabina, pintura, panel) **solo se pueden tomar con gafas**:
F3 en el PC o las líneas `[rendimiento]` de `adb logcat` en las Pico.

## Práctica larga: tirones de la telemetría, al empezar y al salir la nota (8 nov 2026)

**Qué pasaba en las gafas** (Pico 4 Enterprise, escala 1,0: 72 FPS, GPU 8–12 ms pintando,
CPU 0,2 ms): tirones de 20–45 ms cada pocos segundos pintando, de 100 ms al empezar a
pintar, de 126 ms al salir la nota y de 56–69 ms en el menú. La línea solo decía
`(telemetría: receptores, pistola)`: esas dos secciones se anotan en **todos** los frames,
así que salían en todos los tirones aunque no fueran la causa.

**Cómo se ha medido:** `tests/rendimiento/medicion_practica_larga.gd` (no lo ejecuta
`check.sh`; comando en el fichero). Escena principal sin gafas, pasos del menú, práctica de
**120 s de reloj a 72 Hz** en zigzag con el menú de mano abierto (lectura en vivo cada 2 s),
terminar y nota, y otra práctica. Mide **cada receptor** de las señales que más trabajan
(envolviendo sus conexiones) y los tirones del contador. Nube, CPU x86 de 4 núcleos,
headless (la pintura va con el motor de CPU, que en las gafas no se usa: su receptor,
`SuperficiePintable.depositar`, sale aparte y no cuenta abajo). En las Pico el procesador es
más lento: hay que multiplicar por 3–4.

| Qué (hilo principal) | Antes | Después | Qué se ha hecho |
|---|---|---|---|
| Análisis de pasadas en vivo (línea guía de aprendizaje y tutorial), cada 0,2 s con el gatillo apretado | **5,7 ms** (media 0,15) | 1,8 ms (media 0,04) | `MetricasTecnica` sobre la ventana, en otro hilo (`AnalizadorPasadasTutorial.en_segundo_plano`) |
| Registro de la evaluación: copia de cada muestra (`Resource.duplicate`) | 0,8 ms (media 0,033) | 0,3 ms (media 0,010) | grabación por columnas, sin crear objetos |
| Liberar las ~8600 muestras de la práctica anterior al empezar la siguiente | **53 ms** | 0,45 ms | las muestras se crean y liberan en el hilo de la evaluación |
| Grabaciones que crecen (pistola, repetición, evaluación): copia entera al doblar | crece con la práctica (≈1–4 ms a los 10 min, las tres en el mismo frame) | constante | `GrabacionTelemetria` por bloques de 1024 muestras |
| pintura: copia de cada muestra en `depositar` | cada frame | solo si la pieza se ha girado | |
| Zonas críticas sobre la pieza (cuenta atrás y al empezar a pintar) | **20–36 ms** | < 0,1 ms | se dibujan en otro hilo al montar la pieza |
| Al salir la nota: guardar la repetición (juntar, comprimir, escribir) | **13 ms** (120 s; más en prácticas largas) | 0,4 ms | en otro hilo |
| Al salir la nota: construir la pantalla de resultados | 16,7 ms | 6,5 ms el primer frame, el resto en 2 frames más | por partes (`PantallaResultados`), letras precalentadas |
| Al salir la nota, todo junto (`evaluacion_lista`) | 19,3 ms + 13,1 ms | 9,2 ms + 0,4 ms | |
| Menú: elegir pieza (generar su malla) | **73 ms** (panel; 420–590 ms el fuselaje) | 0 (otro hilo) | `PuestoPieza.generar_en_segundo_plano`; la cuenta atrás espera (`preparacion_pintura`) |
| Menú: peor frame | 72,7 ms | 27,2 ms | (lo que queda: cambiar de pantalla, 8–11 ms en el PC) |
| Pintura: compilar los 6 shaders al empezar | ~30 ms (lavapipe) | en el menú, uno por frame | `MotorPinturaGPU.precalentar()`, compartidos |
| Lectura en vivo del mapa (menú de mano, panel de cobertura) | 4 texturas | 2 texturas, una lectura a la vez | `obtener_mapa_async(…, ligera)` |

Peor receptor de la telemetría (sin la pintura de CPU), después: **3,0 ms** en un frame
suelto (`ControlEscritorio`, que solo guarda la muestra: es el reloj del sistema, no el
código) y medias de **0,002–0,04 ms**. Ningún receptor se acerca a los 13,9 ms.

**Lo que queda, y cómo verlo en las gafas:**

- La línea de cada tirón dice ahora **los ms de cada sección y de cada receptor** en ese
  frame, y cuánto suma lo medido en el hilo principal:
  `Tirón de 25 ms durante: pintando (telemetría: receptores 1,2 ms, telemetría:
  SuperficiePintable.depositar 0,9 ms, pistola 0,2 ms; medido en el hilo principal: 1,4 ms)`.
  Si lo medido es poco y el tirón grande, **el frame lo alargó el render (GPU) o el
  sistema**, no el código (p. ej. GPU 8–12 ms pintando + la pasada de acabado). Con una
  línea así se sabe qué recortar después.
- `pintura: preparar pieza` al empezar (crear las texturas del mapa en la tarjeta): con el
  motor de CPU 66–96 ms (no se usa en las gafas); en GPU, pendiente de medir con gafas (los
  shaders ya no están en esa cuenta).
- `menú: cambiar de pantalla`: 4–11 ms en el PC (×3–4 en las Pico) al pasar de un paso a otro.
- Cerrar las pasadas del tutorial al terminar (`ControladorTutorial`, al pasar a «evaluando»):
  6 ms.
- Un tirón de 174 ms «evaluando» con solo 9,7 ms medidos en el hilo principal: es el hilo de
  la evaluación ocupando la CPU de la nube (4 núcleos); en las Pico hay 8.

**Tests:** `tests/rendimiento/test_tirones_telemetria.gd` (cada receptor medido y nombrado en
la línea del tirón; grabación por bloques; evaluación sin un objeto por muestra; análisis de
pasadas en otro hilo; zonas al montar la pieza; letras; resultados por partes),
`tests/piezas/test_pieza_en_segundo_plano.gd` y `tests/replay/test_repeticion_escena.gd`
(guardado en otro hilo).

## Pico: lo que se ha recortado (primera prueba con gafas, 5 nov 2026)

**Qué pasó:** en la primera prueba del APK en una Pico 4 Enterprise, en el menú y sin pintar,
el monitor daba `Pico standalone · objetivo 72 Hz (13.9 ms) | FPS 24.0 · frame 41.7 ms |
render: GPU 35.5 ms · CPU 0.2 ms`. La CPU casi no trabaja (0,2 ms): **la que no llega es la
tarjeta gráfica**, y por mucho (35,5 ms para un presupuesto de 13,9 ms).

**Qué se ha medido aquí** (`tests/rendimiento/medicion_escena_pico.gd`, renderizador de las
Pico —Mobile— con Vulkan por software, un ojo de 1080 × 1080):

| | Antes | Después |
|---|---|---|
| Luces en tiempo real | 6 focos (todos iluminando toda la cabina) | 1 luz direccional |
| Luces con sombra | 0 (ya estaban apagadas en las Pico) | 0 |
| Sondas de reflejos | 1 | 0 |
| Materiales que se iluminan por píxel | 15 de 18 | 8 de 18 (pieza, caballete, pistola, marco del panel) |
| Decals, partículas, niebla volumétrica | 0 | 0 |
| Mallas / triángulos en escena | 77 / 2864 | 77 / 2864 |
| **Llamadas de dibujo por ojo** | **40** | **40** |
| **Triángulos dibujados por ojo** | **2420** | **2420** |
| Resolución de render | la que recomiendan las gafas | 80 % de lado (unos 2/3 de los píxeles) |
| GPU por software (solo para comparar) | 154 ms | 41 ms con escala 1; **32 ms** con escala 0,8 |

**Conclusión:** 40 llamadas y 2400 triángulos son muy pocos: **el problema no era la
geometría, sino lo que cuesta cada píxel**. Cada foco en tiempo real se calcula en cada píxel
de la cabina que toca (y los 6 tocaban toda la cabina), la sonda de reflejos se lee en cada
píxel aunque se capture una sola vez, y las Pico dibujan dos imágenes de unos 2000 × 2000.
El tiempo de GPU por software lo hace la CPU del servidor y **no dice cuántos FPS dará la
gafa**: solo que los recortes quitan unas tres cuartas partes del trabajo por píxel. Hay
que medirlo en las gafas (ver *Qué tiene que comprobar Fede* abajo).

**Lo que se ha recortado en el preset de las Pico** (`data/calidad/pico_standalone.tres`; el
del PC no cambia):

1. **Luces:** los 6 focos del techo se apagan y en su lugar hay **una sola luz direccional sin
   sombras** (`LuzSimple` en `booth/cabina.tscn`), que viene de detrás del alumno y desde
   arriba. Opción `iluminacion_simple`.
2. **Sombras dinámicas:** ninguna (ya estaban apagadas; ahora un test lo vigila).
3. **Sonda de reflejos:** apagada (`sonda_reflejos_activada = false`). Lo que se pierde: en
   el barniz ya no se ven reflejadas las luminarias de la cabina, solo el brillo de la luz
   direccional. Si sobra margen, es lo primero que conviene volver a probar.
4. **Materiales de la cabina:** iluminados **por vértice**, sin brillo especular ni metal
   (`materiales_cabina_simples`). En cajas planas con una sola luz direccional se ven
   prácticamente igual. La pieza, la pintura y la pistola no cambian.
5. **Resolución de render:** empezó en el **80 %** de la que piden las gafas
   (`escala_resolucion = 0.8`, que con gafas es el tamaño de imagen que se pide a OpenXR).
   En la primera prueba con gafas dio **72 FPS y GPU 4,5 ms en el menú**, así que Fede la
   subió a **1,0** (la recomendada, más nítida). Falta medir los FPS con 1,0, sobre todo
   pintando. Es el mando principal: 0,9 o 0,8 si no llega.
6. **MSAA:** se queda en **2×** (`msaa_3d = 1`), lo más bajo antes de quitarlo. Sin MSAA los
   bordes "bailan" mucho en las gafas; si con todo lo demás aún no llega, probar `msaa_3d = 0`.
7. **Lo que ya estaba bien y se ha revisado:** sin *glow* ni otro post-procesado, sin niebla
   (ni del entorno ni de overspray: el decal de niebla va apagado en las Pico,
   `data/ajustes_pintura/calidad/pico_standalone.tres`), sin partículas, foveado medio
   dinámico, panel de menú redibujado a 36 veces/s y sin ventana del profesor.

**Lo que aún se puede recortar si hace falta** (por orden): escala 0,7 → MSAA 0 → foveado
alto (`foveacion_nivel = 3`) → panel de menú a 24 veces/s (`frecuencia_panel_menu_hz`).

**12 nov 2026 — cabina de Blender horneada** (`booth/README.md`): la cabina es ahora una sola
malla con la luz horneada en un atlas y **sin sombreado**, así que ninguna luz se calcula en sus
píxeles y los puntos 3 y 4 de arriba cambian: la sonda de reflejos ya no existe (los reflejos
salen de una panorámica de la cabina puesta como cielo, `reflejos_panoramica`, apagada en las
Pico hasta medirla) y la opción `materiales_cabina_simples` se ha quitado (no hay materiales de
cabina que iluminar). En el menú de las Pico: 19 mallas (antes 77) y ~10.100 triángulos (la
cabina pone ~2.200). La luz simple ya solo ilumina la pieza y la pistola.

**18 nov 2026 — cartel de titulaciones** (`booth/cartel_titulaciones.gd`, `data/cabina/cartel.tres`): suma **una malla** (letras planas en negrita, tablero y banda;
**10.565 triángulos** con el centro y los cuatro ciclos completos) a la cabina, con material sin sombreado y sin transparencia: ni luces, ni sombras, ni más materiales por píxel que antes. En el menú de las Pico:
20 mallas y ~20.500 triángulos (el límite de `test_coste_escena_pico.gd` sube de 14.000 a 21.000). Son triángulos planos que casi no rellenan píxeles, pero
**con gafas hay que confirmar que los 72 FPS se mantienen con el cartel a la vista** (`docs/pruebas-pendientes-gafas.md`). Si hiciera falta recortarlo: menos
texto en `data/cabina/cartel.tres` o hornearlo en la malla de la cabina con Blender (una textura en lugar de letras en geometría).

**Nuevo en `adb logcat`:** la línea `[rendimiento]` lleva ahora
`dibujo: N llamadas · N triángulos · N objetos · escala 1.00` (los dos ojos y el panel de
menú juntos) y al arrancar sale `[calidad] Resolución de render: … × … por ojo (escala 1.00).`
Más abajo, *Registro de las gafas*, lo que se ha añadido después.

**Qué tiene que comprobar Fede:** ver `docs/pruebas-pendientes-gafas.md`, apartado
*Rendimiento en las Pico (tras los recortes)*.

**Tests:** `tests/rendimiento/test_coste_escena_pico.gd` (en headless, cuenta luces, sombras,
sondas, decals, partículas, mallas y triángulos del menú con el preset de las Pico y falla si
vuelve a entrar algo caro), `tests/test_cabina.gd` y `tests/test_calidad.gd`.

## Registro de las gafas (logcat): errores repetidos y error multivista (arreglado)

**Qué pasaba (primera prueba con la Pico, 5 nov 2026):** en cada frame salía este grupo de
errores, que llenaba `adb logcat` y tapaba las líneas `[rendimiento]` (el monitor sí las
escribe en todas las fases, también pintando —comprobado en escritorio con el preset de las
Pico—, pero entre cientos de errores por segundo se pierden: el búfer de logcat se llena y
Android puede descartar líneas de una app que escribe tanto):

```
ERROR: Layers of our texture doesn't match view count for this framebuffer (framebuffer_create_multipass)
ERROR: Parameter "framebuffer" is null.
ERROR: Mismatch fragment shader output mask (1) and framebuffer color output mask (0) …
ERROR: Condition "!draw_list.active" is true.
```

Es una pasada de render en la que una textura de una sola capa se mezcla con la imagen de
dos ojos de las gafas (multivista), o al revés. El framebuffer no se crea y esa pasada no se
dibuja (la imagen de las gafas se veía bien, así que es una pasada secundaria).

**Qué se ha revisado (y descartado) sin gafas:**

- El proyecto no crea framebuffers ni cámaras de render propios: la oclusión de la boquilla
  y el mapa de profundidad de paint/ son cálculo en la GPU (*compute*), sin cámara ni
  SubViewport. La vista de repetición tampoco usa SubViewport.
- En la escena principal solo hay dos SubViewports: el panel de menú (solo 2D, una vista,
  sin VRS) y la vista en directo del profesor (que no existe en Android). Ninguno usa la
  vista de las gafas (`use_xr`); un test lo vigila (`tests/test_diagnostico_multivista.gd`).
  Lo único que se dibuja en multivista es la ventana principal con gafas, como debe ser.
- Se ha recorrido la escena principal (menú, cuenta atrás, práctica y resultados) con el
  renderer de las Pico (Mobile), el preset de las Pico y **dos ojos**: primero con la
  interfaz estéreo de prueba de Godot y después con un **runtime OpenXR de verdad**
  (Monado con unas gafas simuladas, en Linux con Vulkan por software). **El error no
  sale.** Lo que la Pico tiene y esa prueba no: el foveado del runtime de Pico
  (`XR_FB_foveation`, Monado no lo ofrece) y el driver de la Adreno 650.

**Cómo acabó (noviembre 2026):** el error venía del **foveado con imágenes
submuestreadas** del runtime de Pico. Al apagarlo (`openxr/foveation_with_subsampled_images=false`
en `project.godot`) dejó de salir en las gafas. El diagnóstico automático que buscaba el
culpable quitando ajustes de uno en uno (`core/calidad/diagnostico_multivista.gd`,
`biseccion_ajustes.gd` y el ajuste `diagnostico_multivista` de los presets) **se ha quitado**.
Se conservan el registro de errores repetidos y el test que vigila que ningún SubViewport se
dibuje con la vista de las gafas (`tests/test_vistas_gafas.gd`).

**Lo que se queda:**

1. **Registro de errores** (`core/rendimiento/registro_errores.gd`, lo lleva el autoload
   `Rendimiento`). Cuenta los errores distintos. Si uno sale en frames seguidos, escribe una
   sola línea `[registro] Error repetido en cada frame (no se vuelve a escribir…): «…»` y, en
   las Pico (`silenciar_errores_repetidos = true`), Godot deja de escribir errores. Cada
   30 s (`intervalo_muestreo_errores_s`) escucha un frame: si solo sigue el mismo, vuelve a
   callar; si hay otro nuevo, se queda escrito; si ya no sale ninguno, deja de callar.
   **Lo que se pierde:** un error distinto que salga una sola vez mientras está callado.
   En el PC no se calla nada (`silenciar_errores_repetidos = false`).
2. **Línea `[rendimiento]`** (cada 5 s en las Pico, en todas las fases): ahora termina con
   la fase y el registro, p. ej.
   `… escala 1.00 | fase: pintando | errores: 4 distintos (vistos 12 veces), 4 repetidos en
   cada frame, consola en silencio`.

**Tests:** `tests/rendimiento/test_registro_errores.gd`, `tests/test_vistas_gafas.gd`
y `tests/test_calidad.gd` (línea del monitor y ajustes de los presets).

## paint/: horneado de la pieza y mapa al terminar (antes y después)

**Qué se ha cambiado:**

- **Horneado en segundo plano** (`paint/horneado_pieza.gd`). En cuanto se elige la pieza en
  el menú, pieces/ la monta y `SuperficiePintable` la hornea en otro hilo: en el hilo
  principal solo se sacan los arrays de la malla; rasterizar va a una `TareaSegundoPlano`.
  Si se cambia la altura del caballete, se vuelve a hornear (uno cada vez). Al empezar a
  pintar se usa la ya horneada. **Caché:** la misma pieza (mismo contenido de malla, misma
  posición y resolución) no se vuelve a hornear aunque pieces/ la reconstruya; se guardan
  las 2 últimas (32 MB cada una con mapa de 1024, 128 MB con 2048).
- **La cuenta atrás espera:** mientras paint/ hornea avisa con `EventBus.preparacion_pintura`.
  Si la cuenta atrás llega a 0 y aún no ha acabado, se queda en «…» con «Preparando la
  pieza…» (sin congelar la imagen) y empieza sola al acabar. Como mucho espera
  `segundos_max_espera_preparacion` (30 s, `data/sesion/por_defecto.tres`); después empieza
  igual, terminando de hornear con la imagen parada. Sin cuenta atrás (0 s) no espera.
- **Mapa al terminar, asíncrono** (`SuperficiePintable.obtener_mapa_async`): en GPU las
  texturas se leen con `texture_get_data_async`, **una por frame** (las cuatro juntas pasan
  de 100 MB a 2048 y llenan el búfer de descargas de Godot, que entonces sí espera a la
  tarjeta; medido: 820 ms parado). Mientras tanto la película no avanza, para que las cuatro
  sean del mismo instante. El agrupado (`MapaEspesor.desde_texels`, `CapasPintura.agrupar`)
  va en otro hilo.
- **El resultado de la pintura no cambia:** es la misma función con los mismos datos. Tests
  nuevos comparan texel a texel el horneado en otro hilo con el normal, y el mapa asíncrono
  con el síncrono, en CPU y en GPU (`tests/paint/test_horneado_pieza.gd`,
  `test_motor_gpu.gd`). Los tests de paint/ y de evaluación siguen igual.

**Cómo se ha medido:** `tests/rendimiento/medicion_tirones_pintura.gd` (no lo ejecuta
`check.sh`; el comando está en el fichero). Recorrido real con la escena principal: elegir
pieza, pulsar Empezar 2 frames después (el peor caso), cuenta atrás de 3 s, una pasada,
terminar y esperar la nota; escribe los tirones del contador (autoload `Rendimiento`) y las
secciones `pintura: …`. Nube, CPU x86 de 4 núcleos, 5 nov 2026. Panel plano (1024 en PC) y
sección de fuselaje (2048 en PC).

*Sin tarjeta* (headless, motor de CPU, mapa 256; tirón = frame > 16,7 ms):

| | Antes | Después |
|---|---|---|
| Tirón al empezar a pintar | 1250–1700 ms | 760–1190 ms (ver *Lo que queda*) |
| … de ello, horneado | en el hilo principal | 0 (otro hilo: 215–1000 ms) |
| Tirón al terminar («evaluando») | 66–103 ms | **ninguno** |
| Leer el mapa, hilo principal | 53–103 ms | 0,1 ms (el agrupado, 70–110 ms, en otro hilo) |

*Con la tarjeta* (motor de GPU, Vulkan **por software**: lavapipe; la GPU la emula la CPU,
así que todos los frames de pintura son lentos y el contador de tirones no sirve; se miden
las secciones del hilo principal):

| | Antes | Después |
|---|---|---|
| Preparar la pieza al empezar, panel (1024) | 1500–2230 ms | 72–141 ms |
| Preparar la pieza al empezar, fuselaje (2048) | 4820–6460 ms | 250–700 ms |
| Leer el mapa al terminar, panel (1024) | 680–820 ms | 0,1–0,2 ms |
| Leer el mapa al terminar, fuselaje (2048) | 2970–3310 ms | 0,1–0,2 ms con 1024; a 2048, sin volver a medir tras leer una textura por frame (pidiendo las cuatro juntas: 176–820 ms) |
| Horneado (ahora en otro hilo) | — | 1430–1560 ms (1024), 5550 ms (2048) |

Nota: el contador de tirones **no contaba** los parones de antes con GPU: un frame de más de
2 s se toma por una pausa del sistema (`PAUSA_SISTEMA_MS`) y no cuenta.

**Lo que queda en «preparar pieza»** (hilo principal, al acabar la cuenta atrás), **pendiente
de medir en las gafas** (F3 en el PC, `[rendimiento]` en `adb logcat` en las Pico). Con
lavapipe, panel de 1024: compilar los 6 shaders de cálculo ~30 ms, crear y subir las texturas
del mapa 25–70 ms, niebla de overspray 13–16 ms, material de la pieza 23 ms la primera vez
(0,2 después). En una tarjeta de verdad debería ser bastante menos, pero no se sabe cuánto:
si pasa de 16,7 ms en el PC o de 20,8 ms en las Pico, el siguiente paso sería crear los
shaders una sola vez para todo el programa y repartir la creación de texturas entre frames
(`TrabajoRepartido`) durante la cuenta atrás. Sin tarjeta, el motor de CPU (solo se usa en
los tests y si no hay RenderingDevice, nunca en las gafas) prepara además sus propias tablas
(~0,7–1,1 s a 256): no se ha tocado.

## Sistemas de pintado por capas (Fase 3, 11 nov 2026)

Objetivo: **ningún coste nuevo por frame en las Pico (72 FPS)** y lo mínimo en memoria de la tarjeta
gráfica. Resultado: **0 texturas nuevas en la GPU** y **0,004 ms por frame** en el hilo principal.

**Dónde vive cada capa.**

| Qué | Dónde | Cuánto |
|---|---|---|
| La capa que se está pintando | En la GPU, en **las mismas 11 texturas de siempre** del motor de pintura (`paint/motores/motor_pintura_gpu.gd`). Al empezar la capa siguiente el mapa se vacía (como al empezar cualquier práctica) y se reutiliza. | Igual que una práctica de un producto suelto |
| El espesor de cada capa terminada | En **memoria normal (RAM)**: es el mapa de espesor seco que la evaluación de esa capa ya calcula (`ResultadoEvaluacionCompleto.espesor_seco_um`, al tamaño del mapa de evaluación, 256 × 256 como mucho) | 256 KB por capa como mucho (4 capas del sistema aeronáutico: 1 MB) |
| El espesor total (conjunto) | Se suma en RAM al terminar el sistema, en otro hilo (`EvaluadorSistema`, con la evaluación) | Una vez, al final |
| Lo que se ve debajo de la capa en curso | El color de la capa anterior como **color de fondo del material** (un parámetro que ya existía: `color_fondo`); no se muestrea ninguna textura más | 0 |

**Por qué no se guarda cada capa en la GPU.** Guardar el espesor de cada capa en su propia textura (R32F al
tamaño del mapa: 4 MB por capa a 1024², 16 MB a 2048²) y leerla en el material para dibujar los huecos de la
capa de debajo costaría memoria y **una lectura de textura más por píxel y por frame** en las Pico. Se ha
preferido el color de fondo uniforme: el aspecto es casi el mismo (una capa con huecos se ve en su propio
mapa de calor de resultados) y la nota no pierde nada, porque sale de los mapas de cada capa en RAM. Si con
las gafas se echa de menos ver los huecos de la capa de debajo, la opción es una textura R8 a la resolución
del mapa de evaluación (64 KB, una lectura más por píxel); está anotado en
`docs/pruebas-pendientes-gafas.md`.

**Por frame (hilo principal).** Lo único que añade un sistema mientras se pinta son, con cada muestra de la
pistola, unas comparaciones para contar las manos y juzgar lo dejado secar
(`PracticaSistema.registrar_pulverizado`). No hay reloj de espera. Medido: **0,004 ms por frame**
(`tests/rendimiento/test_sistemas_sin_coste.gd`, que además comprueba que el motor de GPU sigue con sus 11
texturas).

**«Dejar secar».** Solo cuesta cuando el alumno lo pide: `EventBus.secado_adelantado` suma los segundos al reloj
de la pintura (`SuperficiePintable.adelantar_secado`), sin recalcular nada. Si quedaba película húmeda pide
**una** actualización más del acabado, a la frecuencia de siempre (`frecuencia_acabado_hz` del preset).

**Al terminar cada capa** se evalúa como una práctica normal (otro hilo; ver «Medidas»). Al terminar el
sistema, además, la suma de las capas, sus métricas y el informe del sistema (JSON + CSV + PNG del conjunto
y de cada capa), también en otro hilo (`RegistroSesion`, carril de evaluación).

## Paso «¿Qué trabajo vas a hacer?» del menú (16 nov 2026)

**Coste de render nuevo: ninguno.** El paso sigue dibujándose en el mismo panel (mismo SubViewport 2D, de
1408 × 1011 px, redibujado a 36 Hz en las Pico): no hay panel nuevo, no cambia su tamaño ni su resolución,
no hay texturas ni materiales nuevos, ni animaciones. Son botones y etiquetas de texto como antes.

Medido en headless en el equipo de desarrollo (el panel plano, con la pantalla ya en el árbol; el mismo
equipo, a la vez y con la misma carga, antes y después):

| | Nodos de la pantalla | Crear la pantalla (hilo principal, incluye un frame de layout) |
|---|---|---|
| Antes («Producto y modo»: productos, sistemas, modo y dificultad) | 81 | 29,7 ms |
| Ahora («¿Qué trabajo vas a hacer?») | 58 | 16,1 ms |

Menos nodos que antes (ya no se construyen las dos listas, productos y sistemas, una de ellas oculta). Las
mediciones en las Pico serán unas 3–4 veces mayores (como todo el cambio de pantalla, ver arriba); el menú
tiene presupuesto para ello porque no pinta nada en 3D. Pasan `tests/rendimiento/` (están dentro de
`tools/check.sh`).

**Qué conviene volver a medir con las gafas** (`docs/pruebas-pendientes-gafas.md`, «Paso ¿Qué trabajo vas a
hacer?»): la línea `[rendimiento]` de `adb logcat` (FPS y GPU ms) **mientras el menú enseña este paso** y al
**pasar de la pieza a este paso** (el tirón al cambiar de pantalla), con la escala de render 1,0 (la medida
del menú de 72 FPS es de antes de subir la escala y de agrandar los paneles: sigue pendiente de repetir).
Es la única medida que falta; no se espera diferencia con el paso de antes.

## Mesa de preparación (fase 3d, PR 3d-1, 16 nov 2026)

La mesa con las tres latas, el vaso graduado, la copa de viscosidad, el cuadro del termómetro y el cronómetro y el gancho de la pistola
(`rutina/`). **Solo se dibuja en «Antes de pintar» y al «Rellenar»; pintando, el coste de render nuevo es 0** (la mesa se oculta al
empezar la cuenta atrás: un nodo oculto no se dibuja). Está hecha con mallas simples (cajas y cilindros) fusionadas en pocas mallas con el
color en los vértices (`MallasSimples`): **3 materiales sin sombreado** (todo lo opaco, vidrio con transparencia y líquido) más uno para
la marca de Fácil, **sin texturas, luces, sombras, partículas ni fluidos** (los niveles son cilindros escalados y el chorro es un solo
cilindro compartido). No está horneada en la cabina (no hay Blender en este entorno): hornearla es una mejora posterior.

Medido con `CosteEscena` (headless; preset de las Pico, escena principal con la pieza en el caballete, **peor caso**: Fácil con marca y
cifras, el vaso con líquido y una lata vertiendo; lo vigila `tests/rendimiento/test_coste_escena_pico.gd`):

| | Mallas | Triángulos | Materiales | Etiquetas 3D | Luces / sombras / partículas |
|---|---|---|---|---|---|
| Menú de hoy (con la pieza) | 20 | 19.903 | 12 | 0 | 1 / 0 / 0 |
| Con la mesa abierta | 31 (+11) | 21.103 (+1.200) | 15 (+3) | 4 | 1 / 0 / 0 (nada más) |
| Solo la mesa | 11 | 1.200 | 3 | 4 | 0 / 0 / 0 |
| **Pintando** (mesa oculta) | **0 de la mesa** | **0** | — | **0** | — |

El presupuesto de la propuesta (≤ 18 mallas y ≤ 3.000 triángulos más que el menú de hoy, material sin sombreado, como mucho 2 objetos con
transparencia) se cumple con holgura: **+11 mallas, +1.200 triángulos**, vaso y líquido con transparencia (2 objetos). Las **4 etiquetas
3D** (`Label3D`: termómetro, cronómetro, escala del vaso y cifras de Fácil) no las cuenta `CosteEscena`: cada una es una malla con la
textura de la letra; hay que medirlas con gafas junto con todo lo demás.

Lo que hace el código cada fotograma con la mesa abierta: leer las dos manos, un par de comparaciones de distancia por objeto, la cuenta
del vertido de las latas llevadas, y colocar unas 8 mallas. **Ningún rayo por partícula, ninguna simulación.** «Rellenar» no cambia el
presupuesto: es la misma mesa con la pistola colgada del gancho y el reloj en marcha.

**Qué hay que medir con las gafas** (APK en la Pico 4 Enterprise, escala de render 1,0, la línea `[rendimiento]` de `adb logcat`: FPS y
GPU ms; las medidas de hoy —72 FPS, GPU 4,5 ms en el menú— son **sin la mesa** y no valen para esta fase):

1. En **«Antes de pintar» con la mesa a la vista y todos sus objetos**, quieto: objetivo 72 FPS sin tirones. Apuntar el GPU ms.
2. Lo mismo **vertiendo** (lata inclinada, chorro visible) y **con la copa en la mano** (chorro de la copa y gotas).
3. **«Rellenar»**: la mesa a la vista con la pieza recién pintada oreando (la pintura pide más GPU al oreo). El peor caso de la fase.
4. **Al abrir y al cerrar la mesa** (el cambio a «Antes de pintar» y la cuenta atrás): el tirón al construir y ocultar.
5. Cuántos FPS cuesta cada parte si no se llega a 72 (para recortar sin adivinar): primero las etiquetas 3D, luego el vidrio con
   transparencia, luego los triángulos.

Si no llega a 72 FPS, **se recorta la mesa antes de seguir con el PR 3d-2** (menos objetos, menos triángulos, la escala del vaso sin etiqueta).

## Cubo, probeta y trapo de la mesa (fase 3d, PR 3d-2, 17 nov 2026)

Al purgar, limpiar y hacer la prueba de abanico, la mesa suma: el **cubo de purga**, el **papel de la probeta** (un plano con **una textura de
64 × 32 = 8 KB** que se actualiza cada 0,2 s) con su soporte, el **trapo** y la **barra de «limpio»** (Fácil). Pintando sigue siendo **0** (la mesa se oculta).
Medido con `CosteEscena` (peor caso, mismo test): **+16 mallas** (antes +11; tope 18), **+1.454 triángulos** (tope 3.000), **4 materiales solo la mesa**
y hasta **6** con el chorro de la purga (papel con textura y chorro gris → color del producto; el test pasa de 4 a 6) y **6 etiquetas 3D** (la barra de
«limpio»). Sin luces, sombras ni partículas nuevas. El chorro de la purga es el cilindro compartido de siempre.

- **La mancha de la probeta no pesa en el hilo de las gafas:** se calcula en otro hilo (`TareaSegundoPlano`, un lote cada 0,2 s) solo en las celdas que toca el
  abanico. En el hilo principal solo se apunta la muestra: **~0,2 ms el peor fotograma** (medido en un PC; `test_probeta.gd`). El cálculo en el hilo principal
  costaba ~2 ms por fotograma.
- **Motas en el depósito (GPU):** el shader solo lee la textura de sitios si hay carga de suciedad (condición uniforme en las constantes; coste 0 en feria, práctica
  rápida y rutina bien hecha). Con carga, una lectura de un canal por texel y unas comparaciones, frente a lo que ya hace el depósito por texel (leer punto, normal y
  área horneados). **Hay que medirlo con gafas** (GPU pintando hoy: 8–12 ms de 13,9 en las Pico) y repetir `test_motor_gpu.gd` con GPU.
- Una **textura más por pieza** en el motor de GPU (sitios, R32F: 1 MB con el mapa de 512 de las Pico, 16 MB con el de 2048 del PC).

## Mesa: coger y verter (arreglo tras la prueba con las Pico, 18 nov 2026)

**Lo que vio Fede:** «al coger botes y verter bajan muchísimo los FPS». Aquí no hay GPU, así que se ha revisado por lectura todo lo que se hace en cada
fotograma con algo en la mano y se ha medido la CPU en headless (`tests/rendimiento/test_coste_verter.gd`: la escena principal entera con el preset de
las Pico y «Antes de pintar» en Fácil, gestos sintéticos de coger y verter a 72 Hz).

**Causas encontradas** (de más a menos peso):

1. **Toda la pantalla «Antes de pintar» se recalculaba en cada fotograma mientras se vertía.** La mesa avisaba de la mezcla (`mezcla_cambiada`) 72 veces por
   segundo; `GestorSesion` reenviaba `rutina_cambiada` y el panel volvía a poner todos sus textos y **colores del tema** (`add_theme_color_override` en 5
   colores de cada uno de los 7 botones de pasos y en el aviso): cada cambio de tema obliga a recolocar el control. Medido: **~3 ms por aviso** en la CPU de
   un PC (×3–4 en las Pico: 10–12 ms de los 13,9 ms de un fotograma a 72 Hz), con **picos de 10–11 ms** (35–40 ms en las Pico).
2. **El material del chorro se reasignaba en cada fotograma** (`material_override`), aunque fuera el mismo: Godot rehace la instancia de dibujo cada vez.
3. **Textos 3D y colores de material en cada fotograma**: cronómetro, cifras de Fácil, barra de «limpio» (`Label3D.text`: rehace la malla del texto si
   cambia, y las cifras cambian en cada fotograma al verter) y `albedo_color` del líquido, de la marca y del chorro de la purga.
4. **Vibración en cada fotograma**: un pulso háptico nuevo por fotograma y mano (con el streaming por cable, un mensaje a las gafas cada vez).
5. **El cono guía de la pistola (con transparencia) se dibujaba con la pistola colgada del gancho**, junto al vidrio del vaso: dos objetos transparentes a la vez.

**Qué se ha cambiado** (sin bajar la calidad de la pintura):

- Los avisos de la mesa (`mezcla_cambiada`, y el nuevo `recipientes_cambiados`) salen **como mucho 10 veces por segundo** (`periodo_avisos_mesa_s` 0,1 s
  en `data/rutina/`) y **siempre al dejar de verter** y al cerrar la mesa (no se pierde nada).
- El panel de «Antes de pintar» solo cambia un color del tema **si es otro** (`_color_si_cambia`). Cada aviso cuesta ahora **0,34 ms** (antes ~3 ms).
- Los textos 3D se reescriben a 10 Hz y **solo si cambian**; los colores de material, solo si cambian; el material del chorro, solo si es otro.
- La vibración se repite cada 0,1 s mientras dura (`periodo_vibracion_s`), o antes si la fuerza cambia más de 0,1.
- Las mallas de los objetos solo se recolocan si se han movido; el nivel del líquido, solo si cambia (y el ensanche del vaso cónico va por instancia en el
  shader: ni malla ni material nuevos).
- **Un solo objeto con transparencia** a la vez: el vaso de mezcla. El cono guía no se dibuja con la pistola colgada; los textos 3D van en la pasada opaca
  (`ALPHA_CUT_OPAQUE_PREPASS`); el vaso de recogida y la copa son opacos.
- Ningún recurso se crea en cada fotograma (lo comprueba la lectura del código: los únicos `new()` están en la construcción, al abrir y al cambiar de mano).
- Sin luces, sombras ni partículas nuevas.

**Medido** (CPU de un PC en headless, sin nada más en marcha; `test_coste_verter.gd`):

| | Mesa por fotograma: media | 95 % de los fotogramas | Peor fotograma | Fotograma entero (pared) |
|---|---|---|---|---|
| Antes, vertiendo un bote | **3,1 ms** | — | **10–11 ms** | 7,6–8,6 ms (quieto: 6,8) |
| Después, vertiendo un bote | **0,15–0,22 ms** | < 0,7 ms | 0,6–1,5 ms | 6,9 ms (quieto: 6,8) |
| Después, vertiendo el vaso en la copa | 0,14–0,25 ms | < 0,7 ms | 0,25–2,7 ms (un fotograma suelto) | 6,9 ms |

El test falla si la media pasa de 0,5 ms, el 95 % de 1 ms, el peor de 6 ms o si verter sube el fotograma entero más de 1,5 ms.

**Presupuesto de dibujo de la mesa nueva** (`test_coste_escena_pico.gd`, peor caso: Fácil, vaso con líquido, copa y vaso de recogida con mezcla, un bote
vertiendo): **+15 mallas** (tope 18), **+2.943 triángulos** (tope 3.000; las letras enrolladas en los botes, ~18 triángulos cada una, son casi un tercio),
**7 materiales** sin sombreado, **7 textos 3D** (tope 8) y **1 objeto con transparencia**. Pintando, 0.

**Qué tiene que medir Fede con las gafas** (no se da por resuelto sin esto): `adb logcat | grep "\[rendimiento\]"` en «Antes de pintar» con la mesa a la
vista, 20 s en cada caso: quieto; cogiendo y soltando botes; vertiendo un bote; vertiendo el vaso en la copa con el hilo cayendo; pulsando «Empezar la mezcla
de nuevo». Apuntar FPS y GPU ms de cada uno y si sale alguna línea «Tirón de … ms durante: …». Si los FPS siguen bajando **solo al verter** y el GPU ms sube,
es la GPU (el chorro y el vidrio del vaso tapan píxeles): se prueba a quitar el vidrio; si el GPU ms no sube, es la CPU y hay que mirar el tirón que diga la
línea. Lista en `docs/pruebas-pendientes-gafas.md`, «Arreglos de la mezcla».

## Mesa: nivel legible, bolas de las manos, depósito y guía (2.ª tanda, 18 nov 2026)

El presupuesto de la mesa (apartado 3.7 de `docs/propuesta-fase-3d.md`: ≤ 18 mallas y ≤ 3.000 triángulos más que el menú, un solo objeto con transparencia visible,
textos 3D a 10 Hz como mucho) estaba al límite (15 mallas, 2.943 triángulos). Lo nuevo: anillos y bordes de nivel, el depósito de la pistola, los avisos de la copa,
las bolas de las manos con la zona de agarre, los porcentajes del vaso, el cartel del gancho y la guía. **Peor caso medido** (`test_coste_escena_pico.gd`: Fácil, vaso con
líquido, copa llena y tapada, depósito con pintura, pistola colgada con su zona de agarre, bolas y un chorro): **18 mallas** (tope 18), **2.973 triángulos más** que el menú
(tope 3.000), **6 materiales** (tope 7) y **10 textos 3D** (tope 10; antes 8) y **1 objeto con transparencia con mezcla** (el vidrio).

Cómo se ha cabido:

- **Mallas**: la columna iluminada de Fácil ya no es una malla: es una variante de la malla de las escalas (tres mallas ya hechas: sin tira, amarilla y verde, que se
  cambian); el líquido del vaso de recogida va **dentro de la malla del propio vaso** (una por escalón de nivel, 30); el disco del líquido de la copa y su anillo son
  **una sola malla** (dos variantes: normal y llena);
  los avisos de la copa son una malla con dos variantes (orificio; orificio + rebose); el nivel del depósito, una con 40 escalones ya hechos (se cambia de malla al pasar de
  escalón, nada se rehace en el fotograma); y las **dos bolas y la zona de agarre son tres instancias de un `MultiMesh`** (una llamada de dibujo; `CosteEscena` cuenta un
  multimalla como una malla con los triángulos de todas sus instancias).
- **Cajas de los paneles** (`tests/ui/comprobar_menus.gd`): el soporte del gancho sigue siendo una malla aparte colgada del nodo «Gancho» (esa prueba no la cuenta como lo que
  tapa los paneles; dentro de la malla fija de la mesa la ensanchaba hasta el gancho); el cuadro de la mesa no pasa de la altura del de antes (30 × 28 cm con su centro a
  24 cm: arriba a 38 cm, como el de 30 × 16 cm a 30 cm); y las mallas «de una unidad» (el anillo del vaso, el disco de la copa) nacen ya con su radio, no con el
  de 1 m. Con eso la prueba de los paneles sube de 80 a 86 % de superficie visible (y arregla los dos suspensos que ya tenía `main`).
- **Triángulos**: ~ −770 (número de serie de la copa, línea «PINTURA» de la etiqueta del bote, menos lados en la copa y los botes, sin el estante bajo la mesa, arco del asa de 3
  tramos) y los rótulos de las escalas, de **segmentos** (4–14 triángulos por cifra; con la fuente del sistema, 20–30). Las escalas con porcentajes cuestan ~676 (las de antes, 695).
- **Materiales**: el líquido, el chorro de la purga y el chorro de lo que se vierte comparten un solo material (solo cambia su color si cambia); las bolas y la zona de agarre,
  otro con transparencia por tramado (`ALPHA_HASH`: pasada opaca, sin ordenar ni mezclar).
- **CPU por fotograma**: solo se escribe lo que cambia (poses y colores del multimalla, la malla del nivel del depósito, la variante de las escalas, los textos a 10 Hz). Sin
  recursos nuevos en el fotograma: las mallas por escalón se hacen la primera vez que se piden.

**Qué tiene que medir Fede con las gafas**: lo de «Rendimiento (Pico)» de la sección «Mesa de preparación, 2.ª tanda» de `docs/pruebas-pendientes-gafas.md`. En especial el coste en GPU de
la esfera tenue de 15 cm (tramado) cuando se pone delante de la pantalla, que no se puede medir sin tarjeta gráfica.

## Lo que falta (fuera de este cambio)

1. **paint/ — preparar pieza en GPU**: lo de *Lo que queda* arriba, medirlo con gafas.
2. ~~**pieces/ — montar la pieza**~~: hecho (8 nov 2026), la malla se genera en otro hilo.
3. **Prueba de resistencia de 30 prácticas seguidas** (memoria y rendimiento): no se ha hecho
   en este cambio. `Rendimiento.instantanea_memoria()` ya da memoria, objetos, nodos,
   nodos huérfanos y tareas pendientes para escribirla.

## Robustez (lo que ya hace)

- **Guardado automático del intento** cada segundo (`core/robustez/guardado_intento.gd`):
  alumno, pieza, producto, modo, altura, tiempo y toda la telemetría en
  `user://recuperacion/`. Si el simulador se cierra de golpe, al volver a abrirlo pregunta:
  *Continuar pintando*, *Ver la nota de lo pintado* o *Descartar*. Para rehacer la pintura se
  repite la telemetría (paint/ deposita lo mismo con lo mismo), repartida entre frames.
- **Ficheros a prueba de cortes de luz**: historial y guardado se escriben en `.tmp` y se
  renombran; un historial ilegible se aparta como `.corrupto-<fecha>` en vez de perderse.
- **Pausa automática** si el alumno se quita las gafas, se desconectan o el mando de la
  pistola pierde la señal más de 0,5 s (batería): el reloj se para, la pistola no pinta ni
  cuenta tiempo y, al volver, no pinta hasta soltar el gatillo. Al quitarse las gafas se abre
  además el **menú de pausa**, que al volver espera a *Continuar*. En el PC, si las gafas se
  desconectan se pasa al ratón y, cuando vuelven, otra vez a VR.
- **Quitarse y ponerse las gafas sin que se bloquee** (corregido en noviembre de 2026): el
  estado de la sesión de OpenXR lo sigue `xr/ciclo_sesion_xr.gd` con las señales y, además,
  leyendo `get_session_state()` en cada frame, junto con la pausa y vuelta de Android; vale
  para cualquier orden de avisos. Las causas del bloqueo eran: (1) sin foco OpenXR no actualiza
  los mandos, así que el mando de la pistola se daba "sin señal" y, al volver, se daba por
  disponible **sin avisar**: la pausa "mando sin señal" no se quitaba nunca; (2) en Android, al
  pararse la sesión el rig (y la portada) pasaban a modo escritorio y dejaban de mandar
  imágenes a las gafas; la portada no volvía nunca a VR; (3) la pausa de Android dependía de
  que llegara el aviso de vuelta. Cada cambio escribe una línea `[sesion_xr]` en logcat. Las
  escenas quitan sus motivos de pausa al irse, para que ninguno se quede colgado. El simulador
  no usa `get_tree().paused`, y el rig y los menús se procesan aunque alguien lo use.
- **El profesor manda desde el PC**: *Terminar y evaluar*, *Cancelar intento* y
  *Reiniciar puesto* (también tecla **F10**) funcionan aunque las gafas o los mandos fallen.
- Si la evaluación no responde en 15 s, salen los resultados sin nota (ya existía).

## Cambio rápido de alumno

En resultados, **Siguiente alumno** deja la misma pieza, producto, modo y altura y solo pide
el nombre (medido: unos ms; sin recargar la escena). El profesor puede escribir el nombre del
siguiente en su ventana (*Preparar*) y el alumno solo pulsa *Empezar*. Al arrancar el
programa se recuerda la última práctica. Se apaga con `practica_rapida = false` en
`data/sesion/por_defecto.tres`.


## Mapa de calor en directo del panel de la práctica (13 nov 2026)

Cada lectura (cada 1,5 s, `intervalo_panel_cobertura_s`) cuesta **lado²** en un hilo aparte
(`CoberturaEnVivo.calcular`); en el hilo principal solo se ponen los textos y se sube la textura. Su
lado depende del preset (`lado_mapa_panel_cobertura` en `data/calidad/`; 0 = el de `data/sesion/`):
**PC 192 × 192**, **Pico 96 × 96** (antes 48 × 48 en los dos).

Medido en headless en el equipo de desarrollo (sin GPU: no incluye la lectura de la textura de la
tarjeta ni la subida de la textura; esas se miden con las gafas, `docs/pruebas-pendientes-gafas.md`):

| Lado | Texels | Calcular (otro hilo) | Actualizar el panel (hilo principal) | Textura |
|---|---|---|---|---|
| 48 (antes) | 2.304 | 2,7 ms | 0,04 ms | 9 KB |
| 96 (Pico) | 9.216 | 10,6 ms | 0,04 ms | 36 KB |
| 128 | 16.384 | 16,7 ms | 0,03 ms | 64 KB |
| 192 (PC) | 36.864 | 39 ms | 0,04 ms | 144 KB |
| 256 | 65.536 | 72 ms | 0,03 ms | 256 KB |

El coste crece con el número de texels, no con el tamaño en que se dibuja. En el hilo principal no
llega a 0,05 ms: el objetivo de ~1 ms por actualización en las Pico se cumple con mucho margen en
lo que se puede medir aquí; lo que falta es la lectura de la textura de la tarjeta (asíncrona) y la
subida de 36 KB, que solo se miden con las gafas. `tests/ui/test_panel_practica.gd` vigila el coste del
lado de las Pico (hilo principal < 1 ms, cálculo < 80 ms).

## Mesa: cartón de pruebas, trapo antiestático, cronómetro grande y barra de nivel (PR A, 25 nov 2026)

Peor caso medido (`tests/rendimiento/test_coste_escena_pico.gd`, preset de las Pico): con la mesa, **18 mallas más** que el menú (tope 18), **2.999
triángulos más** (tope 3.000), **7 materiales más** (tope 7), **11 textos 3D** (tope 11: el nuevo es el cartel de «Cartón nuevo») y un solo objeto con
transparencia. Para caber: la probeta (papel + textura de 8 KB + su cálculo en otro hilo) se ha quitado; el **cartón de pruebas** es una malla de 48
triángulos (la pintura va por texels, 256 × 256, con el motor de pintura de la pieza: en las Pico, en la GPU) y solo existe mientras la mesa está abierta;
su pulsador es uno sencillo (la mitad de triángulos que el de la mezcla); el trapo antiestático, una caja; y la **barra de nivel** de la pistola, una sola
malla con un solo material (se rehace solo al cambiar de escalón). El único material nuevo con luz es el de la pintura del cartón (como la pieza).

**Coste de la mesa en el fotograma** (`tests/rendimiento/test_coste_verter.gd`, Mac, headless): vertiendo, el 95 % de los fotogramas de la mesa en
~0,72–0,77 ms (tope 1,0; en `main` antes de este cambio, 0,82). Antes de este arreglo subía a 0,92–1,15 ms: cada aviso de la mesa (10 por segundo)
refrescaba «Antes de pintar» dentro del propio paso de la mesa. Ahora esa pantalla junta los avisos y se refresca **una vez, al final del fotograma**
(`PantallaEquipo._pedir_refresco_rutina`), no reescribe las páginas ocultas ni los botones de «hecho» que no cambian, y pone sus textos largos solo
si cambian. Lo que hay que medir es el de las Pico: `docs/pruebas-pendientes-gafas.md`.

