extends Node
## Capturas de la portada y de los menús nuevos, en modo escritorio y con las escenas
## de verdad (no es un test: lo lanza tools/capturas.sh menus):
##   portada-1-titulo.png       la portada mientras se pinta el título
##   portada-2-menu.png         el menú principal
##   pausa-1-menu.png           menú de pausa abierto a mitad de una práctica (vista)
##   pausa-2-panel.png          el panel del menú de pausa
##   pausa-3-ajustes.png        sus ajustes (los mismos de la portada)
##   mano-1-aprendizaje.png     menú de mano en aprendizaje (con lectura en vivo)
##   mano-2-examen.png          menú de mano en examen (solo pomos)
##   mano-3-vista.png           el menú de mano en la vista de escritorio
##   repetir-sesiones.png       la lista de "Repetir sesiones"
## Historial, informes y ajustes van a carpetas de prueba: no se mezclan con los reales.

const CARPETA := "res://docs/capturas"
const RUTA_HISTORIAL := "user://capturas_menus/historial.json"
const CARPETA_INFORMES := "user://capturas_menus/informes"
const CARPETA_RECUPERACION := "user://capturas_menus/recuperacion"

var root: Window
var _criterios: CriteriosEvaluacion


func _ready() -> void:
	root = get_tree().root
	_hacer.call_deferred()


func _hacer() -> void:
	var gestor := root.get_node("GestorSesion")
	var config := (load(gestor.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	gestor.inicializar(config)
	_criterios = Fichas.criterios("por_defecto")
	_criterios.carpeta_informes = CARPETA_INFORMES
	AjustesJugador.establecer_compartidos(AjustesJugador.new(ConfiguracionJugador.por_defecto(), ""))
	root.get_node("Calidad").call(&"mostrar_monitor", false)

	# 1. Portada: título y menú.
	var portada_config := ConfiguracionPortada.por_defecto().duplicate() as ConfiguracionPortada
	portada_config.sonido_propio = false
	portada_config.duracion_fundido_s = 0.0
	var arranque := (load("res://portada/arranque.tscn") as PackedScene).instantiate() as Arranque
	arranque.configuracion = portada_config
	root.add_child(arranque)
	var portada := arranque.escena_actual as Portada
	portada.avanzar(portada_config.segundos_antes_del_titulo + portada_config.duracion_titulo_s * 0.55)
	await _esperar(12)
	await _capturar("portada-1-titulo.png")
	portada.saltar_intro()
	for k in 30:
		portada.avanzar(0.1)
	await _esperar(12)
	await _capturar("portada-2-menu.png")

	# 2. Práctica: menú de pausa a mitad de una pintada.
	await arranque.ir_a(OpcionesMenuPrincipal.PRACTICA)
	await _esperar(20)
	var principal := arranque.escena_actual
	var interfaz := principal.get("interfaz") as InterfazSesion
	gestor.establecer_alumno("Alumno de ejemplo")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	gestor.iniciar_sesion()
	await _esperar(20)
	interfaz.abrir_pausa()
	await _esperar(10)
	await _capturar("pausa-1-menu.png")
	await _capturar_panel(interfaz.panel_pausa, "pausa-2-panel.png")
	interfaz.menu_pausa.elegir(MenuPausa.OPCION_AJUSTES)
	await _capturar_panel(interfaz.panel_pausa, "pausa-3-ajustes.png")
	interfaz.menu_pausa.mostrar_pantalla(MenuPausa.PANTALLA_INICIO)
	interfaz.cerrar_pausa()

	# 3. Menú de mano en aprendizaje (con una lectura en vivo) y en examen.
	interfaz.abrir_menu_mano()
	var pistola := principal.get("pistola") as Pistola
	pistola.ajustar(Pistola.AJUSTE_PRESION, 3)
	pistola.ajustar(Pistola.AJUSTE_CAUDAL, -2)
	interfaz.desplazar(0, -1)
	var mapa := MapaEspesor.crear(2, 1, Vector2(1.0, 0.5), 0.5)
	mapa.area_m2[0] = 0.4
	mapa.area_m2[1] = 0.1
	mapa.humedo_um[0] = 44.0
	await _esperar(20)
	# Una lectura de ejemplo (la de verdad saldría a 0: aún no se ha pintado nada).
	EventBus.lectura_mapa_lista.emit(mapa)
	await _capturar_panel(interfaz.panel_mano, "mano-1-aprendizaje.png")
	await _capturar("mano-3-vista.png")
	gestor.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	gestor.establecer_modo(GestorSesion.MODO_EXAMEN)
	gestor.iniciar_sesion()
	await _esperar(10)
	await _capturar_panel(interfaz.panel_mano, "mano-2-examen.png")
	interfaz.cerrar_menu_mano()
	gestor.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)

	# 4. Repetir sesiones (con un intento de ejemplo con grabación).
	_intento_de_ejemplo(gestor)
	interfaz.menu.mostrar_repeticiones()
	await _capturar_panel(interfaz.panel, "repetir-sesiones.png")
	print("[capturas] Hecho.")
	get_tree().quit()


## Un intento en el historial con su grabación (vacía: solo para que salga en la lista).
func _intento_de_ejemplo(gestor: Node) -> void:
	DirAccess.make_dir_recursive_absolute(CARPETA_INFORMES)
	for k in 3:
		var informe := CARPETA_INFORMES.path_join("intento_%03d.json" % (k + 1))
		var f := FileAccess.open(GrabacionRepeticion.ruta_junto_a_informe(informe), FileAccess.WRITE)
		f.store_string("ejemplo")
		f.close()
		(gestor.get("historial") as Array).append({
			"alumno": ["Lucía Pérez", "Marc Soler", "Alumno de ejemplo"][k],
			"pieza_nombre": ["Panel plano de calibración", "Panel con pestañas", "Panel remachado"][k],
			"fecha_iso": "2026-11-0%dT10:3%d:00" % [k + 4, k],
			"nota": [7.4, 5.8, 8.9][k],
			"informe": informe,
		})


func _capturar_panel(panel: PanelMenu3D, nombre: String) -> void:
	await _esperar(4)
	await RenderingServer.frame_post_draw
	_guardar(panel.viewport.get_texture().get_image(), nombre)


func _capturar(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	_guardar(root.get_texture().get_image(), nombre)


func _guardar(imagen: Image, nombre: String) -> void:
	var ruta := ProjectSettings.globalize_path(CARPETA.path_join(nombre))
	var error := imagen.save_png(ruta)
	if error == OK:
		print("[capturas] Guardada %s (%d × %d)." % [ruta, imagen.get_width(), imagen.get_height()])
	else:
		push_error("[capturas] No se pudo guardar %s (%s)." % [ruta, error_string(error)])


func _esperar(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
