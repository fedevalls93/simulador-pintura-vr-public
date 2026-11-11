extends GutTest
## Fase 2 (física de la pintura y nota) con datos fabricados (fabrica_sesiones.gd, sin leer data/):
##   1. Húmedo y seco: el mapa guarda la película húmeda; la nota usa el seco (húmedo × sólidos, tras
##      el oreo) y el descuelgue, la húmeda.
##   2. Poder cubriente: la curva de opacidad del producto y lo que se transparenta en el informe.
##   3. Capa fina: su propio objetivo, y una mano normal no se evalúa como capa fina ni al revés.
##   4. Defectos con causa: descuelgue según pendiente, piel de naranja y pulverizado seco.
##   5. Descuentos de la nota con su motivo.

const F := preload("res://tests/evaluacion/fabrica_sesiones.gd")


## Producto de prueba con todo lo de la Fase 2: oreo de 10 min, capa fina de 8 µm (6–10) y rango de presión.
func _producto() -> FichaProducto:
	var p := F.producto()
	p.manos_recomendadas = 1
	p.tiempo_oreo_s = 600.0
	p.viscosidad_ford4_s = 18.0
	p.espesor_cubricion_total_um = 20.0
	p.opacidad_maxima = 1.0
	p.capa_fina_objetivo_um = 8.0
	p.capa_fina_min_um = 6.0
	p.capa_fina_max_um = 10.0
	p.presion_minima_bar = 2.0
	p.presion_maxima_bar = 2.5
	p.presion_recomendada_bar = 2.0
	return p


func _sesion(muestras: Array[TelemetriaPistola] = [], tipo_mano: String = CriteriosEvaluacion.MANO_NORMAL) -> DatosSesionEvaluacion:
	var s := F.sesion(muestras)
	s.producto = _producto()
	s.criterios.tipo_mano = tipo_mano
	return s


## Mapa uniforme (seco) con las capas de paint/ que se pidan (diccionario de capas y datos).
func _mapa(seco_um: float, capas: Dictionary = {}) -> MapaEspesor:
	var mapa := F.mapa_uniforme(seco_um)
	if not capas.is_empty():
		mapa.set_meta(CapasMapa.META, capas)
	return mapa


func _capa(mapa: MapaEspesor, valor: float, rect: Rect2i = Rect2i(0, 0, 100, 50)) -> PackedFloat32Array:
	var c := PackedFloat32Array()
	c.resize(mapa.num_texels())
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			c[y * mapa.ancho + x] = valor
	return c


func _tipos(r: ResultadoEvaluacionCompleto) -> Array:
	var tipos := []
	for d: Dictionary in r.defectos:
		tipos.append(d["tipo"])
	return tipos


func _defecto(r: ResultadoEvaluacionCompleto, tipo: String) -> Dictionary:
	for d: Dictionary in r.defectos:
		if d["tipo"] == tipo:
			return d
	return {}


# --- 1. Húmedo y seco ------------------------------------------------------------------------

func test_el_seco_es_el_humedo_por_los_solidos_tras_el_oreo() -> void:
	var p := _producto()   # sólidos 50 %, oreo 10 min
	assert_almost_eq(p.espesor_tras_um(40.0, 0.0, 0.05), 40.0, 1e-4, "recién aplicado: todo húmedo")
	assert_almost_eq(p.espesor_tras_um(40.0, 600.0, 0.05), 20.0 + 20.0 * 0.05, 1e-3, "al acabar el oreo queda un 5 % del disolvente")
	assert_almost_eq(p.espesor_tras_um(40.0, 1e6, 0.05), 20.0, 1e-4, "con el tiempo, el seco: húmedo × sólidos")
	assert_gt(p.espesor_tras_um(40.0, 60.0, 0.05), p.espesor_tras_um(40.0, 120.0, 0.05), "la película adelgaza al orear")


