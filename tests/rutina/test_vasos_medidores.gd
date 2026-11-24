extends GutTest
## Los vasos medidores de la mesa (data/rutina/vasos/): uno por proporción pintura : endurecedor con la escala del dibujo de Fede (2:1, 3:1, 4:1 y
## 5:1, con las erratas corregidas) y uno graduado en ml para los productos sin endurecedor. Cada escalón es una tanda (1 tanda = 100 ml de pintura):
## la columna izquierda, la pintura; la derecha, la pintura + el endurecedor; justo encima, la regla de diluyente de esa tanda (de 5 en 5, sin números,
## hasta lo que piden las fichas del vaso). Aquí: los datos, que cada línea esté a la altura de su volumen, que las reglas quepan sin meterse en la
## de la tanda siguiente, que lo vertido se lea bien en la escala, que la mesa ponga el vaso de la ficha (y falle claro si no hay), la legibilidad de
## los números a la distancia de uso, que nada tape el nivel, que la zona de medida quede de frente y la ayuda de Fácil.

## La tabla del dibujo (corregida): proporción y número de tandas de cada vaso.
const TABLA := {
	"vaso_2_1": {"pintura": 2.0, "endurecedor": 1.0, "tandas": 4, "hasta_pct": 40},
	"vaso_3_1": {"pintura": 3.0, "endurecedor": 1.0, "tandas": 4, "hasta_pct": 25},
	"vaso_4_1": {"pintura": 4.0, "endurecedor": 1.0, "tandas": 5, "hasta_pct": 60},
	"vaso_5_1": {"pintura": 5.0, "endurecedor": 1.0, "tandas": 5, "hasta_pct": 25},
}

var cfg: ConfiguracionRutina


func before_all() -> void:
	cfg = ConfiguracionRutina.por_defecto()


func _vaso(id: String) -> FichaVasoMedidor:
	return Fichas.ficha(FichaVasoMedidor.CARPETA, id) as FichaVasoMedidor


# --- Los datos ---------------------------------------------------------------------------------------------

func test_hay_un_vaso_por_proporcion_y_el_graduado_y_sus_datos_son_validos() -> void:
	assert_eq(Fichas.listar(FichaVasoMedidor.CARPETA), PackedStringArray(["vaso_2_1", "vaso_3_1", "vaso_4_1", "vaso_5_1", "vaso_graduado"]))
	for vaso in FichaVasoMedidor.todos():
		assert_eq(vaso.validar(), PackedStringArray(), "data/rutina/vasos/%s.tres es válido" % vaso.id)
	assert_true(_vaso("vaso_graduado").graduado(), "el graduado no lleva endurecedor")
	assert_eq(_vaso("vaso_graduado").tandas(), 0)


func test_los_datos_de_cada_vaso_son_los_del_dibujo_con_las_erratas_corregidas() -> void:
	for id: String in TABLA:
		var fila: Dictionary = TABLA[id]
		var vaso := _vaso(id)
		assert_eq(vaso.relacion_pintura, float(fila["pintura"]), id)
		assert_eq(vaso.relacion_endurecedor, float(fila["endurecedor"]), id)
		# 2:1 y 3:1, tandas 1 a 4 (en el 2:1 el dibujo numeraba 1, 2, 4, 5 a la derecha); 4:1 y 5:1, tandas 1 a 5.
		assert_eq(vaso.tandas(), int(fila["tandas"]), "%s: tandas" % id)
		assert_eq(vaso.reglas_diluyente_pct.size(), vaso.tandas(), "%s: una regla por tanda (la de cajitas del fondo, bajo la tanda 1, no está)" % id)
		for t in range(1, vaso.tandas() + 1):
			assert_almost_eq(vaso.pintura_ml(t), t * 100.0, 0.001, "%s tanda %d: n × 100 ml de pintura" % [id, t])
			assert_almost_eq(vaso.endurecedor_ml(t), t * 100.0 / float(fila["pintura"]) * float(fila["endurecedor"]), 0.001,
					"%s tanda %d: la pintura ÷ %s × %s de endurecedor" % [id, t, fila["pintura"], fila["endurecedor"]])
			var regla: Array = range(5, int(fila["hasta_pct"]) + 1, 5).map(func(p: int) -> float: return float(p))
			assert_eq(Array(vaso.porcentajes(t)), regla, "%s tanda %d: regla de diluyente de 5 en 5 hasta el %d %%" % [id, t, fila["hasta_pct"]])
	# Los ejemplos de Fede: en 2:1, tanda 3 = 300 ml de pintura y 150 de endurecedor; en 5:1, tanda 2 = 200 y 40.
	assert_almost_eq(_vaso("vaso_2_1").endurecedor_ml(3), 150.0, 0.001)
	assert_almost_eq(_vaso("vaso_5_1").endurecedor_ml(2), 40.0, 0.001)
	# Diluyente: % × (pintura + endurecedor) de esa tanda; la marca, sobre la línea de endurecedor.
	assert_almost_eq(_vaso("vaso_3_1").diluyente_ml(3, 10.0), 40.0, 0.001, "3:1 tanda 3: 10 % de 400 ml")
	assert_almost_eq(_vaso("vaso_3_1").marca_diluyente_ml(3, 10.0), 440.0, 0.001)


