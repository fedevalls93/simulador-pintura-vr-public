extends GutTest
## Modelo de pulverización (ModeloPulverizacion) con valores conocidos.

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")

var _modelo: ModeloPulverizacion
var _boquilla := Vector3(0, 0, Ayudas.DISTANCIA_M)
var _eje := Vector3.FORWARD
var _eje_mayor := Vector3.UP


func before_each() -> void:
	_modelo = Ayudas.modelo()


func _tasa(punto: Vector3, normal: Vector3 = Vector3.BACK) -> float:
	return _modelo.tasa_um_s(punto, normal, _boquilla, _eje, _eje_mayor, 200.0)


func test_tasa_en_el_centro_a_distancia_de_referencia() -> void:
	var esperada := Ayudas.tasa_centro_esperada(0.15, 0.65)
	assert_almost_eq(_tasa(Vector3.ZERO), esperada, esperada * 1e-4)
	# Orden de magnitud: unos 800 µm/s de película húmeda parado en el centro.
	assert_between(esperada, 700.0, 900.0)


func test_simetria_del_abanico() -> void:
	for d: float in [0.01, 0.03, 0.06, 0.09]:
		assert_almost_eq(_tasa(Vector3(0, d, 0)), _tasa(Vector3(0, -d, 0)), 1e-3, "eje mayor ±%s" % d)
	for d: float in [0.005, 0.01, 0.02]:
		assert_almost_eq(_tasa(Vector3(d, 0, 0)), _tasa(Vector3(-d, 0, 0)), 1e-3, "eje menor ±%s" % d)
	# El abanico es más largo en vertical (eje mayor) que en horizontal.
	assert_gt(_tasa(Vector3(0, 0.03, 0)), _tasa(Vector3(0.03, 0, 0)))


func test_fuera_del_abanico_no_llega_pintura() -> void:
	var semieje := _modelo.semieje_mayor_m(0.15)
	assert_gt(_tasa(Vector3(0, semieje * 0.95, 0)), 0.0)
	assert_lt(_tasa(Vector3(0, semieje * 0.99, 0)), _tasa(Vector3.ZERO) * 1e-3, "el borde se difumina hasta cero")
	assert_eq(_tasa(Vector3(0, semieje * 1.01, 0)), 0.0)
	assert_eq(_tasa(Vector3(semieje * 0.3, 0, 0)), 0.0, "fuera del eje menor (relación de aspecto 0,25)")


func test_toda_la_pintura_del_abanico_suma_la_eficiencia() -> void:
	# Integral numérica sobre el plano: volumen por segundo = caudal × eficiencia.
	var paso := 0.001
	var volumen_ml_s := 0.0
	for iy in range(-115, 116):
		for ix in range(-30, 31):
			volumen_ml_s += _tasa(Vector3(ix * paso, iy * paso, 0)) * paso * paso
	assert_almost_eq(volumen_ml_s, 200.0 / 60.0 * 0.65, 200.0 / 60.0 * 0.65 * 0.01)


func test_coseno_del_angulo() -> void:
	var inclinada := Vector3(0, sin(deg_to_rad(60.0)), cos(deg_to_rad(60.0)))
	assert_almost_eq(_tasa(Vector3.ZERO, inclinada), _tasa(Vector3.ZERO) * 0.5, 1e-2)
	assert_eq(_tasa(Vector3.ZERO, Vector3.FORWARD), 0.0, "la cara de atrás no recibe pintura")


func test_ley_inversa_al_cuadrado() -> void:
	_modelo.perdida_eficiencia_por_m = 0.0
	var cerca := _modelo.tasa_um_s(Vector3.ZERO, Vector3.BACK, Vector3(0, 0, 0.15), _eje, _eje_mayor, 200.0)
	var lejos := _modelo.tasa_um_s(Vector3.ZERO, Vector3.BACK, Vector3(0, 0, 0.30), _eje, _eje_mayor, 200.0)
	assert_almost_eq(lejos / cerca, 0.25, 0.001)


func test_la_eficiencia_baja_con_la_distancia() -> void:
	assert_almost_eq(_modelo.eficiencia_a(0.15), 0.65, 1e-6)
	assert_lt(_modelo.eficiencia_a(0.25), _modelo.eficiencia_a(0.15))
	assert_gt(_modelo.eficiencia_a(0.10), _modelo.eficiencia_a(0.15))
	assert_lte(_modelo.eficiencia_a(0.0), 1.0)


func test_detras_de_la_boquilla_y_demasiado_lejos_no_hay_pintura() -> void:
	assert_eq(_modelo.tasa_um_s(Vector3.ZERO, Vector3.BACK, Vector3(0, 0, -0.15), _eje, _eje_mayor, 200.0), 0.0)
	assert_eq(_modelo.tasa_um_s(Vector3.ZERO, Vector3.BACK, Vector3(0, 0, 1.5), _eje, _eje_mayor, 200.0), 0.0)


