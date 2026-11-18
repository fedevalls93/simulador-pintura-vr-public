extends GutTest
## Qué le pasa a la pintura y al informe con la mezcla del alumno (fase 3d): la viscosidad de SU mezcla entra en el modelo de viscosidad que
## ya existía (descuelga antes con menos segundos de copa; piel de naranja con más que el máximo de la ficha), proporcional al error; la causa
## sale en el informe con el vocabulario del libro («descuelgue», «piel de naranja»); el endurecedor mal dosificado solo sale como aviso;
## quedarse sin pintura da zonas sin cubrir con su causa; Fácil lo enseña a tamaño real sin restar nota.

const F := preload("res://tests/evaluacion/fabrica_sesiones.gd")

var ajustes: AjustesPintura
var cfg: ConfiguracionRutina


func before_each() -> void:
	ajustes = AjustesPintura.por_defecto()
	cfg = ConfiguracionRutina.por_defecto()


## Una copia del producto con esa viscosidad de mezcla y el rango de la epoxi (12–16 s).
func _producto_con(viscosidad_s: float) -> FichaProducto:
	var p := F.producto()
	p.viscosidad_ford4_s = 14.0
	p.viscosidad_min_ford4_s = 12.0
	p.viscosidad_max_ford4_s = 16.0
	p.set_meta(FichaProducto.META_VISCOSIDAD_FICHA, 14.0)
	p.viscosidad_ford4_s = viscosidad_s
	return p


func _estado(viscosidad_s: float, nivel := "medio", sin_descuento := false) -> EstadoRutina:
	var e := EstadoRutina.new()
	e.pedida = true
	e.nivel = nivel
	e.sin_descuento = sin_descuento
	e.ficha_base = 3.0
	e.ficha_endurecedor = 1.0
	e.ficha_tolerancia_endurecedor_pct = 10.0
	e.viscosidad_ficha_s = 14.0
	e.viscosidad_min_s = 12.0
	e.viscosidad_max_s = 16.0
	e.viscosidad_s = viscosidad_s
	e.base_ml = 240.0
	e.endurecedor_ml = 80.0
	e.deposito_ml = 320.0
	e.pintura_necesaria_ml = 19.0
	e.temperatura_c = 20.0
	return e


# --- El modelo de pintura que ya existía --------------------------------------------------------

func test_con_la_mezcla_de_la_ficha_la_pintura_no_cambia() -> void:
	var de_ficha := _producto_con(14.0)
	assert_eq(ajustes.factor_viscosidad_piel_naranja(de_ficha), 1.0, "dentro del rango: la piel de naranja es la de siempre")
	assert_eq(ajustes.fraccion_mala_por_viscosidad(de_ficha), 0.0)
	assert_almost_eq(ajustes.factor_viscosidad_descuelgue(de_ficha), pow(14.0 / ajustes.viscosidad_referencia_ford4_s, ajustes.exponente_viscosidad_descuelgue), 1e-6,
			"el descuelgue usa el modelo de hoy con esa viscosidad")


func test_el_descuelgue_baja_el_umbral_con_menos_segundos_de_copa_y_proporcional_al_error() -> void:
	var umbrales: Array[float] = []
	for v in [16.0, 14.0, 12.0, 10.0, 7.0]:
		umbrales.append(ajustes.umbral_fluido_descuelgue_um(_producto_con(v), F.pieza(), F.criterios()))
	for k in range(1, umbrales.size()):
		assert_lt(umbrales[k], umbrales[k - 1], "menos segundos, descuelga antes (siempre)")
	# El doble de error (10 s en vez de 12 s respecto del mínimo, frente a 11 s) da un umbral más bajo, no más alto.
	var uno := ajustes.umbral_fluido_descuelgue_um(_producto_con(11.0), F.pieza(), F.criterios())
	var doble := ajustes.umbral_fluido_descuelgue_um(_producto_con(10.0), F.pieza(), F.criterios())
	assert_lt(doble, uno)


func test_la_piel_de_naranja_crece_con_la_viscosidad_por_encima_del_maximo_nunca_baja() -> void:
	var factores: Array[float] = []
	var fracciones: Array[float] = []
	for v in [16.0, 17.0, 19.0, 22.0, 30.0]:
		factores.append(ajustes.factor_viscosidad_piel_naranja(_producto_con(v)))
		fracciones.append(ajustes.fraccion_mala_por_viscosidad(_producto_con(v)))
	assert_eq(factores[0], 1.0, "justo en el máximo, nada")
	assert_eq(fracciones[0], 0.0)
	for k in range(1, factores.size()):
		assert_gt(factores[k], factores[k - 1], "más espesa, más piel de naranja")
		assert_gte(fracciones[k], fracciones[k - 1])
	assert_eq(fracciones[factores.size() - 1], 1.0, "con un exceso grande, toda la pintura cuenta como mal salida")
	# Una mezcla más diluida que el máximo no cambia la piel de naranja (lo suyo es el descuelgue).
	assert_eq(ajustes.factor_viscosidad_piel_naranja(_producto_con(8.0)), 1.0)


