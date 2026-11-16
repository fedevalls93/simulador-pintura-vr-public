extends GutTest
## De la mezcla del alumno a una viscosidad (fase 3d): error cero → la viscosidad de la ficha; más diluyente, menos segundos;
## más frío, más segundos; el vaso se llena, derrama y marca sus ml.

var cfg: ConfiguracionRutina


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()


func _ficha_ml(p: FichaProducto, base: float) -> Dictionary:
	var o := ModeloMezcla.objetivos_para_base(p, base)
	return {"base": base, "endurecedor": o["endurecedor"], "diluyente": o["diluyente"]}


func test_la_mezcla_de_la_ficha_a_20_grados_da_la_viscosidad_de_la_ficha() -> void:
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		var p := Fichas.producto(id)
		var m := _ficha_ml(p, 200.0)
		var v := ModeloMezcla.viscosidad_s(p, cfg, m["base"], m["endurecedor"], m["diluyente"], 20.0)
		assert_almost_eq(v, p.viscosidad_ficha_s(), 0.001, "%s: error cero → factor 1" % id)


func test_mas_diluyente_da_menos_segundos_siempre() -> void:
	var p := Fichas.producto("imprimacion_epoxi")
	var anterior := INF
	for dil in [0.0, 10.0, 20.0, 40.0, 80.0]:
		var v := ModeloMezcla.viscosidad_s(p, cfg, 200.0, 66.7, dil, 20.0)
		assert_lt(v, anterior, "con %d ml de diluyente" % dil)
		anterior = v


func test_la_ley_de_la_propuesta_un_10_por_ciento_de_diluyente_baja_un_18_por_ciento() -> void:
	var p := Fichas.producto("imprimacion_epoxi")
	var con := ModeloMezcla.viscosidad_s(p, cfg, 300.0, 100.0, 40.0, 20.0)
	assert_almost_eq(con / 14.0, exp(-0.2), 0.001, "k = 2 y 10 puntos: exp(−0,2) ≈ 0,82")


func test_mas_frio_da_mas_segundos_y_a_14_grados_la_epoxi_pasa_de_su_maximo() -> void:
	var p := Fichas.producto("imprimacion_epoxi")
	var m := _ficha_ml(p, 200.0)
	var a_25 := ModeloMezcla.viscosidad_s(p, cfg, m["base"], m["endurecedor"], m["diluyente"], 25.0)
	var a_20 := ModeloMezcla.viscosidad_s(p, cfg, m["base"], m["endurecedor"], m["diluyente"], 20.0)
	var a_15 := ModeloMezcla.viscosidad_s(p, cfg, m["base"], m["endurecedor"], m["diluyente"], 15.0)
	var a_14 := ModeloMezcla.viscosidad_s(p, cfg, m["base"], m["endurecedor"], m["diluyente"], 14.0)
	assert_lt(a_25, a_20)
	assert_lt(a_20, a_15)
	assert_almost_eq(a_14, 16.3, 0.05, "la propuesta: a 14 °C la epoxi de 14 s sale a 16,3 s")
	assert_gt(a_14, p.viscosidad_max_ford4_s, "justo por encima del máximo")
	# Con la temperatura del taller que da la ficha (15–25 °C) y la mezcla de la ficha, la viscosidad queda en el rango de la epoxi.
	assert_true(a_25 >= p.viscosidad_min_ford4_s and a_15 <= p.viscosidad_max_ford4_s)


func test_sin_base_no_hay_mezcla_y_sale_la_de_la_ficha_con_la_temperatura() -> void:
	var p := Fichas.producto("imprimacion_epoxi")
	assert_almost_eq(ModeloMezcla.viscosidad_s(p, cfg, 0.0, 0.0, 0.0, 20.0), 14.0, 0.001)
	assert_almost_eq(ModeloMezcla.viscosidad_s(p, cfg, 0.0, 0.0, 100.0, 20.0), 14.0, 0.001, "solo diluyente no es una mezcla")


