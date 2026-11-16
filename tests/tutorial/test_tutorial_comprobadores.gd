extends GutTest
## Lógica del tutorial con telemetría fabricada: el detector de pasadas en directo
## (que debe medir lo mismo que la evaluación) y el comprobador de cada paso
## (cuándo se supera y qué se le dice al alumno).

const F := preload("res://tests/tutorial/fabrica_tutorial.gd")
const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")


func _analizador() -> AnalizadorPasadasTutorial:
	return AnalizadorPasadasTutorial.new(F.criterios(), F.pistola())


## Pasadas en zigzag (ida y vuelta) a las alturas dadas, con buena técnica.
func _zigzag(ys: Array) -> Array[TelemetriaPistola]:
	var muestras: Array[TelemetriaPistola] = []
	var t := 0.0
	for k in ys.size():
		t = F.pasada_buena(muestras, t, ys[k], k % 2 == 0)
	return muestras


# --- Detector de pasadas ---------------------------------------------------------

func test_detecta_las_pasadas_al_soltar_el_gatillo() -> void:
	var separacion := Fabrica.anchura_abanico(0.175) / 2.0
	var muestras := _zigzag([0.45, 0.45 - separacion, 0.45 - 2.0 * separacion])
	var pasadas := F.alimentar(muestras, _analizador())
	assert_eq(pasadas.size(), 3, "tres pasadas")
	assert_false(pasadas[0].has("solape_anterior_pct"), "la primera no tiene con qué compararse")
	for k in [1, 2]:
		assert_almost_eq(float(pasadas[k]["solape_anterior_pct"]), 50.0, 1.0, "50 %% de solape en la pasada %d" % k)
	var p: Dictionary = pasadas[0]
	assert_eq(int(p["indice"]), 0)
	assert_almost_eq(float(p["longitud_m"]), 1.0, 0.02, "cruza el panel de 1 m")
	assert_almost_eq(float(p["velocidad_media_m_s"]), 0.45, 0.001)
	assert_almost_eq(float(p["variacion_velocidad_pct"]), 0.0, 0.1, "velocidad constante")
	assert_almost_eq(float(p["desviacion_lateral_m"]), 0.0, 0.001, "recta")
	assert_almost_eq(float(p["inclinacion_grados"]), 0.0, 0.1, "horizontal")
	assert_false(p["arranque_sobre_pieza"], "gatillo apretado fuera de la pieza")
	assert_false(p["parada_sobre_pieza"], "y soltado fuera")
	assert_almost_eq((p["centro_m"] as Vector3).y, 0.45, 0.001)


func test_mide_lo_mismo_que_la_evaluacion() -> void:
	var separacion := Fabrica.anchura_abanico(0.175) * 0.6
	var muestras := _zigzag([0.45, 0.45 - separacion, 0.45 - 2.0 * separacion, 0.45 - 2.7 * separacion])
	var analizador := _analizador()
	var en_directo := F.alimentar(muestras, analizador)
	en_directo.append_array(analizador.cerrar())
	var c := F.criterios()
	var completo: Array = MetricasTecnica.calcular(muestras, MetricasTecnica.duraciones(muestras, c), c, F.pistola())["pasadas"]
	assert_eq(en_directo.size(), completo.size(), "las mismas pasadas que MetricasTecnica sobre toda la práctica")
	for k in mini(en_directo.size(), completo.size()):
		assert_almost_eq(float(en_directo[k]["longitud_m"]), float(completo[k]["longitud_m"]), 0.001)
		assert_eq(en_directo[k].has("solape_anterior_pct"), completo[k].has("solape_anterior_pct"))
		if completo[k].has("solape_anterior_pct"):
			assert_almost_eq(float(en_directo[k]["solape_anterior_pct"]), float(completo[k]["solape_anterior_pct"]), 0.5,
				"mismo solape en la pasada %d" % k)


func test_cambio_de_sentido_sin_soltar_el_gatillo_tambien_cierra_la_pasada() -> void:
	var separacion := Fabrica.anchura_abanico(0.175) / 2.0
	var muestras := Fabrica.zigzag(Fabrica.alturas(0.45, separacion, 3), {"sin_soltar": true})
	var analizador := _analizador()
	var en_directo := F.alimentar(muestras, analizador)
	assert_eq(en_directo.size(), 2, "las dos primeras se cierran al cambiar de sentido, sin soltar")
	en_directo.append_array(analizador.cerrar())
	assert_eq(en_directo.size(), 3, "la última, al cerrar")


