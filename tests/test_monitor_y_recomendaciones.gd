extends GutTest
## Indicadores en directo (MonitorEnVivo), recomendaciones y formato de números.

var _criterios: CriteriosEvaluacion


func before_each() -> void:
	_criterios = CriteriosEvaluacion.new()
	_criterios.distancia_aceptable_min_m = 0.12
	_criterios.distancia_optima_min_m = 0.15
	_criterios.distancia_optima_max_m = 0.20
	_criterios.distancia_aceptable_max_m = 0.25
	# Velocidad correcta 0,45 m/s con ± 33,3 %: la ventana de 0,3 a 0,6 m/s.
	_criterios.velocidad_correcta_m_s = 0.45
	_criterios.velocidad_tolerancia_pct = 100.0 / 3.0
	_criterios.angulo_maximo_grados = 10.0
	_criterios.solape_objetivo_pct = 50.0
	_criterios.solape_tolerancia_pct = 15.0


func _muestra(t: float, distancia: float, apunta: bool = true, gatillo: bool = true) -> TelemetriaPistola:
	var m := TelemetriaPistola.new()
	m.tiempo_s = t
	m.distancia_superficie_m = distancia
	m.apunta_a_pieza = apunta
	m.gatillo_pulsado = gatillo
	m.velocidad_m_s = Vector3(0.45, 0.0, 0.0)
	m.angulo_normal_grados = 5.0
	return m


func _resultado_bueno() -> ResultadoEvaluacion:
	var r := ResultadoEvaluacion.new()
	r.nota = 9.0
	r.nota_maxima = 10.0
	r.espesor_medio_um = 20.0
	r.distancia_media_m = 0.17
	r.distancia_desviacion_m = 0.01
	r.velocidad_media_m_s = 0.45
	r.angulo_medio_grados = 4.0
	r.solape_medio_pct = 50.0
	return r


# --- MonitorEnVivo ----------------------------------------------------------------

func test_clasificar() -> void:
	assert_eq(MonitorEnVivo.clasificar(0.17, 0.15, 0.2, 0.12, 0.25), MonitorEnVivo.OPTIMO)
	assert_eq(MonitorEnVivo.clasificar(0.13, 0.15, 0.2, 0.12, 0.25), MonitorEnVivo.ACEPTABLE)
	assert_eq(MonitorEnVivo.clasificar(0.30, 0.15, 0.2, 0.12, 0.25), MonitorEnVivo.FUERA)


func test_monitor_lee_y_clasifica() -> void:
	var monitor := MonitorEnVivo.new(_criterios)
	assert_eq(monitor.estado_distancia(), MonitorEnVivo.SIN_DATO)
	monitor.registrar_telemetria(_muestra(0.0, 0.17))
	assert_almost_eq(monitor.distancia_m, 0.17, 0.0001, "la primera lectura no se suaviza")
	assert_eq(monitor.estado_distancia(), MonitorEnVivo.OPTIMO)
	assert_eq(monitor.estado_velocidad(), MonitorEnVivo.OPTIMO)
	assert_eq(monitor.estado_angulo(), MonitorEnVivo.OPTIMO)
	for k in 60:
		monitor.registrar_telemetria(_muestra(0.02 * (k + 1), 0.30))
	assert_almost_eq(monitor.distancia_m, 0.30, 0.01, "tras ~1 s el suavizado alcanza el valor nuevo")
	assert_eq(monitor.estado_distancia(), MonitorEnVivo.FUERA)
	monitor.registrar_telemetria(_muestra(1.3, 0.0, false))
	assert_eq(monitor.estado_distancia(), MonitorEnVivo.SIN_DATO, "sin apuntar a la pieza no hay distancia")


func test_monitor_cuenta_gatillo_sobre_pieza_y_pintura() -> void:
	var monitor := MonitorEnVivo.new(_criterios)
	monitor.registrar_gatillo(true, _muestra(0.0, 0.17, true))
	monitor.registrar_gatillo(false, _muestra(1.0, 0.17, false))
	monitor.registrar_gatillo(true, _muestra(2.0, 0.17, false))
	monitor.registrar_gatillo(false, _muestra(3.0, 0.17, true))
	assert_eq(monitor.arranques_sobre_pieza, 1)
	assert_eq(monitor.paradas_sobre_pieza, 1)
	monitor.registrar_pintura(2.0, 1.2)
	monitor.registrar_pintura(2.0, 0.8)
	assert_almost_eq(monitor.eficiencia(), 0.5, 0.0001)
	monitor.reiniciar()
	assert_eq(monitor.pintura_emitida_ml, 0.0)
	assert_eq(monitor.eficiencia(), 0.0)