func test_el_endurecedor_de_mas_o_de_menos_cambia_un_poco_la_viscosidad() -> void:
	var p := Fichas.producto("imprimacion_epoxi")
	var de_ficha := ModeloMezcla.viscosidad_s(p, cfg, 300.0, 100.0, 0.0, 20.0)
	var poco := ModeloMezcla.viscosidad_s(p, cfg, 300.0, 50.0, 0.0, 20.0)
	var mucho := ModeloMezcla.viscosidad_s(p, cfg, 300.0, 150.0, 0.0, 20.0)
	assert_gt(poco, de_ficha, "menos endurecedor, algo más espesa (k_end)")
	assert_lt(mucho, de_ficha)
	assert_lt(absf(poco - de_ficha), 1.0, "poco: el efecto de verdad (curado) no se dibuja")


func test_el_diluyente_a_anadir_lleva_la_mezcla_a_la_viscosidad_de_la_ficha() -> void:
	var p := Fichas.producto("imprimacion_epoxi")
	# Un día frío y la mezcla justa de la ficha: sale espesa y hay que añadir diluyente.
	var antes := ModeloMezcla.viscosidad_s(p, cfg, 300.0, 100.0, 0.0, 14.0)
	var anadir := ModeloMezcla.diluyente_a_anadir_ml(p, cfg, 300.0, 100.0, 0.0, 14.0)
	assert_gt(anadir, 0.0)
	var despues := ModeloMezcla.viscosidad_s(p, cfg, 300.0, 100.0, anadir, 14.0)
	assert_lt(despues, antes)
	assert_almost_eq(despues, 14.0, 0.01, "añadiendo lo que dice, sale la viscosidad de la ficha")
	# Ya por debajo: no hay nada que añadir (el diluyente no se quita).
	assert_eq(ModeloMezcla.diluyente_a_anadir_ml(p, cfg, 300.0, 100.0, 200.0, 20.0), 0.0)


func test_el_vaso_cuenta_lo_que_entra_lo_que_se_derrama_y_lo_que_no_cabe() -> void:
	var vaso := VasoMezcla.new(cfg)
	assert_eq(vaso.anadir(ModeloMezcla.BASE, 100.0), 100.0)
	assert_eq(vaso.anadir(ModeloMezcla.ENDURECEDOR, 30.0), 30.0)
	vaso.derramar(6.0)
	assert_eq(vaso.total_ml(), 130.0)
	assert_eq(vaso.derramado_ml, 6.0)
	# Lo que no cabe se derrama.
	var entra := vaso.anadir(ModeloMezcla.DILUYENTE, cfg.capacidad_vaso_ml)
	assert_almost_eq(entra, cfg.capacidad_vaso_ml - 130.0, 0.001)
	assert_almost_eq(vaso.derramado_ml, 6.0 + 130.0, 0.001)
	assert_almost_eq(vaso.total_ml(), cfg.capacidad_vaso_ml, 0.001)


func test_el_nivel_del_vaso_sale_de_los_ml_y_de_su_forma() -> void:
	var vaso := VasoMezcla.new(cfg)
	vaso.anadir(ModeloMezcla.BASE, 100.0)
	assert_almost_eq(vaso.altura_liquido_m(), 100.0e-6 / (PI * cfg.radio_vaso_m * cfg.radio_vaso_m), 1e-6)
	assert_almost_eq(vaso.altura_de_ml(100.0), vaso.altura_liquido_m(), 1e-9)


func test_el_vaso_solo_recibe_si_el_chorro_cae_dentro_y_por_encima_del_liquido() -> void:
	var vaso := VasoMezcla.new(cfg)
	vaso.anadir(ModeloMezcla.BASE, 200.0)
	var centro := Vector3(1.0, 0.9, 1.0)
	var nivel := centro.y + vaso.altura_liquido_m()
	assert_true(vaso.recibe(Vector3(1.0, nivel + 0.05, 1.0), centro))
	assert_false(vaso.recibe(Vector3(1.0 + cfg.tolerancia_vertido_m + 0.02, nivel + 0.05, 1.0), centro), "fuera, en horizontal")
	assert_false(vaso.recibe(Vector3(1.0, nivel - 0.01, 1.0), centro), "por debajo del líquido no es verter")
