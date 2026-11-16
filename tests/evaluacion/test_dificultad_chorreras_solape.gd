extends GutTest
## Niveles de dificultad (data/dificultad/), chorreras en la nota y solape (evaluation/).

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")


func after_each() -> void:
	GestorSesion.restablecer()


# --- Niveles de dificultad -----------------------------------------------------------

func test_hay_tres_niveles_validos_y_ordenados() -> void:
	var perfiles := Fichas.dificultades()
	var ids := PackedStringArray()
	for perfil in perfiles:
		ids.append(perfil.id)
		assert_eq(perfil.validar(), PackedStringArray(), "%s es correcto" % perfil.id)
	assert_eq(ids, PackedStringArray(["facil", "medio", "dificil"]), "de menos a más exigente")


func test_cada_nivel_cambia_todas_las_tolerancias() -> void:
	var base := Fabrica.criterios()
	var facil := Fichas.dificultad("facil").aplicar(base)
	var medio := Fichas.dificultad("medio").aplicar(base)
	var dificil := Fichas.dificultad("dificil").aplicar(base)
	assert_eq(base.dificultad_id, "", "los criterios base no se tocan")
	assert_eq(medio.dificultad_nombre, "Medio")
	assert_eq(medio.validar(), PackedStringArray())
	# Distancia, velocidad, ángulo, solape, espesor y defectos: fácil ⊇ medio ⊇ difícil.
	assert_lte(facil.distancia_aceptable_min_m, medio.distancia_aceptable_min_m)
	assert_gte(facil.distancia_aceptable_max_m, medio.distancia_aceptable_max_m)
	assert_lte(medio.distancia_aceptable_max_m - medio.distancia_aceptable_min_m + 1e-6,
			medio.distancia_aceptable_max_m - medio.distancia_aceptable_min_m + 1e-6)
	assert_gt(dificil.distancia_aceptable_min_m, medio.distancia_aceptable_min_m)
	assert_gt(facil.velocidad_tolerancia_pct, medio.velocidad_tolerancia_pct)
	assert_gt(medio.velocidad_tolerancia_pct, dificil.velocidad_tolerancia_pct)
	assert_gt(facil.angulo_maximo_grados, medio.angulo_maximo_grados)
	assert_gt(medio.angulo_maximo_grados, dificil.angulo_maximo_grados)
	assert_gt(facil.solape_tolerancia_pct, dificil.solape_tolerancia_pct)
	assert_gt(facil.tolerancia_solape_superior(), dificil.tolerancia_solape_superior())
	assert_gt(facil.factor_tolerancia_espesor, dificil.factor_tolerancia_espesor)
	assert_lt(facil.factor_penalizacion_defectos, dificil.factor_penalizacion_defectos)
	assert_lt(facil.factor_penalizacion_uniformidad, medio.factor_penalizacion_uniformidad)
	assert_lt(medio.factor_penalizacion_uniformidad, dificil.factor_penalizacion_uniformidad)
	assert_gt(medio.factor_tolerancia_espesor, dificil.factor_tolerancia_espesor)
	assert_gt(facil.longitud_minima_chorrera_m, dificil.longitud_minima_chorrera_m)


func test_la_ventana_de_velocidad_es_proporcional_a_la_velocidad_correcta() -> void:
	# Sin velocidades fijas: el centro es la velocidad correcta y la anchura la del nivel (en %).
	var base := Fabrica.criterios()
	for id in ["facil", "medio", "dificil"]:
		var perfil := Fichas.dificultad(id)
		var c := perfil.aplicar(base)
		c.velocidad_correcta_m_s = 0.32
		assert_almost_eq(c.velocidad_optima_min_m_s, 0.32 * (1.0 - perfil.velocidad_tolerancia_pct / 100.0), 1e-6, id)
		assert_almost_eq(c.velocidad_optima_max_m_s, 0.32 * (1.0 + perfil.velocidad_tolerancia_pct / 100.0), 1e-6, id)
		c.velocidad_correcta_m_s = 0.64
		assert_almost_eq(c.velocidad_optima_max_m_s - c.velocidad_optima_min_m_s,
				2.0 * 0.64 * perfil.velocidad_tolerancia_pct / 100.0, 1e-6, "al doble de velocidad correcta, ventana el doble de ancha")
	var sin_calcular := Fichas.dificultad("facil").aplicar(base)
	sin_calcular.velocidad_correcta_m_s = 0.0
	assert_eq(sin_calcular.velocidad_optima_min_m_s, 0.0, "sin velocidad correcta no hay ventana")


