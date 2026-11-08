# replay/ — repetición de prácticas

**Responsabilidad:** grabar cada práctica, guardar la grabación junto al informe del alumno y
reproducirla en la cabina (la pistola moviéndose y la pintura apareciendo como la echó el
alumno), con pausa, velocidad, saltos y un acceso directo a cada defecto en el momento en que
se produjo. Funciona en VR (panel de resultados) y en la ventana del profesor del PC.

Explicación para Fede (cómo se usa, dónde están los ficheros): [docs/repeticion.md](../docs/repeticion.md).

## Cómo funciona

- **Qué se graba:** toda la telemetría de la pistola (`TelemetriaPistola`, lo mismo que recibe
  paint/ para pintar), qué pieza, producto y pistola se usaron, dónde estaba la pieza y, cuando
  llega la nota, los defectos del informe con su momento (`momento_s`, de evaluation/) y su punto
  sobre la pieza. **No** se guardan imágenes de la pintura.
- **Cómo se reproduce la pintura:** el mapa de espesor es la única fuente de verdad, así que no se
  copia: se **vuelve a calcular**. La repetición pone una copia de la pieza en el sitio de la del
  caballete, con su propia `SuperficiePintable` de paint/ (sin bus), y le pasa las muestras
  grabadas en orden con `depositar()`. Mismo modelo, mismas muestras → la misma pintura, texel a
  texel (lo comprueban los tests). La pieza del caballete se oculta mientras tanto y al cerrar
  vuelve con su pintura y su mapa de espesor intactos.
- **Saltos:** hacia delante se pintan solo las muestras que faltan. Hacia atrás no se puede
  "despintar": la copia se limpia (`reiniciar()`) y se repinta desde el principio, repartido en
  varios frames (`presupuesto_reconstruccion_ms`); mientras, el reloj espera y los controles dicen
  "Repintando la pieza… 40 %".
- **La pistola:** `FantasmaPistola` usa el modelo de `gun/pistola.tscn` (nodos `Modelo` y
  `PuntaBoquilla`, leídos de la escena sin ejecutar su script) en azul semitransparente, con su
  cono. Se coloca con la posición de la boquilla, el eje de pulverización y el eje del abanico de
  cada muestra (interpolados entre muestras para que a cámara lenta vaya suave).
- **Ir a un defecto:** empieza `antelacion_defecto_s` antes, reproduce y se para sola justo en el
  momento del defecto; un anillo amarillo lo señala sobre la pieza.

## Ficheros

| Fichero | Qué es |
|---|---|
| `repeticion.gd` | `Repeticion` (Node3D): interfaz pública. Graba desde `EventBus`, guarda junto al informe, monta la copia de la pieza y la pistola, y avanza la reproducción cada frame. |
| `grabacion_repeticion.gd` | `GrabacionRepeticion`: una práctica grabada (telemetría por columnas con `GrabacionTelemetria` de gun/, fichas, sitio de la pieza, defectos) y su fichero `.repeticion`. |
| `grabador_repeticion.gd` | `GrabadorRepeticion`: llena la grabación de la práctica en curso (sin nodos). |
| `reproductor_repeticion.gd` | `ReproductorRepeticion`: el reloj (reproducir, pausa, velocidad, saltos, ir a un defecto) y qué muestras faltan por pintar (sin nodos). |
| `fantasma_pistola.gd` | `FantasmaPistola`: la pistola de la repetición. |
| `ajustes_repeticion.gd` | `AjustesRepeticion`. Valores en `data/repeticion/por_defecto.tres` (no son de pintura: manejo, aspecto y rendimiento). |
| `ui/panel_repeticion.gd` | `PanelRepeticion`: los controles (los mismos en VR y en el PC). |
| `momento_defecto.gd` | `MomentoDefecto`: **sin enganchar todavía** (ver *Limitaciones*). Calcula con el modelo de paint/ el instante en que se produjo cada defecto, más fiable que el `momento_s` de evaluation/. |
| `ui/linea_tiempo_repeticion.gd` | `LineaTiempoRepeticion`: barra de tiempo con los tramos pintando y los defectos numerados; pulsar o arrastrar salta. |

## Interfaz pública

```gdscript
var repeticion := Repeticion.buscar(get_tree())        # grupo "repeticion"; null si no hay
repeticion.abrir_resultado(resultado)                   # la práctica de un resultado, desde el principio
repeticion.abrir_resultado(resultado, k)                # ...en el defecto k (orden del informe)
repeticion.abrir_fichero("user://informes/ana/intento_003_….repeticion")
repeticion.reproducir() / pausar() / alternar() / saltar(±s) / saltar_a(t) / establecer_velocidad(v)
repeticion.ir_a_marca(k)                                # defecto k de la repetición abierta
repeticion.cerrar()
repeticion.puede_abrir()      # solo en el menú o en resultados (nunca pintando)
repeticion.hay_grabacion_de(resultado)
```

- Señales: `abierta(grabacion)`, `cerrada`, `marca_alcanzada(k)`, `grabacion_guardada(ruta)`.
- `reproductor` (público): estado para la interfaz (`tiempo_s`, `velocidad`, `reproduciendo`,
  `marca_seleccionada`, `reconstruyendo()`…).
- `GrabacionRepeticion.ruta_junto_a_informe(ruta_json)`: dónde está la grabación de un informe.

### Cuándo se cierra sola

Con cualquier cambio de fase de `GestorSesion` (empezar a pintar, volver al menú, otro alumno…) y
al elegir otra pieza en el menú: el alumno tiene que ver en el caballete su pieza de verdad.

### Señales que escucha

