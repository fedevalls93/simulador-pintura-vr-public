extends GutTest
## Lo que antes paraba las gafas al terminar una práctica ya no se hace en el hilo
## principal: la evaluación con su informe y el guardado del historial.
## Con datos de tamaño real (mapa de 256 × 128, 60 s de telemetría, historial de
## 1000 intentos) se mide lo que tarda el hilo principal en lanzarlos.
## Límite: 2 ms (presupuesto_tarea_ms de los presets), con margen ×2 para
## máquinas lentas. Los tiempos medidos salen en el registro de GUT y se copian
## en docs/rendimiento.md.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")
const CARPETA_INFORMES := "user://tests/informes_sin_tirones"
const RUTA_HISTORIAL := "user://tests/historial_sin_tirones.json"
const LIMITE_MS := 4.0

var _bus: Node
var _recibido: ResultadoEvaluacion = null


func before_all() -> void:
	_bus = get_tree().root.get_node("EventBus")


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	_borrar(ProjectSettings.globalize_path(CARPETA_INFORMES))


func _al_recibir(resultado: ResultadoEvaluacion) -> void:
	_recibido = resultado


## Sesión de 60 s a 90 Hz pasando en zigzag por un panel de 1 × 0,5 m.
func _sesion_larga() -> Array[TelemetriaPistola]:
	var muestras: Array[TelemetriaPistola] = []
	for k in 90 * 60:
		var t := k / 90.0
		var x := fmod(t * 0.45, 1.4) - 0.2
		var y := fmod(0.05 + 0.1 * floorf(t * 0.45 / 1.4), 0.5)
		muestras.append(Fabrica.muestra(t, x, y, 0.17, Vector3(0.45, 0.0, 0.0), true))
	return muestras


func _mapa_grande() -> MapaEspesor:
	var mapa := MapaEspesor.crear(256, 128, Vector2(1.0, 0.5), 0.5)
	mapa.configurar_plano(Vector3(0.0, 0.5, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, -0.5, 0.0))
	for i in mapa.humedo_um.size():
		mapa.humedo_um[i] = 40.0 + 10.0 * sin(i * 0.01)
	return mapa


func test_evaluacion_e_informe_no_paran_el_frame() -> void:
	var registro := RegistroSesion.new()
	add_child_autofree(registro)
	registro.alumno = "Prueba Rendimiento"
	var pieza := Fabrica.pieza()
	var criterios := Fabrica.criterios()
	criterios.carpeta_informes = CARPETA_INFORMES
	_bus.connect(&"evaluacion_lista", _al_recibir)
	_bus.emit_signal(&"sesion_iniciada", "rendimiento", pieza, Fabrica.producto(), Fabrica.pistola())
	registro.datos_sesion().criterios = criterios
	for m in _sesion_larga():
		_bus.emit_signal(&"telemetria_pistola_actualizada", m)
	_bus.emit_signal(&"sesion_terminada", "rendimiento", &"completada")

	var mapa := _mapa_grande()
	var inicio := Time.get_ticks_usec()
	_bus.emit_signal(&"mapa_espesor_listo", "rendimiento", mapa)
	var ms_principal := (Time.get_ticks_usec() - inicio) / 1000.0
	gut.p("Evaluación + informe: %.2f ms en el hilo principal." % ms_principal)
	assert_lt(ms_principal, LIMITE_MS, "lanzar la evaluación no puede parar el frame (%.2f ms)" % ms_principal)
	assert_null(_recibido, "el resultado aún no ha llegado: se calcula en otro hilo")

	await wait_until(func() -> bool: return _recibido != null, 30.0)
	_bus.disconnect(&"evaluacion_lista", _al_recibir)
	assert_not_null(_recibido, "la evaluación acaba y publica el resultado")
	if _recibido == null:
		return
	var duracion_hilo := float(Rendimiento.estadisticas().get("evaluación (hilo)", {}).get("max_ms", 0.0))
	gut.p("Evaluación + informe en su hilo: %.1f ms (antes, un tirón de esa duración)." % duracion_hilo)
	assert_true(_recibido.rutas_informe.has("json") and FileAccess.file_exists(_recibido.rutas_informe["json"]),
			"el informe se ha guardado desde el hilo")


func test_guardar_un_historial_grande_no_para_el_frame() -> void:
	var config := ConfiguracionSesion.new()
	config.id = "prueba"
	config.pistola_id = "hvlp_gravedad_1_3"
	config.segundos_max_espera_evaluacion = 2.0
	config.altura_soporte_min_m = 0.8
	config.altura_soporte_max_m = 1.7
	config.altura_soporte_defecto_m = 1.2
	config.paso_altura_m = 0.05
	config.ruta_historial = RUTA_HISTORIAL
	config.max_intentos_historial = 1000
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	var gestor: Node = autofree(load("res://core/gestor_sesion.gd").new())
	gestor.inicializar(config)
	for k in 999:
		gestor.historial.append({"id_sesion": "s%d" % k, "fecha_iso": "2026-11-04T10:15:30", "alumno": "Alumno %d" % (k % 30),
			"pieza_id": "panel_plano", "pieza_nombre": "Panel plano", "producto_id": "imprimacion_epoxi",
			"producto_nombre": "Imprimación epoxi", "modo": "aprendizaje", "estado": "evaluado", "duracion_s": 45.3,
			"nota": 7.25, "nota_maxima": 10.0, "porcentaje_en_tolerancia": 65.2, "espesor_medio_um": 21.3,
			"eficiencia_transferencia": 0.62, "defectos": 3, "informe": "user://informes/x/intento_001.json"})
	gestor.establecer_alumno("María López")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	assert_true(gestor.iniciar_sesion())
	gestor.avanzar(gestor.configuracion.segundos_cuenta_atras + 0.01)
	gestor.avanzar(5.0)
	assert_true(gestor.terminar_sesion())
	var resultado := ResultadoEvaluacion.new()
	resultado.id_sesion = gestor.id_sesion
	resultado.nota = 6.0
	resultado.nota_maxima = 10.0
	var inicio := Time.get_ticks_usec()
	EventBus.evaluacion_lista.emit(resultado)
	var ms_principal := (Time.get_ticks_usec() - inicio) / 1000.0
	gut.p("Registrar el resultado con 1000 intentos en el historial: %.2f ms en el hilo principal." % ms_principal)
	assert_lt(ms_principal, LIMITE_MS, "registrar el resultado no puede parar el frame (%.2f ms)" % ms_principal)
	gestor.esperar_guardados()
	var guardado: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA_HISTORIAL))
	assert_true(guardado is Array and (guardado as Array).size() == 1000, "el historial completo está en el disco")


func _borrar(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for sub in dir.get_directories():
		_borrar(ruta.path_join(sub))
	for fichero in dir.get_files():
		dir.remove(fichero)
	DirAccess.remove_absolute(ruta)