func test_la_tolerancia_de_espesor_se_ensancha_o_estrecha() -> void:
	# Producto de prueba: objetivo 20 µm, de 15 a 25. Cada nivel multiplica esa anchura por su factor
	# (el del fichero de data/dificultad/): Fácil permisivo, Medio razonable y Difícil como el taller real.
	var base := Fabrica.criterios()
	for id in ["facil", "medio", "dificil"]:
		var perfil := Fichas.dificultad(id)
		var u := MetricasEspesor.umbrales(Fabrica.pieza(), Fabrica.producto(), perfil.aplicar(base))
		assert_almost_eq(float(u["minimo"]), 20.0 - 5.0 * perfil.factor_tolerancia_espesor, 0.001, "%s: por debajo" % id)
		assert_almost_eq(float(u["maximo"]), 20.0 + 5.0 * perfil.factor_tolerancia_espesor, 0.001, "%s: por encima" % id)
		assert_almost_eq(float(u["objetivo"]), 20.0, 0.001, "el objetivo no cambia")
	assert_almost_eq(Fichas.dificultad("dificil").factor_tolerancia_espesor, 1.0, 0.001, "Difícil: la de la hoja técnica")
	assert_gt(Fichas.dificultad("medio").factor_tolerancia_espesor, 1.0, "Medio: algo más ancha que la hoja técnica")
	assert_gt(Fichas.dificultad("facil").factor_tolerancia_espesor, Fichas.dificultad("medio").factor_tolerancia_espesor)


func test_la_falta_de_uniformidad_resta_menos_en_facil_y_medio() -> void:
	# Mismo resultado irregular (desviación del 25 % de la media): la uniformidad puntúa más cuanto
	# menos exige el nivel.
	var espesor := {"ponderado": {"en_tolerancia_pct": 100.0, "medio_um": 20.0, "desviacion_um": 5.0}, "zonas": []}
	var uniformidad := {}
	for id in ["facil", "medio", "dificil"]:
		var sesion := Fabrica.sesion([] as Array[TelemetriaPistola])
		sesion.criterios = Fichas.dificultad(id).aplicar(Fabrica.criterios())
		var c := Calificador.calificar(espesor, {}, 0.65, [] as Array[Dictionary], sesion)
		uniformidad[id] = float(c["parciales"]["uniformidad"])
	assert_gt(float(uniformidad["facil"]), float(uniformidad["medio"]))
	assert_gt(float(uniformidad["medio"]), float(uniformidad["dificil"]))
	assert_almost_eq(float(uniformidad["dificil"]), 0.5, 0.001, "Difícil: lo de data/evaluacion/ (25 % de un máximo del 50 %)")


