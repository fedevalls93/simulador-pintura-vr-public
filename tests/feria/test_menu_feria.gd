extends GutTest
## «Modo feria» como opción del menú normal (la portada, portada/menu/): visible también sin panel del
## profesor (el APK de las Pico), con confirmación Sí / No que sale de data/feria/, y que al confirmar
## activa el modo igual que el botón del profesor (queda guardado). Y las otras vías de entrada (la
## combinación de botones en la portada) y de salida (dos grips + menú izquierdo 5 s; F9) siguen vivas.

const ESCENA_ARRANQUE := preload("res://portada/arranque.tscn")
const O := preload("res://portada/menu/opciones_menu.gd")
const RUTA_HISTORIAL := "user://tests/historial_menu_feria.json"
const RUTA_ESTADO := "user://tests/estado_menu_feria.cfg"

var _configuracion: ConfiguracionPortada
var _estado: EstadoFeria


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.segundos_max_espera_evaluacion = 1000.0
	GestorSesion.inicializar(config)
	_configuracion = ConfiguracionPortada.por_defecto().duplicate() as ConfiguracionPortada
	_configuracion.duracion_fundido_s = 0.0
	_configuracion.duracion_transicion_menu_s = 0.0
	_configuracion.sonido_propio = false


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	AjustesJugador.establecer_compartidos(null)
	EstadoFeria.establecer_compartido(null)
	DirAccess.remove_absolute(RUTA_ESTADO)
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	GestorSesion.historial_activo = true
	AjustesJugador.establecer_compartidos(AjustesJugador.new(ConfiguracionJugador.por_defecto(), ""))
	DirAccess.remove_absolute(RUTA_ESTADO)
	_estado = EstadoFeria.cargar(RUTA_ESTADO)
	EstadoFeria.establecer_compartido(_estado)


func after_each() -> void:
	GestorSesion.historial_activo = true


## El menú principal solo, con o sin ventana del profesor (false = el APK de las Pico).
func _menu(admite_ventanas: bool, feria: ConfiguracionFeria = null) -> MenuPrincipal:
	var menu := MenuPrincipal.new(_configuracion, AjustesJugador.compartidos(), admite_ventanas, true)
	if feria != null:
		menu.configuracion_feria = feria
	var panel := PanelMenu3D.new()
	panel.establecer_contenido(menu)
	add_child_autofree(panel)
	await wait_physics_frames(3)
	return menu


func _arranque() -> Arranque:
	var arranque := ESCENA_ARRANQUE.instantiate() as Arranque
	arranque.configuracion = _configuracion
	arranque.ajustes = AjustesJugador.compartidos()
	arranque.estado_feria = _estado
	add_child_autofree(arranque)
	await wait_physics_frames(3)
	return arranque


# --- La opción está en el menú ------------------------------------------------------------------

func test_el_modo_feria_es_una_opcion_del_menu_con_y_sin_ventanas() -> void:
	assert_true(O.ORDEN.has(O.FERIA))
	for ventanas: bool in [true, false]:
		var estados := {}
		for opcion: Dictionary in O.lista(_configuracion, ventanas):
			estados[opcion["id"]] = opcion
		assert_true(estados.has(O.FERIA), "el menú ofrece el modo feria (ventanas = %s)" % ventanas)
		assert_eq(estados[O.FERIA]["estado"], O.ESTADO_DISPONIBLE, "y se puede usar")
		assert_eq(estados[O.FERIA]["titulo"], ConfiguracionFeria.por_defecto().texto("menu_titulo"), "su texto es de data/feria/")
		assert_eq(estados[O.FERIA]["descripcion"], ConfiguracionFeria.por_defecto().texto("menu_descripcion"))


## Regresión (APK): sin panel del profesor, la única entrada en las gafas no puede ser una combinación oculta.
func test_sin_panel_del_profesor_el_menu_normal_sigue_ofreciendo_el_modo_feria() -> void:
	var menu := await _menu(false)
	assert_eq(O.estado_de(_configuracion, O.PROFESOR, false), O.ESTADO_SOLO_PC, "el panel del profesor no existe aquí")
	assert_true(menu.botones.has(O.FERIA), "el menú tiene el botón del modo feria")
	var boton := menu.botones[O.FERIA] as BotonMenuPrincipal
	assert_true(boton.disponible, "disponible")
	assert_eq(boton.titulo, ConfiguracionFeria.por_defecto().texto("menu_titulo"))
	assert_true(boton.get_global_rect().size.y >= BotonMenuPrincipal.ALTO - 1.0, "con el tamaño de las demás opciones")