func test_la_ventana_de_telemetria_no_crece_sin_limite() -> void:
	var separacion := Fabrica.anchura_abanico(0.175) / 2.0
	var ys := []
	for k in 8:
		ys.append(0.45 - fmod(k * separacion, 0.4))
	var muestras := _zigzag(ys)
	var analizador := _analizador()
	assert_eq(F.alimentar(muestras, analizador).size(), 8)
	assert_lt(analizador.muestras_en_ventana(), muestras.size() / 3, "solo guarda la última pasada y lo que viene después")
	# Mucho rato con el gatillo suelto: se resume en dos muestras.
	var quietas: Array[TelemetriaPistola] = []
	F.quieta(quietas, muestras[muestras.size() - 1].tiempo_s + 0.1, 1.2, 0.2, 0.175, 20.0)
	var antes := analizador.muestras_en_ventana()
	F.alimentar(quietas, analizador)
	assert_lte(analizador.muestras_en_ventana(), antes + 2)


# --- Paso 1: distancia ---------------------------------------------------------

func test_distancia_se_supera_manteniendola_los_segundos_pedidos() -> void:
	var c := F.comprobador(F.paso_distancia())
	assert_is(c, ComprobadorTutorialDistancia)
	var muestras: Array[TelemetriaPistola] = []
	F.quieta(muestras, 0.0, 0.5, 0.25, 0.175, 2.0)
	F.alimentar(muestras, null, c)
	assert_false(c.superado())
	assert_almost_eq(c.progreso(), 2.0 / 3.0, 0.02)
	assert_eq(c.tono_aviso, ComprobadorPasoTutorial.TONO_BIEN)
	muestras.clear()
	F.quieta(muestras, 2.0, 0.5, 0.25, 0.175, 1.2)
	F.alimentar(muestras, null, c)
	assert_true(c.superado(), "3 s seguidos a 17,5 cm y perpendicular")
	assert_eq(c.progreso(), 1.0)
	assert_string_contains(c.aviso, "Conseguido")
	assert_true(c.se_supera_en_directo())


func test_distancia_avisa_de_lo_que_falla() -> void:
	var casos := [
		[0.10, 0.0, false, "Demasiado cerca"],
		[0.30, 0.0, false, "Demasiado lejos"],
		[0.175, 15.0, false, "inclinada"],
		[0.175, 0.0, true, "Suelta el gatillo"],
	]
	for caso: Array in casos:
		var c := F.comprobador(F.paso_distancia())
		var muestras: Array[TelemetriaPistola] = []
		F.quieta(muestras, 0.0, 0.5, 0.25, caso[0], 4.0, caso[2], caso[1])
		F.alimentar(muestras, null, c)
		assert_false(c.superado(), "no se supera: %s" % caso[3])
		assert_eq(c.progreso(), 0.0)
		assert_string_contains(c.aviso, caso[3])
		assert_eq(c.tono_aviso, ComprobadorPasoTutorial.TONO_MAL)
	var fuera := F.comprobador(F.paso_distancia())
	var lejos: Array[TelemetriaPistola] = []
	F.quieta(lejos, 0.0, 1.5, 0.25, 0.175, 1.0)
	F.alimentar(lejos, null, fuera)
	assert_string_contains(fuera.aviso, "Apunta a la pieza")


func test_distancia_salir_del_rango_reinicia_pero_un_temblor_no() -> void:
	var c := F.comprobador(F.paso_distancia()) as ComprobadorTutorialDistancia
	var muestras: Array[TelemetriaPistola] = []
	var t := F.quieta(muestras, 0.0, 0.5, 0.25, 0.175, 2.0)
	t = F.quieta(muestras, t, 0.5, 0.25, 0.30, 1.0)
	F.quieta(muestras, t, 0.5, 0.25, 0.175, 2.0)
	F.alimentar(muestras, null, c)
	assert_false(c.superado(), "1 s fuera de rango: vuelve a empezar")
	assert_almost_eq(c.mejor_s, 2.0, 0.05)
	assert_false(c.lineas_resultado().is_empty())

	var con_temblor := F.comprobador(F.paso_distancia())
	muestras.clear()
	t = F.quieta(muestras, 0.0, 0.5, 0.25, 0.175, 1.5)
	t = F.quieta(muestras, t, 0.5, 0.25, 0.30, 0.1)
	F.quieta(muestras, t, 0.5, 0.25, 0.175, 1.7)
	F.alimentar(muestras, null, con_temblor)
	assert_true(con_temblor.superado(), "0,1 s fuera (menos que el margen) no reinicia la cuenta")


