# Pruebas pendientes con gafas

Cosas que no se pueden comprobar en el Mac ni con tests automáticos. Cuando Fede las
pruebe, que apunte el resultado (y los errores de consola si los hay).

## Esqueleto del proyecto

- [ ] **PC Windows + Pico 4 Enterprise por cable:** al ejecutar el proyecto con las gafas
  conectadas (SteamVR o Pico Business Streaming activo), la consola debe mostrar
  `[principal] Gafas detectadas (OpenXR): modo VR.`
  Sin gafas debe mostrar `[principal] Sin gafas: modo escritorio.` y seguir funcionando.
  (Todavía no se ve nada en las gafas: falta el rig de xr/.)

## Piezas, caballete y menús (pieces/, ui/, GestorSesion)

Se podrán probar con gafas cuando la escena principal monte el rig de xr/ junto con
`pieces/puesto_pieza.tscn` y `ui/interfaz_sesion.tscn` (con un `PunteroMando` en un mando).

- [ ] **Legibilidad del panel de menú** a la distancia normal de trabajo (≈ 1–1,5 m): textos
  pequeños (rótulos en mayúsculas), números de las métricas y teclado en pantalla. Si cuesta
  leer, apuntar qué texto y a qué distancia.
- [ ] **Rayo del mando:** se ve al apuntar al panel, el punto amarillo cae donde se espera y el
  gatillo pulsa los botones (también los pequeños: − / + de la altura, teclas del teclado).
  Apuntar qué botón del mando se ha usado (se esperan `trigger_click` o `select_button`).
- [ ] **Posición del panel:** en el menú, a la izquierda de la pieza sin taparla; mientras se
  pinta, apartado y más pequeño, sin estorbar a la pistola. Si molesta, decir hacia dónde moverlo.
- [ ] **Altura del caballete:** los botones − / + suben y bajan la pieza de forma cómoda;
  el rango 0,8–1,7 m es suficiente.
- [ ] **Aspecto de las tres piezas:** pestañas, radio de plegado, nervio y remaches se ven
  creíbles; el carenado tiene una curvatura razonable.
- [ ] **Ayudas del modo aprendizaje:** zonas críticas en color durante la cuenta atrás y solo el
  contorno mientras se pinta (se ven, pero no estorban); indicadores de distancia, velocidad y
  ángulo legibles de un vistazo. En modo examen no debe aparecer nada de esto.
- [ ] **Resultados:** el mapa de espesor sobre la pieza se distingue bien y alterna con el acabado
  cada 4 s; los botones Acabado / Espesor lo fijan.
- [ ] **PC con gafas por cable:** la ventana del profesor aparece en el monitor (en una segunda
  pantalla si la hay), muestra la vista en directo y las métricas, y no baja la fluidez en las
  gafas. F2 la oculta y la vuelve a mostrar.
- [ ] **APK en las Pico (standalone):** el menú va fluido (el panel se redibuja en cada frame) y no
  hay tirón al empezar la cuenta atrás (se dibuja la imagen de zonas críticas). No debe aparecer
  la ventana del profesor.

## Cabina, calidad y exportación

Todavía no se ve la cabina dentro de las gafas (falta que core/ monte cabina y rig en la
escena principal), pero esto ya se puede comprobar:

- [ ] **APK en las Pico (Mac):** `export/preparar_mac.sh`, `export/exportar_android.sh` y
  `export/instalar_apk.sh` funcionan siguiendo `docs/instalacion-mac.md` (en el entorno
  de Claude no se pudo instalar el SDK de Android, así que la generación del APK no se
  ha probado de principio a fin). Anotar cualquier paso de la guía que no coincida con
  lo que se ve en pantalla.
- [ ] **El APK arranca en las Pico** y no se cierra solo. Con
  `adb logcat -s godot` deben salir `[calidad] Preset 'Pico standalone' aplicado.` y
  `[principal] Gafas detectadas (OpenXR): modo VR.`
- [ ] **72 Hz en las Pico:** en el registro debe salir `[calidad] Frecuencia de las gafas: 72 Hz.`
  Si sale `No se puede pedir 72 Hz…`, copiar la lista de frecuencias que ofrece.