# --- Confirmación Sí / No -----------------------------------------------------------------------

func test_elegir_la_opcion_pregunta_antes_de_activar() -> void:
	var menu := await _menu(false)
	var elegidas: Array[StringName] = []
	menu.opcion_elegida.connect(func(id: StringName) -> void: elegidas.append(id))
	menu.elegir(O.FERIA)
	assert_eq(menu.pantalla, MenuPrincipal.PANTALLA_FERIA)
	assert_eq(elegidas, [] as Array[StringName], "todavía no se ha activado nada")
	var feria := ConfiguracionFeria.por_defecto()
	assert_eq(menu.boton_si_feria.text, feria.texto("menu_confirmar_si").to_upper())
	assert_true(menu.boton_no_feria.text.contains(feria.texto("menu_confirmar_no").to_upper()))
	assert_true(menu.boton_si_feria.visible and menu.boton_no_feria.visible)


func test_no_o_atras_vuelven_a_la_lista_sin_activar() -> void:
	var menu := await _menu(false)
	var elegidas: Array[StringName] = []
	menu.opcion_elegida.connect(func(id: StringName) -> void: elegidas.append(id))
	menu.elegir(O.FERIA)
	menu.boton_no_feria.pressed.emit()
	assert_eq(menu.pantalla, MenuPrincipal.PANTALLA_INICIO)
	menu.elegir(O.FERIA)
	menu.atras()
	assert_eq(menu.pantalla, MenuPrincipal.PANTALLA_INICIO, "Atrás (B del mando, Esc) también es «No»")
	assert_eq(elegidas, [] as Array[StringName])


func test_si_confirma_el_menu_emite_la_opcion_feria() -> void:
	var menu := await _menu(false)
	var elegidas: Array[StringName] = []
	menu.opcion_elegida.connect(func(id: StringName) -> void: elegidas.append(id))
	menu.elegir(O.FERIA)
	assert_true(menu.aceptar(), "Aceptar (A del mando, Intro) es «Sí»")
	assert_eq(elegidas, [O.FERIA] as Array[StringName])


func test_sin_contestar_la_pregunta_se_cancela_sola_con_el_tiempo_de_data() -> void:
	var ficha := ConfiguracionFeria.por_defecto().duplicate() as ConfiguracionFeria
	assert_gt(ConfiguracionFeria.por_defecto().segundos_confirmar_entrada, 0.0, "data/feria/ trae un tiempo")
	ficha.segundos_confirmar_entrada = 0.4
	var menu := await _menu(false, ficha)
	menu.elegir(O.FERIA)
	assert_eq(menu.pantalla, MenuPrincipal.PANTALLA_FERIA)
	assert_true(menu.etiqueta_cuenta_feria.visible)
	await wait_seconds(0.8)
	assert_eq(menu.pantalla, MenuPrincipal.PANTALLA_INICIO, "se cancela sola")


func test_los_textos_de_la_confirmacion_y_el_tiempo_estan_validados_en_la_ficha() -> void:
	var ficha := ConfiguracionFeria.por_defecto().duplicate() as ConfiguracionFeria
	assert_eq(ficha.validar(), PackedStringArray())
	ficha.textos = ficha.textos.duplicate()
	ficha.textos.erase("menu_confirmar_pregunta")
	assert_gt(ficha.validar().size(), 0, "falta el texto de la pregunta")
	ficha = ConfiguracionFeria.por_defecto().duplicate() as ConfiguracionFeria
	ficha.segundos_confirmar_entrada = -1.0
	assert_gt(ficha.validar().size(), 0, "el tiempo no puede ser negativo")


# --- Activa el modo igual que hoy ---------------------------------------------------------------

func test_la_opcion_del_menu_activa_el_modo_feria_y_deja_el_estado_guardado() -> void:
	var arranque := await _arranque()
	var portada := arranque.escena_actual as Portada
	portada.saltar_intro()
	portada.admite_ventanas = false
	portada.menu.admite_ventanas = false
	portada.menu.elegir(O.FERIA)
	assert_false(_estado.activo, "preguntar no activa")
	portada.menu.boton_si_feria.pressed.emit()
	await wait_until(func() -> bool: return arranque.destino == Arranque.DESTINO_FERIA, 10.0, 0.1)
	assert_eq(arranque.destino, Arranque.DESTINO_FERIA)
	assert_true(_estado.activo, "queda guardado: si la app se cierra, arranca directa en feria")
	assert_true(EstadoFeria.cargar(RUTA_ESTADO).activo, "y está en el fichero")
	var feria := arranque.escena_actual.get("feria") as ControladorFeria
	assert_true(feria.activo)
	assert_eq(feria.flujo.fase, FlujoFeria.ESPERA)