func test_los_ajustes_de_pintura_son_coherentes_con_los_campos_nuevos() -> void:
	assert_eq(ajustes.validar(), PackedStringArray())
	assert_gt(ajustes.exponente_viscosidad_piel_naranja, 0.0)
	assert_gt(ajustes.exceso_viscosidad_piel_naranja_completo, 0.0)


func test_la_superficie_pintable_aplica_la_piel_de_naranja_de_la_viscosidad_alta() -> void:
	var pieza := Fichas.pieza("panel_plano")
	var ficha := Fichas.producto("imprimacion_epoxi")
	var espesa := ficha.duplicate() as FichaProducto
	espesa.viscosidad_ford4_s = 20.0
	var normal := _condiciones(pieza, ficha)
	var viscosa := _condiciones(pieza, espesa)
	assert_almost_eq(viscosa.factor_piel_naranja / normal.factor_piel_naranja, 20.0 / ficha.viscosidad_max_ford4_s, 0.001,
			"el factor de la presión × (viscosidad ÷ máximo) ^ 1")


func _condiciones(pieza: FichaPieza, producto: FichaProducto) -> CondicionesPulverizacion:
	var s := SuperficiePintable.new()
	s.ajustes = ajustes
	s.forzar_cpu = true
	s.escuchar_bus = false
	var malla := MeshInstance3D.new()
	malla.mesh = QuadMesh.new()
	add_child_autofree(s)
	s.add_child(malla)
	s.inicializar(pieza, producto, Fichas.pistola("hvlp_gravedad_1_3"), malla)
	return s.condiciones_pulverizado()


# --- El informe ----------------------------------------------------------------------------------

func _mapa_con_descuelgue() -> MapaEspesor:
	var mapa := F.mapa_uniforme(20.0)
	F.rellenar(mapa, Rect2i(40, 20, 6, 6), 50.0)
	mapa.set_meta(CapasMapa.META, {"umbral_fluido_descuelgue_um": 40.0, "presion_aire_bar": 2.0})
	return mapa


func _sesion(estado: EstadoRutina, producto: FichaProducto = null) -> DatosSesionEvaluacion:
	var s := F.sesion(F.zigzag(F.alturas_buenas()))
	s.producto = producto if producto != null else _producto_con(estado.viscosidad_s)
	s.ajustes_pintura = ajustes
	s.rutina = estado
	s.dificultad_nombre = "Medio" if estado.nivel == "medio" else ("Fácil" if estado.nivel == "facil" else estado.nivel)
	return s


func _defecto(r: ResultadoEvaluacionCompleto, tipo: String) -> Dictionary:
	for d: Dictionary in r.defectos:
		if d["tipo"] == tipo:
			return d
	return {}


func test_descuelgue_con_mezcla_muy_diluida_dice_la_causa_con_las_cifras_y_el_vocabulario_del_libro() -> void:
	var r := Evaluador.evaluar(_sesion(_estado(11.2)), _mapa_con_descuelgue())
	var d := _defecto(r, "descuelgue")
	assert_false(d.is_empty(), "sale el descuelgue")
	assert_string_contains(str(d["causa"]), "la mezcla estaba muy diluida (11,2 s de copa; la ficha pide 12–16 s): descuelga antes")
	assert_eq(d["origen"], "rutina")
	assert_eq(d["paso"], "mezcla")
	assert_gt(float(d["penalizacion"]), 0.0, "en Medio resta")
	assert_false(d.has("sin_descuento"))
	assert_eq(r.rutina["pedida"], true)


func test_con_la_mezcla_de_la_ficha_el_descuelgue_no_es_de_la_rutina() -> void:
	var r := Evaluador.evaluar(_sesion(_estado(14.0)), _mapa_con_descuelgue())
	var d := _defecto(r, "descuelgue")
	assert_false(d.is_empty(), "el descuelgue sale igual (es de la técnica)")
	assert_false(d.has("origen"), "error cero → ningún defecto de rutina")
	assert_false("mezcla" in str(d["causa"]))


