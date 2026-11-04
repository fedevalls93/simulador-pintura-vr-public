# Pruebas pendientes con gafas

Cosas que no se pueden comprobar en el Mac ni con tests automáticos. Cuando Fede las
pruebe, que apunte el resultado (y los errores de consola si los hay).

## Esqueleto del proyecto

- [ ] **PC Windows + Pico 4 Enterprise por cable:** al ejecutar el proyecto con las gafas
  conectadas (SteamVR o Pico Business Streaming activo), la consola debe mostrar
  `[principal] Gafas detectadas (OpenXR): modo VR.`
  Sin gafas debe mostrar `[principal] Sin gafas: modo escritorio.` y seguir funcionando.
  (Todavía no se ve nada en las gafas: falta el rig de xr/.)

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
