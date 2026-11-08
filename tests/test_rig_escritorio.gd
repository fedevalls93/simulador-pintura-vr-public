extends GutTest
## El rig (xr/rig.tscn) sin gafas arranca en modo escritorio, sujeta la
## herramienta, simula el gatillo con el clic y reenvía los ajustes.
## Los tests se lanzan con --xr-mode off, así que nunca hay gafas.

const ESCENA := preload("res://xr/rig.tscn")

var _rig: RigAlumno
var _escritorio: ControlEscritorio


func before_each() -> void:
	_rig = ESCENA.instantiate() as RigAlumno
	add_child_autofree(_rig)
	_escritorio = _rig.get_node("Escritorio") as ControlEscritorio
	# Los tests avanzan el tiempo a mano.
	_escritorio.set_physics_process(false)


func _clic(pulsado: bool, mayusculas: bool = false) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = pulsado
	evento.shift_pressed = mayusculas
	_escritorio._unhandled_input(evento)


func _tecla(codigo: Key) -> void:
	var evento := InputEventKey.new()
	evento.physical_keycode = codigo
	evento.pressed = true
	_escritorio._unhandled_input(evento)


func test_sin_gafas_arranca_en_escritorio() -> void:
	assert_false(_rig.es_vr())
	assert_true(_escritorio.esta_activo())
	assert_eq(_rig.obtener_anclaje_herramienta(), _escritorio.obtener_anclaje_herramienta())


func test_sujeta_la_herramienta_en_el_anclaje() -> void:
	var herramienta := Node3D.new()
	add_child_autofree(herramienta)
	herramienta.position = Vector3(5, 5, 5)
	_rig.sujetar_herramienta(herramienta)
	assert_eq(herramienta.get_parent(), _rig.obtener_anclaje_herramienta())
	assert_eq(herramienta.transform, Transform3D.IDENTITY)


func test_cambiar_de_mano_en_escritorio_no_mueve_la_herramienta() -> void:
	var herramienta := Node3D.new()
	add_child_autofree(herramienta)
	_rig.sujetar_herramienta(herramienta)
	_rig.establecer_mano_pistola(RigAlumno.MANO_IZQUIERDA)
	assert_eq(_rig.obtener_mano_pistola(), "izquierda")
	assert_eq(herramienta.get_parent(), _escritorio.obtener_anclaje_herramienta())


func test_clic_aprieta_el_gatillo_con_rampa() -> void:
	assert_eq(_rig.obtener_apertura_gatillo(), 0.0)
	_clic(true)
	_escritorio._physics_process(_escritorio.tiempo_subida_gatillo_s * 0.5)
	assert_almost_eq(_rig.obtener_apertura_gatillo(), 0.5, 0.0001, "a mitad de la rampa")
	_escritorio._physics_process(_escritorio.tiempo_subida_gatillo_s)
	assert_eq(_rig.obtener_apertura_gatillo(), 1.0)
	_clic(false)
	_escritorio._physics_process(_escritorio.tiempo_bajada_gatillo_s)
	assert_eq(_rig.obtener_apertura_gatillo(), 0.0)


func test_mayusculas_y_clic_es_medio_gatillo() -> void:
	_clic(true, true)
	_escritorio._physics_process(10.0)
	assert_almost_eq(_rig.obtener_apertura_gatillo(), _escritorio.apertura_medio_gatillo, 0.0001)


func test_teclas_de_ajuste_salen_por_el_rig() -> void:
	watch_signals(_rig)
	_tecla(KEY_1)
	assert_signal_emitted_with_parameters(_rig, "ajuste_pedido", [&"caudal", -1])
	_tecla(KEY_4)
	assert_signal_emitted_with_parameters(_rig, "ajuste_pedido", [&"abanico", 1])
	_tecla(KEY_C)
	assert_signal_emitted_with_parameters(_rig, "accion_pedida", [&"ayudas"])
	_tecla(KEY_ESCAPE)
	assert_signal_emitted_with_parameters(_rig, "accion_pedida", [&"pausa"])
	_tecla(KEY_TAB)
	assert_signal_emitted_with_parameters(_rig, "accion_pedida", [&"menu_mano"])
	_tecla(KEY_6)
	assert_signal_emitted_with_parameters(_rig, "ajuste_pedido", [&"presion", 1])


func test_rueda_pulsada_coge_y_suelta_panel() -> void:
	watch_signals(_rig)
	var boton := InputEventMouseButton.new()
	boton.button_index = MOUSE_BUTTON_MIDDLE
	boton.pressed = true
	_escritorio._unhandled_input(boton)
	assert_signal_emitted_with_parameters(_rig, "accion_pedida", [&"coger_panel"])
	boton.pressed = false
	_escritorio._unhandled_input(boton)
	assert_signal_emitted_with_parameters(_rig, "accion_soltada", [&"coger_panel"])


func test_ctrl_y_clic_es_solo_aire() -> void:
	_rig.establecer_apertura_solo_aire(0.15)
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = true
	evento.ctrl_pressed = true
	_escritorio._unhandled_input(evento)
	_escritorio._physics_process(10.0)
	assert_almost_eq(_rig.obtener_apertura_gatillo(), 0.15, 0.0001)


func test_rueda_cambia_la_distancia_dentro_de_limites() -> void:
	var inicial := _escritorio.distancia_herramienta_m
	var rueda := InputEventMouseButton.new()
	rueda.button_index = MOUSE_BUTTON_WHEEL_UP
	rueda.pressed = true
	_escritorio._unhandled_input(rueda)
	assert_almost_eq(_escritorio.distancia_herramienta_m, inicial + _escritorio.paso_rueda_m, 0.0001)
	for i in 500:
		_escritorio._unhandled_input(rueda)
	assert_eq(_escritorio.distancia_herramienta_m, _escritorio.distancia_maxima_m)


func test_vibrar_sin_gafas_no_falla() -> void:
	_rig.vibrar(0.5)
	assert_false(_rig.es_vr())


func test_sin_gafas_no_se_ven_los_marcadores_de_las_manos() -> void:
	for mano in ["ManoDerecha", "ManoIzquierda"]:
		var marcador := _rig.get_node("OrigenXR/%s/Marcador" % mano) as Node3D
		assert_false(marcador.visible, "%s: sin gafas la bolita se quedaría en el suelo" % mano)