func test_cada_producto_tiene_el_vaso_de_su_proporcion_y_sin_proporcion_falla_claro() -> void:
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		var producto := Fichas.producto(id)
		var eleccion := FichaVasoMedidor.para_producto(producto)
		var vaso := eleccion["vaso"] as FichaVasoMedidor
		assert_not_null(vaso, "%s tiene vaso medidor (%s)" % [id, eleccion["error"]])
		if vaso == null:
			continue
		if producto.mezcla_endurecedor > 0.0:
			assert_almost_eq(vaso.relacion_pintura / vaso.relacion_endurecedor, producto.mezcla_base / producto.mezcla_endurecedor, 0.001,
					"%s: el vaso de su proporción" % id)
		else:
			assert_true(vaso.graduado(), "%s (sin endurecedor): el vaso graduado en ml" % id)
	var sin_proporcion := FichaProducto.new()
	sin_proporcion.id = "sin_proporcion"
	var eleccion := FichaVasoMedidor.para_producto(sin_proporcion)
	assert_null(eleccion["vaso"], "sin proporción en la ficha, ningún vaso por defecto")
	assert_string_contains(String(eleccion["error"]), "no tiene proporción de mezcla")
	var uno_a_uno := FichaProducto.new()
	uno_a_uno.id = "uno_a_uno"
	uno_a_uno.mezcla_base = 1.0
	uno_a_uno.mezcla_endurecedor = 1.0
	assert_null(FichaVasoMedidor.para_producto(uno_a_uno)["vaso"], "una proporción sin vaso (1:1) tampoco tiene vaso por defecto")
	assert_string_contains(String(FichaVasoMedidor.para_producto(uno_a_uno)["error"]), "No hay vaso medidor 1 : 1")


func test_cada_ficha_tiene_su_diluyente_en_la_regla_de_su_vaso() -> void:
	# Todo el rango de diluyente de la ficha (mínimo, recomendado y máximo) cae dentro de la regla de cada tanda de su vaso (o de la escala del
	# graduado): con los vasos se cubren todos los productos.
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		var producto := Fichas.producto(id)
		var vaso := FichaVasoMedidor.para_producto(producto)["vaso"] as FichaVasoMedidor
		if vaso.graduado():
			var base := 100.0
			assert_lte(base * (1.0 + producto.diluyente_max_pct / 100.0), vaso.escala_max_ml, "%s: cabe en la escala de ml" % id)
			continue
		for t in range(1, vaso.tandas() + 1):
			var regla := vaso.porcentajes(t)
			assert_lte(producto.diluyente_max_pct, regla[regla.size() - 1], "%s, %s tanda %d: la regla llega al máximo de la ficha (%s %%)" % [
					id, vaso.id, t, producto.diluyente_max_pct])
			assert_lte(producto.diluyente_recomendado_pct, regla[regla.size() - 1], "%s: y al recomendado" % id)


# --- Coherencia física: cada línea a la altura de su volumen ---------------------------------------------------

