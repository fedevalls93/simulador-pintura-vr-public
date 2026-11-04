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
