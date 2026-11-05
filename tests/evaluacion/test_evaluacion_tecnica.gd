extends GutTest
## Métricas de técnica (evaluation/metricas_tecnica.gd) con telemetría fabricada:
## distancia, velocidad, ángulo, detección de pasadas, solape y gatillo.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")


func _tecnica(muestras: Array[TelemetriaPistola]) -> Dictionary:
	var criterios := Fabrica.criterios()
	var dts := MetricasTecnica.duraciones(muestras, criterios)
	return MetricasTecnica.calcular(muestras, dts, criterios, Fabrica.pistola())


func test_buena_tecnica() -> void:
	var t := _tecnica(Fabrica.zigzag(Fabrica.alturas_buenas()))
	var r: Dictionary = t["resumen"]
	assert_almost_eq(float(r["distancia_media_m"]), 0.175, 0.0001)
	assert_almost_eq(float(r["distancia_desviacion_m"]), 0.0, 0.0001)
	assert_almost_eq(float(r["distancia_pct_optimo"]), 100.0, 0.01)
	assert_almost_eq(float(r["velocidad_media_m_s"]), 0.45, 0.0001)
	assert_almost_eq(float(r["velocidad_pct_optimo"]), 100.0, 0.01)
	assert_almost_eq(float(r["angulo_medio_grados"]), 0.0, 0.0001)
	assert_almost_eq(float(r["angulo_pct_correcto"]), 100.0, 0.01)
	assert_eq(int(r["num_pasadas"]), 4)
	assert_eq(int(r["pares_solape"]), 3)
	assert_almost_eq(float(r["solape_medio_pct"]), 50.0, 1.0)
	assert_almost_eq(float(r["solape_pct_correcto"]), 100.0, 0.01)
	assert_eq(int(r["arranques_total"]), 4)
	assert_eq(int(r["paradas_total"]), 4)
	assert_eq(int(r["arranques_sobre_pieza"]), 0)
	assert_eq(int(r["paradas_sobre_pieza"]), 0)


func test_tiempo_sobre_la_pieza() -> void:
	# 4 pasadas de 1 m a 0,45 m/s: 8,9 s sobre la pieza.
	var r: Dictionary = _tecnica(Fabrica.zigzag(Fabrica.alturas_buenas()))["resumen"]
	assert_almost_eq(float(r["tiempo_sobre_pieza_s"]), 4.0 / 0.45, 0.1)
	# Caudal 200 ml/min durante (1,2 m / 0,45 m/s) × 4 pasadas.
	assert_almost_eq(float(r["volumen_emitido_ml"]), 200.0 / 60.0 * 4.0 * 1.2 / 0.45, 0.5)


func test_pasadas_detectadas_tienen_sus_datos() -> void:
	var pasadas: Array = _tecnica(Fabrica.zigzag(Fabrica.alturas_buenas()))["pasadas"]
	assert_eq(pasadas.size(), 4)
	var primera: Dictionary = pasadas[0]
	assert_almost_eq(float(primera["longitud_m"]), 1.0, 0.01)
	assert_almost_eq(float(primera["anchura_abanico_m"]), Fabrica.anchura_abanico(0.175), 0.0001)
	assert_false(primera.has("solape_anterior_pct"), "la primera pasada no tiene anterior")
	assert_true((pasadas[1] as Dictionary).has("solape_anterior_pct"))


func test_zigzag_sin_soltar_el_gatillo() -> void:
	var r: Dictionary = _tecnica(Fabrica.zigzag(Fabrica.alturas_buenas(), {"sin_soltar": true}))["resumen"]
	assert_eq(int(r["num_pasadas"]), 4, "el cambio de sentido separa las pasadas")
	assert_eq(int(r["arranques_total"]), 1)
	assert_almost_eq(float(r["solape_medio_pct"]), 50.0, 1.0)
	assert_eq(int(r["arranques_sobre_pieza"]), 0)