func test_la_misma_practica_saca_mas_nota_en_facil_que_en_dificil() -> void:
	# Algo lejos (21 cm), algo deprisa (0,62 m/s), algo inclinada (8°) y un poco gruesa.
	var n := Fabrica.alturas_buenas().size()
	var opciones := {"distancias": [], "velocidades": [], "angulos": []}
	for k in n:
		opciones["distancias"].append(0.21)
		opciones["velocidades"].append(0.62)
		opciones["angulos"].append(8.0)
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas(), opciones)
	var notas := {}
	for id in ["facil", "medio", "dificil"]:
		var s := Fabrica.sesion(muestras)
		s.criterios = Fichas.dificultad(id).aplicar(Fabrica.criterios())
		var r := Evaluador.evaluar(s, Fabrica.mapa_uniforme(26.0))
		notas[id] = r.nota
		assert_eq(r.dificultad_id, id, "el informe dice el nivel")
		assert_eq(r.a_diccionario()["dificultad"], Fichas.dificultad(id).nombre)
		assert_string_contains(ExportadorInforme.a_csv(r), Fichas.dificultad(id).nombre)
	gut.p("Notas: fácil %.2f, medio %.2f, difícil %.2f" % [notas["facil"], notas["medio"], notas["dificil"]])
	assert_gt(float(notas["facil"]), float(notas["medio"]))
	assert_gt(float(notas["medio"]), float(notas["dificil"]))


func test_el_gestor_elige_el_nivel_y_da_los_criterios_de_la_practica() -> void:
	GestorSesion.restablecer()
	assert_eq(GestorSesion.dificultad, GestorSesion.configuracion.dificultad_por_defecto)
	assert_true(GestorSesion.establecer_dificultad("dificil"))
	assert_false(GestorSesion.establecer_dificultad("imposible"), "solo los de data/dificultad/")
	var pieza := Fichas.pieza("panel_plano")
	var criterios := GestorSesion.criterios_practica(pieza)
	assert_eq(criterios.dificultad_id, "dificil")
	assert_same(GestorSesion.criterios_practica(pieza), criterios, "se guarda, no se copia cada vez")
	assert_eq(Fichas.criterios(pieza.criterios_evaluacion_id).dificultad_id, "", "la ficha de data/ no se toca")
	GestorSesion.estado = GestorSesion.ESTADO_PINTANDO
	assert_false(GestorSesion.establecer_dificultad("facil"), "con la práctica en marcha no se cambia")
	GestorSesion.estado = GestorSesion.ESTADO_MENU


# --- Chorreras ---------------------------------------------------------------------

## Mapa uniforme en tolerancia con las capas de paint/: chorreras de "longitudes" (m)
## en columnas separadas.
func _mapa_con_chorreras(longitudes: Array) -> MapaEspesor:
	var mapa := Fabrica.mapa_uniforme(20.0)
	var caida := PackedFloat32Array()
	caida.resize(mapa.num_texels())
	for k in longitudes.size():
		var x := 20 + k * 15
		for y in range(10, 14):
			caida[y * mapa.ancho + x] = float(longitudes[k])
			caida[y * mapa.ancho + x + 1] = float(longitudes[k]) * 0.8
	mapa.set_meta(CapasMapa.META, {"descuelgue_m": caida, "presion_aire_bar": 2.0})
	return mapa


func test_las_chorreras_restan_segun_numero_y_largo() -> void:
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas())
	var sin := Evaluador.evaluar(Fabrica.sesion(muestras), _mapa_con_chorreras([]))
	var una := Evaluador.evaluar(Fabrica.sesion(muestras), _mapa_con_chorreras([0.01]))
	var dos := Evaluador.evaluar(Fabrica.sesion(muestras), _mapa_con_chorreras([0.01, 0.03]))
	var c := Fabrica.criterios()
	assert_eq(int(sin.chorreras["numero"]), 0)
	assert_eq(int(una.chorreras["numero"]), 1)
	assert_eq(int(dos.chorreras["numero"]), 2)
	assert_almost_eq(float(una.chorreras["puntos"]), c.puntos_chorrera + c.puntos_chorrera_por_cm * 1.0, 0.01,
			"una de 1 cm: 0,3 + 0,15")
	assert_almost_eq(sin.nota - una.nota, float(una.chorreras["puntos"]), 0.02, "resta de la nota")
	assert_gt(sin.nota - dos.nota, sin.nota - una.nota, "dos (y más largas) restan más")
	assert_almost_eq(float(dos.chorreras["longitud_maxima_m"]), 0.03, 0.0001)
	var tipos := []
	for d: Dictionary in dos.defectos:
		tipos.append(d["tipo"])
	assert_eq(tipos.count("chorrera"), 2, "salen en los defectos")
	for d: Dictionary in dos.defectos:
		if d["tipo"] == "chorrera":
			assert_false(str(d["causa"]).is_empty(), "con su causa")
			assert_string_contains(str(d["descripcion"]), "cae")
	assert_string_contains(ExportadorInforme.a_csv(dos), "descuelgues con caída")


