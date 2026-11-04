extends GutTest
## Nota final, nivel cualitativo, pesos configurables y recomendaciones.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")


## Sesión de buena técnica sobre un mapa perfecto, con la pintura emitida
## ajustada para que la eficiencia sea la base de la pistola.
func _perfecta(muestras: Array[TelemetriaPistola] = []) -> DatosSesionEvaluacion:
	if muestras.is_empty():
		muestras = Fabrica.zigzag(Fabrica.alturas_buenas())
	var sesion := Fabrica.sesion(muestras)
	sesion.volumen_emitido_ml = MetricasEspesor.volumen_humedo_ml(Fabrica.mapa_uniforme(20.0)) / sesion.pistola.eficiencia_transferencia_base
	return sesion


func test_sesion_perfecta_es_excelente() -> void:
	var r := Evaluador.evaluar(_perfecta(), Fabrica.mapa_uniforme(20.0), Fabrica.config())
	assert_almost_eq(r.nota, 10.0, 0.05)
	assert_eq(r.nivel, "excelente")
	for clave: String in ["espesor", "uniformidad", "tecnica", "eficiencia", "defectos"]:
		assert_almost_eq(float(r.puntuaciones_parciales[clave]), 1.0, 0.01, clave)
	assert_eq(r.recomendaciones.size(), 1)
	assert_eq(r.recomendaciones[0], Recomendador.MENSAJE_SIN_FALLOS)


func test_eficiencia_y_pintura_gastada() -> void:
	var sesion := _perfecta()
	sesion.volumen_emitido_ml = 40.0
	var r := Evaluador.evaluar(sesion, Fabrica.mapa_uniforme(20.0), Fabrica.config())
	assert_almost_eq(r.pintura_emitida_ml, 40.0, 0.001)
	assert_almost_eq(r.pintura_depositada_ml, 20.0, 0.001, "lo dice el mapa")
	assert_almost_eq(r.eficiencia_transferencia, 0.5, 0.001)
	assert_almost_eq(float(r.puntuaciones_parciales["eficiencia"]), 0.5 / 0.65, 0.001)


func test_sin_dato_de_paint_se_integra_el_caudal() -> void:
	var sesion := _perfecta()
	sesion.volumen_emitido_ml = -1.0
	var r := Evaluador.evaluar(sesion, Fabrica.mapa_uniforme(20.0), Fabrica.config())
	assert_almost_eq(r.pintura_emitida_ml, 200.0 / 60.0 * 4.0 * 1.2 / 0.45, 0.5)


func test_niveles() -> void:
	var config := Fabrica.config()
	assert_eq(Calificador.nivel(4.99, config), "no apto")
	assert_eq(Calificador.nivel(5.0, config), "apto")
	assert_eq(Calificador.nivel(6.99, config), "apto")
	assert_eq(Calificador.nivel(7.0, config), "bien")
	assert_eq(Calificador.nivel(9.0, config), "excelente")


func test_los_pesos_cambian_la_nota() -> void:
	# Técnica mala (10 cm y 0,15 m/s) pero resultado perfecto.
	var ys := Fabrica.alturas(0.45, 0.06, 4)
	var mala := Fabrica.zigzag(ys, {"distancias": [0.1, 0.1, 0.1, 0.1], "velocidades": [0.15, 0.15, 0.15, 0.15]})
	var sesion := _perfecta(mala)
	var con_tecnica := Evaluador.evaluar(sesion, Fabrica.mapa_uniforme(20.0), Fabrica.config())
	sesion.criterios.peso_tecnica = 0.0
	var sin_tecnica := Evaluador.evaluar(sesion, Fabrica.mapa_uniforme(20.0), Fabrica.config())
	assert_lt(con_tecnica.nota, 9.5, "la técnica mala debe restar")
	assert_almost_eq(sin_tecnica.nota, 10.0, 0.05, "con peso 0 la técnica no cuenta")


func test_la_nota_es_la_suma_ponderada() -> void:
	var r := Evaluador.evaluar(_perfecta(), _mapa_con_defectos(), Fabrica.config())
	var pesos := Fabrica.criterios().pesos_normalizados()
	var esperada := 0.0
	for clave: String in pesos:
		esperada += float(pesos[clave]) * float(r.puntuaciones_parciales[clave])
	assert_almost_eq(r.nota, 10.0 * esperada, 0.01)
	assert_lt(r.nota, 10.0)