func test_en_facil_el_defecto_de_la_rutina_se_enseña_pero_no_resta() -> void:
	var medio := Evaluador.evaluar(_sesion(_estado(11.2, "medio", false)), _mapa_con_descuelgue())
	var facil := Evaluador.evaluar(_sesion(_estado(11.2, "facil", true)), _mapa_con_descuelgue())
	var dm := _defecto(medio, "descuelgue")
	var df := _defecto(facil, "descuelgue")
	assert_eq(df["origen"], "rutina")
	assert_true(bool(df["sin_descuento"]))
	assert_eq(float(df["penalizacion"]), 0.0, "no resta")
	assert_string_contains(str(df["descripcion"]), "sin descuento en Fácil")
	assert_eq(df["area_cm2"], dm["area_cm2"], "se enseña a tamaño real, el mismo que en Medio")
	assert_gt(float(dm["penalizacion"]), 0.0)
	assert_gt(facil.nota, medio.nota - 0.0001, "Fácil no pierde nota por el defecto de la rutina")
	assert_string_contains(" ".join(facil.rutina_lineas), "no restan nota")


func test_en_examen_resta_siempre_aunque_sea_facil() -> void:
	var estado := _estado(11.2, "facil", false)
	estado.examen = true
	var r := Evaluador.evaluar(_sesion(estado), _mapa_con_descuelgue())
	assert_gt(float(_defecto(r, "descuelgue")["penalizacion"]), 0.0)


func test_las_chorreras_de_la_rutina_en_facil_no_restan_puntos() -> void:
	var mapa := F.mapa_uniforme(20.0)
	var caida := PackedFloat32Array()
	caida.resize(mapa.num_texels())
	for y in range(10, 14):
		caida[y * mapa.ancho + 20] = 0.03
		caida[y * mapa.ancho + 21] = 0.024
	mapa.set_meta(CapasMapa.META, {"descuelgue_m": caida, "presion_aire_bar": 2.0})
	var medio := Evaluador.evaluar(_sesion(_estado(11.2, "medio", false)), mapa)
	var facil := Evaluador.evaluar(_sesion(_estado(11.2, "facil", true)), mapa)
	assert_eq(int(medio.chorreras["numero"]), 1)
	assert_gt(float(medio.chorreras["puntos"]), 0.0)
	assert_eq(float(facil.chorreras["puntos"]), 0.0, "en Fácil la chorrera de la rutina no resta")
	assert_eq(int(facil.chorreras["numero"]), 1, "pero sale: se ve a tamaño real")
	assert_eq(_defecto(facil, "chorrera")["origen"], "rutina")


func test_piel_de_naranja_con_mezcla_espesa_dice_la_causa_y_crece_con_el_error() -> void:
	var tamanos: Array[float] = []
	for v in [16.0, 17.5, 19.4, 24.0]:
		var r := Evaluador.evaluar(_sesion(_estado(v)), F.mapa_uniforme(20.0))
		var d := _defecto(r, "piel_naranja")
		if v <= 16.0:
			assert_true(d.is_empty(), "con la viscosidad en el máximo no hay piel de naranja por la mezcla")
			tamanos.append(0.0)
			continue
		tamanos.append(float(d["severidad"]) if not d.is_empty() else 0.0)
		if v >= 19.4:
			assert_false(d.is_empty(), "con %s s sale piel de naranja" % v)
			assert_string_contains(str(d["causa"]), "viscosidad alta (%s s de copa; la ficha pide 12–16 s): mala atomización" % FormatoEs.num(v, 1))
			assert_eq(d["origen"], "rutina")
	for k in range(1, tamanos.size()):
		assert_gte(tamanos[k], tamanos[k - 1], "el doble de error da más defecto, nunca menos")
	assert_gt(tamanos[3], tamanos[0])


func test_quedarse_sin_pintura_da_zonas_sin_cubrir_con_la_causa() -> void:
	var mapa := F.mapa_uniforme(20.0)
	F.rellenar(mapa, Rect2i(10, 5, 40, 20), 0.0)
	var estado := _estado(14.0)
	estado.base_ml = 12.0
	estado.endurecedor_ml = 4.0
	estado.deposito_ml = 16.0
	estado.segundos_sin_pintura = 6.0
	estado.segundos_minimos_sin_pintura = cfg.segundos_minimos_sin_pintura
	var r := Evaluador.evaluar(_sesion(estado), mapa)
	var d := _defecto(r, "sin_cubrir")
	assert_false(d.is_empty())
	assert_string_contains(str(d["causa"]), "te quedaste sin pintura: echaste 16 ml en el depósito y la pieza pedía unos 19 ml")
	assert_eq(d["origen"], "rutina")
	# Con la pistola sin quedarse sin pintura, la misma zona sin cubrir no es de la rutina.
	estado.segundos_sin_pintura = 0.0
	var otra := Evaluador.evaluar(_sesion(estado), mapa)
	assert_false(_defecto(otra, "sin_cubrir").has("origen"))