func test_el_oreo_de_cada_producto_fija_la_fluidez_y_el_brillo_humedo() -> void:
	var ajustes := AjustesPintura.por_defecto()
	var p := _producto()
	var pieza := F.pieza()
	var c := ConfiguracionMotor.crear(ajustes, CalidadPintura.new(), p, pieza, F.criterios())
	assert_almost_eq(c.constante_fluidez_s, 600.0 / log(1.0 / ajustes.fraccion_fluida_tras_espera), 1e-3)
	p.tiempo_oreo_s = 180.0
	var rapido := ConfiguracionMotor.crear(ajustes, CalidadPintura.new(), p, pieza, F.criterios())
	assert_lt(rapido.constante_fluidez_s, c.constante_fluidez_s, "un producto que orea antes deja de estar fluido antes")


func test_la_nota_usa_el_seco_y_el_informe_da_los_dos() -> void:
	var r := Evaluador.evaluar(_sesion(F.zigzag(F.alturas_buenas())), _mapa(20.0))
	assert_almost_eq(r.espesor_medio_um, 20.0, 1e-3, "espesor (de la nota) en seco")
	assert_almost_eq(r.espesor_humedo_medio_um, 40.0, 1e-3, "húmedo depositado = seco / sólidos (50 %)")
	assert_eq(r.solidos_volumen_pct, 50.0)
	assert_eq(r.tiempo_oreo_s, 600.0)
	var json := r.a_diccionario()
	for clave in ["espesor_humedo_medio_um", "solidos_volumen_pct", "tiempo_oreo_s", "tipo_mano", "descuentos",
			"porcentaje_transparenta_fondo", "umbral_descuelgue_humedo_um"]:
		assert_true(json.has(clave), "el informe JSON trae %s" % clave)
	var csv := ExportadorInforme.a_csv(r)
	assert_string_contains(csv, "espesor húmedo medio depositado")
	assert_string_contains(csv, "espesor seco medio (tras el oreo)")


func test_el_descuelgue_se_mira_en_la_pelicula_humeda_no_en_el_seco() -> void:
	# Mitad izquierda: 20 µm secos (en tolerancia), pero su película fluida pasó del umbral (capa de paint/).
	# Mitad derecha: 50 µm secos (más de 2 × el objetivo), pero se dio en manos oreadas: no pasó del umbral.
	var mapa := _mapa(20.0)
	F.rellenar(mapa, Rect2i(50, 0, 50, 50), 50.0)
	mapa.set_meta(CapasMapa.META, {
		"exceso_fluido_max_um": _capa(mapa, 30.0, Rect2i(0, 0, 50, 50)),
		"pendiente": _capa(mapa, 1.0),
		"umbral_fluido_descuelgue_um": 80.0,
		"exponente_pendiente_descuelgue": 0.5,
	})
	var u := MetricasEspesor.umbrales(F.pieza(), _producto(), F.criterios())
	var categorias := MetricasEspesor.clasificar(mapa, MetricasEspesor.espesor_seco(mapa, _producto()), u)
	assert_eq(categorias[F.texel(0.25, 0.25).y * 100 + 25], MetricasEspesor.DESCUELGUE, "la película húmeda pasó del umbral")
	assert_eq(categorias[F.texel(0.75, 0.25).y * 100 + 75], MetricasEspesor.SOBRECARGADO, "seco de más, pero sin descuelgue")


func test_sin_capas_de_paint_el_descuelgue_es_el_humedo_sobre_dos_veces_el_objetivo() -> void:
	var u := MetricasEspesor.umbrales(F.pieza(), _producto(), F.criterios())
	assert_almost_eq(float(u["descuelgue_humedo"]), 2.0 * 40.0, 1e-4, "2 × húmedo objetivo (CLAUDE.md)")
	var mapa := _mapa(20.0)
	F.rellenar(mapa, Rect2i(0, 0, 10, 10), 45.0)   # 90 µm húmedos
	var sobre := MetricasEspesor.descuelgue_humedo(mapa, u)
	assert_gt(sobre[0], 0.0)
	assert_eq(sobre[F.texel(0.5, 0.25).y * 100 + 50], 0.0)


# --- 2. Poder cubriente ------------------------------------------------------------------------

