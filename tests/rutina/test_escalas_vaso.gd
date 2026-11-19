extends GutTest
## Las marcas impresas del vaso medidor (referencia: vasos Mafer, Würth y Novol), con la escala de ml (cada 50, números cada 100) y la ESCALERA de relaciones:
## una parte fija (la del endurecedor); en la relación n : 1, la base hasta n partes y el endurecedor hasta n + 1; a la derecha, la regla de diluyente (cada
## 5 % de la mezcla, con número en 10 y 20 y extras para las fichas que piden otro %). Las alturas salen de la forma real del vaso, no a ojo; los números,
## de data/rutina/. En Fácil se ilumina el escalón de la ficha; en Medio, Difícil y examen, nada.

var cfg: ConfiguracionRutina
var vaso: VasoMezcla


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	vaso = VasoMezcla.new(cfg)


func test_la_escalera_tiene_cinco_relaciones_y_cada_linea_es_una_parte_mas_arriba() -> void:
	var escalones := EscalasVaso.escalera(cfg)
	assert_eq(escalones.size(), 5)
	var etiquetas: Array = escalones.map(func(e: Dictionary) -> String: return String(e["etiqueta"]))
	assert_eq(etiquetas, ["1:1", "2:1", "3:1", "4:1", "5:1"])
	for i in escalones.size():
		var e: Dictionary = escalones[i]
		assert_almost_eq(float(e["primera_ml"]), float(e["razon"]) * cfg.escalera_parte_ml, 0.001, "%s: la base, n partes" % e["etiqueta"])
		assert_almost_eq(float(e["segunda_ml"]), (float(e["razon"]) + 1.0) * cfg.escalera_parte_ml, 0.001, "%s: con el endurecedor, n + 1 partes" % e["etiqueta"])
		if i > 0:
			assert_almost_eq(float(e["primera_ml"]), float((escalones[i - 1] as Dictionary)["segunda_ml"]), 0.001,
					"la línea del segundo componente de una relación es la del primer componente de la siguiente: los escalones de una escalera")


func test_las_marcas_de_diluyente_son_el_porcentaje_de_la_mezcla_base_mas_endurecedor() -> void:
	assert_eq(Array(cfg.escalera_porcentajes), [5.0, 10.0, 15.0, 20.0, 25.0, 30.0])
	for e: Dictionary in EscalasVaso.escalera(cfg):
		var mezcla: float = e["segunda_ml"]
		for marca: Dictionary in e["marcas_pct"]:
			assert_almost_eq((float(marca["ml"]) - mezcla) / mezcla * 100.0, float(marca["pct"]), 0.001,
					"%s: el %s %% del volumen de la mezcla" % [e["etiqueta"], marca["pct"]])
		var ml_previos := 0.0
		for marca: Dictionary in e["marcas_pct"]:
			assert_gt(float(marca["ml"]), ml_previos, "las marcas suben")
			ml_previos = float(marca["ml"])
		assert_lte(ml_previos, cfg.capacidad_vaso_ml, "y caben en el vaso")


func test_las_marcas_extra_de_las_fichas_estan_en_su_relacion_con_su_numero() -> void:
	var esc := EscalasVaso.escalera(cfg)
	var dos: Dictionary = esc[1]
	var extras_dos: Array = (dos["marcas_pct"] as Array).filter(func(m: Dictionary) -> bool: return bool(m["extra"]))
	assert_eq(extras_dos.size(), 1)
	assert_almost_eq(float(extras_dos[0]["pct"]), 33.3, 0.001, "2:1 con el 33,3 %: el 2:1:1 del esmalte")
	assert_almost_eq(float(extras_dos[0]["ml"]), 210.0 * 1.333, 0.5)
	assert_true(bool(extras_dos[0]["rotulada"]))
	var cuatro: Dictionary = esc[3]
	var extras_cuatro: Array = (cuatro["marcas_pct"] as Array).filter(func(m: Dictionary) -> bool: return bool(m["extra"]))
	assert_almost_eq(float(extras_cuatro[0]["pct"]), 50.0, 0.001, "4:1 con el 50 %: el wash primer")
	assert_eq(((esc[2] as Dictionary)["marcas_pct"] as Array).size(), cfg.escalera_porcentajes.size(), "las demás relaciones, solo la regla")