func test_historia_de_distancia_limitada_a_la_ventana() -> void:
	var monitor := MonitorEnVivo.new(_criterios)
	for k in 30:
		monitor.registrar_telemetria(_muestra(float(k), 0.17))
	assert_lte(monitor.historia_distancia[monitor.historia_distancia.size() - 1].x - monitor.historia_distancia[0].x,
		MonitorEnVivo.VENTANA_GRAFICA_S)


# --- Recomendaciones ----------------------------------------------------------------

func test_buen_resultado_da_un_mensaje_positivo() -> void:
	var lista := Recomendaciones.generar(_resultado_bueno(), _criterios, null, null)
	assert_eq(lista.size(), 1)
	assert_eq(lista[0]["tipo"], "bien")


func test_detecta_problemas_de_tecnica() -> void:
	var r := _resultado_bueno()
	r.distancia_media_m = 0.10
	r.velocidad_media_m_s = 0.15
	r.angulo_medio_grados = 18.0
	r.arranques_sobre_pieza = 2
	var tipos := Recomendaciones.generar(r, _criterios, null, null).map(func(x: Dictionary) -> String: return x["tipo"])
	for tipo in ["distancia", "velocidad", "angulo", "gatillo"]:
		assert_has(tipos, tipo)
	var textos := Recomendaciones.principales(r, _criterios, null, null, 10)
	assert_string_contains(" ".join(textos), "cerca")
	assert_string_contains(" ".join(textos), "10,0 cm")


func test_espesor_fuera_de_especificacion() -> void:
	var producto := Fichas.producto("imprimacion_epoxi")
	var pieza := Fichas.pieza("panel_plano")
	var r := _resultado_bueno()
	r.espesor_medio_um = pieza.maximo_seco_um(producto) * 2.0
	var lista := Recomendaciones.generar(r, _criterios, pieza, producto)
	assert_eq(lista[0]["tipo"], "espesor", "lo más grave va primero")
	assert_string_contains(lista[0]["texto"], "gruesa")


func test_defecto_en_zona_critica_anade_su_consejo() -> void:
	var pieza := Fichas.pieza("panel_remachado")
	var remaches: ZonaEvaluacion = pieza.zonas.filter(func(z: ZonaEvaluacion) -> bool: return z.id == "remaches")[0]
	var r := _resultado_bueno()
	r.anadir_defecto("descuelgue", "te paraste 1,5 s a 12 cm", remaches.regiones_uv[0].get_center(), 0.8)
	var lista := Recomendaciones.generar(r, _criterios, pieza, Fichas.producto(pieza.producto_id))
	assert_eq(lista[0]["tipo"], "defecto", "el defecto va primero")
	assert_string_contains(lista[0]["texto"], "te paraste 1,5 s a 12 cm")
	assert_string_contains(lista[0]["texto"], remaches.nombre.to_lower(), "nombra la zona")
	assert_eq(lista[1]["tipo"], "zona", "seguido del consejo de la zona")
	assert_string_contains(lista[1]["texto"], remaches.consejo)


func test_sin_resultado_no_hay_recomendaciones() -> void:
	assert_true(Recomendaciones.generar(null, _criterios, null, null).is_empty())


# --- Formato -----------------------------------------------------------------------

func test_formato_espanol() -> void:
	assert_eq(FormatoUI.decimal(7.456, 1), "7,5")
	assert_eq(FormatoUI.decimal(7.0, 1), "7,0")
	assert_eq(FormatoUI.decimal(15.0, 0), "15")
	assert_eq(FormatoUI.decimal(0.05, 2), "0,05")
	assert_eq(FormatoUI.centimetros(0.153), "15,3 cm")
	assert_eq(FormatoUI.reloj(75.9), "01:15")
	assert_eq(FormatoUI.rango(15.0, 25.0, 0, "µm"), "15–25 µm")
	assert_eq(FormatoUI.fecha_corta("2026-11-04T10:15:30"), "04/11 10:15")


func test_leyenda_de_resultados_con_los_colores_del_mapa_de_calor() -> void:
	# La leyenda de la pantalla de resultados debe coincidir con lo que pinta
	# evaluation/ sobre la pieza: falta (bajo), bien (objetivo) y sobra (alto).
	var u := {"objetivo": 20.0, "minimo": 15.0, "maximo": 25.0, "sin_cubrir": 2.0, "descuelgue": 40.0}
	assert_eq(PantallaResultados.COLOR_LEYENDA_BIEN.to_html(false), MapaCalor.color_de(20.0, u).to_html(false))
	assert_eq(PantallaResultados.COLOR_LEYENDA_FALTA.to_html(false), (MapaCalor.BANDAS[1][1] as Color).to_html(false))
	assert_eq(PantallaResultados.COLOR_LEYENDA_SOBRA.to_html(false), (MapaCalor.BANDAS[3][2] as Color).to_html(false))