func test_las_chorreras_tienen_tope_y_las_cortas_no_cuentan() -> void:
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas())
	var muchas := Evaluador.evaluar(Fabrica.sesion(muestras), _mapa_con_chorreras([0.05, 0.05, 0.05, 0.05, 0.05]))
	assert_almost_eq(float(muchas.chorreras["puntos"]), Fabrica.criterios().puntos_chorreras_maximo, 0.001)
	var cortas := Evaluador.evaluar(Fabrica.sesion(muestras), _mapa_con_chorreras([0.002]))
	assert_eq(int(cortas.chorreras["numero"]), 0, "de menos de 5 mm no se cuentan")


func test_la_causa_dice_que_te_paraste() -> void:
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas())
	# Parada de 1,5 s encima de la primera chorrera (x = 0,2 m, fila 11 → y ≈ 0,385 m).
	Fabrica.parada(muestras, muestras[muestras.size() - 1].tiempo_s + 1.0, 0.205, 0.385, 0.12, 1.5)
	var r := Evaluador.evaluar(Fabrica.sesion(muestras), _mapa_con_chorreras([0.02]))
	var causa := ""
	for d: Dictionary in r.defectos:
		if d["tipo"] == "chorrera":
			causa = d["causa"]
	assert_string_contains(causa, "te paraste")


func test_la_boquilla_que_no_es_del_producto_sale_en_la_causa() -> void:
	var s := Fabrica.sesion(Fabrica.zigzag(Fabrica.alturas_buenas()))
	s.producto.boquillas_adecuadas_mm = PackedFloat32Array([1.3, 1.4])
	s.boquilla_mm = 2.0
	var r := Evaluador.evaluar(s, _mapa_con_chorreras([0.02]))
	var causa := ""
	for d: Dictionary in r.defectos:
		if d["tipo"] == "chorrera":
			causa = d["causa"]
	assert_string_contains(causa, "boquilla de 2,0 mm")
	assert_false(bool(r.equipo["boquilla_adecuada"]))
	assert_eq(r.equipo["boquillas_producto"], "1,3–1,4 mm")


func test_sin_capas_no_hay_chorreras() -> void:
	var r := Evaluador.evaluar(Fabrica.sesion(Fabrica.zigzag(Fabrica.alturas_buenas())), Fabrica.mapa_uniforme(20.0))
	assert_eq(int(r.chorreras["numero"]), 0)
	assert_almost_eq(float(r.chorreras["puntos"]), 0.0, 0.0001)


func test_chorreras_de_verdad_pintando_con_prisas() -> void:
	# Con el motor de pintura de CPU: tres manos seguidas en el centro sin esperar
	# descuelgan; esa capa es la que evalúa la nota.
	var Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
	var malla := MeshInstance3D.new()
	malla.mesh = Ayudas.malla_panel()
	add_child_autofree(malla)
	var superficie := Ayudas.superficie_en(malla, 65, Ayudas.calidad())
	var centro := Vector3(0, 0, Ayudas.DISTANCIA_M)
	for mano in 3:
		var t0 := 1.0 + mano * 25.0
		superficie.depositar(Ayudas.telemetria(t0 - 1.0 / 30.0, centro, Vector3.FORWARD, false))
		Ayudas.pulverizar_quieta(superficie, centro, 2.0 / 30.0, 30.0, t0)
		superficie.depositar(Ayudas.telemetria(t0 + 3.0 / 30.0, centro, Vector3.FORWARD, false))
	var mapa := superficie.obtener_mapa(0)
	assert_false(CapasMapa.chorreras_m(mapa).is_empty(), "el mapa trae la capa de chorreras")
	var maximo := 0.0
	for v in CapasMapa.chorreras_m(mapa):
		maximo = maxf(maximo, v)
	assert_gt(maximo, 0.005, "ha descolgado")
	var c := Fabrica.criterios()
	var cobertura := CoberturaEnVivo.calcular(mapa, Ayudas.pieza(65), Ayudas.producto(), c)
	assert_gt(int(cobertura["chorreras"]), 0, "el panel de cobertura también la ve")