func test_solape_insuficiente_y_excesivo() -> void:
	var w := Fabrica.anchura_abanico(0.175)
	var sin_solape: Dictionary = _tecnica(Fabrica.zigzag(Fabrica.alturas(0.45, w, 2)))["resumen"]
	assert_almost_eq(float(sin_solape["solape_medio_pct"]), 0.0, 1.0)
	var cuarto: Dictionary = _tecnica(Fabrica.zigzag(Fabrica.alturas(0.45, 0.75 * w, 2)))["resumen"]
	assert_almost_eq(float(cuarto["solape_medio_pct"]), 25.0, 1.0)
	assert_almost_eq(float(cuarto["solape_pct_correcto"]), 0.0, 0.01)
	var mucho: Dictionary = _tecnica(Fabrica.zigzag(Fabrica.alturas(0.45, 0.2 * w, 3)))["resumen"]
	assert_almost_eq(float(mucho["solape_medio_pct"]), 80.0, 1.0)


## Dos manos seguidas: la segunda vuelve a empezar por arriba "pausa_s" segundos
## después de terminar la primera.
func _dos_manos(pausa_s: float) -> Array[TelemetriaPistola]:
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas())
	var desfase := muestras[muestras.size() - 1].tiempo_s + pausa_s
	for m in Fabrica.zigzag(Fabrica.alturas_buenas()):
		m.tiempo_s += desfase
		muestras.append(m)
	return muestras


func test_el_solape_solo_se_mide_dentro_de_cada_mano() -> void:
	# Segunda mano enseguida (sin esperar el oreo): se reconoce porque vuelve arriba.
	var t := _tecnica(_dos_manos(1.0))
	var r: Dictionary = t["resumen"]
	assert_eq(int(r["num_pasadas"]), 8)
	assert_eq(int(r["num_manos"]), 2)
	assert_eq(int(r["pares_solape"]), 6, "3 pares por mano: la última de una mano y la primera de la otra no se comparan")
	assert_almost_eq(float(r["solape_pct_correcto"]), 100.0, 0.01, "ningún solape falso entre manos")
	var pasadas: Array = t["pasadas"]
	assert_eq(int(pasadas[3]["mano"]), 1)
	assert_eq(int(pasadas[4]["mano"]), 2)
	assert_false((pasadas[4] as Dictionary).has("solape_anterior_pct"), "la primera pasada de la mano no tiene solape")


func test_una_pausa_larga_empieza_otra_mano() -> void:
	var criterios := Fabrica.criterios()
	# Manos que no vuelven atrás: la segunda sigue bajando, pero tras una pausa larga.
	var muestras := Fabrica.zigzag(Fabrica.alturas(0.45, 0.06, 2))
	var desfase := muestras[muestras.size() - 1].tiempo_s + criterios.pausa_nueva_mano_s + 1.0
	for m in Fabrica.zigzag(Fabrica.alturas(0.33, 0.06, 2)):
		m.tiempo_s += desfase
		muestras.append(m)
	var r: Dictionary = _tecnica(muestras)["resumen"]
	assert_eq(int(r["num_manos"]), 2)
	assert_eq(int(r["pares_solape"]), 2)


func test_una_sola_mano_en_zigzag() -> void:
	var r: Dictionary = _tecnica(Fabrica.zigzag(Fabrica.alturas_buenas()))["resumen"]
	assert_eq(int(r["num_manos"]), 1, "el zigzag cambia de sentido pero sigue siendo la misma mano")


func test_solape_con_el_eje_real_del_abanico() -> void:
	# Mismas pasadas que la buena técnica (separación = media anchura de abanico),
	# pero con la pistola girada: el eje largo del abanico va a lo largo de la
	# pasada y la franja que pinta es estrecha (el alto del abanico), así que
	# las pasadas ya no se solapan.
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas())
	for m in muestras:
		m.eje_abanico = Vector3.RIGHT
	var girado: Dictionary = _tecnica(muestras)["resumen"]
	assert_almost_eq(float(girado["solape_medio_pct"]), 0.0, 1.0)
	var franja: float = (_tecnica(muestras)["pasadas"] as Array)[0]["anchura_abanico_m"]
	var alto := Fabrica.pistola().anchura_abanico_m * Fabrica.pistola().relacion_aspecto_abanico
	assert_almost_eq(franja, alto * 0.175 / 0.15, 0.001, "la franja mide el alto del abanico a 17,5 cm")