func test_las_reglas_caben_cada_una_encima_de_su_linea_sin_meterse_en_la_de_la_tanda_siguiente() -> void:
	var esperadas := {"vaso_2_1": 2, "vaso_3_1": 1, "vaso_4_1": 3, "vaso_5_1": 2}
	for id: String in esperadas:
		var vaso := _vaso(id)
		var forma := VasoMezcla.medidor(cfg, vaso)
		var k := EscalasVaso.columnas_reglas(vaso, forma, cfg)
		assert_eq(k, int(esperadas[id]), "%s: columnas de reglas (3:1 en una, como el dibujo)" % id)
		var d := EscalasVaso.disposicion(vaso, forma, cfg)
		# Por columna (ángulo de la línea de partida), las reglas no se solapan en altura.
		var por_columna := {}
		for s: Dictionary in d["segmentos"]:
			if s["tipo"] != EscalasVaso.LINEA_DILUYENTE:
				continue
			var columna := snappedf((s["desde"] as Vector2).x, 0.001)
			var t := int(s["tanda"])
			var h := (s["desde"] as Vector2).y
			var tramo: Vector2 = (por_columna.get(columna, {}) as Dictionary).get(t, Vector2(INF, -INF))
			if not por_columna.has(columna):
				por_columna[columna] = {}
			(por_columna[columna] as Dictionary)[t] = Vector2(minf(tramo.x, h), maxf(tramo.y, h))
		assert_eq(por_columna.size(), k, "%s: %d columnas" % [id, k])
		for columna: float in por_columna:
			var tramos: Dictionary = por_columna[columna]
			var tandas := tramos.keys()
			tandas.sort()
			for i in range(tandas.size() - 1):
				assert_lt((tramos[tandas[i]] as Vector2).y, (tramos[tandas[i + 1]] as Vector2).x,
						"%s: la regla de la tanda %d acaba antes de que empiece la de la %d" % [id, tandas[i], tandas[i + 1]])
		# Cada regla sale de la línea de endurecedor de su tanda y su raya más alta es su % mayor.
		for t in range(1, vaso.tandas() + 1):
			var p := vaso.porcentajes(t)
			assert_lt(vaso.marca_diluyente_ml(t, p[p.size() - 1]), vaso.capacidad_ml, "%s tanda %d: cabe en el vaso" % [id, t])

func test_cada_linea_esta_a_la_altura_de_su_volumen() -> void:
	for vaso in FichaVasoMedidor.todos():
		var forma := VasoMezcla.medidor(cfg, vaso)
		var d := EscalasVaso.disposicion(vaso, forma, cfg)
		var con_volumen := 0
		for s: Dictionary in d["segmentos"]:
			if not [EscalasVaso.LINEA_PINTURA, EscalasVaso.LINEA_ENDURECEDOR, EscalasVaso.LINEA_DILUYENTE, EscalasVaso.LINEA_ML].has(s["tipo"]):
				continue
			con_volumen += 1
			var h := (s["desde"] as Vector2).y
			assert_almost_eq(forma.volumen_hasta_ml(h), float(s["ml"]), 0.05, "%s: la línea de %s ml está donde cae ese volumen" % [vaso.id, s["ml"]])
		var esperadas := vaso.marcas_ml().size() if vaso.graduado() else 0
		for t in range(1, vaso.tandas() + 1):
			esperadas += 3 + vaso.porcentajes(t).size()
		assert_eq(con_volumen, esperadas, "%s: pintura, endurecedor, partida de la regla y una raya por %% en cada tanda" % vaso.id)
	# Más ancho arriba: 100 ml suben menos cerca de la boca que cerca del fondo (las marcas se juntan hacia arriba).
	var forma := VasoMezcla.medidor(cfg, _vaso("vaso_5_1"))
	assert_lt(forma.altura_de_ml(600.0) - forma.altura_de_ml(500.0), forma.altura_de_ml(100.0) - forma.altura_de_ml(0.0))


