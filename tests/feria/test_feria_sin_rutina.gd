extends GutTest
## El modo feria sigue arrancando EXACTAMENTE como antes de la rutina de preparación (fase 3d, PR 3d-1): no pide la rutina, no hay
## mesa, el depósito de la pistola no tiene límite, se pinta con la viscosidad de la ficha y el informe dice que no se pidió.
## (El flujo completo de la feria lo cubre test_modo_feria_escena.gd, que no ha cambiado.)

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_feria_sin_rutina.json"
const CARPETA_RECUPERACION := "user://tests/recuperacion_feria_sin_rutina"
const RUTA_ESTADO := "user://tests/estado_feria_sin_rutina.cfg"

var _vista: SubViewport
var _principal: Node3D
var _estado: EstadoFeria
var _ajustes_originales: AjustesJugador
var _aplicadas: Array[EstadoRutina] = []


func before_all() -> void:
	# La configuración de verdad: con la rutina ACTIVADA (data/sesion/por_defecto.tres), para comprobar que la feria no la pide.
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	EstadoFeria.establecer_compartido(null)
	AjustesJugador.establecer_compartidos(null)
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_ESTADO)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	GestorSesion.historial_activo = true
	DirAccess.remove_absolute(RUTA_ESTADO)
	_ajustes_originales = AjustesJugador.new(ConfiguracionJugador.por_defecto(), "")
	AjustesJugador.establecer_compartidos(_ajustes_originales)
	_estado = EstadoFeria.cargar(RUTA_ESTADO)
	_estado.establecer_activo(true)
	EstadoFeria.establecer_compartido(EstadoFeria.cargar(RUTA_ESTADO))
	_estado = EstadoFeria.compartido()
	_aplicadas = []
	EventBus.rutina_aplicada.connect(_guardar)
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	(_principal.get_node("InterfazSesion") as InterfazSesion).mostrar_panel_profesor = false
	_vista.add_child(_principal)
	await wait_physics_frames(3)


func after_each() -> void:
	if EventBus.rutina_aplicada.is_connected(_guardar):
		EventBus.rutina_aplicada.disconnect(_guardar)
	if is_instance_valid(_principal):
		_principal.queue_free()
		await wait_physics_frames(2)
	_principal = null
	GestorSesion.historial_activo = true


func _guardar(estado: EstadoRutina) -> void:
	_aplicadas.append(estado)


func test_la_rutina_esta_activada_pero_la_feria_no_la_pide() -> void:
	assert_true(GestorSesion.rutina_activa(), "la rutina está activada en data/sesion/")
	var feria := _principal.get("feria") as ControladorFeria
	assert_true(feria.activo)
	assert_true(GestorSesion.en_feria)
	assert_false(GestorSesion.rutina_pedida(), "el modo feria no pide la rutina")
	assert_false(GestorSesion.mesa_visible())


func test_el_reto_de_la_feria_arranca_con_el_equipo_de_la_ficha_sin_mesa_y_sin_limite_de_pintura() -> void:
	var feria := _principal.get("feria") as ControladorFeria
	feria.pantallas.disparo_pedido.emit()
	(feria.pantallas.botones["derecha"] as Button).pressed.emit()
	(feria.pantallas.botones["saltar"] as Button).pressed.emit()
	assert_eq(feria.flujo.fase, FlujoFeria.RETO)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	# La rutina de cada práctica de la feria: no pedida.
	assert_gt(_aplicadas.size(), 0)
	for estado in _aplicadas:
		assert_false(estado.pedida, "la feria no pide la rutina")
	# El producto es el de la ficha, tal cual (la viscosidad de la ficha, sin mezcla del alumno).
	assert_eq(GestorSesion.producto_de_sesion().viscosidad_ford4_s, Fichas.producto("acabado_poliuretano").viscosidad_ford4_s)
	assert_eq(GestorSesion.producto_de_sesion().id, "acabado_poliuretano")
	# La pistola no tiene límite de pintura y no está colgada.
	var pistola := _principal.get("pistola") as Pistola
	assert_lt(pistola.deposito_ml(), 0.0, "sin límite de depósito")
	assert_false(pistola.esta_colgada())
	# La mesa no existe a la vista: ni abierta ni dibujada.
	var rutina := _principal.get("rutina") as ControladorRutina
	assert_false(rutina.abierta)
	assert_eq(CosteEscena.contar(rutina).mallas, 0)
	assert_false(GestorSesion.puede_rellenar(), "sin «Rellenar» en la feria")


func test_el_informe_de_la_feria_dice_que_la_rutina_no_se_pidio() -> void:
	var feria := _principal.get("feria") as ControladorFeria
	feria.pantallas.disparo_pedido.emit()
	(feria.pantallas.botones["derecha"] as Button).pressed.emit()
	(feria.pantallas.botones["saltar"] as Button).pressed.emit()
	var estado := GestorSesion.estado_rutina_actual()
	assert_false(estado.pedida)
	assert_eq(estado.a_diccionario()["pedida"], false)
	assert_eq(estado.lineas_informe().size(), 0, "sin apartado «Antes de pintar»")
