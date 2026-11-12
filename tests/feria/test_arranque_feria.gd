extends GutTest
## El modo feria y la escena de arranque (portada/arranque.gd): si el modo estaba activo, la app
## arranca directamente en feria; se entra y se sale con EventBus.feria_pedida (el botón del panel
## del profesor) y, en la portada, con la combinación de botones mantenida. Y el panel del
## profesor y la vista de espectador (solo PC) con el modo feria.

const ESCENA_ARRANQUE := preload("res://portada/arranque.tscn")
const RUTA_HISTORIAL := "user://tests/historial_arranque_feria.json"
const RUTA_ESTADO := "user://tests/estado_arranque_feria.cfg"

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


func _arranque() -> Arranque:
	var arranque := ESCENA_ARRANQUE.instantiate() as Arranque
	arranque.configuracion = _configuracion
	arranque.ajustes = AjustesJugador.compartidos()
	arranque.estado_feria = _estado
	add_child_autofree(arranque)
	await wait_physics_frames(3)
	return arranque


func _feria_de(arranque: Arranque) -> ControladorFeria:
	return arranque.escena_actual.get("feria") as ControladorFeria


func test_sin_modo_feria_arranca_en_la_portada() -> void:
	var arranque := await _arranque()
	assert_true(arranque.escena_actual is Portada)
	assert_eq(arranque.destino, Arranque.DESTINO_PORTADA)


func test_si_el_modo_estaba_activo_arranca_directamente_en_feria() -> void:
	_estado.establecer_activo(true)
	var arranque := await _arranque()
	await wait_until(func() -> bool: return arranque.destino == Arranque.DESTINO_FERIA, 10.0, 0.1)
	assert_eq(arranque.destino, Arranque.DESTINO_FERIA, "se va solo a feria, sin tocar nada")
	assert_true(_feria_de(arranque).activo)
	assert_eq(_feria_de(arranque).flujo.fase, FlujoFeria.ESPERA)


func test_el_profesor_activa_y_sale_del_modo_feria() -> void:
	var arranque := await _arranque()
	EventBus.feria_pedida.emit(true)
	await wait_until(func() -> bool: return arranque.destino == Arranque.DESTINO_FERIA, 10.0, 0.1)
	assert_eq(arranque.destino, Arranque.DESTINO_FERIA)
	assert_true(_estado.activo, "queda guardado para el próximo arranque")
	assert_true(_feria_de(arranque).activo)
	EventBus.feria_pedida.emit(false)
	await wait_until(func() -> bool: return arranque.destino == Arranque.DESTINO_PORTADA, 10.0, 0.1)
	assert_eq(arranque.destino, Arranque.DESTINO_PORTADA)
	assert_false(_estado.activo, "y ya no arranca en feria")
	assert_false(GestorSesion.en_pausa(), "sin pausas colgadas")
	assert_true(GestorSesion.historial_activo)


func test_salir_con_la_combinacion_vuelve_a_la_portada() -> void:
	_estado.establecer_activo(true)
	var arranque := await _arranque()
	await wait_until(func() -> bool: return arranque.destino == Arranque.DESTINO_FERIA, 10.0, 0.1)
	_feria_de(arranque).salir()
	await wait_until(func() -> bool: return arranque.destino == Arranque.DESTINO_PORTADA, 10.0, 0.1)
	assert_eq(arranque.destino, Arranque.DESTINO_PORTADA)
	assert_false(_estado.activo)


func test_en_la_portada_la_combinacion_mantenida_entra_en_feria() -> void:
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


func test_en_la_portada_sin_mantener_la_combinacion_no_se_entra() -> void:
	var arranque := await _arranque()
	await wait_seconds(0.5)
	assert_true(arranque.escena_actual is Portada)
	assert_false(_estado.activo)


func test_el_boton_del_panel_del_profesor_pide_activar_o_salir() -> void:
	var panel := PanelProfesor.new()
	add_child_autofree(panel)
	await wait_physics_frames(2)
	watch_signals(EventBus)
	panel.alternar_feria()
	assert_signal_emitted_with_parameters(EventBus, "feria_pedida", [true])
	_estado.establecer_activo(true)
	panel.alternar_feria()
	assert_signal_emitted_with_parameters(EventBus, "feria_pedida", [false])
	panel.refrescar_boton_feria()
	assert_true(panel.boton_feria.text.contains("SALIR"), "con el modo activo, el botón dice cómo salir")


func test_la_vista_de_espectador_enseña_nota_y_mapa_en_feria() -> void:
	var vista := VistaEspectador.new()
	add_child_autofree(vista)
	await wait_physics_frames(2)
	assert_false(vista.resultado_feria_visible())
	var mapa := Image.create(8, 8, false, Image.FORMAT_RGB8)
	vista.mostrar_resultado_feria(87, mapa, true, "¡Nueva mejor nota del día!", 87)
	assert_true(vista.resultado_feria_visible(), "la nota en grande para el público")
	vista.ocultar_resultado_feria()
	assert_false(vista.resultado_feria_visible())