func test_verter_hasta_cada_linea_se_lee_bien_en_cada_vaso() -> void:
	var productos := {"vaso_2_1": "acabado_poliuretano", "vaso_3_1": "aparejo_2k", "vaso_4_1": "anclaje_wash_primer"}
	for id: String in TABLA:
		var vaso := _vaso(id)
		var producto := Fichas.producto(String(productos.get(id, "aparejo_2k"))).duplicate() as FichaProducto
		producto.mezcla_base = vaso.relacion_pintura
		producto.mezcla_endurecedor = vaso.relacion_endurecedor
		producto.diluyente_recomendado_pct = 15.0
		for t in range(1, vaso.tandas() + 1):
			var forma := VasoMezcla.medidor(cfg, vaso)
			# Pintura hasta su línea: el nivel está en la línea de la izquierda.
			forma.anadir(ModeloMezcla.BASE, vaso.pintura_ml(t))
			assert_almost_eq(forma.altura_liquido_m(), forma.altura_de_ml(vaso.pintura_ml(t)), 1e-6)
			forma.anadir(ModeloMezcla.ENDURECEDOR, vaso.endurecedor_ml(t))
			assert_almost_eq(forma.volumen_hasta_ml(forma.altura_liquido_m()), vaso.linea_endurecedor_ml(t), 0.05, "%s tanda %d: endurecedor" % [id, t])
			forma.anadir(ModeloMezcla.DILUYENTE, vaso.diluyente_ml(t, 15.0))
			assert_almost_eq(forma.volumen_hasta_ml(forma.altura_liquido_m()), vaso.marca_diluyente_ml(t, 15.0), 0.05, "%s tanda %d: 15 %%" % [id, t])
			var lectura := ModeloMezcla.lectura_vaso(vaso, forma, producto, forma.base_ml, forma.endurecedor_ml, forma.diluyente_ml)
			assert_eq(int(lectura["tanda"]), t, "%s: se lee la tanda %d" % [id, t])
			for paso: Dictionary in lectura["pasos"]:
				assert_true(bool(paso["bien"]), "%s tanda %d, %s: %s ml frente a %s ml" % [id, t, paso["paso"], paso["leido_ml"], paso["objetivo_ml"]])
				assert_almost_eq(float(paso["leido_ml"]), float(paso["objetivo_ml"]), 0.05)
			assert_true(bool((lectura["pasos"] as Array)[2]["en_regla"]), "el 15 % está en la regla")


func test_lo_que_se_aparta_de_la_linea_se_lee_como_error_con_su_signo_y_su_tolerancia() -> void:
	var vaso := _vaso("vaso_2_1")
	var forma := VasoMezcla.medidor(cfg, vaso)
	var esmalte := Fichas.producto("acabado_poliuretano")
	# Tanda 3: 300 ml de pintura (2 ml de menos: dentro de la tolerancia), 25 ml de endurecedor de más (fuera) y el 33,3 % del esmalte, que no
	# está en la regla (hasta 25 %): se mide contra los ml que pide la ficha.
	var lectura := ModeloMezcla.lectura_vaso(vaso, forma, esmalte, 298.0, 175.0, 150.0)
	var pasos: Array = lectura["pasos"]
	assert_eq(int(lectura["tanda"]), 3)
	assert_true(bool(pasos[0]["bien"]), "2 ml de menos en 300: dentro de la tolerancia (%s ml)" % pasos[0]["tolerancia_ml"])
	assert_false(bool(pasos[1]["bien"]))
	assert_almost_eq(float(pasos[1]["error_ml"]), 23.0, 0.1, "endurecedor hasta 473 ml frente a la línea de 450: te pasaste (más de 18 ml)")
	assert_false(bool(pasos[2]["en_regla"]), "el 33,3 % del esmalte no tiene marca en la regla de la tanda 3")
	assert_almost_eq(float(pasos[2]["objetivo_ml"]), 450.0 * 1.333, 0.1)
	assert_almost_eq(vaso.tolerancia_ml(450.0), 18.0, 0.001, "4 % de 450 ml")
	assert_almost_eq(vaso.tolerancia_ml(50.0), 4.0, 0.001, "y nunca menos de 4 ml")
	# Sin pintura, nada que leer; con el vaso graduado, la base que se quiera y el diluyente sobre ella.
	assert_true((ModeloMezcla.lectura_vaso(vaso, forma, esmalte, 0.0, 0.0, 0.0)["pasos"] as Array).is_empty())
	var bicapa := Fichas.producto("base_bicapa")
	var graduado := _vaso("vaso_graduado")
	var g := ModeloMezcla.lectura_vaso(graduado, VasoMezcla.medidor(cfg, graduado), bicapa, 200.0, 0.0, 100.0)
	assert_true(bool(g["graduado"]))
	assert_eq(int(g["tanda"]), 0)
	assert_true(bool((g["pasos"] as Array)[1]["bien"]), "50 % de 200 ml = 100 ml de diluyente")


# --- Legibilidad: tamaño angular, trazo, contraste; nada tapa el nivel y nada se pisa ---------------------------

