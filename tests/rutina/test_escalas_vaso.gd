extends GutTest
## Las marcas impresas del vaso de mezcla (referencia: vasos Würth y Novol): la escala de ml cada 50 con números cada 100, y las columnas 2 : 1 a
## 5 : 1 con la base, base + endurecedor y las marcas de diluyente al 5, 10 y 20 % de la mezcla, más la columna con diluyente en la relación (2 : 1 : 1).
## Las alturas salen de la forma real del vaso (volumen en función de la altura), no a ojo; los números, de data/rutina/. En Fácil se ilumina la
## columna de la ficha; en Medio, Difícil y examen, nada.

var cfg: ConfiguracionRutina
var vaso: VasoMezcla


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	vaso = VasoMezcla.new(cfg)


func test_hay_cinco_columnas_con_su_rotulo_y_las_marcas_de_cada_una() -> void:
	var columnas := EscalasVaso.columnas(cfg)
	assert_eq(columnas.size(), 5, "2:1, 3:1, 4:1, 5:1 y la de la ficha con diluyente (2:1:1)")
	var etiquetas: Array = columnas.map(func(c: Dictionary) -> String: return String(c["etiqueta"]))
	assert_eq(etiquetas, ["2:1", "3:1", "4:1", "5:1", "2:1:1"])
	for k in 4:
		var c: Dictionary = columnas[k]
		var marcas: Array = c["marcas"]
		assert_eq(marcas.size(), 2 + cfg.porcentajes_diluyente.size(), "%s: base, base + endurecedor y las de diluyente" % c["etiqueta"])
		assert_eq(marcas[0]["tipo"], EscalasVaso.TIPO_BASE)
		assert_eq(marcas[1]["tipo"], EscalasVaso.TIPO_ENDURECEDOR)
		for i in range(2, marcas.size()):
			assert_eq(marcas[i]["tipo"], EscalasVaso.TIPO_DILUYENTE)
	assert_eq((columnas[4]["marcas"] as Array).size(), 3, "la 2:1:1: base, base + endurecedor y todo el diluyente")


func test_las_marcas_de_diluyente_son_el_5_10_y_20_por_ciento_de_la_mezcla_base_mas_endurecedor() -> void:
	assert_eq(Array(cfg.porcentajes_diluyente), [5.0, 10.0, 20.0])
	for c: Dictionary in EscalasVaso.columnas(cfg):
		if float(c["diluyente_pct"]) > 0.0:
			continue
		var marcas: Array = c["marcas"]
		var mezcla: float = marcas[1]["ml"]
		assert_almost_eq(mezcla, float(c["base_ml"]) * (1.0 + 1.0 / float(c["razon"])), 0.001, "%s: base + endurecedor = V × (1 + 1/n)" % c["etiqueta"])
		for i in range(2, marcas.size()):
			var diluyente: float = float(marcas[i]["ml"]) - mezcla
			assert_almost_eq(diluyente / mezcla * 100.0, float(marcas[i]["pct"]), 0.001,
					"%s: el %s %% del volumen de la mezcla" % [c["etiqueta"], marcas[i]["pct"]])


func test_la_columna_con_diluyente_en_la_relacion_pone_todo_el_diluyente_en_su_tercera_marca() -> void:
	var c: Dictionary = EscalasVaso.columnas(cfg)[4]
	var marcas: Array = c["marcas"]
	assert_almost_eq(float(marcas[0]["ml"]), 200.0, 0.001, "200 ml de base")
	assert_almost_eq(float(marcas[1]["ml"]), 300.0, 0.001, "300 con el endurecedor (2:1)")
	assert_almost_eq(float(marcas[2]["ml"]), 400.0, 0.5, "400 con el diluyente (2:1:1: una parte más)")
	assert_eq(c["etiqueta"], "2:1:1")
	assert_eq(EscalasVaso.etiqueta_con_diluyente(4.0, 50.0), "4:1:2,5", "otra relación: el diluyente en partes por parte de endurecedor")


func test_las_alturas_salen_de_la_forma_real_del_vaso() -> void:
	for c: Dictionary in EscalasVaso.columnas(cfg):
		var alturas := EscalasVaso.alturas(vaso, c)
		var marcas: Array = c["marcas"]
		for i in marcas.size():
			# El volumen del vaso hasta cada marca es exactamente el que dice su rótulo (con la forma de tronco de cono, no «a ojo»).
			assert_almost_eq(vaso.volumen_hasta_ml(alturas[i]), float(marcas[i]["ml"]), 0.05, "%s, marca %d" % [c["etiqueta"], i])
			if i > 0:
				assert_gt(alturas[i], alturas[i - 1], "las marcas suben")
		assert_lt(alturas[alturas.size() - 1], cfg.alto_vaso_m, "y caben dentro del vaso")


