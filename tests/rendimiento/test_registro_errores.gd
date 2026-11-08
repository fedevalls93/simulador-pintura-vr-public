extends GutTest
## Registro de errores (core/rendimiento/registro_errores.gd): cuenta los errores
## distintos y calla los que se repiten en cada frame para que no llenen logcat.
## El "motor" es falso: se apunta qué pide el registro (escribir o callar) en vez de
## tocar Engine.print_error_messages, y los errores se meten con registrar().

const TEXTO_MULTIVISTA := "Layers of our texture doesn't match view count for this framebuffer"

var _registro: RegistroErrores
## Últimas órdenes al motor: true = escribir errores, false = callar.
var _ordenes: Array[bool] = []
var _ahora_ms: int = 0


func before_each() -> void:
	_ordenes.clear()
	_ahora_ms = 1000
	_registro = RegistroErrores.new()
	_registro.umbral_repeticiones = 3
	_registro.ventana_repeticion_s = 2.0
	_registro.intervalo_muestreo_s = 30.0
	_registro.fijar_impresion_motor = func(si: bool) -> void: _ordenes.append(si)


## Un frame de 14 ms en el que salen esos errores (texto -> veces).
func _frame(errores: Dictionary = {}) -> void:
	_ahora_ms += 14
	for texto: String in errores:
		for i: int in int(errores[texto]):
			_registro.registrar("framebuffer_create_multipass", "rendering_device.cpp", 3682, texto,
				Logger.ERROR_TYPE_ERROR, _ahora_ms)
	_registro.procesar(_ahora_ms)


func test_cuenta_errores_distintos() -> void:
	assert_eq(_registro.resumen(), "errores: ninguno")
	watch_signals(_registro)
	_frame({"uno": 1, "dos": 1})
	_frame({"uno": 1})
	assert_eq(_registro.distintos(), 2)
	assert_eq(_registro.veces_que_contienen("uno"), 2)
	assert_signal_emit_count(_registro, "error_nuevo", 2, "cada error distinto se avisa una vez")
	assert_string_contains(_registro.resumen(), "2 distintos (vistos 3 veces)")


func test_el_mismo_texto_en_otro_sitio_es_otro_error() -> void:
	_registro.registrar("a", "x.cpp", 1, "fallo", Logger.ERROR_TYPE_ERROR, 0)
	_registro.registrar("a", "x.cpp", 2, "fallo", Logger.ERROR_TYPE_ERROR, 0)
	assert_eq(_registro.distintos(), 2)


func test_sin_silencio_activado_nunca_calla() -> void:
	_registro.silenciar_repetidos = false
	watch_signals(_registro)
	for i: int in 10:
		_frame({TEXTO_MULTIVISTA: 1})
	assert_signal_emit_count(_registro, "error_repetido", 1, "el repetido se avisa una sola vez")
	assert_false(_registro.silenciado())
	assert_eq(_ordenes, [] as Array[bool], "no toca lo que escribe el motor")


func test_un_error_en_cada_frame_se_calla_tras_avisarlo() -> void:
	_registro.silenciar_repetidos = true
	_frame({TEXTO_MULTIVISTA: 1})
	_frame({TEXTO_MULTIVISTA: 1})
	assert_false(_registro.silenciado(), "dos veces aún no es 'repetido'")
	_frame({TEXTO_MULTIVISTA: 1})
	assert_true(_registro.silenciado(), "a la tercera vez seguida, silencio")
	assert_eq(_ordenes, [false] as Array[bool])
	assert_string_contains(_registro.resumen(), "1 repetido en cada frame")
	assert_string_contains(_registro.resumen(), "consola en silencio")


func test_errores_sueltos_no_se_callan() -> void:
	_registro.silenciar_repetidos = true
	for i: int in 3:
		_frame({"error suelto": 1})
		_ahora_ms += 3000  # más separados que la ventana de 2 s
	assert_false(_registro.silenciado())


func test_muestreo_vuelve_a_callar_si_solo_sigue_el_mismo() -> void:
	_registro.silenciar_repetidos = true
	for i: int in 3:
		_frame({TEXTO_MULTIVISTA: 1})
	assert_true(_registro.silenciado())
	# En silencio Godot no avisa al registro: los frames llegan sin errores.
	_ahora_ms += 31000
	_frame()
	assert_false(_registro.silenciado(), "a los 30 s se escucha un frame")
	assert_eq(_ordenes.back(), true)
	_frame({TEXTO_MULTIVISTA: 1})
	assert_true(_registro.silenciado(), "solo ha salido el ya conocido: silencio otra vez")
	assert_eq(_ordenes, [false, true, false] as Array[bool])


func test_muestreo_deja_escribir_si_hay_un_error_nuevo() -> void:
	_registro.silenciar_repetidos = true
	for i: int in 3:
		_frame({TEXTO_MULTIVISTA: 1})
	_ahora_ms += 31000
	_frame()
	watch_signals(_registro)
	_frame({TEXTO_MULTIVISTA: 1, "otro error": 1})
	assert_false(_registro.silenciado(), "el error nuevo se queda escrito")
	assert_signal_emitted_with_parameters(_registro, "error_nuevo",
		["framebuffer_create_multipass|rendering_device.cpp:3682|otro error", "otro error"])


func test_muestreo_sin_errores_quita_el_silencio() -> void:
	_registro.silenciar_repetidos = true
	for i: int in 3:
		_frame({TEXTO_MULTIVISTA: 1})
	_ahora_ms += 31000
	_frame()
	_frame()
	assert_false(_registro.silenciado(), "el error ya no sale: se vuelve a escribir todo")
	_frame()
	assert_false(_registro.silenciado())


func test_el_error_del_boton_734_es_conocido_e_inofensivo() -> void:
	# Lo escribe el motor (core/input/input.cpp) cuando Android manda un botón propio de la
	# Pico como botón de gamepad: no cuenta como error y el resumen lo dice aparte.
	var texto := "Index (int)p_button = 734 is out of bounds ((int)JoyButton::MAX = 128)."
	_registro.registrar("joy_button", "core/input/input.cpp", 900, texto, Logger.ERROR_TYPE_ERROR, _ahora_ms)
	_frame()
	assert_eq(_registro.distintos(), 0, "no es un error del simulador")
	assert_string_contains(_registro.resumen(), "1 conocido e inofensivo")
	assert_eq(_registro.veces_que_contienen("JoyButton::MAX"), 1)
	assert_true(RegistroErrores.CONOCIDOS.has("JoyButton::MAX"))
	_frame({"otro error": 1})
	assert_eq(_registro.distintos(), 1, "los demás errores sí cuentan")


func test_restaurar_vuelve_a_escribir() -> void:
	_registro.silenciar_repetidos = true
	for i: int in 3:
		_frame({TEXTO_MULTIVISTA: 1})
	_registro.restaurar()
	assert_false(_registro.silenciado())
	assert_eq(_ordenes.back(), true)


func test_se_puede_registrar_desde_otros_hilos() -> void:
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		_registro.registrar("hilo", "x.cpp", i % 4, "error de hilo", Logger.ERROR_TYPE_ERROR, 0), 400)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	_registro.procesar(0)
	assert_eq(_registro.distintos(), 4)
	assert_eq(_registro.veces_que_contienen("error de hilo"), 400)


func test_el_autoload_lleva_el_registro_dado_de_alta() -> void:
	assert_not_null(Rendimiento.registro_errores)
	assert_false(Rendimiento.registro_errores.silenciar_repetidos,
		"sin pantalla (tests) nunca se calla nada: GUT tiene que ver los errores")
	assert_true(Engine.print_error_messages)