func test_curva_de_opacidad_del_producto() -> void:
	var p := _producto()   # cubre del todo con 20 µm
	assert_eq(p.opacidad(0.0, 2.0), 0.0, "sin pintura se ve el fondo")
	assert_almost_eq(p.opacidad(10.0, 2.0), 0.75, 1e-4, "con la mitad, el 75 %")
	assert_eq(p.opacidad(20.0, 2.0), 1.0, "con el espesor de cubrición, tapa del todo")
	assert_eq(p.opacidad(40.0, 2.0), 1.0)
	assert_lt(p.opacidad(5.0, 2.0), p.opacidad(6.0, 2.0), "crece con el espesor")
	p.opacidad_maxima = 0.06   # un barniz
	assert_almost_eq(p.opacidad(40.0, 2.0), 0.06, 1e-5, "un barniz casi no tapa la base")


func test_el_informe_dice_cuanto_deja_ver_el_fondo() -> void:
	var mapa := _mapa(20.0)
	F.rellenar(mapa, Rect2i(0, 0, 50, 50), 8.0)   # la mitad, con 8 µm: no llega a los 20 de cubrición
	var r := Evaluador.evaluar(_sesion(F.zigzag(F.alturas_buenas())), mapa)
	assert_almost_eq(r.porcentaje_transparenta_fondo, 50.0, 1.0)
	var lleno := Evaluador.evaluar(_sesion(F.zigzag(F.alturas_buenas())), _mapa(20.0))
	assert_almost_eq(lleno.porcentaje_transparenta_fondo, 0.0, 0.01)


# --- 3. Capa fina --------------------------------------------------------------------------------

func test_la_capa_fina_tiene_su_objetivo_y_el_descuelgue_no_cambia() -> void:
	var normal := MetricasEspesor.umbrales(F.pieza(), _producto(), F.criterios())
	var criterios := F.criterios()
	criterios.tipo_mano = CriteriosEvaluacion.MANO_CAPA_FINA
	var fina := MetricasEspesor.umbrales(F.pieza(), _producto(), criterios)
	assert_eq(float(normal["objetivo"]), 20.0)
	assert_eq(float(fina["objetivo"]), 8.0)
	assert_eq(float(fina["minimo"]), 6.0)
	assert_eq(float(fina["maximo"]), 10.0)
	assert_true(bool(fina["capa_fina"]))
	assert_eq(float(fina["descuelgue_humedo"]), float(normal["descuelgue_humedo"]), "el descuelgue es físico: el mismo")
	# Un producto sin capa fina se evalúa siempre como mano normal.
	var sin_fina := _producto()
	sin_fina.capa_fina_objetivo_um = 0.0
	assert_eq(float(MetricasEspesor.umbrales(F.pieza(), sin_fina, criterios)["objetivo"]), 20.0)


func test_una_mano_normal_no_se_evalua_como_capa_fina_ni_al_reves() -> void:
	var muestras := F.zigzag(F.alturas_buenas())
	var normal_como_normal := Evaluador.evaluar(_sesion(muestras), _mapa(20.0))
	var normal_como_fina := Evaluador.evaluar(_sesion(muestras, CriteriosEvaluacion.MANO_CAPA_FINA), _mapa(20.0))
	var fina_como_fina := Evaluador.evaluar(_sesion(muestras, CriteriosEvaluacion.MANO_CAPA_FINA), _mapa(8.0))
	var fina_como_normal := Evaluador.evaluar(_sesion(muestras), _mapa(8.0))
	assert_almost_eq(normal_como_normal.porcentaje_en_tolerancia, 100.0, 0.01)
	assert_almost_eq(fina_como_fina.porcentaje_en_tolerancia, 100.0, 0.01, "una capa fina bien dada, en tolerancia")
	assert_almost_eq(normal_como_fina.porcentaje_en_tolerancia, 0.0, 0.01, "20 µm no es una capa fina")
	assert_almost_eq(fina_como_normal.porcentaje_en_tolerancia, 0.0, 0.01, "8 µm no es una mano normal")
	assert_gt(normal_como_normal.nota, normal_como_fina.nota + 2.0)
	assert_gt(fina_como_fina.nota, fina_como_normal.nota + 2.0)
	assert_eq(fina_como_fina.tipo_mano, CriteriosEvaluacion.MANO_CAPA_FINA)
	assert_string_contains(fina_como_normal.aviso_tipo_mano, "capa fina")
	assert_string_contains(normal_como_fina.aviso_tipo_mano, "mano normal")
	assert_eq(normal_como_normal.aviso_tipo_mano, "")
	assert_eq(fina_como_fina.aviso_tipo_mano, "")
	assert_string_contains(ExportadorInforme.a_csv(fina_como_fina), "capa fina")
	assert_eq(fina_como_fina.a_diccionario()["tipo_mano"], CriteriosEvaluacion.MANO_CAPA_FINA)