func test_solape_con_el_abanico_cerrado_por_el_regulador() -> void:
	# Abanico vertical pero cerrado a la mitad: la franja mide la mitad.
	var w := Fabrica.anchura_abanico(0.175)
	var muestras := Fabrica.zigzag(Fabrica.alturas(0.45, w / 4.0, 4))
	for m in muestras:
		m.anchura_abanico_m = Fabrica.pistola().anchura_abanico_m * 0.5
	var r: Dictionary = _tecnica(muestras)["resumen"]
	assert_almost_eq(float(r["solape_medio_pct"]), 50.0, 1.0, "separación de un cuarto de abanico abierto = 50 % del cerrado")


func test_arranques_y_paradas_encima_de_la_pieza() -> void:
	# Gatillo apretado en x = 0,3 y soltado en x = 0,8 (siempre encima de la pieza).
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas(), {"gatillo_on": 0.3, "gatillo_off": 0.8})
	var r: Dictionary = _tecnica(muestras)["resumen"]
	assert_eq(int(r["arranques_sobre_pieza"]), 4)
	assert_eq(int(r["paradas_sobre_pieza"]), 4)


func test_demasiado_cerca_y_lento() -> void:
	var muestras := Fabrica.zigzag(Fabrica.alturas(0.45, 0.06, 4),
			{"distancias": [0.10, 0.10, 0.10, 0.10], "velocidades": [0.15, 0.15, 0.15, 0.15]})
	var r: Dictionary = _tecnica(muestras)["resumen"]
	assert_almost_eq(float(r["distancia_media_m"]), 0.10, 0.0001)
	assert_almost_eq(float(r["distancia_pct_optimo"]), 0.0, 0.01)
	assert_almost_eq(float(r["distancia_pct_aceptable"]), 0.0, 0.01, "10 cm está fuera de 12–25 cm")
	assert_almost_eq(float(r["velocidad_media_m_s"]), 0.15, 0.0001)
	assert_almost_eq(float(r["velocidad_pct_optimo"]), 0.0, 0.01)


func test_distancia_irregular() -> void:
	# Dos pasadas a 16 cm y dos a 24 cm: media 20 cm, desviación 4 cm, la mitad del tiempo en óptimo.
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas(), {"distancias": [0.16, 0.24, 0.16, 0.24]})
	var r: Dictionary = _tecnica(muestras)["resumen"]
	assert_almost_eq(float(r["distancia_media_m"]), 0.20, 0.001)
	assert_almost_eq(float(r["distancia_desviacion_m"]), 0.04, 0.001)
	assert_almost_eq(float(r["distancia_pct_optimo"]), 50.0, 0.5)
	assert_almost_eq(float(r["distancia_pct_aceptable"]), 100.0, 0.01)


func test_pistola_inclinada() -> void:
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas(), {"angulos": [25.0, 25.0, 0.0, 0.0]})
	var r: Dictionary = _tecnica(muestras)["resumen"]
	assert_almost_eq(float(r["angulo_medio_grados"]), 12.5, 0.1)
	assert_almost_eq(float(r["angulo_pct_correcto"]), 50.0, 0.5)


func test_hueco_en_la_telemetria_no_cuenta_como_tiempo() -> void:
	var muestras: Array[TelemetriaPistola] = []
	muestras.append(Fabrica.muestra(0.0, 0.5, 0.25, 0.175, Vector3(0.45, 0, 0), true))
	muestras.append(Fabrica.muestra(10.0, 0.5, 0.25, 0.175, Vector3(0.45, 0, 0), true))
	var dts := MetricasTecnica.duraciones(muestras, Fabrica.criterios())
	assert_almost_eq(dts[0], Fabrica.criterios().intervalo_maximo_muestra_s, 0.0001)


func test_sin_telemetria_no_falla() -> void:
	var vacia: Array[TelemetriaPistola] = []
	var r: Dictionary = _tecnica(vacia)["resumen"]
	assert_eq(int(r["num_pasadas"]), 0)
	assert_almost_eq(float(r["distancia_media_m"]), 0.0, 0.0001)