func test_tope_por_zona_critica_se_puede_desactivar() -> void:
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(0, 0, 3, 50), 0.0)
	var config := Fabrica.config()
	var con_tope := Evaluador.evaluar(_perfecta(), mapa, config)
	config.aplicar_tope_zona_critica = false
	var sin_tope := Evaluador.evaluar(_perfecta(), mapa, config)
	assert_almost_eq(con_tope.nota, 4.5, 0.001)
	assert_false(con_tope.motivo_tope_nota.is_empty())
	assert_gt(sin_tope.nota, 4.5)
	assert_true(sin_tope.motivo_tope_nota.is_empty())


func test_recomienda_alejarse() -> void:
	var muestras := Fabrica.zigzag(Fabrica.alturas(0.45, 0.06, 4), {"distancias": [0.1, 0.1, 0.1, 0.1]})
	var r := Evaluador.evaluar(_perfecta(muestras), Fabrica.mapa_uniforme(20.0), Fabrica.config())
	assert_gt(r.recomendaciones.size(), 0)
	assert_string_contains(r.recomendaciones[0], "Aléjate")
	assert_string_contains(r.recomendaciones[0], "10 cm")


func test_tres_recomendaciones_ordenadas_por_importancia() -> void:
	# Cerca (pierde 0,75 puntos), lento (0,625) y gatillo encima de la pieza (0,25).
	var muestras := Fabrica.zigzag(Fabrica.alturas(0.45, 0.06, 4), {
		"distancias": [0.1, 0.1, 0.1, 0.1],
		"velocidades": [0.15, 0.15, 0.15, 0.15],
		"gatillo_on": 0.3, "gatillo_off": 0.8,
	})
	var r := Evaluador.evaluar(_perfecta(muestras), Fabrica.mapa_uniforme(20.0), Fabrica.config())
	assert_eq(r.recomendaciones.size(), 3)
	if r.recomendaciones.size() < 3:
		return
	assert_string_contains(r.recomendaciones[0], "Aléjate")
	assert_string_contains(r.recomendaciones[1], "más rápido")
	assert_string_contains(r.recomendaciones[2], "gatillo")


func test_recomienda_cubrir_la_pieza() -> void:
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(0, 0, 100, 20), 0.0)
	var r := Evaluador.evaluar(_perfecta(), mapa, Fabrica.config())
	var texto := " ".join(r.recomendaciones)
	assert_string_contains(texto, "sin pintar")


func test_entrada_incompleta_no_se_evalua() -> void:
	var sesion := Fabrica.sesion([])
	sesion.pieza = null
	var errores := Evaluador.validar_entrada(sesion, Fabrica.mapa_uniforme(20.0), Fabrica.config())
	assert_false(errores.is_empty())
	assert_false(Evaluador.validar_entrada(sesion, null, null).is_empty())


func test_resultado_completo_viaja_como_resultado_de_core() -> void:
	var r := Evaluador.evaluar(_perfecta(), _mapa_con_defectos(), Fabrica.config())
	assert_true(r is ResultadoEvaluacion, "debe poder emitirse por EventBus.evaluacion_lista")
	var datos: Variant = JSON.parse_string(JSON.stringify(r.a_diccionario()))
	assert_true(datos is Dictionary)
	assert_eq(datos["alumno"], "Alumno de Prueba")
	assert_eq(datos["nivel"], r.nivel)
	assert_eq(datos["defectos"].size(), r.defectos.size())
	assert_true(datos["defectos"][0].has("descripcion"))
	assert_eq(datos["recomendaciones"].size(), r.recomendaciones.size())
	assert_eq(datos["zonas"].size(), 2)
	assert_eq(datos["pasadas"].size(), 4)


func test_formato_espanol() -> void:
	assert_eq(FormatoEs.num(0.153, 2), "0,15")
	assert_eq(FormatoEs.cm(0.11), "11 cm")
	assert_eq(FormatoEs.m_s(0.15), "0,15 m/s")
	assert_eq(FormatoEs.segundos(1.5), "1,5 s")
	assert_eq(FormatoEs.pct(50.0), "50 %")
	assert_eq(FormatoEs.num(-0.001, 1), "0,0", "sin '-0,0'")


func _mapa_con_defectos() -> MapaEspesorEvaluacion:
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(40, 20, 5, 5), 50.0)
	Fabrica.rellenar(mapa, Rect2i(60, 20, 10, 5), 8.0)
	return mapa