func test_las_alturas_salen_de_la_forma_real_del_vaso() -> void:
	for e: Dictionary in EscalasVaso.escalera(cfg):
		var lineas := EscalasVaso.alturas_lineas(vaso, e)
		assert_almost_eq(vaso.volumen_hasta_ml(lineas[0]), float(e["primera_ml"]), 0.05, "%s: primera línea" % e["etiqueta"])
		assert_almost_eq(vaso.volumen_hasta_ml(lineas[1]), float(e["segunda_ml"]), 0.05, "%s: segunda línea" % e["etiqueta"])
		var alturas := EscalasVaso.alturas_pct(vaso, e)
		for i in alturas.size():
			assert_almost_eq(vaso.volumen_hasta_ml(alturas[i]), float((e["marcas_pct"] as Array)[i]["ml"]), 0.05)
		assert_lt(alturas[alturas.size() - 1], cfg.alto_vaso_m, "y caben dentro del vaso")


func test_en_un_vaso_estrecho_las_marcas_de_diluyente_quedan_mas_separadas_que_en_uno_ancho() -> void:
	# El motivo del vaso alto y estrecho: con la forma de antes (10 cm de boca), 5 ml de diluyente eran 2 mm y no se leían.
	var ancho := ConfiguracionRutina.por_defecto().duplicate() as ConfiguracionRutina
	ancho.radio_fondo_vaso_m = 0.043
	ancho.radio_boca_vaso_m = 0.05
	ancho.alto_vaso_m = 0.115
	var vaso_ancho := VasoMezcla.new(ancho)
	var e: Dictionary = EscalasVaso.escalera(cfg)[1]
	var estrecho := EscalasVaso.alturas_pct(vaso, e)
	var viejo := EscalasVaso.alturas_pct(vaso_ancho, e)
	assert_gt(estrecho[1] - estrecho[0], (viejo[1] - viejo[0]) * 1.8, "marcas de 5 % casi el doble de separadas")
	assert_gte(estrecho[1] - estrecho[0], 0.0035, "al menos 3,5 mm entre marcas de 5 % en la relación más baja con regla (2:1)")


func test_los_numeros_y_posiciones_estan_en_data_y_la_ficha_los_valida() -> void:
	assert_eq(cfg.validar().size(), 0, str(cfg.validar()))
	var mala := ConfiguracionRutina.por_defecto().duplicate() as ConfiguracionRutina
	mala.escalera_parte_ml = 150.0
	assert_gt(mala.validar().size(), 0, "con partes grandes la última marca no cabe en el vaso")
	mala = ConfiguracionRutina.por_defecto().duplicate() as ConfiguracionRutina
	mala.escalera_rotulados = PackedFloat32Array([12.0])
	assert_gt(mala.validar().size(), 0, "un número que no es una marca de la regla no vale")
	mala = ConfiguracionRutina.por_defecto().duplicate() as ConfiguracionRutina
	mala.escalera_extras_pct = PackedFloat32Array([33.3])
	assert_gt(mala.validar().size(), 0, "cada marca extra necesita su relación y su porcentaje")


func test_cada_ficha_pide_su_escalon_y_su_marca_de_diluyente() -> void:
	# Epoxi 3:1 sin diluyente: escalón 3:1, hasta base + endurecedor (280 ml).
	var epoxi := EscalasVaso.marca_de_ficha(cfg, Fichas.producto("imprimacion_epoxi"))
	assert_eq(epoxi["escalon"], 2)
	assert_eq(epoxi["marca_pct"], -1)
	assert_almost_eq(float(epoxi["primera_ml"]), 210.0, 0.001, "210 ml de base")
	assert_almost_eq(float(epoxi["hasta_ml"]), 280.0, 0.001, "+ 70 de endurecedor")
	# Aparejo 3:1 con el 10 %: la marca del 10 % de la regla del 3:1.
	var aparejo := EscalasVaso.marca_de_ficha(cfg, Fichas.producto("aparejo_2k"))
	assert_eq(aparejo["escalon"], 2)
	assert_eq(aparejo["marca_pct"], 1)
	assert_almost_eq(float(aparejo["hasta_ml"]), 280.0 * 1.10, 0.001)
	# Esmalte 2:1 con el 33,3 %: la marca extra del 2:1.
	var esmalte := EscalasVaso.marca_de_ficha(cfg, Fichas.producto("acabado_poliuretano"))
	assert_eq(esmalte["escalon"], 1)
	assert_almost_eq(float(esmalte["pct_ml"]), 210.0 * 1.333, 0.5)
	# Barniz 2:1 sin diluyente.
	assert_eq(EscalasVaso.marca_de_ficha(cfg, Fichas.producto("barniz_2k"))["marca_pct"], -1)
	# Wash primer 4:1 con el 50 %: la marca extra del 4:1.
	var wash := EscalasVaso.marca_de_ficha(cfg, Fichas.producto("anclaje_wash_primer"))
	assert_eq(wash["escalon"], 3)
	assert_almost_eq(float(wash["pct_ml"]), 350.0 * 1.5, 0.5)
	# Sin endurecedor (bases): sin escalón.
	assert_true(EscalasVaso.marca_de_ficha(cfg, Fichas.producto("base_bicapa")).is_empty())
	assert_true(EscalasVaso.marca_de_ficha(cfg, null).is_empty())