# --- Paso 2: pasada recta ---------------------------------------------------------

func test_pasada_recta_se_supera_con_dos_buenas_seguidas() -> void:
	var c := F.comprobador(F.paso_pasada()) as ComprobadorTutorialPasada
	var analizador := _analizador()
	var muestras: Array[TelemetriaPistola] = []
	var t := F.pasada_buena(muestras, 0.0, 0.25, true)
	F.alimentar(muestras, analizador, c)
	assert_eq(c.buenas_seguidas, 1)
	assert_false(c.superado())
	assert_almost_eq(c.progreso(), 0.5, 0.001)
	assert_string_contains(c.aviso, "Pasada buena")
	assert_eq(c.texto_progreso(), "1 de 2 pasadas buenas seguidas")
	muestras.clear()
	F.pasada_buena(muestras, t, 0.25, false)
	F.alimentar(muestras, analizador, c)
	assert_true(c.superado())
	assert_eq(c.pasadas_hechas, 2)


func _valorar_una(muestras: Array[TelemetriaPistola]) -> ComprobadorTutorialPasada:
	var c := F.comprobador(F.paso_pasada()) as ComprobadorTutorialPasada
	F.alimentar(muestras, _analizador(), c)
	assert_eq(c.pasadas_hechas, 1, "se detecta la pasada")
	return c


func test_pasada_lenta_o_rapida() -> void:
	var muestras: Array[TelemetriaPistola] = []
	F.pasada_buena(muestras, 0.0, 0.25, true, 0.2)
	var c := _valorar_una(muestras)
	assert_eq(c.buenas_seguidas, 0)
	assert_string_contains(c.aviso, "Demasiado lenta")
	assert_eq(c.tono_aviso, ComprobadorPasoTutorial.TONO_MAL)
	muestras.clear()
	F.pasada_buena(muestras, 0.0, 0.25, true, 0.9)
	assert_string_contains(_valorar_una(muestras).aviso, "Demasiado rápida")


func test_pasada_con_el_gatillo_apretado_encima_de_la_pieza() -> void:
	var muestras: Array[TelemetriaPistola] = []
	F.pasada_libre(muestras, 0.0, func(_x: float) -> float: return 0.25, func(_x: float) -> float: return 0.45,
		0.175, 0.1, 1.1)
	assert_string_contains(_valorar_una(muestras).aviso, "Aprieta el gatillo antes de entrar")
	muestras.clear()
	F.pasada_libre(muestras, 0.0, func(_x: float) -> float: return 0.25, func(_x: float) -> float: return 0.45,
		0.175, 0.3, 1.1)
	var corta := _valorar_una(muestras).aviso
	assert_string_contains(corta, "Pasada corta", "si además se queda corta, eso va primero")
	assert_string_contains(corta, "mínimo 80 cm")


func test_pasada_ondulada() -> void:
	var muestras: Array[TelemetriaPistola] = []
	F.pasada_libre(muestras, 0.0, func(x: float) -> float: return 0.25 + 0.05 * sin(TAU * 2.0 * x),
		func(_x: float) -> float: return 0.45)
	var c := _valorar_una(muestras)
	assert_string_contains(c.aviso, "ondula")


func test_pasada_torcida() -> void:
	var muestras: Array[TelemetriaPistola] = []
	F.pasada_libre(muestras, 0.0, func(x: float) -> float: return 0.05 + 0.4 * x, func(_x: float) -> float: return 0.45)
	assert_string_contains(_valorar_una(muestras).aviso, "torcida")


func test_pasada_a_velocidad_irregular() -> void:
	var muestras: Array[TelemetriaPistola] = []
	F.pasada_libre(muestras, 0.0, func(_x: float) -> float: return 0.25,
		func(x: float) -> float: return 0.3 if x < 0.5 else 0.6)
	var c := _valorar_una(muestras)
	assert_string_contains(c.aviso, "irregular", "media 0,4 m/s (en rango) pero varía un 35 %")


func test_una_pasada_mala_corta_la_racha() -> void:
	var c := F.comprobador(F.paso_pasada()) as ComprobadorTutorialPasada
	var analizador := _analizador()
	var muestras: Array[TelemetriaPistola] = []
	var t := F.pasada_buena(muestras, 0.0, 0.25, true)
	t = F.pasada_buena(muestras, t, 0.25, false, 0.2)
	t = F.pasada_buena(muestras, t, 0.25, true)
	F.alimentar(muestras, analizador, c)
	assert_false(c.superado(), "buena, mala, buena: no son dos seguidas")
	assert_eq(c.buenas_seguidas, 1)
	assert_eq(c.mejor_racha, 1)
	muestras.clear()
	F.pasada_buena(muestras, t, 0.25, false)
	F.alimentar(muestras, analizador, c)
	assert_true(c.superado())


