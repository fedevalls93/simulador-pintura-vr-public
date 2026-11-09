extends GutTest
## La evaluación pone la velocidad correcta en la ventana de la nota con el equipo con que se pintó
## (core/velocidad_correcta.gd), la guarda en el resultado y la dice en el informe y en las
## recomendaciones. Telemetría y fichas fabricadas (tests/evaluacion/fabrica_sesiones.gd).

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")


## Sesión con los criterios de prueba SIN velocidad correcta (la calcula Evaluador con el equipo).
func _sesion(muestras: Array[TelemetriaPistola]) -> DatosSesionEvaluacion:
	var s := Fabrica.sesion(muestras)
	s.criterios.velocidad_correcta_m_s = 0.0
	return s


func _muestras(regulacion_caudal: float = 1.0, regulacion_abanico: float = 1.0) -> Array[TelemetriaPistola]:
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas())
	for m in muestras:
		m.regulacion_caudal = regulacion_caudal
		m.regulacion_abanico = regulacion_abanico
		m.anchura_abanico_m = Fabrica.pistola().anchura_abanico_m * regulacion_abanico
	return muestras


func _velocidad(sesion: DatosSesionEvaluacion) -> float:
	return Evaluador.con_velocidad_correcta(sesion, Fabrica.mapa_uniforme(20.0)).criterios.velocidad_correcta_m_s


func test_la_velocidad_correcta_sale_del_equipo_de_la_telemetria() -> void:
	var sesion := _sesion(_muestras())
	var criterios := sesion.criterios
	var esperada := VelocidadCorrecta.para_criterios(sesion.producto, sesion.pistola, EquipoPulverizacion.new(), criterios)
	var v := _velocidad(sesion)
	assert_gt(v, 0.0)
	assert_almost_eq(v, esperada, 1e-6, "pomos a fondo, boquilla de serie y presión de data/ajustes_pintura/")
	assert_eq(sesion.criterios.velocidad_correcta_m_s, 0.0, "los criterios de la sesión no se tocan (copia)")
	# Con la mitad de caudal, la mitad de velocidad; con la mitad de abanico, el doble.
	assert_almost_eq(_velocidad(_sesion(_muestras(0.5, 1.0))), v * 0.5, 0.0001)
	assert_almost_eq(_velocidad(_sesion(_muestras(1.0, 0.5))), v * 2.0, 0.0001)
	# Una boquilla más grande da más caudal: más velocidad.
	var con_boquilla := _sesion(_muestras())
	con_boquilla.boquilla_mm = 1.5
	assert_gt(_velocidad(con_boquilla), v)


func test_la_presion_media_del_mapa_cuenta() -> void:
	var sesion := _sesion(_muestras())
	var v := _velocidad(sesion)
	var con_presion := _sesion(_muestras())
	con_presion.presion_bar = 3.0
	assert_lt(_velocidad(con_presion), v, "con más aire llega menos pintura: hay que ir más despacio")


func test_si_los_criterios_traen_una_velocidad_correcta_se_respeta() -> void:
	var sesion := Fabrica.sesion(_muestras())
	assert_gt(sesion.criterios.velocidad_correcta_m_s, 0.0, "los criterios de prueba traen 0,45 m/s")
	assert_same(Evaluador.con_velocidad_correcta(sesion, Fabrica.mapa_uniforme(20.0)), sesion)


func test_el_resultado_la_guarda_y_el_informe_y_los_consejos_la_dicen() -> void:
	# Pasadas a 0,1 m/s: muy despacio con cualquier equipo.
	var lentas := Fabrica.zigzag(Fabrica.alturas_buenas(), {"velocidades": [0.1, 0.1, 0.1, 0.1]})
	var sesion := _sesion(lentas)
	var r := Evaluador.evaluar(sesion, Fabrica.mapa_uniforme(20.0))
	assert_not_null(r)
	assert_gt(r.velocidad_correcta_m_s, 0.0)
	assert_eq(r.velocidad_tolerancia_pct, sesion.criterios.velocidad_tolerancia_pct)
	assert_almost_eq(r.velocidad_optima_min_m_s(), r.velocidad_correcta_m_s * (1.0 - r.velocidad_tolerancia_pct / 100.0), 1e-6)
	assert_lt(r.velocidad_media_m_s, r.velocidad_optima_min_m_s(), "va por debajo de la ventana")
	assert_eq(float(r.a_diccionario()["velocidad_correcta_m_s"]), r.velocidad_correcta_m_s, "va al JSON")
	var texto := "\n".join(r.recomendaciones)
	assert_string_contains(texto, "la velocidad buena con este equipo es %s" % FormatoEs.m_s(r.velocidad_correcta_m_s))
	assert_string_contains(texto, "más rápido")
	var csv := ExportadorInforme.a_csv(r)
	assert_string_contains(csv, "velocidad correcta con este equipo")
	assert_string_contains(csv, "ventana de velocidad óptima")
	assert_true(r.equipo.has("regulacion_caudal") and r.equipo.has("regulacion_abanico"), "el equipo usado sale en el resultado")


func test_dos_equipos_dan_ventanas_distintas_a_la_misma_telemetria() -> void:
	# La misma pasada a 0,45 m/s es buena con un equipo y lenta o rápida con otro.
	var rapida := _sesion(_muestras(1.0, 0.5))   # abanico estrecho: la velocidad correcta se dobla
	var r_rapida := Evaluador.evaluar(rapida, Fabrica.mapa_uniforme(20.0))
	var normal := _sesion(_muestras())
	var r_normal := Evaluador.evaluar(normal, Fabrica.mapa_uniforme(20.0))
	assert_gt(r_rapida.velocidad_correcta_m_s, r_normal.velocidad_correcta_m_s * 1.9)
	assert_gt(float(r_normal.tecnica["velocidad_pct_optimo"]), float(r_rapida.tecnica["velocidad_pct_optimo"]),
			"a 0,45 m/s, con el abanico estrecho ya es lenta")