func test_la_capa_fina_pide_ir_mas_deprisa() -> void:
	var p := _producto()
	var pistola := F.pistola()
	var normal := VelocidadCorrecta.calcular(p, pistola, null, 0.175, 50.0)
	var fina := VelocidadCorrecta.calcular(p, pistola, null, 0.175, 50.0, null, null, CriteriosEvaluacion.MANO_CAPA_FINA)
	assert_almost_eq(fina / normal, 20.0 / 8.0, 1e-3, "la velocidad va en proporción inversa al espesor de la mano")
	var criterios := F.criterios()
	criterios.tipo_mano = CriteriosEvaluacion.MANO_CAPA_FINA
	assert_almost_eq(VelocidadCorrecta.para_criterios(p, pistola, null, criterios),
			VelocidadCorrecta.calcular(p, pistola, null, VelocidadCorrecta.distancia_optima_m(p, criterios), 50.0, null, null,
			CriteriosEvaluacion.MANO_CAPA_FINA), 1e-6, "los criterios de la práctica llevan el tipo de mano")


# --- 4. Defectos con su causa ------------------------------------------------------------------

func test_el_descuelgue_es_mas_facil_en_vertical() -> void:
	# La misma película (95 µm, 15 por encima de un umbral de 80) en vertical descuelga; tumbada (pendiente 0,6)
	# el umbral sube a 80 / √0,6 = 103 µm y no.
	var mapa := _mapa(20.0)
	var pendiente := _capa(mapa, 1.0, Rect2i(0, 0, 50, 50))
	for y in 50:
		for x in range(50, 100):
			pendiente[y * 100 + x] = 0.6
	mapa.set_meta(CapasMapa.META, {"exceso_fluido_max_um": _capa(mapa, 15.0), "pendiente": pendiente,
			"umbral_fluido_descuelgue_um": 80.0, "exponente_pendiente_descuelgue": 0.5})
	var sobre := MetricasEspesor.descuelgue_humedo(mapa, MetricasEspesor.umbrales(F.pieza(), _producto(), F.criterios()))
	assert_gt(sobre[F.texel(0.25, 0.25).y * 100 + 25], 0.0, "vertical: 95 µm > 80")
	assert_eq(sobre[F.texel(0.75, 0.25).y * 100 + 75], 0.0, "con pendiente 0,6: 95 µm < 103")


func test_un_producto_poco_viscoso_descuelga_con_menos_pelicula() -> void:
	var ajustes := AjustesPintura.por_defecto()
	var p := _producto()
	p.viscosidad_ford4_s = ajustes.viscosidad_referencia_ford4_s
	var referencia := ajustes.umbral_fluido_descuelgue_um(p, F.pieza(), F.criterios())
	p.viscosidad_ford4_s = ajustes.viscosidad_referencia_ford4_s * 0.5
	var fluido := ajustes.umbral_fluido_descuelgue_um(p, F.pieza(), F.criterios())
	assert_almost_eq(referencia, F.criterios().factor_descuelgue * 40.0, 1e-3, "con la viscosidad de referencia, 2 × húmedo objetivo")
	assert_lt(fluido, referencia, "menos viscoso, menos película para descolgar")
	assert_almost_eq(fluido / referencia, pow(0.5, ajustes.exponente_viscosidad_descuelgue), 1e-4)