# --- Paso 3: solape ---------------------------------------------------------------

func _solape_con_separacion(fraccion_abanico: float, pasadas: int = 3) -> ComprobadorTutorialSolape:
	var c := F.comprobador(F.paso_solape()) as ComprobadorTutorialSolape
	var separacion := Fabrica.anchura_abanico(0.175) * fraccion_abanico
	var ys := []
	for k in pasadas:
		ys.append(0.45 - separacion * k)
	F.alimentar(_zigzag(ys), _analizador(), c)
	return c


func test_solape_se_supera_con_dos_solapes_buenos() -> void:
	var c := _solape_con_separacion(0.5)
	assert_true(c.superado(), "tres pasadas al 50 %")
	assert_almost_eq(c.ultimo_solape_pct, 50.0, 1.0)
	assert_eq(c.mejor_racha, 2)


func test_solape_escaso_o_excesivo() -> void:
	var escaso := _solape_con_separacion(0.9)
	assert_false(escaso.superado())
	assert_string_contains(escaso.aviso, "Solape escaso")
	var excesivo := _solape_con_separacion(0.1)
	assert_false(excesivo.superado())
	assert_string_contains(excesivo.aviso, "Solape excesivo")


func test_la_primera_pasada_no_cuenta_ni_para_bien_ni_para_mal() -> void:
	var c := _solape_con_separacion(0.5, 1)
	assert_eq(c.tono_aviso, ComprobadorPasoTutorial.TONO_NEUTRO)
	assert_string_contains(c.aviso, "Primera pasada")
	assert_eq(c.pares_buenos, 0)


# --- Paso 4: pieza entera -------------------------------------------------------------

func _resultado(nota: float, en_tolerancia: float, sin_cubrir: float) -> ResultadoEvaluacion:
	var r := ResultadoEvaluacion.new()
	r.nota = nota
	r.nota_maxima = 10.0
	r.porcentaje_en_tolerancia = en_tolerancia
	r.porcentaje_sin_cubrir = sin_cubrir
	r.recomendaciones = PackedStringArray(["Baja un poco la velocidad.", "Solapa más.", "Otro consejo."])
	return r


func test_pieza_entera_se_decide_con_la_evaluacion() -> void:
	var c := F.comprobador(F.paso_pieza()) as ComprobadorTutorialPieza
	assert_false(c.se_supera_en_directo(), "hay que pulsar TERMINAR")
	c.registrar_resultado(_resultado(6.2, 72.0, 2.0))
	assert_true(c.superado())
	var lineas := c.lineas_resultado()
	assert_eq(lineas.size(), 3 + 2, "tres condiciones y dos consejos")
	assert_string_contains(lineas[0], "Cumple: Nota: 6,2 (mínimo 5,0)")

	# Si falla, dice qué condición, con qué valor y cuál era el límite.
	for caso: Array in [[4.0, 72.0, 2.0, "No cumple: Nota: 4,0 (mínimo 5,0)"],
			[6.0, 40.0, 2.0, "No cumple: Superficie con el espesor correcto: 40 % (mínimo 60 %)"],
			[6.0, 72.0, 9.0, "No cumple: Falta de cubrición: 9 % (máximo 5 %)"]]:
		var otro := F.comprobador(F.paso_pieza()) as ComprobadorTutorialPieza
		otro.registrar_resultado(_resultado(caso[0], caso[1], caso[2]))
		assert_false(otro.superado())
		assert_string_contains("\n".join(otro.lineas_resultado()), caso[3])
		assert_true(otro.resumen().has("falla"))

	var sin_nota := F.comprobador(F.paso_pieza())
	sin_nota.registrar_resultado(null)
	assert_false(sin_nota.superado(), "si la evaluación no llega, no se supera")