func test_un_vaso_con_otra_forma_mueve_las_marcas_pero_no_sus_volumenes() -> void:
	var ancho := ConfiguracionRutina.por_defecto().duplicate() as ConfiguracionRutina
	ancho.radio_fondo_vaso_m = 0.05
	ancho.radio_boca_vaso_m = 0.06
	ancho.alto_vaso_m = 0.15
	ancho.capacidad_vaso_ml = 750.0
	var vaso_ancho := VasoMezcla.new(ancho)
	var c: Dictionary = EscalasVaso.columnas(ancho)[1]
	var h_normal := EscalasVaso.alturas(vaso, c)
	var h_ancho := EscalasVaso.alturas(vaso_ancho, c)
	assert_lt(h_ancho[0], h_normal[0], "en un vaso más ancho, los mismos ml llegan menos alto")
	assert_almost_eq(vaso_ancho.volumen_hasta_ml(h_ancho[2]), float((c["marcas"] as Array)[2]["ml"]), 0.05)


func test_los_numeros_y_posiciones_estan_en_data_y_la_ficha_los_valida() -> void:
	assert_eq(cfg.validar().size(), 0, str(cfg.validar()))
	assert_gt(cfg.porcentajes_diluyente.size(), 0)
	assert_gt(cfg.alto_letra_porcentajes_m, 0.0)
	var mala := ConfiguracionRutina.por_defecto().duplicate() as ConfiguracionRutina
	mala.columnas_diluyente_pct = PackedFloat32Array([33.3, 50.0])
	assert_gt(mala.validar().size(), 0, "una columna con diluyente sin su volumen de base no es válida")
	mala = ConfiguracionRutina.por_defecto().duplicate() as ConfiguracionRutina
	mala.columnas_diluyente_base_ml = PackedFloat32Array([700.0])
	assert_gt(mala.validar().size(), 0, "y la última marca tiene que caber en el vaso")


func test_cada_ficha_pide_su_columna_y_su_marca_de_diluyente() -> void:
	# Epoxi 3:1 sin diluyente: columna 3:1, hasta base + endurecedor.
	var epoxi := EscalasVaso.columna_de_ficha(cfg, Fichas.producto("imprimacion_epoxi"))
	assert_eq(epoxi["columna"], 1)
	assert_eq(epoxi["marca_diluyente"], -1)
	assert_almost_eq(float(epoxi["hasta_ml"]), 280.0, 0.001, "210 ml de base + 70 de endurecedor")
	# Aparejo 3:1 con el 10 %: la marca del 10 % de la columna 3:1.
	var aparejo := EscalasVaso.columna_de_ficha(cfg, Fichas.producto("aparejo_2k"))
	assert_eq(aparejo["columna"], 1)
	assert_eq(aparejo["marca_diluyente"], 3, "base, base + endurecedor, 5 %, 10 %")
	assert_almost_eq(float(aparejo["hasta_ml"]), 280.0 * 1.10, 0.001)
	# Esmalte 2:1 con el 33,3 %: la columna 2:1:1.
	var esmalte := EscalasVaso.columna_de_ficha(cfg, Fichas.producto("acabado_poliuretano"))
	assert_eq(esmalte["columna"], 4)
	assert_eq(esmalte["marca_diluyente"], 2)
	# Barniz 2:1 sin diluyente: columna 2:1.
	assert_eq(EscalasVaso.columna_de_ficha(cfg, Fichas.producto("barniz_2k"))["columna"], 0)
	# Wash primer 4:1 con el 50 %: no hay marca de ese %, se llega a base + endurecedor y el diluyente va por la escala de ml.
	var wash := EscalasVaso.columna_de_ficha(cfg, Fichas.producto("anclaje_wash_primer"))
	assert_eq(wash["columna"], 2)
	assert_eq(wash["marca_diluyente"], -1)
	# Sin endurecedor (bases): sin columna.
	assert_true(EscalasVaso.columna_de_ficha(cfg, Fichas.producto("base_bicapa")).is_empty())
	assert_true(EscalasVaso.columna_de_ficha(cfg, null).is_empty())


