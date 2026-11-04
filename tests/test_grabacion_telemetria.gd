extends GutTest
## Grabación de la telemetría de una sesión (gun/grabacion_telemetria.gd)
## y serialización de cada muestra con el eje y las medidas del abanico.


func _muestra(t: float, x: float, pulsado: bool) -> TelemetriaPistola:
	var m := TelemetriaPistola.new()
	m.tiempo_s = t
	m.posicion_boquilla_m = Vector3(x, 1.5, -0.5)
	m.direccion = Vector3.FORWARD
	m.velocidad_m_s = Vector3(0.4, 0.0, 0.0)
	m.apertura_gatillo = 1.0 if pulsado else 0.0
	m.gatillo_pulsado = pulsado
	m.caudal_ml_min = 180.0 if pulsado else 0.0
	m.apunta_a_pieza = true
	m.distancia_superficie_m = 0.18
	m.angulo_normal_grados = 5.0
	m.punto_impacto_m = Vector3(x, 1.5, -0.68)
	m.normal_superficie = Vector3.BACK
	m.eje_abanico = Vector3.RIGHT
	m.anchura_abanico_m = 0.22
	m.alto_abanico_m = 0.055
	m.regulacion_caudal = 0.9
	m.regulacion_abanico = 1.0
	return m


func test_empieza_vacia() -> void:
	var grabacion := GrabacionTelemetria.new()
	assert_true(grabacion.esta_vacia())
	assert_eq(grabacion.tamano(), 0)
	assert_eq(grabacion.duracion_s(), 0.0)
	assert_null(grabacion.muestra(0))


func test_graba_y_recupera_todas_las_muestras() -> void:
	var grabacion := GrabacionTelemetria.new()
	for i in 100:
		grabacion.anadir(_muestra(i * 0.01, i * 0.004, i % 2 == 0))
	assert_eq(grabacion.tamano(), 100)
	assert_almost_eq(grabacion.duracion_s(), 0.99, 0.0001)
	var m := grabacion.muestra(10)
	var original := _muestra(0.1, 0.04, true)
	assert_almost_eq(m.tiempo_s, original.tiempo_s, 0.000001)
	assert_almost_eq(m.posicion_boquilla_m.x, original.posicion_boquilla_m.x, 0.00001)
	assert_eq(m.gatillo_pulsado, true)
	assert_eq(grabacion.muestra(11).gatillo_pulsado, false)
	assert_almost_eq(m.caudal_ml_min, 180.0, 0.001)
	assert_almost_eq(m.distancia_superficie_m, 0.18, 0.00001)
	assert_eq(m.eje_abanico, Vector3.RIGHT)
	assert_almost_eq(m.anchura_abanico_m, 0.22, 0.00001)
	assert_almost_eq(m.regulacion_caudal, 0.9, 0.00001)
	assert_null(grabacion.muestra(100))
	assert_null(grabacion.muestra(-1))


func test_acepta_telemetria_basica_de_core() -> void:
	var grabacion := GrabacionTelemetria.new()
	var basica := TelemetriaPistola.new()
	basica.tiempo_s = 2.0
	basica.caudal_ml_min = 50.0
	grabacion.anadir(basica)
	assert_eq(grabacion.tamano(), 1)
	assert_almost_eq(grabacion.muestra(0).caudal_ml_min, 50.0, 0.001)
	assert_eq(grabacion.muestra(0).anchura_abanico_m, 0.0, "sin datos de abanico se guarda 0")


func test_limpiar() -> void:
	var grabacion := GrabacionTelemetria.new()
	grabacion.anadir(_muestra(0.0, 0.0, true))
	grabacion.limpiar()
	assert_true(grabacion.esta_vacia())
	assert_eq(grabacion.regulaciones_abanico.size(), 0, "deben vaciarse todas las columnas")


func test_csv_tiene_cabecera_y_una_fila_por_muestra() -> void:
	var grabacion := GrabacionTelemetria.new()
	grabacion.anadir(_muestra(0.0, 0.0, true))
	grabacion.anadir(_muestra(0.5, 0.2, false))
	var lineas := grabacion.a_csv().strip_edges().split("\n")
	assert_eq(lineas.size(), 3)
	var columnas := lineas[0].split(",")
	assert_eq(columnas.size(), GrabacionTelemetria.CABECERA_CSV.size())
	for i in [1, 2]:
		assert_eq(lineas[i].split(",").size(), columnas.size(), "fila %d con todas las columnas" % i)
	var fila := lineas[2].split(",")
	assert_almost_eq(fila[columnas.find("tiempo_s")].to_float(), 0.5, 0.000001)
	assert_almost_eq(fila[columnas.find("posicion_x_m")].to_float(), 0.2, 0.000001)
	assert_almost_eq(fila[columnas.find("rapidez_m_s")].to_float(), 0.4, 0.000001)
	assert_eq(fila[columnas.find("gatillo_pulsado")], "0")


func test_guardar_csv() -> void:
	var grabacion := GrabacionTelemetria.new()
	grabacion.anadir(_muestra(0.0, 0.0, true))
	var ruta := "user://test_grabacion_telemetria.csv"
	assert_eq(grabacion.guardar_csv(ruta), OK)
	assert_eq(FileAccess.get_file_as_string(ruta), grabacion.a_csv())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))


func test_muestra_se_serializa_con_el_abanico_y_los_reguladores() -> void:
	var datos: Variant = JSON.parse_string(JSON.stringify(_muestra(1.0, 0.1, true).a_diccionario()))
	assert_true(datos is Dictionary)
	assert_eq(datos["eje_abanico"].size(), 3)
	assert_almost_eq(float(datos["anchura_abanico_m"]), 0.22, 0.00001)
	assert_almost_eq(float(datos["regulacion_caudal"]), 0.9, 0.00001)
	assert_true(datos.has("velocidad_m_s"), "conserva los campos de TelemetriaPistola")