func test_eje_mayor_del_abanico_sale_de_la_telemetria() -> void:
	assert_almost_eq(ModeloPulverizacion.eje_mayor_de(Vector3.UP, Vector3.FORWARD), Vector3.UP, Vector3.ONE * 1e-6)
	assert_almost_eq(ModeloPulverizacion.eje_mayor_de(Vector3.RIGHT, Vector3.FORWARD), Vector3.RIGHT, Vector3.ONE * 1e-6,
			"pistola girada: abanico horizontal")
	# Un eje algo inclinado hacia el eje de la pistola se corrige para que sea perpendicular.
	var corregido := ModeloPulverizacion.eje_mayor_de(Vector3(0, 1, -0.2), Vector3.FORWARD)
	assert_almost_eq(corregido, Vector3.UP, Vector3.ONE * 1e-6)
	# Con datos incompletos (eje nulo) se toma una perpendicular cualquiera.
	var sin_datos := ModeloPulverizacion.eje_mayor_de(Vector3.ZERO, Vector3.DOWN)
	assert_almost_eq(sin_datos.length(), 1.0, 1e-6)
	assert_almost_eq(sin_datos.dot(Vector3.DOWN), 0.0, 1e-6)


func test_subpasos_llevan_el_abanico_real() -> void:
	# Abanico horizontal y cerrado a la mitad con el regulador.
	var a := Ayudas.telemetria(1.0, _boquilla, _eje, true, 200.0, Vector3.RIGHT)
	var b := Ayudas.telemetria(1.0 + 1.0 / 90.0, _boquilla, _eje, true, 200.0, Vector3.RIGHT)
	for m in [a, b]:
		m.anchura_abanico_m = 0.11
		m.alto_abanico_m = 0.055
	var subpasos := _modelo.subpasos(a, b)
	var eje_mayor := Vector3(subpasos[8], subpasos[9], subpasos[10])
	assert_almost_eq(eje_mayor.normalized(), Vector3.RIGHT, Vector3.ONE * 1e-6, "orientación de la telemetría")
	assert_almost_eq(eje_mayor.length(), 0.055, 1e-6, "semieje mayor con el regulador")
	assert_almost_eq(subpasos[11], 0.5, 1e-6, "relación de aspecto 0,055 / 0,11")


func test_abanico_cerrado_concentra_la_pintura() -> void:
	# Con el regulador de abanico a la mitad la misma pintura cae en menos sitio.
	var abierto := _modelo.tasa_um_s(Vector3.ZERO, Vector3.BACK, _boquilla, _eje, _eje_mayor, 200.0)
	var cerrado := _modelo.tasa_um_s(Vector3.ZERO, Vector3.BACK, _boquilla, _eje, _eje_mayor, 200.0,
			_modelo.semieje_ref_m * 0.5, minf(_modelo.relacion_aspecto * 2.0, 1.0))
	assert_gt(cerrado, abierto * 1.5)


func test_subpasos_reparten_el_intervalo() -> void:
	var a := Ayudas.telemetria(1.0, Vector3(-0.1, 0, 0.15))
	var b := Ayudas.telemetria(1.0 + 1.0 / 30.0, Vector3(0.1, 0, 0.15))
	var subpasos := _modelo.subpasos(a, b)
	var n := ModeloPulverizacion.numero_subpasos(subpasos)
	assert_gt(n, 1, "un salto de 20 cm en un frame se divide en subpasos")
	assert_lte(n, _modelo.subpasos_maximos)
	var dt_total := 0.0
	for i in n:
		dt_total += subpasos[i * ModeloPulverizacion.FLOATS_POR_SUBPASO + 3]
	assert_almost_eq(dt_total, 1.0 / 30.0, 1e-6)
	assert_almost_eq(ModeloPulverizacion.volumen_emitido_ml(subpasos), 200.0 / 60.0 / 30.0, 1e-6)


func test_sin_gatillo_no_hay_subpasos() -> void:
	var a := Ayudas.telemetria(0.0, _boquilla, _eje, false)
	var b := Ayudas.telemetria(0.1, _boquilla, _eje, false)
	assert_eq(_modelo.subpasos(a, b).size(), 0)
	assert_eq(_modelo.subpasos(null, b).size(), 0, "la primera muestra solo marca el inicio")


func test_un_intervalo_largo_se_recorta() -> void:
	var a := Ayudas.telemetria(0.0, _boquilla)
	var b := Ayudas.telemetria(5.0, _boquilla)
	var subpasos := _modelo.subpasos(a, b)
	assert_almost_eq(ModeloPulverizacion.volumen_emitido_ml(subpasos),
			200.0 / 60.0 * _modelo.intervalo_maximo_s, 1e-6)


func test_ajustes_por_defecto_son_coherentes() -> void:
	var ajustes := AjustesPintura.por_defecto()
	assert_not_null(ajustes)
	var errores := ajustes.validar()
	assert_true(errores.is_empty(), " ".join(errores))
