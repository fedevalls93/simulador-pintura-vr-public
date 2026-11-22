# portada/ — portada y menú principal

**Responsabilidad:** lo primero que se ve al abrir el simulador (escena de arranque,
`run/main_scene`): la cabina con una pieza recién pintada, el título y el menú principal, y la
navegación con fundido a negro hacia la práctica y los demás destinos. Funciona igual con
gafas (rayo del mando) y sin ellas (ratón).

![Portada](../docs/capturas/portada-2-menu.png)

## Cómo funciona

- **Arranque** (`arranque.tscn` / `arranque.gd`): pone la portada y cambia de escena con un
  fundido. Mientras se ve la portada, carga en segundo plano la escena de la práctica (y la
  recoge al salir, para no dejar un hilo trabajando).
  - *Práctica* → `core/principal.tscn` (menú de alumno, pieza, trabajo y modo).
  - *Práctica rápida* → la práctica con el alumno "Invitado", la pieza y el modo de
    `data/portada/` y la cuenta atrás ya en marcha.
  - *Tutorial* → la práctica, pidiendo el nombre y entrando en el tutorial (tutorial/).
  - *Repetir sesiones* → la práctica, con la lista de prácticas grabadas (replay/).
  - *Modo feria* → pide confirmación («¿Activar el modo feria?», Sí / No, textos y tiempo de
    `data/feria/`) y activa el modo igual que el panel del profesor: queda guardado y la práctica se abre en
    feria (`Arranque.alternar_feria`). Está también en el APK. Sigue valiendo la combinación de botones.
  - *Profesor* → la ventana del profesor en el monitor del PC (no en las gafas).
  - *Ajustes* → volumen, mano dominante y estatura (`AjustesJugador.compartidos()`, de core/:
    los mismos que los del menú de pausa, guardados en un solo fichero).
  - *Salir* (con confirmación).
  - Desde cualquier escena, `EventBus.menu_principal_pedido` vuelve a la portada (botón *Menú*
    de la cabecera del menú de la práctica y *Volver a la portada* del menú de pausa). Si había
    un intento en marcha, queda cancelado.
  - La escena de la práctica recibe el destino con `abrir_destino(id)` (core/principal.gd).
- **Portada** (`portada.tscn` / `portada.gd`): fases *intro* → *título* → *menú* → *saliendo*.
  Un clic o una tecla salta la entrada. Sin gafas, la cámara recorre la pieza
  (`escena/camara_cinematica.gd`); con gafas la cabeza no se mueve nunca sola (marearía): gira la
  pieza.
- **Rig de la portada** (`escena/rig_portada.gd`): cabeza, mandos con rayo y ratón. Sigue la
  sesión de OpenXR con el mismo `CicloSesionXR` que la práctica (líneas `[sesion_xr]`): en
  Android, al quitarse las gafas se queda en VR esperando a que vuelva la sesión; en el PC pasa
  al ratón y vuelve a VR al reconectar.
- **Escena** (`escena/`): pieza protagonista (tramo de ala NACA 2412 pintado, con shader de
  pintura recién aplicada), gotitas de pulverizado iluminadas por los paneles, bruma y haces de
  luz (solo PC) y fundido a negro que sirve también con gafas.
- **Título** (`titulo/`): una pasada de aerógrafo pinta el nombre letra a letra; después el
  logotipo, la franja de seguridad, el centro y el lema.
- **Menú** (`menu/`): `MenuPrincipal` (pantallas de inicio, ajustes y salir), botones dibujados
  a mano e iconos, y `OpcionesMenuPrincipal` (lógica pura: qué opciones hay y si se pueden usar).
- **Sonido** (`sonido/`): música y efectos propios (CC0, `tools/generar_sonidos_portada.py`).
  `SonidoPortada` solo escucha el EventBus (`portada_*`, `menu_*`); `sonido_propio = false` en
  `data/portada/` lo apaga si el módulo de audio se encarga.
- **Logotipo** (`logotipo/`): `logotipo.svg` (obra propia, CC0) y los PNG del icono y la pantalla
  de arranque (`tools/generar_imagenes_portada.gd`).

## Datos

`data/portada/por_defecto.tres` (`ConfiguracionPortada`): nombre, destinos, práctica rápida,
tiempos, colores y giro de la pieza, calidad alta (PC) y reducida (Pico: sin haces ni bruma,
menos partículas) y sonido. Ninguno es un valor de pintura. Los límites de los ajustes del
jugador están en `data/jugador/por_defecto.tres`.

## Señales del EventBus

Emite `portada_fase_cambiada`, `portada_titulo_mostrado`, `menu_elemento_resaltado`,
`menu_elemento_pulsado`, `menu_pantalla_cambiada` y `ajustes_jugador_cambiados`. Escucha
`menu_principal_pedido`.

## Tests

`tests/portada/test_portada.gd`: datos, opciones disponibles, ajustes del jugador (guardar,
límites, altura de la pieza), entrada → menú, rig en Android y PC, y la navegación de la escena
de arranque a cada destino y de vuelta. Capturas: `tools/capturas.sh menus`.