# --- Solape ------------------------------------------------------------------------

func test_solape_tolerante_por_encima_y_por_debajo() -> void:
	var c := Fabrica.criterios()
	c.solape_tolerancia_pct = 15.0
	c.solape_tolerancia_superior_pct = 25.0
	assert_eq(Calificador.puntuacion_solape(50.0, c), 1.0)
	assert_eq(Calificador.puntuacion_solape(36.0, c), 1.0, "14 puntos por debajo: dentro")
	assert_eq(Calificador.puntuacion_solape(74.0, c), 1.0, "24 por encima: dentro (más carga, pero uniforme)")
	assert_lt(Calificador.puntuacion_solape(30.0, c), 1.0, "20 por debajo: empieza a restar")
	assert_almost_eq(Calificador.puntuacion_solape(20.0, c), 0.0, 0.001, "30 por debajo: nada")
	assert_true(Calificador.solape_correcto(70.0, c))
	assert_false(Calificador.solape_correcto(30.0, c))


func test_un_repaso_cruzado_no_rompe_la_serie_de_solapes() -> void:
	# Cuatro pasadas al 50 % con un repaso vertical del borde izquierdo entre la 2ª y la 3ª.
	var ys := Fabrica.alturas_buenas()
	var muestras: Array[TelemetriaPistola] = []
	var t := 0.0
	var ida := true
	for k in ys.size():
		var desde := -0.15 if ida else Fabrica.ANCHO_PANEL + 0.15
		var hasta := Fabrica.ANCHO_PANEL + 0.15 if ida else -0.15
		t = Fabrica.pasada(muestras, t, ys[k], desde, hasta, 0.45, 0.175, desde + signf(hasta - desde) * 0.05,
				hasta - signf(hasta - desde) * 0.05)
		if k == 1:
			# Repaso vertical del borde izquierdo con el gatillo apretado.
			var vertical: Array[TelemetriaPistola] = []
			t = Fabrica.bajar(vertical, t, 0.05, 0.48, 0.02, 0.175)
			for m in vertical:
				m.gatillo_pulsado = true
				m.caudal_ml_min = 200.0
			muestras.append_array(vertical)
			t += 0.5
		if k < ys.size() - 1:
			t = Fabrica.bajar(muestras, t, hasta, ys[k], ys[k + 1], 0.175)
		ida = not ida
	var c := Fabrica.criterios()
	var dts := MetricasTecnica.duraciones(muestras, c)
	var tecnica := MetricasTecnica.calcular(muestras, dts, c, Fabrica.pistola())
	var solapes := []
	for p: Dictionary in tecnica["pasadas"]:
		if p.has("solape_anterior_pct"):
			solapes.append(float(p["solape_anterior_pct"]))
	assert_eq(solapes.size(), ys.size() - 1, "las tres parejas horizontales se miden (también la de después del repaso)")
	for s: float in solapes:
		assert_almost_eq(s, 50.0, 6.0, "y dan el 50 %")
	var puntos := Calificador.puntuaciones_tecnica(tecnica["resumen"], tecnica["pasadas"], c)
	assert_almost_eq(float(puntos["solape"]), 1.0, 0.001, "pasadas correctas: solape perfecto")
