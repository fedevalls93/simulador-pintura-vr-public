extends GutTest
## Las fichas de data/ cargan con su tipo y son coherentes.
## No se comprueban los valores exactos: Fede puede cambiarlos sin romper tests.


func _sin_errores(errores: PackedStringArray, id: String) -> void:
	assert_true(errores.is_empty(), "%s: %s" % [id, " ".join(errores)])


func test_productos() -> void:
	var ids := Fichas.listar(Fichas.CARPETA_PRODUCTOS)
	assert_true(ids.has("imprimacion_epoxi"))
	assert_true(ids.has("acabado_poliuretano"))
	for id: String in ids:
		var ficha := Fichas.producto(id)
		assert_not_null(ficha, "%s debe ser una FichaProducto" % id)
		if ficha != null:
			assert_eq(ficha.id, id, "el id debe coincidir con el nombre del fichero")
			_sin_errores(ficha.validar(), id)


func test_pistolas() -> void:
	var ids := Fichas.listar(Fichas.CARPETA_PISTOLAS)
	assert_true(ids.has("hvlp_gravedad_1_3"))
	for id: String in ids:
		var ficha := Fichas.pistola(id)
		assert_not_null(ficha, "%s debe ser una FichaPistola" % id)
		if ficha != null:
			assert_eq(ficha.id, id, "el id debe coincidir con el nombre del fichero")
			_sin_errores(ficha.validar(), id)


func test_criterios() -> void:
	var ids := Fichas.listar(Fichas.CARPETA_EVALUACION)
	assert_true(ids.has("por_defecto"))
	for id: String in ids:
		var ficha := Fichas.criterios(id)
		assert_not_null(ficha, "%s debe ser unos CriteriosEvaluacion" % id)
		if ficha != null:
			assert_eq(ficha.id, id, "el id debe coincidir con el nombre del fichero")
			_sin_errores(ficha.validar(), id)


func test_piezas_y_sus_referencias() -> void:
	var ids := Fichas.listar(Fichas.CARPETA_PIEZAS)
	assert_true(ids.has("panel_plano"))
	var productos := Fichas.listar(Fichas.CARPETA_PRODUCTOS)
	var criterios := Fichas.listar(Fichas.CARPETA_EVALUACION)
	for id: String in ids:
		var ficha := Fichas.pieza(id)
		assert_not_null(ficha, "%s debe ser una FichaPieza" % id)
		if ficha == null:
			continue
		assert_eq(ficha.id, id, "el id debe coincidir con el nombre del fichero")
		_sin_errores(ficha.validar(), id)
		assert_true(productos.has(ficha.producto_id), "%s: producto '%s' no existe" % [id, ficha.producto_id])
		assert_true(criterios.has(ficha.criterios_evaluacion_id), "%s: criterios '%s' no existen" % [id, ficha.criterios_evaluacion_id])
		var producto := Fichas.producto(ficha.producto_id)
		if producto != null:
			assert_true(ficha.minimo_seco_um(producto) <= ficha.objetivo_seco_um(producto))
			assert_true(ficha.objetivo_seco_um(producto) <= ficha.maximo_seco_um(producto))


func test_ajustes_de_pistola_y_pintura() -> void:
	# Ajustes técnicos que no son de una ficha concreta: también viven en data/.
	var pistola := load("res://data/ajustes_pistola/por_defecto.tres") as AjustesPistola
	assert_not_null(pistola, "data/ajustes_pistola/por_defecto.tres debe ser unos AjustesPistola")
	if pistola != null:
		_sin_errores(pistola.validar(), "ajustes_pistola/por_defecto")
	var pintura := AjustesPintura.por_defecto()
	assert_not_null(pintura, "data/ajustes_pintura/por_defecto.tres debe ser unos AjustesPintura")
	if pintura != null:
		_sin_errores(pintura.validar(), "ajustes_pintura/por_defecto")
	assert_eq(AjustesPintura.RUTA_POR_DEFECTO, "res://data/ajustes_pintura/por_defecto.tres")