- [ ] **Foveado en las Pico:** comprobar que **no** sale `Estas gafas no admiten
  renderizado foveado desde el simulador.` Si sale, el foveado no está activo.
- [ ] **Rendimiento en las Pico:** las líneas `[rendimiento]` (cada 5 s) deben dar FPS
  cercanos a 72 y frame por debajo de 13,9 ms.
- [ ] **PC + Pico por cable:** con `SimuladorPinturaVR.console.exe` (ver
  `docs/instalacion-pc.md`), deben salir `[calidad] Preset 'PC alta' aplicado.` y
  `[calidad] Frecuencia de las gafas: 90 Hz.` (o el aviso con las frecuencias que ofrece
  el streaming: es normal que por streaming la frecuencia la fije el programa de Pico).
- [ ] **Monitor de rendimiento en el PC:** sale en la ventana del escritorio y F3 lo
  oculta/muestra. Mirar también si se ve **dentro de las gafas** pegado a la vista
  (Godot no garantiza cómo se ven los elementos 2D en RV); si molesta, apuntarlo.

Cuando la escena principal monte la cabina:

- [ ] **Aspecto de la cabina** en las gafas (escala, altura del techo, luz, rejilla del
  suelo sin parpadeos ni "moiré" al mover la cabeza).
- [ ] **Reflejos** de los paneles de luz en la pieza brillante.
- [ ] **Iluminación horneada:** tras hornear (ver `booth/README.md`), la cabina se ve
  igual o mejor y el rendimiento en las Pico sube.

## Rig de VR y pistola (xr/ y gun/)

Cómo probar: abrir `xr/demo/demo_rig_pistola.tscn` en Godot y pulsar **F6** con las gafas
conectadas (en el PC). Hay un panel gris delante; la pistola sale en la mano derecha.
Con la tecla **G** del teclado del PC se guarda la telemetría en un CSV (la consola dice dónde).

- [ ] **Arranque en VR:** la consola muestra `[xr] Modo VR: pistola en la mano derecha.` y
  `[xr] Física a 72 Hz` (o 90 Hz, según la frecuencia de las gafas). Se ve la escena en las gafas
  y la altura del suelo es correcta.
- [ ] **Seguimiento:** la cabeza y los dos mandos se mueven sin retraso. En la mano libre se ve
  una bolita azul.
- [ ] **Postura de la pistola en la mano:** la boquilla apunta hacia donde apunta el mando y la
  empuñadura queda más o menos en la mano. Si no, decir cuánto hay que girarla/moverla
  (se corrige en `xr/rig.tscn`, nodo `AnclajeHerramienta`).
- [ ] **Gatillo analógico:** con el gatillo suelto no sale nada; al apretar poco, solo "aire"
  (el cono se ve un poco más fuerte pero el caudal es 0 en el CSV); a fondo, caudal máximo.
  Comprobar que el gatillo del Pico llega a "a fondo" (columna `apertura_gatillo` = 1 en el CSV).
- [ ] **Botones:** en la mano de la pistola A/B cierran/abren el caudal; en la otra mano X/Y
  cierran/abren el abanico (el cono se estrecha). Pulsar el joystick de la mano de la pistola
  oculta/muestra el cono.
- [ ] **Vibración:** el mando vibra al apretar el gatillo, más cuanto más se aprieta. Decir si la
  intensidad es cómoda (se cambia en `data/ajustes_pistola/por_defecto.tres`,
  `amplitud_vibracion_maxima`) y si se nota "a tirones".
- [ ] **Cono:** se ve igual en los dos ojos, llega hasta el panel y no molesta.
- [ ] **Mano izquierda:** en `xr/demo/demo_rig_pistola.tscn` seleccionar el nodo `Rig` y poner
  *Mano Pistola* = `izquierda`. La pistola pasa a la mano izquierda y los botones se intercambian.
- [ ] **Velocidad:** hacer una pasada de 1 m contando 2 segundos y guardar con G. En el CSV, la
  columna `rapidez_m_s` durante la pasada debería rondar 0,5.
