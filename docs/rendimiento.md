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
| **Horneado de la pieza al empezar** (paint/, mapa 1024) | **~1000 ms** | **igual: pendiente** | ver abajo |
| Mapa de espesor al terminar (paint/, 1024 → 256) | **~150 ms** + lectura de GPU | **igual: pendiente** | ver abajo |
| Montar la pieza al elegirla en el menú (pieces/) | ~75 ms | igual: pendiente | ver abajo |

En las Pico el procesador es bastante más lento: hay que multiplicar estos tiempos.
Las medidas de GPU (render de cabina, pintura, panel) **solo se pueden tomar con gafas**:
F3 en el PC o las líneas `[rendimiento]` de `adb logcat` en las Pico.

## Lo que falta (fuera de este cambio)

Los módulos `paint/` y `pieces/` los están cambiando otras sesiones y no se han tocado.
Para que no haya **ningún** tirón les falta:

1. **paint/ — horneado de la pieza** (`MapaGeometria.hornear`, ~1 s con mapa de 1024, en el
   momento en que el alumno empieza a pintar). Propuesta: hornear en una `TareaSegundoPlano`
   al montar la pieza o cambiar la altura (sacando antes los arrays de la malla en el hilo
   principal) y que `SuperficiePintable` use la geometría ya horneada al empezar.
2. **paint/ — mapa al terminar**: `RenderingDevice.texture_get_data_async` en vez de
   `texture_get_data`, y `MapaEspesor.desde_texels` dentro de una `TareaSegundoPlano`.
3. **pieces/ — montar la pieza** (~75 ms): generar la malla en otro hilo o tener las piezas
   ya generadas.
4. **Prueba de resistencia de 30 prácticas seguidas** (memoria y rendimiento): no se ha hecho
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