- `EventBus`: `sesion_iniciada`, `telemetria_pistola_actualizada`, `sesion_terminada` (graba),
  `evaluacion_lista` (añade los defectos y guarda), `pieza_seleccionada` (cierra).
- `GestorSesion.estado_cambiado` (cierra).

No emite nada en `EventBus`. (La `SuperficiePintable` de la copia, como todas, avisa de lo que
deposita con `EventBus.pintura_aplicada`; la ventana del profesor no lo cuenta mientras hay una
repetición abierta.)

## Dónde se guarda

Junto al informe JSON del alumno, con el mismo nombre y extensión `.repeticion` (fichero
comprimido de Godot, `store_var` + zstd; unos 30–40 bytes por muestra, ~2 MB para 10 minutos):

```
user://informes/<alumno>/intento_003_<pieza>_<fecha>.json
user://informes/<alumno>/intento_003_<pieza>_<fecha>.repeticion
```

Solo se guarda si la práctica se completa y se evalúa (si no hay informe no hay grabación; la de
la última práctica queda en memoria igualmente). El formato lleva `formato` y `version`: si
cambia, subir `GrabacionRepeticion.VERSION`.

## Enganches fuera de replay/

- `core/principal.tscn`: nodo `Repeticion`.
- `ui/resultados/pantalla_resultados.gd`: lista de defectos pulsables, botón **Repetición** y los
  controles en lugar de los resultados mientras hay una repetición abierta.
- `ui/profesor/panel_profesor.gd`: botón **Ver repetición** en el detalle del intento y los
  controles en lugar de las métricas en directo.
- evaluation/ no se ha tocado: el momento de cada defecto ya venía en el informe (`momento_s`).

## Probarlo sin gafas

1. Escena principal (▶ en el editor). Hacer una práctica con el ratón: alguna pasada y una
   parada de 1–2 s con el clic apretado (deja un descuelgue). **Terminar**.
2. En resultados, bajo los consejos, la lista de **defectos**: pulsar el descuelgue. La pistola
   azul aparece unos segundos antes, repite el movimiento y se para cuando se produjo el
   descuelgue, con un anillo amarillo encima.
3. Probar **Reproducir/Pausa**, las velocidades, **« 5 s / 5 s »**, pulsar y arrastrar en la
   barra de tiempo y los otros defectos. **Volver a resultados** deja la pieza como estaba.
4. En la ventana del profesor (F2), elegir un intento del historial y **Ver repetición**.

Capturas: `docs/capturas/repeticion-*.png` (se rehacen con
`tests/capturas/arranque_capturas_repeticion.gd`, ver su cabecera).

## Tests

`tests/replay/` (todos en headless, motor de pintura de CPU):

- `test_grabacion_repeticion.gd`: interpolación, tramos con pintura, defectos con momento y
  punto, fichero (guardar, cargar, ficheros no válidos) y el grabador.
- `test_reproductor_repeticion.gd`: reproducir, pausa, velocidad, saltos, repintar en orden, ir a
  un defecto y pararse en su momento.
- `test_repeticion_escena.gd`: con pieza y pintura de verdad: guarda junto al informe, **repinta
  lo mismo que la práctica texel a texel**, saltos atrás, pistola en su sitio, cuándo se cierra.
- `test_repeticion_ui.gd`: los controles y la pantalla de resultados pulsando los botones, y que
  todo cabe en el panel de VR.
- `test_repeticion_principal.gd`: de punta a punta en la escena principal pintando con el ratón.

## Limitaciones y trabajo futuro

- **El momento de cada defecto** es el de evaluation/ (`momento_s`): la muestra que más
  pintura echó encima de la mancha. En una mancha grande puede salir la primera pasada que
  la toca en vez de la parada que la produjo. `momento_defecto.gd` lo calcula mejor, pero
  **no está enganchado**: no tiene tests, recorre toda la telemetría en el hilo principal
  justo al salir los resultados (en una práctica larga, un tirón en las gafas) y habría que
  enseñar ese mismo momento en la lista de defectos de resultados. Para engancharlo:
  llamarlo desde `GrabacionRepeticion.anadir_resultado` en otro hilo (`TareaSegundoPlano`
  de core/), con tests, o corregir el criterio en `evaluation/detector_defectos.gd`.

- **Saltos atrás en prácticas largas:** se repinta desde el principio. En el PC es rápido; en las
  Pico standalone, un salto al final de una práctica de 10 minutos puede tardar unos segundos
  (con barra de progreso). Si molesta, guardar "fotos" del mapa cada minuto de reproducción y
  repintar desde la más cercana (pendiente de medirlo con las gafas).
- Si se cambian las fichas de `data/` (pistola, producto, ajustes de pintura) después de grabar,
  la repetición pinta con los valores nuevos: puede no coincidir con lo que vio el alumno.
- La pintura de la repetición se ve recién aplicada (húmeda) y se oreará con el tiempo de la
  reproducción, no con el de la práctica.
- Mientras se ve una repetición, la pistola del alumno sigue en su mano (no pinta: no hay
  práctica en marcha).
- **Giro de la pieza y presión de aire:** la telemetría no guarda el giro de la sección de
  fuselaje en el soporte giratorio ni la presión del menú de mano. Una práctica en la que el
  alumno giró la pieza o cambió la presión se repite (y se recupera tras un cierre de golpe)
  como si no lo hubiera hecho: la pintura de la repetición sale en otro sitio o con otra
  eficiencia. TODO: guardar el giro y la presión con cada muestra (`TelemetriaPistola`,
  `GrabacionTelemetria`, `CodecTelemetria`); no se ha hecho aún porque cambia el formato de las
  grabaciones y de la recuperación (habría que leer también las antiguas). La nota no se ve
  afectada: sale del mapa de espesor de la práctica de verdad.