- [ ] **Distancia:** con la boquilla a un palmo (unos 20 cm) del panel, `distancia_superficie_m`
  debería rondar 0,20.
- [ ] **Desconexión:** desconectar las gafas con la escena en marcha: debe pasar a modo
  escritorio sin cerrarse.
- [ ] **Recentrar:** al recentrar la vista desde el menú de las gafas, la escena se recoloca.
- [ ] **APK Android (Pico standalone):** pendiente: necesita el plugin *Godot OpenXR Vendors*
  (tarea de exportación Android).

## Sistema de pintura (paint/)

Mientras no existan gun/ y pieces/, se prueba con la escena `paint/demo/demo_pintura.tscn`
(ver `paint/README.md`, apartado 5). En el Mac y en un Vulkan por software ya se ha
comprobado que funciona en Forward+ y en Mobile; falta en el hardware real:

- [ ] **PC Windows (RTX 5070):** ejecutar la demo. En la línea de arriba debe poner
  **GPU** (no "CPU (lento)"). Pulsar Espacio (pasadas automáticas) y comprobar que va
  fluido. Apuntar los errores de la pestaña Salida si los hay.
- [ ] **Pico standalone (APK, renderer Mobile):** cuando exista la exportación Android,
  comprobar que la pieza se pinta (motor de GPU con mapa de 512 × 512 para el panel) y
  que la tasa de frames se mantiene. Si va justo, bajar `factor_resolucion_movil` o
  `frecuencia_acabado_hz` en `data/ajustes_pintura/por_defecto.tres`.
- [ ] **Aspecto con las gafas puestas** (ajustes visuales de `data/ajustes_pintura/por_defecto.tres`):
  - ¿Se distingue bien el metal desnudo, la película fina (mate, con poros) y la correcta?
  - ¿El brillo húmedo y el tiempo que tarda en apagarse (`tiempo_oreo_*`) se parecen a la realidad?
  - ¿La piel de naranja y el relieve de las pasadas (`exageracion_relieve`,
    `piel_naranja_*`) se ven a la distancia de trabajo sin parecer exagerados?
  - ¿Los descuelgues tienen un tamaño creíble (`metros_por_micra_exceso`,
    `longitud_maxima_descuelgue_m`)?
  - ¿El borde del abanico real es nítido o difuso (`suavizado_borde_abanico`)?
- [ ] **Valores técnicos:** con una pistola real, comparar el espesor de una pasada a
  15 cm y 0,45 m/s (unas 47 µm húmedas en la demo) y el ancho de la banda pintada con lo
  que da el simulador. Ajustar `caudal_maximo_ml_min`, `anchura_abanico_m` y
  `sigma_relativa_abanico` en `data/pistolas/` si no coincide.
- [ ] **Orientación del abanico:** la telemetría aún no trae el giro de la pistola; el
  abanico se supone vertical. Comprobar con la pistola real de gun/ cuando exista.

## Evaluación (evaluation/)

La lógica está probada con datos fabricados. Falta comprobarla con prácticas de verdad
(cuando paint/ y gun/ estén conectados):

- [ ] **Solape:** pintar el panel en zigzag con un solape "a ojo" del 50 % y comprobar que
  el informe da un solape medio parecido. El cálculo supone que el abanico va de lado
  respecto a la pasada; si el alumno gira la pistola 90°, el solape saldrá mal.
- [ ] **Pasadas:** con el pulso real de la mano, comprobar que el número de pasadas del
  informe coincide con las que se han dado.
- [ ] **Causas de defectos:** provocar un descuelgue parándose 1–2 s cerca de la pieza y
  comprobar que el informe dice "te paraste … s a … cm" en la zona correcta.
- [ ] **Nota:** que Fede valore si las notas de varias prácticas (buena, regular, mala)
  coinciden con su criterio, y ajustar pesos en `data/` si no.
- [ ] **Tiempo de cálculo** en las Pico (APK): con un mapa de 1024 × 1024 la evaluación
  tarda ~1–2 s en el PC; medir cuánto tarda en las gafas.
