# Pruebas pendientes con gafas

Cosas que no se pueden comprobar en el Mac ni con tests automáticos. Cuando Fede las
pruebe, que apunte el resultado (y los errores de consola si los hay).

## Esqueleto del proyecto

- [ ] **PC Windows + Pico 4 Enterprise por cable:** al ejecutar el proyecto con las gafas
  conectadas (SteamVR o Pico Business Streaming activo), la consola debe mostrar
  `[principal] Gafas detectadas (OpenXR): modo VR.`
  Sin gafas debe mostrar `[principal] Sin gafas: modo escritorio.` y seguir funcionando.
  (Todavía no se ve nada en las gafas: falta el rig de xr/.)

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
  intensidad es cómoda (se cambia en `gun/ajustes_pistola_por_defecto.tres`,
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
