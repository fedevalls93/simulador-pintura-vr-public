extends GutTest
## Cálculos de la pistola (gun/calculos_pistola.gd), ajustes por defecto y
## conversión del gatillo del mando (xr/rig_alumno.gd).
## Usa fichas y ajustes creados aquí para no depender de los valores de Fede.


func _ficha() -> FichaPistola:
	var ficha := FichaPistola.new()
	ficha.caudal_maximo_ml_min = 200.0
	ficha.distancia_referencia_m = 0.15
	ficha.anchura_abanico_m = 0.2
	ficha.relacion_aspecto_abanico = 0.25
	return ficha


func _ajustes() -> AjustesPistola:
	var ajustes := AjustesPistola.new()
	ajustes.umbral_apertura_pintura = 0.2
	ajustes.exponente_curva_caudal = 1.0
	ajustes.amplitud_vibracion_maxima = 0.5
	return ajustes


func test_ajustes_por_defecto_cargan_y_son_coherentes() -> void:
	var ajustes := load("res://data/ajustes_pistola/por_defecto.tres") as AjustesPistola
	assert_not_null(ajustes)
	if ajustes != null:
		var errores := ajustes.validar()
		assert_true(errores.is_empty(), " ".join(errores))


func test_ajustes_vacios_no_validan() -> void:
	var ajustes := AjustesPistola.new()
	ajustes.regulacion_caudal_minima = 0.0
	assert_false(ajustes.validar().is_empty())


func test_por_debajo_del_umbral_solo_sale_aire() -> void:
	assert_false(CalculosPistola.sale_pintura(_ajustes(), 0.2))
	assert_eq(CalculosPistola.caudal_ml_min(_ficha(), _ajustes(), 0.15, 1.0), 0.0)
	assert_true(CalculosPistola.sale_pintura(_ajustes(), 0.21))


func test_caudal_proporcional_al_gatillo_y_al_regulador() -> void:
	var ficha := _ficha()
	var ajustes := _ajustes()
	assert_almost_eq(CalculosPistola.caudal_ml_min(ficha, ajustes, 1.0, 1.0), 200.0, 0.001)
	# A mitad del tramo útil (0,2 → 1,0) sale la mitad.
	assert_almost_eq(CalculosPistola.caudal_ml_min(ficha, ajustes, 0.6, 1.0), 100.0, 0.001)
	assert_almost_eq(CalculosPistola.caudal_ml_min(ficha, ajustes, 1.0, 0.5), 100.0, 0.001)
	assert_almost_eq(CalculosPistola.caudal_ml_min(ficha, ajustes, 0.6, 0.5), 50.0, 0.001)


func test_curva_de_caudal_no_lineal() -> void:
	var ajustes := _ajustes()
	ajustes.exponente_curva_caudal = 2.0
	assert_almost_eq(CalculosPistola.caudal_ml_min(_ficha(), ajustes, 0.6, 1.0), 50.0, 0.001)


func test_sin_ficha_no_sale_caudal() -> void:
	assert_eq(CalculosPistola.caudal_ml_min(null, _ajustes(), 1.0, 1.0), 0.0)


func test_abanico_se_estrecha_hasta_hacerse_redondo() -> void:
	var ficha := _ficha()
	assert_almost_eq(CalculosPistola.anchura_abanico_m(ficha, 1.0), 0.2, 0.0001)
	assert_almost_eq(CalculosPistola.alto_abanico_m(ficha, 1.0), 0.05, 0.0001)
	assert_almost_eq(CalculosPistola.anchura_abanico_m(ficha, 0.5), 0.1, 0.0001)
	assert_almost_eq(CalculosPistola.alto_abanico_m(ficha, 0.5), 0.05, 0.0001)
	# Cerrado del todo: el alto no puede ser mayor que el ancho.
	assert_almost_eq(CalculosPistola.anchura_abanico_m(ficha, 0.2), 0.04, 0.0001)
	assert_almost_eq(CalculosPistola.alto_abanico_m(ficha, 0.2), 0.04, 0.0001)


func test_angulo_con_la_normal() -> void:
	assert_almost_eq(CalculosPistola.angulo_con_normal_grados(Vector3.FORWARD, Vector3.BACK), 0.0, 0.001)
	assert_almost_eq(CalculosPistola.angulo_con_normal_grados(Vector3.FORWARD, Vector3.FORWARD), 0.0, 0.001,
			"el sentido de la normal no importa")
	var inclinada := Vector3(0.0, -sin(deg_to_rad(30.0)), -cos(deg_to_rad(30.0)))
	assert_almost_eq(CalculosPistola.angulo_con_normal_grados(inclinada, Vector3.BACK), 30.0, 0.001)
	assert_almost_eq(CalculosPistola.angulo_con_normal_grados(Vector3.RIGHT, Vector3.BACK), 90.0, 0.001)
	assert_eq(CalculosPistola.angulo_con_normal_grados(Vector3.ZERO, Vector3.BACK), 0.0)


func test_vibracion_proporcional_al_gatillo() -> void:
	var ajustes := _ajustes()
	assert_eq(CalculosPistola.amplitud_vibracion(ajustes, 0.0), 0.0)
	assert_almost_eq(CalculosPistola.amplitud_vibracion(ajustes, 0.5), 0.25, 0.0001)
	assert_almost_eq(CalculosPistola.amplitud_vibracion(ajustes, 1.0), 0.5, 0.0001)
	assert_almost_eq(CalculosPistola.amplitud_vibracion(ajustes, 2.0), 0.5, 0.0001)


func test_regular_respeta_limites_y_redondea() -> void:
	assert_almost_eq(CalculosPistola.regular(0.5, 1, 0.1, 0.2, 1.0), 0.6, 0.00001)
	assert_almost_eq(CalculosPistola.regular(0.1, 2, 0.1, 0.0, 1.0), 0.3, 0.000001)
	assert_eq(CalculosPistola.regular(0.95, 3, 0.1, 0.2, 1.0), 1.0)
	assert_eq(CalculosPistola.regular(0.3, -5, 0.1, 0.2, 1.0), 0.2)


func test_gatillo_del_mando_quita_zona_muerta_y_final() -> void:
	assert_eq(RigAlumno.remapear_gatillo(0.01, 0.02, 0.98), 0.0)
	assert_eq(RigAlumno.remapear_gatillo(0.99, 0.02, 0.98), 1.0)
	assert_almost_eq(RigAlumno.remapear_gatillo(0.5, 0.02, 0.98), 0.5, 0.0001)
	assert_eq(RigAlumno.remapear_gatillo(0.5, 0.5, 0.5), 0.0, "configuración absurda: todo o nada")
	assert_eq(RigAlumno.remapear_gatillo(0.6, 0.5, 0.5), 1.0)
