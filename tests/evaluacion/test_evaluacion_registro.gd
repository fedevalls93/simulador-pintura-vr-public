extends GutTest
## RegistroSesion escucha EventBus, acumula la sesión, evalúa al llegar el mapa
## de paint/ y publica el resultado.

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
	assert_eq(datos.grabacion.tamano(), muestras.size(), "graba todas las muestras (por columnas)")
	assert_true(datos.muestras.is_empty(), "sin crear un objeto por muestra mientras se pinta")
	assert_almost_eq(datos.grabacion.muestra(5).tiempo_s, muestras[5].tiempo_s, 1e-6)
	assert_eq(datos.con_muestras().muestras.size(), muestras.size(), "la evaluación las reconstruye")
	assert_not_null(datos.criterios, "carga los criterios de la pieza desde data/")
	var pulsadas := 0
	for m in muestras:
		pulsadas += 1 if m.gatillo_pulsado else 0
	assert_almost_eq(datos.volumen_emitido_ml, 0.01 * pulsadas, 0.0001)


func test_la_velocidad_correcta_se_calcula_al_evaluar_con_el_equipo_usado() -> void:
	_jugar_sesion(&"completada")
	var datos := _registro.datos_sesion()
	var criterios_gestor := GestorSesion.criterios_practica(Fabrica.pieza())
	assert_ne(datos.criterios, criterios_gestor, "una copia: la práctica en curso puede cambiar mientras se evalúa en otro hilo")
	assert_eq(datos.criterios.velocidad_correcta_m_s, 0.0, "sin velocidad correcta: la calcula la evaluación")
	var resultado := _registro.evaluar(Fabrica.mapa_uniforme(20.0))
	assert_gt(resultado.velocidad_correcta_m_s, 0.0)
	assert_eq(datos.criterios.velocidad_correcta_m_s, 0.0, "la copia de la sesión no se toca")


func test_evalua_y_publica_en_el_bus() -> void:
	_jugar_sesion(&"completada")
	_registro.alumno = "Alumno de Prueba"
	var resultado := _registro.evaluar(Fabrica.mapa_uniforme(20.0))
	assert_not_null(resultado)
	assert_same(_recibido, resultado, "debe emitir EventBus.evaluacion_lista")
	assert_eq(resultado.alumno, "Alumno de Prueba")
	assert_eq(resultado.id_sesion, "s1")


func test_el_resultado_lleva_el_modo_de_la_practica() -> void:
	var modo_antes: StringName = GestorSesion.modo
	GestorSesion.modo = GestorSesion.MODO_EXAMEN
	_jugar_sesion(&"completada")
	# Cambiar de modo en el menú después no cambia el de la práctica ya hecha.
	GestorSesion.modo = GestorSesion.MODO_APRENDIZAJE
	var resultado := _registro.evaluar(Fabrica.mapa_uniforme(20.0))
	GestorSesion.modo = modo_antes
	assert_eq(resultado.modo, "examen")


func test_sesion_cancelada_no_se_evalua() -> void:
	_jugar_sesion(&"cancelada")
	assert_null(_registro.evaluar(Fabrica.mapa_uniforme(20.0)))
	assert_null(_recibido)


func test_evalua_sola_al_llegar_el_mapa_de_paint() -> void:
	_jugar_sesion(&"completada")
	_registro.alumno = "Alumno de Prueba"
	_bus.emit_signal(&"mapa_espesor_listo", "otra_sesion", Fabrica.mapa_uniforme(20.0))
	assert_eq(TareaSegundoPlano.pendientes(), 0, "el mapa de otra sesión no se evalúa")
	_bus.emit_signal(&"mapa_espesor_listo", "s1", Fabrica.mapa_uniforme(20.0))
	# Se evalúa en otro hilo: el resultado llega en un frame posterior.
	assert_null(_recibido, "no bloquea: el resultado llega después")
	await wait_until(func() -> bool: return _recibido != null, 10.0)
	assert_not_null(_recibido, "evalúa con el mapa de su sesión y publica el resultado")
	if _recibido != null:
		assert_eq(_recibido.id_sesion, "s1")


func test_evaluar_en_el_hilo_principal_si_se_pide() -> void:
	_registro.evaluar_en_segundo_plano = false
	_jugar_sesion(&"completada")
	_bus.emit_signal(&"mapa_espesor_listo", "s1", Fabrica.mapa_uniforme(20.0))
	assert_not_null(_recibido, "con evaluar_en_segundo_plano = false evalúa al momento")


func test_guarda_el_informe_y_anota_sus_rutas() -> void:
	_registro.exportar_informe = true
	_jugar_sesion(&"completada")
	_registro.alumno = "Alumno de Prueba"
	var resultado := _registro.evaluar(Fabrica.mapa_uniforme(20.0))
	assert_not_null(resultado)
	if resultado == null:
		return
	assert_true(resultado.rutas_informe.has("json"), "el resultado dice dónde está el informe")
	assert_true(FileAccess.file_exists(resultado.rutas_informe["json"]))
	assert_true(FileAccess.file_exists(resultado.rutas_informe["png"]))
	_borrar(ProjectSettings.globalize_path(String(resultado.rutas_informe["json"]).get_base_dir()))


func _borrar(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for fichero in dir.get_files():
		dir.remove(fichero)
	DirAccess.remove_absolute(ruta)