func test_el_endurecedor_mal_dosificado_solo_sale_como_aviso_sin_defecto_nuevo() -> void:
	var estado := _estado(14.0)
	estado.endurecedor_ml = 50.0
	var r := Evaluador.evaluar(_sesion(estado), F.mapa_uniforme(20.0))
	var avisos: Array = r.rutina["avisos"]
	assert_eq(avisos.size(), 1)
	assert_string_contains(str(avisos[0]), "Endurecedor de menos")
	assert_string_contains(str(avisos[0]), "en el taller la pintura quedaría blanda y sin brillo")
	for d: Dictionary in r.defectos:
		assert_false(d.has("origen"), "el endurecedor no se dibuja: ningún defecto sale de él")
	estado.endurecedor_ml = 80.0
	assert_eq(Evaluador.evaluar(_sesion(estado), F.mapa_uniforme(20.0)).rutina["avisos"].size(), 0, "bien dosificado, sin aviso")


func test_la_seccion_rutina_del_informe_lleva_cada_paso_y_se_exporta() -> void:
	var estado := _estado(11.2)
	estado.medida_hecha = true
	estado.medido_s = 11.5
	estado.medida_real_s = 11.2
	estado.medida_valida = true
	estado.medidas = 2
	estado.diluyente_ml = 60.0
	var r := Evaluador.evaluar(_sesion(estado), _mapa_con_descuelgue())
	var pasos: Dictionary = r.rutina["pasos"]
	assert_eq(pasos["mezcla"]["base_ml"], 240.0)
	assert_eq(pasos["mezcla"]["relacion"], "3 : 1")
	assert_eq(pasos["mezcla"]["viscosidad_estado"], "baja")
	assert_almost_eq(float(pasos["viscosidad"]["error_s"]), 0.3, 0.001)
	assert_true(pasos["viscosidad"]["valida"])
	assert_eq(pasos["deposito"]["ml"], 320.0)
	assert_eq(r.rutina["temperatura_taller_c"], 20.0)
	assert_true(r.a_diccionario().has("rutina"), "va al JSON")
	var json: Variant = JSON.parse_string(JSON.stringify(r.a_diccionario()))
	assert_true(json is Dictionary and (json as Dictionary)["rutina"]["pasos"]["mezcla"]["viscosidad_ficha_s"] == [12.0, 16.0])
	var csv := ExportadorInforme.a_csv(r)
	assert_string_contains(csv, "rutina: mezcla")
	assert_string_contains(csv, "viscosidad de la mezcla")
	assert_string_contains(csv, "rutina: depósito")
	var lineas := " ".join(r.rutina_lineas)
	assert_string_contains(lineas, "Mezcla: 3 : 1")
	assert_string_contains(lineas, "Taller a 20 °C")
	assert_string_contains(lineas, "Medida con la copa: 11,5 s")


func test_sin_rutina_el_informe_dice_que_no_se_pidio() -> void:
	var s := F.sesion(F.zigzag(F.alturas_buenas()))
	var r := Evaluador.evaluar(s, F.mapa_uniforme(20.0))
	assert_eq(r.rutina, {"pedida": false})
	assert_eq(r.rutina_lineas.size(), 0)
	s.rutina = EstadoRutina.new()
	assert_eq(Evaluador.evaluar(s, F.mapa_uniforme(20.0)).rutina["pedida"], false)
	assert_false(ExportadorInforme.a_csv(r).contains("rutina:"), "sin rutina no hay filas de rutina en el CSV")


func test_la_causa_de_oreo_y_equipo_de_siempre_siguen_igual_sin_rutina() -> void:
	# Sin rutina, un producto poco viscoso de la ficha dice lo de siempre.
	var s := F.sesion(F.zigzag(F.alturas_buenas()))
	s.producto.viscosidad_ford4_s = 10.0
	s.ajustes_pintura = ajustes
	var r := Evaluador.evaluar(s, _mapa_con_descuelgue())
	assert_string_contains(str(_defecto(r, "descuelgue")["causa"]), "producto poco viscoso (10 s en copa Ford 4)")