func test_decir_no_en_la_portada_no_cambia_de_escena() -> void:
	var arranque := await _arranque()
	var portada := arranque.escena_actual as Portada
	portada.saltar_intro()
	portada.menu.elegir(O.FERIA)
	portada.menu.boton_no_feria.pressed.emit()
	await wait_seconds(0.3)
	assert_true(arranque.escena_actual is Portada)
	assert_false(_estado.activo)


# --- Las otras vías siguen ----------------------------------------------------------------------

func test_la_combinacion_de_la_portada_son_los_tres_botones_de_data_y_se_completa_al_mantenerlos() -> void:
	var arranque := await _arranque()
	var ficha := arranque.configuracion_feria
	var vr := arranque._entrada_feria_vr
	assert_eq(vr.botones, ficha.combinacion_salida_vr)
	assert_eq(vr.segundos, ficha.segundos_salida)
	var apretados := {}
	for boton in vr.botones:
		apretados[boton] = true
	var completada := false
	for i in int(ficha.segundos_salida / 0.1) + 2:
		completada = vr.actualizar(apretados, 0.1) or completada
	assert_true(completada, "dos grips + menú izquierdo el tiempo pedido entran en feria")
	var dos := apretados.duplicate()
	dos["izquierda:menu_button"] = false
	vr.reiniciar()
	for i in 200:
		assert_false(vr.actualizar(dos, 0.1), "con un botón suelto no")


func test_la_tecla_de_la_portada_sigue_entrando_en_feria() -> void:
	var arranque := await _arranque()
	arranque._entrada_feria_pc.segundos = 0.3
	var evento := InputEventKey.new()
	evento.keycode = OS.find_keycode_from_string(arranque.configuracion_feria.tecla_salida_escritorio)
	evento.physical_keycode = evento.keycode
	evento.pressed = true
	Input.parse_input_event(evento)
	Input.flush_buffered_events()
	await wait_until(func() -> bool: return arranque.destino == Arranque.DESTINO_FERIA, 10.0, 0.1)
	evento.pressed = false
	Input.parse_input_event(evento)
	Input.flush_buffered_events()
	assert_eq(arranque.destino, Arranque.DESTINO_FERIA)
	assert_true(_estado.activo)


func test_la_salida_del_modo_feria_sigue_siendo_la_combinacion_y_f9() -> void:
	_estado.establecer_activo(true)
	var arranque := await _arranque()
	await wait_until(func() -> bool: return arranque.destino == Arranque.DESTINO_FERIA, 10.0, 0.1)
	var feria := arranque.escena_actual.get("feria") as ControladorFeria
	var ficha := arranque.configuracion_feria
	assert_eq(feria.combinacion_vr.botones, PackedStringArray(["izquierda:grip_click", "derecha:grip_click", "izquierda:menu_button"]))
	assert_eq(feria.combinacion_vr.segundos, 5.0)
	assert_eq(feria.combinacion_pc.botones, PackedStringArray(["tecla:F9"]))
	assert_eq(ficha.tecla_salida_escritorio, "F9")
	feria.combinacion_pc.segundos = 0.3
	var evento := InputEventKey.new()
	evento.keycode = KEY_F9
	evento.physical_keycode = KEY_F9
	evento.pressed = true
	Input.parse_input_event(evento)
	Input.flush_buffered_events()
	await wait_until(func() -> bool: return arranque.destino == Arranque.DESTINO_PORTADA, 10.0, 0.1)
	evento.pressed = false
	Input.parse_input_event(evento)
	Input.flush_buffered_events()
	assert_eq(arranque.destino, Arranque.DESTINO_PORTADA, "F9 mantenida vuelve a la portada")
	assert_false(_estado.activo, "y ya no arranca en feria")


func test_el_boton_del_panel_del_profesor_sigue_pidiendo_el_modo_feria() -> void:
	var panel := PanelProfesor.new()
	add_child_autofree(panel)
	await wait_physics_frames(2)
	watch_signals(EventBus)
	panel.alternar_feria()
	assert_signal_emitted_with_parameters(EventBus, "feria_pedida", [true])