func test_pintar_lejos_da_piel_de_naranja_con_su_causa() -> void:
	var lejos := []
	for k in 4:
		lejos.append(0.30)
	var r := Evaluador.evaluar(_sesion(F.zigzag(F.alturas_buenas(), {"distancias": lejos})), _mapa(20.0))
	assert_true("piel_naranja" in _tipos(r), "a 30 cm sale piel de naranja (%s)" % [_tipos(r)])
	assert_string_contains(str(_defecto(r, "piel_naranja")["causa"]), "lejos (30 cm)")
	assert_string_contains(Recomendador._texto_defecto(_defecto(r, "piel_naranja")), "Evita la piel de naranja")


func test_pasadas_demasiado_rapidas_dan_piel_de_naranja() -> void:
	var r := Evaluador.evaluar(_sesion(F.zigzag(F.alturas_buenas(), {"velocidades": [0.9, 0.9, 0.9, 0.9]})), _mapa(20.0))
	assert_true("piel_naranja" in _tipos(r), "al doble de la velocidad correcta (0,45 m/s) sale piel de naranja")
	assert_string_contains(str(_defecto(r, "piel_naranja")["causa"]), "demasiado rápida")


func test_presion_baja_da_piel_de_naranja() -> void:
	var r := Evaluador.evaluar(_sesion(F.zigzag(F.alturas_buenas())), _mapa(20.0, {"presion_aire_bar": 1.2}))
	assert_true("piel_naranja" in _tipos(r))
	assert_string_contains(str(_defecto(r, "piel_naranja")["causa"]), "presión baja (1,2 bar")


func test_buena_tecnica_sin_piel_de_naranja_ni_pulverizado_seco() -> void:
	var r := Evaluador.evaluar(_sesion(F.zigzag(F.alturas_buenas())), _mapa(20.0, {"presion_aire_bar": 2.0}))
	assert_false("piel_naranja" in _tipos(r))
	assert_false("pulverizado_seco" in _tipos(r))


func test_pulverizado_seco_por_presion_alta() -> void:
	var mapa := _mapa(20.0)
	# Media chapa con el 70 % de la película llegada seca (capa de paint/).
	var seca := _capa(mapa, 0.7 * 40.0, Rect2i(0, 0, 50, 50))
	mapa.set_meta(CapasMapa.META, {"pulverizado_seco_um": seca, "presion_aire_bar": 3.4})
	var r := Evaluador.evaluar(_sesion(F.zigzag(F.alturas_buenas())), mapa)
	assert_true("pulverizado_seco" in _tipos(r))
	var d := _defecto(r, "pulverizado_seco")
	assert_string_contains(str(d["causa"]), "presión alta (3,4 bar")
	assert_gt(float(d["penalizacion"]), 0.0, "resta de la nota")
	assert_almost_eq(float(d["area_pct"]), 50.0, 3.0)


# --- 5. Descuentos -------------------------------------------------------------------------------

func test_cada_descuento_lleva_su_motivo_y_suman_lo_que_falta_hasta_10() -> void:
	var r := Evaluador.evaluar(_sesion(F.zigzag(F.alturas_buenas(), {"velocidades": [0.9, 0.9, 0.9, 0.9]})), _mapa(12.0))
	var suma := 0.0
	var apartados := []
	for d: Dictionary in r.descuentos:
		suma += float(d["puntos"])
		apartados.append(d["apartado"])
		assert_false(str(d["motivo"]).is_empty())
	assert_almost_eq(suma, r.nota_maxima - r.nota, 0.02, "los descuentos explican la nota")
	assert_true("espesor" in apartados and "tecnica" in apartados and "defectos" in apartados, "%s" % [apartados])
	var csv := ExportadorInforme.a_csv(r)
	assert_string_contains(csv, "descuento 1")
	assert_string_contains(csv, "puntos:")