## Resultado con el mapa de espesor de la evaluación: 'sin_cubrir' es el rectángulo de texels sin pintura.
func _resultado_con_mapa(sin_cubrir: Rect2i) -> ResultadoEvaluacionCompleto:
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, sin_cubrir, 0.0)
	# Dónde está cada texel (la fila 0 es el borde de arriba, y = 0,5 m).
	mapa.posicion_m.resize(mapa.num_texels())
	for iy in mapa.alto:
		for ix in mapa.ancho:
			mapa.posicion_m[mapa.indice(ix, iy)] = Vector3((ix + 0.5) / mapa.ancho * Fabrica.ANCHO_PANEL,
					Fabrica.ALTO_PANEL - (iy + 0.5) / mapa.alto * Fabrica.ALTO_PANEL, 0.0)
	var r := ResultadoEvaluacionCompleto.new()
	r.nota = 6.0
	r.nota_maxima = 10.0
	r.porcentaje_en_tolerancia = 80.0
	r.porcentaje_sin_cubrir = 12.0
	r.mapa = mapa
	r.espesor_seco_um = MetricasEspesor.espesor_seco(mapa, Fabrica.producto())
	r.umbral_sin_cubrir_um = 2.0
	return r


func test_pieza_entera_dice_donde_repasar_lo_que_ha_quedado_sin_cubrir() -> void:
	# Panel de 1 × 0,5 m, 100 × 50 texels: la fila 0 es el borde de arriba.
	var casos := {
		"abajo": [Rect2i(0, 40, 100, 10), "Repasa el borde de abajo"],
		"arriba": [Rect2i(0, 0, 100, 10), "Repasa el borde de arriba"],
		"lados": [Rect2i(0, 15, 12, 20), "Repasa los bordes de los lados"],
		"centro": [Rect2i(35, 18, 30, 14), "Repasa el centro"],
	}
	for donde: String in casos:
		var c := F.comprobador(F.paso_pieza()) as ComprobadorTutorialPieza
		c.registrar_resultado(_resultado_con_mapa(casos[donde][0]))
		assert_false(c.superado(), donde)
		var texto := "\n".join(c.lineas_resultado())
		assert_string_contains(texto, "No cumple: Falta de cubrición: 12 % (máximo 5 %). " + str(casos[donde][1]), donde)
		assert_eq(c._donde_falta_cubrir(_resultado_con_mapa(casos[donde][0])), StringName(donde))
	# Sin mapa (resultado sin los datos de la evaluación completa), una pista general.
	var sin_mapa := F.comprobador(F.paso_pieza()) as ComprobadorTutorialPieza
	sin_mapa.registrar_resultado(_resultado(6.0, 72.0, 12.0))
	assert_string_contains("\n".join(sin_mapa.lineas_resultado()), "No cumple: Falta de cubrición: 12 % (máximo 5 %). Repasa las zonas que han quedado sin pintar.")


func test_pieza_entera_la_pista_de_espesor_dice_si_va_fina_o_gruesa() -> void:
	var paso := F.paso_pieza()
	var fino := _resultado_con_mapa(Rect2i(0, 0, 1, 1))
	fino.porcentaje_en_tolerancia = 30.0
	fino.porcentaje_sin_cubrir = 0.0
	fino.espesor_medio_um = 10.0
	fino.espesor_tolerancia_min_um = 15.0
	fino.espesor_tolerancia_max_um = 25.0
	var c := F.comprobador(paso) as ComprobadorTutorialPieza
	c.registrar_resultado(fino)
	assert_string_contains("\n".join(c.lineas_resultado()), "La capa ha quedado fina")
	var grueso := fino.duplicate() as ResultadoEvaluacionCompleto
	grueso.espesor_medio_um = 31.0
	var d := F.comprobador(paso) as ComprobadorTutorialPieza
	d.registrar_resultado(grueso)
	assert_string_contains("\n".join(d.lineas_resultado()), "La capa ha quedado gruesa")


func test_pieza_entera_cuenta_las_pasadas_en_directo() -> void:
	var c := F.comprobador(F.paso_pieza()) as ComprobadorTutorialPieza
	c.pasadas_previstas = 4
	var separacion := Fabrica.anchura_abanico(0.175) / 2.0
	F.alimentar(_zigzag([0.45, 0.45 - separacion]), _analizador(), c)
	assert_eq(c.pasadas_hechas, 2)
	assert_almost_eq(c.progreso(), 0.5, 0.001)
	assert_string_contains(c.aviso, "bien")
	assert_false(c.superado(), "en directo nunca se supera")


func test_crear_sin_paso_o_de_tipo_desconocido() -> void:
	assert_null(ComprobadorPasoTutorial.crear(null, F.criterios(), F.pistola(), F.pieza()))
	assert_null(ComprobadorPasoTutorial.crear(PasoTutorial.new(), F.criterios(), F.pistola(), F.pieza()))
