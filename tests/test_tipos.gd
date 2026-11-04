extends GutTest
## Cálculos y serialización de los tipos comunes de core/tipos/.
## Usa fichas creadas aquí, no las de data/, para no depender de sus valores.


func test_producto_convierte_seco_y_humedo() -> void:
	var producto := FichaProducto.new()
	producto.solidos_volumen_pct = 50.0
	producto.espesor_seco_objetivo_um = 20.0
	assert_almost_eq(producto.espesor_humedo_objetivo_um(), 40.0, 0.0001)
	assert_almost_eq(producto.humedo_a_seco_um(40.0), 20.0, 0.0001)


func test_producto_sin_solidos_no_divide_por_cero() -> void:
	var producto := FichaProducto.new()
	assert_eq(producto.seco_a_humedo_um(20.0), 0.0)
	assert_false(producto.validar().is_empty(), "una ficha vacía no debe validar")


func test_abanico_crece_con_la_distancia() -> void:
	var pistola := FichaPistola.new()
	pistola.distancia_referencia_m = 0.15
	pistola.anchura_abanico_m = 0.2
	assert_almost_eq(pistola.anchura_abanico_a(0.30), 0.4, 0.0001)


func test_pieza_usa_espesor_del_producto_si_no_tiene_propio() -> void:
	var producto := FichaProducto.new()
	producto.espesor_seco_objetivo_um = 60.0
	var pieza := FichaPieza.new()
	assert_eq(pieza.objetivo_seco_um(producto), 60.0)
	pieza.espesor_seco_objetivo_um = 70.0
	assert_eq(pieza.objetivo_seco_um(producto), 70.0)


func test_pesos_de_la_nota_suman_uno() -> void:
	var criterios := CriteriosEvaluacion.new()
	criterios.peso_espesor = 2.0
	criterios.peso_tecnica = 2.0
	var pesos := criterios.pesos_normalizados()
	assert_almost_eq(float(pesos["espesor"]), 0.5, 0.0001)
	assert_almost_eq(float(pesos["tecnica"]), 0.5, 0.0001)
	assert_almost_eq(float(pesos["uniformidad"]), 0.0, 0.0001)


func test_telemetria_se_serializa_a_json() -> void:
	var muestra := TelemetriaPistola.new()
	muestra.velocidad_m_s = Vector3(0.3, 0.4, 0.0)
	assert_almost_eq(muestra.rapidez_m_s(), 0.5, 0.0001)
	var datos: Variant = JSON.parse_string(JSON.stringify(muestra.a_diccionario()))
	assert_true(datos is Dictionary)
	assert_eq(datos["velocidad_m_s"].size(), 3)


func test_resultado_se_serializa_a_json_con_defectos() -> void:
	var resultado := ResultadoEvaluacion.new()
	resultado.nota = 6.5
	resultado.anadir_defecto("descuelgue", "te paraste 1,5 s a 12 cm", Vector2(0.25, 0.75), 2.0)
	var datos: Variant = JSON.parse_string(JSON.stringify(resultado.a_diccionario()))
	assert_true(datos is Dictionary)
	assert_eq(int(datos["version_formato"]), ResultadoEvaluacion.VERSION_FORMATO)
	assert_almost_eq(float(datos["nota"]), 6.5, 0.0001)
	assert_eq(datos["defectos"].size(), 1)
	assert_eq(datos["defectos"][0]["tipo"], "descuelgue")
	assert_almost_eq(float(datos["defectos"][0]["posicion_uv"][0]), 0.25, 0.0001)
	assert_almost_eq(float(datos["defectos"][0]["severidad"]), 1.0, 0.0001, "la severidad se limita a 0–1")
