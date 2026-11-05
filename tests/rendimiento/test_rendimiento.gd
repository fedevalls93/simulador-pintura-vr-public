extends GutTest
## Autoload Rendimiento: presupuesto de frame, detección de tirones con su
## contexto, estadísticas por sección y foto de memoria (con una copia propia,
## sin tocar el autoload).

var _r: Node


func before_each() -> void:
	_r = autofree(load("res://core/rendimiento/rendimiento.gd").new())
	_r.avisar_en_consola = false
	_r.frecuencia_objetivo_hz = 90.0
	_r.factor_tiron = 1.5
	_r.reiniciar_contadores()


func test_presupuesto_y_umbral_desde_el_preset() -> void:
	_r.configurar(Calidad.cargar_preset(Calidad.PRESET_PC))
	assert_almost_eq(_r.presupuesto_frame_ms(), 1000.0 / 90.0, 0.01, "PC: 90 Hz")
	assert_almost_eq(_r.umbral_tiron_ms(), 1.5 * 1000.0 / 90.0, 0.01)
	_r.configurar(Calidad.cargar_preset(Calidad.PRESET_PICO))
	assert_almost_eq(_r.presupuesto_frame_ms(), 1000.0 / 72.0, 0.01, "Pico: 72 Hz")


func test_detecta_tirones_y_su_contexto() -> void:
	assert_false(_r.registrar_frame(11.0), "un frame normal no es tirón")
	assert_false(_r.registrar_frame(16.0), "por debajo de 1,5 × 11,1 ms tampoco")
	_r.anotar_ms("evaluación", 40.0)
	assert_true(_r.registrar_frame(45.0), "45 ms a 90 Hz es un tirón")
	assert_eq(_r.tirones_totales, 1)
	var tiron: Dictionary = _r.tirones[0]
	assert_eq(tiron["secciones"], ["evaluación"], "dice qué sistema trabajó en ese frame")
	assert_almost_eq(_r.peor_frame_ms, 45.0, 0.01)
	assert_false(_r.registrar_frame(5000.0), "una pausa del sistema (depurador, suspensión) no cuenta")
	assert_eq(_r.tirones_totales, 1)
	assert_false(_r.registrar_frame(11.0))
	assert_eq(_r.tirones[0]["secciones"], ["evaluación"], "las secciones son las del frame del tirón")


func test_los_frames_del_arranque_no_cuentan() -> void:
	_r.reiniciar_contadores(true)
	for k in _r.FRAMES_ARRANQUE:
		assert_false(_r.registrar_frame(300.0))
	assert_true(_r.registrar_frame(300.0), "pasado el arranque, sí")


func test_estadisticas_por_seccion() -> void:
	_r.anotar_ms("menú", 2.0)
	_r.anotar_ms("menú", 4.0)
	_r.anotar_ms("evaluación (hilo)", 150.0, false)
	var datos: Dictionary = _r.estadisticas()
	assert_eq(int(datos["menú"]["veces"]), 2)
	assert_almost_eq(float(datos["menú"]["media_ms"]), 3.0, 0.001)
	assert_almost_eq(float(datos["menú"]["max_ms"]), 4.0, 0.001)
	assert_false(bool(datos["evaluación (hilo)"]["hilo_principal"]))
	_r.registrar_frame(100.0)
	assert_eq(_r.tirones[0]["secciones"], ["menú"], "lo de segundo plano no se achaca al frame")


func test_medir_devuelve_el_resultado() -> void:
	var valor: Variant = _r.medir("suma", func() -> int: return 2 + 2)
	assert_eq(valor, 4)
	assert_true(_r.estadisticas().has("suma"))


func test_foto_de_memoria() -> void:
	var foto: Dictionary = _r.instantanea_memoria()
	for clave: String in ["memoria_estatica_mb", "objetos", "recursos", "nodos", "nodos_huerfanos",
			"tareas_pendientes", "trabajos_repartidos"]:
		assert_true(foto.has(clave), "la foto tiene '%s'" % clave)
	assert_gt(int(foto["nodos"]), 0)


func test_el_autoload_esta_y_usa_el_preset_de_la_plataforma() -> void:
	var autoload := get_tree().root.get_node_or_null("Rendimiento")
	assert_not_null(autoload)
	if autoload != null:
		assert_almost_eq(autoload.frecuencia_objetivo_hz, Calidad.preset_actual.frecuencia_objetivo_hz, 0.01)
