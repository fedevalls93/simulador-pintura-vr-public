extends GutTest
## El sonido montado en la escena principal (core/principal.tscn) con los módulos
## de verdad: el nodo Audio sigue a la boquilla de la pistola real, suena el aire
## al apretar el gatillo con el ratón y los botones del menú 3D hacen clic.
## La escena va dentro de un SubViewport propio, como en test_escena_principal.gd.

const ESCENA := preload("res://core/principal.tscn")

const RUTA_HISTORIAL := "user://tests/historial_audio_escena.json"
const CARPETA_RECUPERACION := "user://tests/recuperacion_audio_escena"

var _vista: SubViewport
var _principal: Node3D


## Historial y recuperación de prueba: este test no debe tocar los ficheros reales.
func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	# Este test pinta y evalúa de punta a punta: sin la mesa de preparación (con ella, el depósito de la pistola empezaría vacío si no se mezcla).
	config.rutina_fisica_activa = false
	config.ruta_historial = RUTA_HISTORIAL
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	GestorSesion.inicializar(config)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(2)


func after_each() -> void:
	GestorSesion.restablecer()


func _audio() -> AudioCabina:
	return _principal.get_node_or_null("Audio") as AudioCabina


func _clic(posicion: Vector2, pulsado: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = pulsado
	evento.position = posicion
	evento.global_position = posicion
	_vista.push_input(evento)


func _mover_raton(posicion: Vector2) -> void:
	var evento := InputEventMouseMotion.new()
	evento.position = posicion
	evento.global_position = posicion
	_vista.push_input(evento)


func test_esta_montado_y_sigue_a_la_boquilla() -> void:
	var audio := _audio()
	assert_not_null(audio, "la escena principal tiene un nodo Audio (AudioCabina)")
	if audio == null:
		return
	await wait_until(audio.sonidos_listos, 10.0)
	assert_true(audio.sonidos_listos())
	await wait_physics_frames(2)
	var pistola := _principal.get("pistola") as Pistola
	var t := pistola.obtener_ultima_telemetria()
	var aire := audio.obtener_reproductor(GeneradorSonidos.AIRE) as AudioStreamPlayer3D
	assert_almost_eq(aire.global_position, t.posicion_boquilla_m, Vector3.ONE * 0.0001,
			"el siseo sale de la boquilla (por la telemetría del EventBus)")
	assert_true(audio.sonando(GeneradorSonidos.EXTRACCION), "la extracción de fondo")


func test_el_gatillo_con_el_raton_hace_sonar_la_pistola() -> void:
	var audio := _audio()
	await wait_until(audio.sonidos_listos, 10.0)
	assert_false(audio.sonando(GeneradorSonidos.AIRE), "gatillo suelto: la pistola no suena")
	# Clic lejos del panel del menú: aprieta el gatillo (con rampa, como uno real).
	var fuera := Vector2(_vista.size.x * 0.75, 40.0)
	_mover_raton(fuera)
	_clic(fuera, true)
	await wait_physics_frames(45)
	assert_true(audio.sonando(GeneradorSonidos.AIRE), "sale aire")
	assert_true(audio.sonando(GeneradorSonidos.PINTURA), "y pintura")
	_clic(fuera, false)
	await wait_physics_frames(120)
	assert_false(audio.sonando(GeneradorSonidos.AIRE), "al soltar se apaga")
	assert_false(audio.sonando(GeneradorSonidos.PINTURA))


func test_los_botones_del_menu_3d_hacen_clic() -> void:
	var audio := _audio()
	await wait_until(audio.sonidos_listos, 10.0)
	var interfaz := _principal.get("interfaz") as InterfazSesion
	var asistente := interfaz.menu.pantalla_actual as AsistentePasos
	assert_not_null(asistente, "el menú empieza con el asistente de la práctica")
	if asistente == null:
		return
	asistente.paso_actual.call(&"mostrar", &"teclado")
	(asistente.paso_actual.get(&"campo") as LineEdit).text_changed.emit("Prueba Audio")
	watch_signals(audio)
	asistente.boton_aceptar.pressed.emit()
	assert_signal_emit_count(audio, "clic_reproducido", 1, "el botón del panel 3D suena")
