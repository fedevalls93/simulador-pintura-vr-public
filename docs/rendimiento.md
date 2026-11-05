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
| Montar la pieza al elegirla en el menú (pieces/) | ~75 ms | igual: pendiente | ver abajo |

En las Pico el procesador es bastante más lento: hay que multiplicar estos tiempos.
Las medidas de GPU (render de cabina, pintura, panel) **solo se pueden tomar con gafas**:
F3 en el PC o las líneas `[rendimiento]` de `adb logcat` en las Pico.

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

## Lo que falta (fuera de este cambio)

1. **paint/ — preparar pieza en GPU**: lo de *Lo que queda* arriba, medirlo con gafas.
2. **pieces/ — montar la pieza** (~75 ms; medido ahora 95–110 ms el panel y 420–590 ms el
   fuselaje, en «menu»): generar la malla en otro hilo o tener las piezas ya generadas.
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
  pistola pierde la señal más de 0,5 s (batería): el reloj se para, la pistola no pinta y,
  al volver, no pinta hasta soltar el gatillo. Si las gafas vuelven, se vuelve a modo VR.
- **El profesor manda desde el PC**: *Terminar y evaluar*, *Cancelar intento* y
  *Reiniciar puesto* (también tecla **F10**) funcionan aunque las gafas o los mandos fallen.
- Si la evaluación no responde en 15 s, salen los resultados sin nota (ya existía).

## Cambio rápido de alumno

En resultados, **Siguiente alumno** deja la misma pieza, producto, modo y altura y solo pide
el nombre (medido: unos ms; sin recargar la escena). El profesor puede escribir el nombre del
siguiente en su ventana (*Preparar*) y el alumno solo pulsa *Empezar*. Al arrancar el
programa se recuerda la última práctica. Se apaga con `practica_rapida = false` en
`data/sesion/por_defecto.tres`.
