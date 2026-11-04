extends GutTest
## Zonas de evaluación (ZonaEvaluacion) y su uso desde FichaPieza.


func _zona(id: String, regiones: Array[Rect2], critica: bool = false, tipo: String = "borde") -> ZonaEvaluacion:
	var zona := ZonaEvaluacion.new()
	zona.id = id
	zona.nombre = id.capitalize()
	zona.tipo = tipo
	zona.critica = critica
	zona.regiones_uv = regiones
	return zona


func test_contiene_uv_con_rectangulos() -> void:
	var zona := _zona("borde", [Rect2(0.0, 0.0, 0.1, 1.0), Rect2(0.9, 0.0, 0.1, 1.0)])
	assert_true(zona.contiene_uv(Vector2(0.05, 0.5)))
	assert_true(zona.contiene_uv(Vector2(0.95, 0.2)))
	assert_false(zona.contiene_uv(Vector2(0.5, 0.5)))


func test_contiene_uv_con_mascara() -> void:
	var imagen := Image.create(4, 4, false, Image.FORMAT_L8)
	imagen.fill(Color.BLACK)
	imagen.set_pixel(3, 0, Color.WHITE)
	var zona := _zona("mascara", [])
	zona.mascara = ImageTexture.create_from_image(imagen)
	assert_true(zona.contiene_uv(Vector2(0.9, 0.1)), "píxel blanco (3, 0)")
	assert_false(zona.contiene_uv(Vector2(0.1, 0.9)))
	assert_true(zona.validar().is_empty(), "una zona solo con máscara es válida")


func test_rasterizar_rellena_las_regiones() -> void:
	var zona := _zona("izquierda", [Rect2(0.0, 0.0, 0.25, 1.0)])
	var mascara := zona.rasterizar(8)
	assert_eq(mascara.get_width(), 8)
	assert_eq(mascara.get_format(), Image.FORMAT_L8)
	var dentro := 0
	for y in 8:
		for x in 8:
			if mascara.get_pixel(x, y).r > 0.5:
				dentro += 1
				assert_lt(x, 2, "solo las dos primeras columnas")
	assert_eq(dentro, 16)


func test_validar_detecta_errores() -> void:
	var zona := ZonaEvaluacion.new()
	assert_false(zona.validar().is_empty(), "sin id ni regiones")
	var fuera := _zona("fuera", [Rect2(0.8, 0.0, 0.5, 0.5)])
	assert_false(fuera.validar().is_empty(), "región que se sale de [0, 1]")
	var sin_peso := _zona("peso", [Rect2(0.0, 0.0, 0.5, 0.5)])
	sin_peso.peso = 0.0
	assert_false(sin_peso.validar().is_empty())


func test_ficha_valida_sus_zonas() -> void:
	var ficha := FichaPieza.new()
	ficha.id = "prueba"
	ficha.nombre = "Prueba"
	ficha.generador = "panel_plano"
	ficha.dimensiones_m = Vector3.ONE
	ficha.resolucion_mapa_espesor = 16
	ficha.producto_id = "imprimacion_epoxi"
	ficha.criterios_evaluacion_id = "por_defecto"
	assert_true(ficha.validar().is_empty(), " ".join(ficha.validar()))
	ficha.zonas = [_zona("a", [Rect2(0, 0, 0.5, 0.5)]), _zona("a", [Rect2(0.5, 0.5, 0.5, 0.5)])]
	assert_false(ficha.validar().is_empty(), "zonas con id repetido")
	ficha.zonas = [_zona("a", [])]
	assert_false(ficha.validar().is_empty(), "zona sin regiones")


func test_ficha_zonas_criticas_y_en_uv() -> void:
	var ficha := FichaPieza.new()
	ficha.zonas = [
		_zona("general", [Rect2(0, 0, 1, 1)], false, "general"),
		_zona("remaches", [Rect2(0.6, 0.0, 0.1, 1.0)], true, "remaches"),
	]
	assert_eq(ficha.zonas_criticas().size(), 1)
	assert_eq(ficha.zonas_criticas()[0].id, "remaches")
	assert_eq(ficha.zonas_en_uv(Vector2(0.65, 0.5)).size(), 2)
	assert_eq(ficha.zonas_en_uv(Vector2(0.2, 0.5)).size(), 1)


func test_productos_permitidos() -> void:
	var ficha := FichaPieza.new()
	ficha.producto_id = "imprimacion_epoxi"
	assert_true(ficha.admite_producto("cualquiera"), "lista vacía = todos")
	ficha.productos_permitidos = PackedStringArray(["imprimacion_epoxi"])
	assert_true(ficha.admite_producto("imprimacion_epoxi"))
	assert_false(ficha.admite_producto("acabado_poliuretano"))
	ficha.productos_permitidos = PackedStringArray(["acabado_poliuretano"])
	assert_true(ficha.validar().has("productos_permitidos debe incluir el producto recomendado (producto_id)."))