func test_la_fuente_de_segmentos_cuesta_pocos_triangulos_y_mide_lo_que_dice() -> void:
	var texto := FuenteSegmentos.componer("10%", 0.005)
	assert_gt(float(texto["ancho"]), 0.005, "tiene ancho")
	assert_lt(float(texto["ancho"]), 0.014, "y cabe en media columna del vaso")
	var rects: Array = texto["rectangulos"]
	assert_eq(rects.size(), 2 + 6 + 3, "un 1 (2 trazos), un 0 (6) y el signo % (3)")
	assert_eq(FuenteSegmentos.componer("8", 0.01)["rectangulos"].size(), 7)
	assert_eq(FuenteSegmentos.componer("", 0.01)["rectangulos"].size(), 0)
	# Una cifra de la escala con letra del sistema cuesta unos 20–30 triángulos; con segmentos, de 4 a 14.
	for c in "0123456789":
		assert_lte(FuenteSegmentos.componer(c, 0.007)["rectangulos"].size() * 2, 14, "cifra %s" % c)


func test_las_escalas_del_vaso_caben_en_su_parte_del_presupuesto_y_la_tira_iluminada_suma_poco() -> void:
	var sin := MallasSimples.fusionar(ModelosMesa.escalas_vaso(cfg, vaso))
	var con := MallasSimples.fusionar(ModelosMesa.escalas_vaso(cfg, vaso, {"columna": 1, "hasta_ml": 280.0, "color": Color.YELLOW}))
	assert_lte(sin.get_faces().size() / 3, 720, "las escalas con porcentajes no pasan de lo que costaban las de antes (695) más un pequeño margen")
	assert_eq(con.get_faces().size() / 3, sin.get_faces().size() / 3 + 2, "la tira iluminada es un rectángulo más")


# --- En la mesa: Fácil ilumina la columna, el resto no -----------------------------------------------------------

func _abrir_mesa(producto: String, con_ayuda: bool) -> ControladorRutina:
	var mesa := ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)
	mesa.abrir(Fichas.producto(producto), 20.0, con_ayuda)
	return mesa


func test_en_facil_se_ilumina_la_columna_de_la_ficha_y_sin_ayuda_no_se_ilumina_nada() -> void:
	var facil := _abrir_mesa("imprimacion_epoxi", true)
	assert_eq(facil.estado_visual()["escalas"], ControladorRutina.ESCALAS_AMARILLA, "la columna de la ficha, iluminada")
	var medio := _abrir_mesa("imprimacion_epoxi", false)
	assert_eq(medio.estado_visual()["escalas"], ControladorRutina.ESCALAS_SIN, "Medio, Difícil y examen: solo las escalas impresas")
	var sin_columna := _abrir_mesa("base_bicapa", true)
	assert_eq(sin_columna.estado_visual()["escalas"], ControladorRutina.ESCALAS_SIN, "una ficha sin endurecedor no tiene columna que iluminar")
	var esmalte := _abrir_mesa("acabado_poliuretano", true)
	assert_eq(esmalte.estado_visual()["escalas"], ControladorRutina.ESCALAS_AMARILLA, "la 2:1:1 también")


func test_en_facil_la_tira_se_pone_verde_al_llegar_a_la_marca_que_toca_y_el_vaso_nace_girado_hacia_la_columna() -> void:
	var mesa := _abrir_mesa("imprimacion_epoxi", true)
	# Vaso con la base de la columna 3:1 (210 ml): la marca que toca ahora son 280 ml (con el endurecedor); en 210 aún no está.
	var vaso_mesa := mesa.vaso()
	vaso_mesa.base_ml = 210.0
	mesa.procesar(0.11, [])
	assert_eq(mesa.estado_visual()["escalas"], ControladorRutina.ESCALAS_AMARILLA, "con solo la base, la marca de la base ya está hecha, falta el endurecedor")
	vaso_mesa.endurecedor_ml = 70.0
	mesa.procesar(0.11, [])
	assert_eq(mesa.estado_visual()["escalas"], ControladorRutina.ESCALAS_VERDE, "en la marca de base + endurecedor, verde")
	# El vaso nace con la columna 3:1 (la segunda, a −34°) de cara al alumno: girado 34°.
	var giro := rad_to_deg(mesa.pose_objeto(ControladorRutina.ID_VASO).basis.get_euler().y)
	assert_almost_eq(giro, -(cfg.angulo_primera_columna_grados + cfg.paso_columnas_grados), 0.01)
	var medio := _abrir_mesa("imprimacion_epoxi", false)
	assert_almost_eq(medio.pose_objeto(ControladorRutina.ID_VASO).basis.get_euler().y, 0.0, 0.0001, "sin ayuda, derecho: sin pistas de qué columna toca")
