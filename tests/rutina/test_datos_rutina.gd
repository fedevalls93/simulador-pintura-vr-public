extends GutTest
## La ficha de la rutina física (data/rutina/) y los campos de mezcla y viscosidad de los productos (fase 3d): que la ficha es
## coherente, que cada producto da una relación de mezcla y un rango de viscosidad que cuadran con su viscosidad, y que nada
## técnico de la rutina está en el código (los niveles y la temperatura salen de la ficha).


func _cfg() -> ConfiguracionRutina:
	return ConfiguracionRutina.por_defecto()


func test_la_ficha_de_la_rutina_carga_y_es_coherente() -> void:
	var cfg := _cfg()
	assert_not_null(cfg, "data/rutina/por_defecto.tres existe")
	assert_eq(cfg.validar(), PackedStringArray(), "sin errores de coherencia")


func test_la_temperatura_del_taller_es_de_15_a_25_grados() -> void:
	var cfg := _cfg()
	assert_eq(cfg.temperatura_min_c, 15.0)
	assert_eq(cfg.temperatura_max_c, 25.0)


func test_solo_facil_lleva_ayuda_y_no_resta_y_en_examen_nunca() -> void:
	var cfg := _cfg()
	assert_true(cfg.tiene_ayuda("facil", false))
	assert_false(cfg.tiene_ayuda("medio", false))
	assert_false(cfg.tiene_ayuda("dificil", false))
	assert_false(cfg.tiene_ayuda("facil", true), "en examen, ninguna ayuda")
	assert_true(cfg.sin_descuento("facil", false))
	assert_false(cfg.sin_descuento("medio", false), "Medio resta (suavizado por data/dificultad/)")
	assert_false(cfg.sin_descuento("dificil", false))
	assert_false(cfg.sin_descuento("facil", true), "en examen resta siempre")


func test_una_ficha_incoherente_se_detecta() -> void:
	var cfg := _cfg().duplicate() as ConfiguracionRutina
	cfg.umbral_soltar = cfg.umbral_coger + 0.1
	assert_gt(cfg.validar().size(), 0, "soltar por encima de coger no vale")
	cfg = _cfg().duplicate() as ConfiguracionRutina
	cfg.alto_cilindro_copa_m *= 1.3
	assert_gt(cfg.validar().size(), 0, "la forma de la copa tiene que dar sus 100 ml")
	cfg = _cfg().duplicate() as ConfiguracionRutina
	cfg.alto_numero_vaso_m = 0.0
	assert_gt(cfg.validar().size(), 0, "los números de los vasos necesitan su alto de letra")
	cfg = _cfg().duplicate() as ConfiguracionRutina
	cfg.textos = {}
	assert_gt(cfg.validar().size(), 0, "los textos de las etiquetas están en data/")
	cfg = _cfg().duplicate() as ConfiguracionRutina
	cfg.ficha_carton = "res://data/rutina/no_existe.tres"
	assert_gt(cfg.validar().size(), 0, "el cartón de pruebas tiene que tener su ficha")
	cfg = _cfg().duplicate() as ConfiguracionRutina
	cfg.cobertura_antiestatico = 1.5
	assert_gt(cfg.validar().size(), 0, "la cobertura del trapo antiestático es una fracción")
	cfg = _cfg().duplicate() as ConfiguracionRutina
	cfg.umbral_gatillo_pulsador = 0.0
	assert_gt(cfg.validar().size(), 0, "el umbral del gatillo de los pulsadores, entre 0 y 1")


func test_todos_los_productos_dan_mezcla_y_rango_de_viscosidad() -> void:
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		var p := Fichas.producto(id)
		assert_eq(p.validar(), PackedStringArray(), "%s: la ficha es válida" % id)
		assert_gt(p.mezcla_base, 0.0, "%s: relación de mezcla" % id)
		assert_gt(p.viscosidad_min_ford4_s, 0.0, "%s: rango de viscosidad (mínimo)" % id)
		assert_gt(p.viscosidad_max_ford4_s, p.viscosidad_min_ford4_s, "%s: rango de viscosidad (máximo)" % id)
		assert_true(p.viscosidad_ford4_s >= p.viscosidad_min_ford4_s and p.viscosidad_ford4_s <= p.viscosidad_max_ford4_s,
				"%s: la viscosidad de la ficha está en su rango" % id)
		assert_true(p.diluyente_recomendado_pct >= p.diluyente_min_pct and p.diluyente_recomendado_pct <= p.diluyente_max_pct,
				"%s: el diluyente recomendado está en su rango" % id)


func test_la_base_bicapa_no_lleva_endurecedor_y_el_esmalte_es_2_1_1() -> void:
	assert_eq(Fichas.producto("base_bicapa").mezcla_endurecedor, 0.0)
	var esmalte := Fichas.producto("acabado_poliuretano")
	assert_eq(esmalte.mezcla_base, 2.0)
	assert_eq(esmalte.mezcla_endurecedor, 1.0)
	assert_almost_eq(esmalte.diluyente_recomendado_pct, 100.0 / 3.0, 0.1, "2 : 1 : 1 = un tercio de diluyente")


func test_los_productos_siguen_en_copa_ford_4_y_la_ficha_lo_dice() -> void:
	# Decisión 9: la copa es la Ford 4, como las fichas (PENDIENTE VALIDAR por si en clase se usa otra).
	var texto := FileAccess.get_file_as_string("res://data/productos/imprimacion_epoxi.tres")
	assert_true(texto.contains("copa Ford 4"))
	assert_true(texto.contains("PENDIENTE VALIDAR (Fede)"))


func test_el_estado_copia_de_la_ficha_lo_que_necesita_para_juzgar_sin_cargar_fichas() -> void:
	var est := EstadoRutina.new()
	est.aplicar_ficha(Fichas.producto("imprimacion_epoxi"))
	assert_eq(est.ficha_base, 3.0)
	assert_eq(est.ficha_endurecedor, 1.0)
	assert_eq(est.viscosidad_min_s, 12.0)
	assert_eq(est.viscosidad_max_s, 16.0)
	assert_eq(est.texto_relacion_ficha(), "3 : 1")
	assert_eq(est.texto_rango_viscosidad(), "12–16 s")
