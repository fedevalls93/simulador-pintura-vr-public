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
	assert_almost_eq(vaso.altura_de_ml(100.0), vaso.altura_liquido_m(), 1e-9)
	# El vaso es un tronco de cono: el volumen hasta la altura del líquido vuelve a dar los ml (la altura es la inversa exacta).
	for ml: float in [50.0, 100.0, 250.0, 550.0, 750.0]:
		var h := vaso.altura_de_ml(ml)
		assert_almost_eq(vaso.volumen_hasta_ml(h), ml, 0.01, "%s ml" % ml)
		assert_almost_eq(ConfiguracionRutina.volumen_tronco_cono_ml(cfg.radio_fondo_vaso_m, vaso.radio_a(h), h), ml, 0.01)
	# Más ancho arriba: 100 ml más cerca del borde suben menos que cerca del fondo.
	var abajo := vaso.altura_de_ml(100.0) - vaso.altura_de_ml(0.0)
	var arriba := vaso.altura_de_ml(550.0) - vaso.altura_de_ml(450.0)
	assert_lt(arriba, abajo, "las marcas se juntan hacia arriba, como en un vaso cónico de verdad")
	assert_almost_eq(vaso.altura_de_ml(ConfiguracionRutina.volumen_tronco_cono_ml(cfg.radio_fondo_vaso_m, cfg.radio_boca_vaso_m, cfg.alto_vaso_m)),
			cfg.alto_vaso_m, 1e-6, "lleno hasta el borde, el alto del vaso")


func test_la_escalera_pone_la_base_en_n_partes_y_el_endurecedor_en_n_mas_1_y_sale_la_relacion() -> void:
	var vaso := VasoMezcla.new(cfg)
	assert_eq(cfg.escalera_razones.size(), 5, "1:1, 2:1, 3:1, 4:1 y 5:1")
	var parte := cfg.escalera_parte_ml
	for e: Dictionary in EscalasVaso.escalera(cfg):
		var n: float = e["razon"]
		var lineas := EscalasVaso.alturas_lineas(vaso, e)
		assert_almost_eq(vaso.volumen_hasta_ml(lineas[0]), n * parte, 0.01, "%s:1, la base (n partes)" % n)
		assert_almost_eq(vaso.volumen_hasta_ml(lineas[1]), (n + 1.0) * parte, 0.01, "%s:1, base + endurecedor (n + 1 partes)" % n)
		# Vertiendo base hasta la primera línea y endurecedor hasta la segunda, sale la relación n : 1.
		var endurecedor := vaso.volumen_hasta_ml(lineas[1]) - vaso.volumen_hasta_ml(lineas[0])
		assert_almost_eq(vaso.volumen_hasta_ml(lineas[0]) / endurecedor, n, 0.001)
		assert_lte((n + 1.0) * parte, cfg.escala_vaso_max_ml, "la segunda línea está dentro de la escala impresa")


func test_mezcla_que_sale_de_un_vaso_mantiene_la_proporcion_y_lo_que_no_cabe_se_derrama() -> void:
	var vaso := VasoMezcla.new(cfg)
	vaso.anadir(ModeloMezcla.BASE, 300.0)
	vaso.anadir(ModeloMezcla.ENDURECEDOR, 100.0)
	var fuera := vaso.sacar(100.0)
	assert_almost_eq(float(fuera[ModeloMezcla.BASE]), 75.0, 0.001)
	assert_almost_eq(float(fuera[ModeloMezcla.ENDURECEDOR]), 25.0, 0.001)
	assert_almost_eq(vaso.total_ml(), 300.0, 0.001)
	var recogida := VasoMezcla.recogida(cfg)
	var entra := recogida.anadir_mezcla({ModeloMezcla.BASE: cfg.capacidad_recogida_ml, ModeloMezcla.DILUYENTE: 100.0})
	assert_almost_eq(entra, cfg.capacidad_recogida_ml, 0.001)
	assert_almost_eq(recogida.derramado_ml, 100.0, 0.001)
	assert_almost_eq(recogida.diluyente_ml / recogida.base_ml, 100.0 / cfg.capacidad_recogida_ml, 0.0001, "lo que entra, en su proporción")


func test_el_vaso_solo_recibe_si_el_chorro_cae_dentro_y_por_encima_del_liquido() -> void:
	var vaso := VasoMezcla.new(cfg)
	vaso.anadir(ModeloMezcla.BASE, 200.0)
	var centro := Vector3(1.0, 0.9, 1.0)
	var nivel := centro.y + vaso.altura_liquido_m()
	assert_true(vaso.recibe(Vector3(1.0, nivel + 0.05, 1.0), centro))
	assert_false(vaso.recibe(Vector3(1.0 + cfg.tolerancia_vertido_m + 0.02, nivel + 0.05, 1.0), centro), "fuera, en horizontal")
	assert_false(vaso.recibe(Vector3(1.0, nivel - 0.01, 1.0), centro), "por debajo del líquido no es verter")