func _distancia_real_vaso() -> float:
	var ojos := ColocacionPuesto.punto_de_pie(cfg) + Vector3.UP * ContextoAnclaje.new().altura_ojos_m
	var mitad_escala := 0.0
	for vaso in FichaVasoMedidor.todos():
		mitad_escala = maxf(mitad_escala, vaso.alto_m * 0.5)
	var vaso_en_mesa := Vector3(cfg.sitio_vaso_m.x, cfg.altura_mesa_m + mitad_escala, cfg.sitio_vaso_m.y)
	return ojos.distance_to(vaso_en_mesa)


func _contraste(a: Color, b: Color) -> float:
	return ContrasteColores.relacion_luminancia(a, b)


func _solapan(a: Dictionary, b: Dictionary) -> bool:
	var medio_a := float(a["ancho"]) * 0.5 / float(a["radio"])
	var medio_b := float(b["ancho"]) * 0.5 / float(b["radio"])
	var separacion := absf(wrapf(float(a["angulo"]) - float(b["angulo"]), -PI, PI))
	return separacion < medio_a + medio_b and absf(float(a["h"]) - float(b["h"])) < (float(a["alto"]) + float(b["alto"])) * 0.5


func _tapa_franja(r: Dictionary, f: Dictionary) -> bool:
	var medio := float(r["ancho"]) * 0.5 / float(r["radio"])
	var centro := float(r["angulo"])
	var dentro_angulo := false
	for vuelta: float in [-TAU, 0.0, TAU]:
		if centro + vuelta + medio > float(f["angulo0"]) and centro + vuelta - medio < float(f["angulo1"]):
			dentro_angulo = true
	return dentro_angulo and float(r["h"]) + float(r["alto"]) * 0.5 > float(f["h0"]) and float(r["h"]) - float(r["alto"]) * 0.5 < float(f["h1"])


func test_la_distancia_de_uso_de_data_es_la_real_del_puesto() -> void:
	var minimos := ConfiguracionLegibilidad.por_defecto()
	assert_eq(minimos.validar(), PackedStringArray())
	var real := _distancia_real_vaso()
	gut.p("Vaso medidor: a %.2f m de los ojos (de pie en el puesto); se comprueba a %.2f m." % [real, minimos.distancia_vaso_m])
	assert_gte(minimos.distancia_vaso_m, real, "los números se miden a la distancia real (o más lejos)")


func test_la_zona_de_medida_y_la_proporcion_quedan_de_frente_y_las_reglas_no_llevan_numeros() -> void:
	for vaso in FichaVasoMedidor.todos():
		var d := EscalasVaso.disposicion(vaso, VasoMezcla.medidor(cfg, vaso), cfg)
		for f: Dictionary in d["franjas"]:
			var limite := EscalasVaso.MEDIDA_DE_FRENTE_GRADOS + 0.01
			assert_gte(rad_to_deg(float(f["angulo0"])), -limite, "%s: lo que se lee, de frente" % vaso.id)
			assert_lte(rad_to_deg(float(f["angulo1"])), limite, "%s: lo que se lee, de frente" % vaso.id)
		var clases := (d["rotulos"] as Array).map(func(r: Dictionary) -> StringName: return r["clase"])
		assert_eq(clases.count(EscalasVaso.CLASE_RELACION), 1, "%s: la proporción, una vez" % vaso.id)
		for r: Dictionary in d["rotulos"]:
			assert_true([EscalasVaso.CLASE_TANDA, EscalasVaso.CLASE_RELACION, EscalasVaso.CLASE_ML].has(r["clase"]),
					"%s: solo números de tanda (o de ml) y la proporción; «%s» sobra" % [vaso.id, r["texto"]])
			if r["clase"] == EscalasVaso.CLASE_RELACION:
				var medio := rad_to_deg(float(r["ancho"]) * 0.5 / float(r["radio"]))
				assert_gte(rad_to_deg(float(r["angulo"])) - medio, -100.0, "%s: la proporción se ve desde delante (hasta 100° a un lado)" % vaso.id)
		if not vaso.graduado():
			assert_eq(clases.count(EscalasVaso.CLASE_TANDA), 2 * vaso.tandas(), "%s: el número de cada tanda en la pintura y en el endurecedor" % vaso.id)