func test_la_fuente_de_segmentos_cuesta_pocos_triangulos_y_mide_lo_que_dice() -> void:
	var texto := FuenteSegmentos.componer("10%", 0.005)
	assert_gt(float(texto["ancho"]), 0.005, "tiene ancho")
	assert_lt(float(texto["ancho"]), 0.014, "y cabe junto a la regla")
	var rects: Array = texto["rectangulos"]
	assert_eq(rects.size(), 2 + 6 + 3, "un 1 (2 trazos), un 0 (6) y el signo % (3)")
	assert_eq(FuenteSegmentos.componer("8", 0.01)["rectangulos"].size(), 7)
	assert_eq(FuenteSegmentos.componer("", 0.01)["rectangulos"].size(), 0)
	for c in "0123456789":
		assert_lte(FuenteSegmentos.componer(c, 0.007)["rectangulos"].size() * 2, 14, "cifra %s" % c)


func test_las_escalas_del_vaso_caben_en_su_parte_del_presupuesto_y_la_tira_iluminada_suma_poco() -> void:
	var sin := MallasSimples.fusionar(ModelosMesa.escalas_vaso(cfg, vaso))
	var con := MallasSimples.fusionar(ModelosMesa.escalas_vaso(cfg, vaso, {"escalon": 2, "pct_ml": 308.0, "color": Color.YELLOW}))
	gut.p("Escalas del vaso: %d triángulos (con la tira iluminada, %d)" % [sin.get_faces().size() / 3, con.get_faces().size() / 3])
	assert_lte(sin.get_faces().size() / 3, 680, "no pasan de lo que costaban las de antes (676) más un pequeño margen")
	assert_lte(con.get_faces().size() / 3, sin.get_faces().size() / 3 + 16, "la tira iluminada suma pocos rectángulos")


# --- En la mesa: Fácil ilumina el escalón, el resto no ---------------------------------------------------------

func _abrir_mesa(producto: String, con_ayuda: bool) -> ControladorRutina:
	var mesa := ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)
	mesa.abrir(Fichas.producto(producto), 20.0, con_ayuda)
	return mesa


func test_en_facil_se_ilumina_el_escalon_de_la_ficha_y_sin_ayuda_no_se_ilumina_nada() -> void:
	var facil := _abrir_mesa("imprimacion_epoxi", true)
	assert_eq(facil.estado_visual()["escalas"], ControladorRutina.ESCALAS_AMARILLA, "el escalón de la ficha, iluminado")
	var medio := _abrir_mesa("imprimacion_epoxi", false)
	assert_eq(medio.estado_visual()["escalas"], ControladorRutina.ESCALAS_SIN, "Medio, Difícil y examen: solo las escalas impresas")
	var sin_escalon := _abrir_mesa("base_bicapa", true)
	assert_eq(sin_escalon.estado_visual()["escalas"], ControladorRutina.ESCALAS_SIN, "una ficha sin endurecedor no tiene escalón que iluminar")
	var esmalte := _abrir_mesa("acabado_poliuretano", true)
	assert_eq(esmalte.estado_visual()["escalas"], ControladorRutina.ESCALAS_AMARILLA, "el 2:1 con su marca extra también")


func test_en_facil_la_tira_se_pone_verde_al_llegar_a_la_marca_que_toca_y_el_vaso_no_se_gira() -> void:
	var mesa := _abrir_mesa("imprimacion_epoxi", true)
	# Epoxi 3:1: base 210 ml (3 partes) y endurecedor hasta 280 (4 partes).
	var vaso_mesa := mesa.vaso()
	vaso_mesa.base_ml = 210.0
	mesa.procesar(0.11, [])
	assert_eq(mesa.estado_visual()["escalas"], ControladorRutina.ESCALAS_AMARILLA, "con solo la base, falta el endurecedor")
	vaso_mesa.endurecedor_ml = 70.0
	mesa.procesar(0.11, [])
	assert_eq(mesa.estado_visual()["escalas"], ControladorRutina.ESCALAS_VERDE, "en la marca de base + endurecedor, verde")
	# La escalera está en la cara de delante (data/): el vaso nace derecho en todos los niveles, sin dar pistas.
	assert_almost_eq(mesa.pose_objeto(ControladorRutina.ID_VASO).basis.get_euler().y, 0.0, 0.0001)
