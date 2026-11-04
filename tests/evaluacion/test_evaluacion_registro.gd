extends GutTest
## RegistroSesion escucha EventBus, acumula la sesión y publica el resultado.
## También comprueba que la ficha data/criterios_evaluacion.tres es coherente.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")

var _bus: Node
var _registro: RegistroSesion
var _recibido: ResultadoEvaluacion = null


func before_each() -> void:
	_bus = get_tree().root.get_node("EventBus")
	_registro = RegistroSesion.new()
	_registro.exportar_informe = false
	add_child_autofree(_registro)
	_recibido = null
	_bus.connect(&"evaluacion_lista", _al_recibir)


func after_each() -> void:
	_bus.disconnect(&"evaluacion_lista", _al_recibir)


func _al_recibir(resultado: ResultadoEvaluacion) -> void:
	_recibido = resultado


func _jugar_sesion(motivo: StringName) -> Array[TelemetriaPistola]:
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas())
	_bus.emit_signal(&"sesion_iniciada", "s1", Fabrica.pieza(), Fabrica.producto(), Fabrica.pistola())
	for m in muestras:
		_bus.emit_signal(&"telemetria_pistola_actualizada", m)
		if m.gatillo_pulsado:
			_bus.emit_signal(&"pintura_aplicada", m, 0.01, 0.0065)
	_bus.emit_signal(&"sesion_terminada", "s1", motivo)
	# Después de terminar no se graba nada más.
	_bus.emit_signal(&"telemetria_pistola_actualizada", muestras[0])
	return muestras


func test_acumula_la_sesion() -> void:
	var muestras := _jugar_sesion(&"completada")
	var datos := _registro.datos_sesion()
	assert_not_null(datos)
	assert_false(_registro.esta_grabando())
	assert_eq(datos.muestras.size(), muestras.size())
	assert_not_same(datos.muestras[0], muestras[0], "guarda copias de la telemetría")
	assert_not_null(datos.criterios, "carga los criterios de la pieza desde data/")
	var pulsadas := 0
	for m in muestras:
		pulsadas += 1 if m.gatillo_pulsado else 0
	assert_almost_eq(datos.volumen_emitido_ml, 0.01 * pulsadas, 0.0001)


func test_evalua_y_publica_en_el_bus() -> void:
	_jugar_sesion(&"completada")
	_registro.alumno = "Alumno de Prueba"
	var resultado := _registro.evaluar(Fabrica.mapa_uniforme(20.0), Fabrica.config())
	assert_not_null(resultado)
	assert_same(_recibido, resultado, "debe emitir EventBus.evaluacion_lista")
	assert_eq(resultado.alumno, "Alumno de Prueba")
	assert_eq(resultado.id_sesion, "s1")


func test_sesion_cancelada_no_se_evalua() -> void:
	_jugar_sesion(&"cancelada")
	assert_null(_registro.evaluar(Fabrica.mapa_uniforme(20.0), Fabrica.config()))
	assert_null(_recibido)


func test_ficha_de_configuracion_es_coherente() -> void:
	var config := ConfiguracionEvaluacion.cargar_por_defecto()
	assert_not_null(config, "data/criterios_evaluacion.tres debe cargar")
	if config == null:
		return
	assert_eq(config.id, "criterios_evaluacion", "el id debe coincidir con el nombre del fichero")
	var errores := config.validar()
	assert_true(errores.is_empty(), " ".join(errores))
	var criterios := Fichas.criterios("por_defecto")
	if criterios != null:
		assert_true(config.umbral_excelente <= criterios.nota_maxima, "los niveles deben caber en la nota máxima")
		assert_true(config.nota_tope_zona_critica <= criterios.nota_maxima)


func test_configuracion_vacia_no_valida() -> void:
	assert_false(ConfiguracionEvaluacion.new().validar().is_empty())