func test_los_numeros_y_rotulos_se_leen_a_la_distancia_de_uso_con_contraste_y_sin_pisarse_ni_tapar_el_nivel() -> void:
	var minimos := ConfiguracionLegibilidad.por_defecto()
	var distancia := minimos.distancia_vaso_m
	for vaso in FichaVasoMedidor.todos():
		var forma := VasoMezcla.medidor(cfg, vaso)
		for resalte: Dictionary in [{}, {"tanda": vaso.tandas(), "pct": 10.0, "color": Color(1.0, 0.8, 0.1)}]:
			var d := EscalasVaso.disposicion(vaso, forma, cfg, resalte)
			var rotulos: Array = d["rotulos"]
			assert_gt(rotulos.size(), 0)
			var minimo_angulo := INF
			for r: Dictionary in rotulos:
				var angulo := ConfiguracionLegibilidad.angulo_grados(float(r["alto_letra"]), distancia)
				minimo_angulo = minf(minimo_angulo, angulo)
				assert_gte(angulo, minimos.vaso_texto_min_grados, "%s «%s»: %.2f° a %.2f m" % [vaso.id, r["texto"], angulo, distancia])
				assert_gte(ConfiguracionLegibilidad.angulo_grados(float(r["trazo"]), distancia), minimos.vaso_trazo_min_grados,
						"%s «%s»: el trazo" % [vaso.id, r["texto"]])
				assert_gte(_contraste(r["color_texto"], r["color_placa"]), minimos.vaso_contraste_texto_min,
						"%s «%s»: contraste con su placa (se lee sobre cualquier pintura)" % [vaso.id, r["texto"]])
				assert_gte(float(r["h"]) - float(r["alto"]) * 0.5, 0.0, "%s «%s»: dentro del vaso" % [vaso.id, r["texto"]])
				assert_lte(float(r["h"]) + float(r["alto"]) * 0.5, vaso.alto_m, "%s «%s»: por debajo de la boca" % [vaso.id, r["texto"]])
				for f: Dictionary in d["franjas"]:
					assert_false(_tapa_franja(r, f), "%s «%s» no tapa la franja por donde se lee el nivel" % [vaso.id, r["texto"]])
			for i in rotulos.size():
				for j in range(i + 1, rotulos.size()):
					assert_false(_solapan(rotulos[i], rotulos[j]), "%s: «%s» y «%s» no se pisan" % [vaso.id, rotulos[i]["texto"], rotulos[j]["texto"]])
			if resalte.is_empty():
				gut.p("%s: %d rótulos, el más pequeño %.2f° a %.2f m" % [vaso.id, rotulos.size(), minimo_angulo, distancia])


func test_las_lineas_se_ven_sobre_cualquier_color_de_pintura_y_de_fondo() -> void:
	var minimos := ConfiguracionLegibilidad.por_defecto()
	var fondos: Array[Color] = [cfg.color_liquido, Color.WHITE, Color.BLACK]
	for color in PaletaColores.por_defecto().colores:
		fondos.append(color)
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		fondos.append(Fichas.producto(id).color)
	for fondo in fondos:
		var mejor := maxf(_contraste(cfg.color_tinta_vaso, fondo), _contraste(cfg.color_borde_vaso, fondo))
		assert_gte(mejor, minimos.vaso_contraste_linea_min, "línea blanca con borde oscuro sobre %s" % fondo.to_html())


func test_el_vaso_es_transparente_y_solo_llevan_color_las_lineas_los_numeros_y_los_rotulos() -> void:
	for vaso in FichaVasoMedidor.todos():
		var forma := VasoMezcla.medidor(cfg, vaso)
		var d := EscalasVaso.disposicion(vaso, forma, cfg)
		var partes := ModelosMesa.escalas_vaso(cfg, vaso, forma)
		var lineas := 0
		for s: Dictionary in d["segmentos"]:
			lineas += 2 if float(s["borde"]) > 0.0 else 1
		# Cada línea (con su borde), cada rótulo (placa y texto) y el borde marcado de la boca: nada más (ni papel, ni fondo, ni paredes opacas).
		assert_eq(partes.size(), lineas + 2 * (d["rotulos"] as Array).size() + 1, vaso.id)
		for s: Dictionary in d["segmentos"]:
			assert_lte(float(s["grosor"]) + 2.0 * float(s["borde"]), cfg.grosor_linea_vaso_m + 2.0 * cfg.borde_linea_vaso_m + 1e-6, "líneas finas")
	var mesa := _abrir_mesa("imprimacion_epoxi", false)
	var vidrio := mesa.get_node("Vaso/Vidrio") as MeshInstance3D
	assert_lt((vidrio.material_override as StandardMaterial3D).albedo_color.a, 0.5, "el vidrio es transparente: se ve el líquido detrás de las marcas")


# --- En la mesa ---------------------------------------------------------------------------------------------

func _abrir_mesa(producto: String, con_ayuda: bool) -> ControladorRutina:
	var mesa := ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)
	mesa.abrir(Fichas.producto(producto), 20.0, con_ayuda)
	return mesa


func test_la_mesa_muestra_solo_el_vaso_de_la_ficha_y_sin_vaso_no_se_abre() -> void:
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		var producto := Fichas.producto(id)
		var mesa := _abrir_mesa(id, false)
		assert_true(mesa.abierta, id)
		assert_true(mesa.ficha_vaso().sirve_para(producto), "%s: en la mesa, el vaso de su proporción (%s)" % [id, mesa.ficha_vaso().id])
		assert_eq(mesa.vaso().capacidad_ml, mesa.ficha_vaso().capacidad_ml)
		assert_eq(mesa.get_node("Vaso").find_children("*", "MeshInstance3D", false, false).filter(
				func(n: Node) -> bool: return n.name == "Escalas").size(), 1, "un solo juego de escalas: un vaso, sin varias escalas")
	# Sin proporción: la mesa no se abre y dice por qué (sin vaso por defecto).
	var mesa := ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)
	var raro := FichaProducto.new()
	raro.id = "sin_proporcion"
	mesa.abrir(raro, 20.0, false)
	assert_push_error("no tiene proporción de mezcla")
	assert_false(mesa.abierta, "sin vaso para su proporción, la mesa no se abre")
	assert_string_contains(mesa.error_vaso(), "sin_proporcion")


func test_en_facil_se_colorea_la_tanda_que_se_echa_y_se_pone_verde_en_la_linea_y_sin_ayuda_nada() -> void:
	var verde := ControladorRutina.VERDE_AYUDA.to_html()
	var mesa := _abrir_mesa("imprimacion_epoxi", true)
	assert_eq(mesa.estado_visual()["escalas"], "", "antes de echar pintura, nada coloreado")
	var vaso := mesa.vaso()
	# Epoxi 3:1, tanda 2: 200 ml de pintura (línea de la izquierda) y endurecedor hasta 266,7 ml.
	vaso.base_ml = 150.0
	mesa.procesar(0.11, [])
	assert_string_starts_with(String(mesa.estado_visual()["escalas"]), "2|", "echando pintura, la tanda de la línea de encima (la 2)")
	assert_string_contains(String(mesa.estado_visual()["escalas"]), "|-1.0|", "la epoxi no lleva diluyente: ninguna marca de %")
	vaso.base_ml = 200.0
	mesa.procesar(0.11, [])
	assert_string_ends_with(String(mesa.estado_visual()["escalas"]), verde, "en la línea de pintura, verde")
	vaso.endurecedor_ml = 30.0
	mesa.procesar(0.11, [])
	assert_false(String(mesa.estado_visual()["escalas"]).ends_with(verde), "a medio endurecedor, amarilla (falta llegar a su línea)")
	vaso.endurecedor_ml = 200.0 / 3.0
	mesa.procesar(0.11, [])
	assert_string_ends_with(String(mesa.estado_visual()["escalas"]), verde, "en la línea de endurecedor de la tanda 2, verde")
	var medio := _abrir_mesa("imprimacion_epoxi", false)
	medio.vaso().base_ml = 200.0
	medio.procesar(0.11, [])
	assert_eq(medio.estado_visual()["escalas"], "", "Medio, Difícil y examen: solo lo impreso")
	# El aparejo (3:1, 10 % de diluyente): la marca del 10 % de su tanda también se colorea.
	var aparejo := _abrir_mesa("aparejo_2k", true)
	aparejo.vaso().base_ml = 300.0
	aparejo.vaso().endurecedor_ml = 100.0
	aparejo.procesar(0.11, [])
	assert_string_starts_with(String(aparejo.estado_visual()["escalas"]), "3|10.0|")
	# El vaso nace derecho en todos los niveles, sin dar pistas.
	assert_almost_eq(mesa.pose_objeto(ControladorRutina.ID_VASO).basis.get_euler().y, 0.0, 0.0001)

