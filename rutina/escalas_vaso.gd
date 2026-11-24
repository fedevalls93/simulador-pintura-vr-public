class_name EscalasVaso
extends RefCounted
## Dónde va cada cosa impresa en un vaso medidor (data/rutina/vasos/): las líneas de pintura y de endurecedor de cada tanda, la regla de diluyente
## de cada tanda, los números y los nombres de las columnas. Solo cuentas, sin nodos: ModelosMesa lo convierte en malla y los tests miden con
## esto mismo la legibilidad (tamaño angular y contraste), que nada opaco tape la franja por donde se lee el nivel y que nada se pise.
##
## Cómo está dispuesto (el dibujo de Fede, con las marcas a la altura REAL de su volumen):
##   - de cara al alumno (ángulo 0), la escalera: la columna de PINTURA a la izquierda (sus números de tanda a la izquierda) y la de
##     ENDURECEDOR desplazada a la derecha (sus números a la derecha), unidas por el escalón; arriba, la proporción («5:1») y el nombre de
##     cada columna;
##   - alrededor del vaso, una columna por tanda con su regla de DILUYENTE: la línea de partida (a la altura de la línea de endurecedor de
##     esa tanda: el nivel es horizontal, así que se lee igual en cualquier columna), las rayas de 5 % a su altura real y, al lado, los
##     números (el de la tanda, en ámbar, y los %) apilados sin pisarse, cada uno unido a su raya con una línea guía (en las tandas
##     pequeñas, un 5 % es poco más de 1 mm: no cabe un número en cada raya; decisión de Fede, 24 nov 2026). Las tandas impares van a la
##     derecha y las pares a la izquierda: las más bajas, junto a la cara de delante; hay que girar el vaso para leer las demás;
##   - el vaso graduado (sin endurecedor): rayas cada marca_ml con su número a la izquierda.
## Las posiciones a lo largo de la pared son ángulos (radianes, 0 = de cara al alumno, + a su derecha); las columnas se reparten con el radio del
## fondo (el más pequeño), así que más arriba sobra sitio. Las alturas, m desde el fondo por dentro.
##
## Todos los tamaños y colores salen de data/rutina/ (ConfiguracionRutina, «Rótulos de los vasos medidores») y de la ficha del vaso.

## Qué es cada rótulo (para los tests y los colores).
const CLASE_TANDA := &"tanda"
const CLASE_PCT := &"pct"
const CLASE_ML := &"ml"
const CLASE_COLUMNA := &"columna"
const CLASE_RELACION := &"relacion"
## Qué es cada línea.
const LINEA_PINTURA := &"pintura"
const LINEA_ENDURECEDOR := &"endurecedor"
const LINEA_DILUYENTE := &"diluyente"
const LINEA_ML := &"ml"
const LINEA_ESCALON := &"escalon"
const LINEA_GUIA := &"guia"
## Lo que sobresale la cara de fuera del vidrio del radio interior (m): las marcas van impresas por fuera.
const GROSOR_VIDRIO := 0.0012
## Tramo recto de una línea guía al salir de su raya y al llegar a su número (m).
const TRAMO_RECTO_GUIA := 0.0015

## Medidas de los textos ya calculadas: "texto|alto|fuente" -> Vector2(ancho, trazo).
static var _medidas: Dictionary = {}
static var _fuentes: Dictionary = {}


## La disposición de un vaso: {"segmentos", "rotulos", "franjas", "radio_ref"}.
##   segmentos: [{"desde": Vector2(ángulo, h), "hasta": Vector2(ángulo, h), "grosor", "borde" (m), "color", "tipo" (LINEA_*), "tanda", "pct", "ml"}]
##   rotulos: [{"texto", "clase" (CLASE_*), "angulo", "h" (centro de la placa), "ancho", "alto" (de la placa, m), "alto_letra", "trazo" (m),
##             "color_texto", "color_placa", "tanda", "pct"}]
##   franjas: por dónde se lee el nivel (alrededor de cada línea y de cada regla): [{"angulo0", "angulo1", "h0", "h1"}]
## resalte (ayuda de Fácil): {} o {"tanda": t, "pct": % de la marca que toca (−1 = ninguna), "color": Color}: esas líneas, con ese color.
static func disposicion(vaso: FichaVasoMedidor, forma: VasoMezcla, cfg: ConfiguracionRutina, resalte: Dictionary = {}) -> Dictionary:
	var d := {"segmentos": [], "rotulos": [], "franjas": [], "radio_ref": radio_exterior(forma, 0.0)}
	if vaso == null or forma == null or cfg == null:
		return d
	if vaso.graduado():
		_disponer_graduado(d, vaso, forma, cfg)
	else:
		_disponer_proporcion(d, vaso, forma, cfg, resalte)
	return d


## Radio de la cara de fuera del vidrio a esa altura (m).
static func radio_exterior(forma: VasoMezcla, h: float) -> float:
	return forma.radio_a(h) + GROSOR_VIDRIO


## Ancho (m) y grosor del trazo (m) de un texto con mayúsculas de `alto` en la letra de los vasos (el trazo, el ancho de una «I»).
static func medir(texto: String, alto: float, cfg: ConfiguracionRutina) -> Vector2:
	var clave := "%s|%s|%s" % [texto, alto, cfg.fuente_vaso]
	if _medidas.has(clave):
		return _medidas[clave]
	var fuente := fuente_de(cfg)
	var ancho := MallasSimples.texto(texto, alto, fuente).get_aabb().size.x
	var trazo := MallasSimples.texto("I", alto, fuente).get_aabb().size.x
	var medida := Vector2(ancho, trazo)
	_medidas[clave] = medida
	return medida


## La letra de los rótulos de los vasos (data/rutina/: fuente_vaso).
static func fuente_de(cfg: ConfiguracionRutina) -> Font:
	if not _fuentes.has(cfg.fuente_vaso):
		_fuentes[cfg.fuente_vaso] = load(cfg.fuente_vaso) as Font if ResourceLoader.exists(cfg.fuente_vaso) else null
	return _fuentes[cfg.fuente_vaso]


## Coloca rótulos de alto `paso` (con su hueco) lo más cerca posible de sus anclas (alturas, de abajo arriba) sin pisarse y con los centros entre
## `bajo` y `alto`: los que chocan se agrupan centrados en la media de sus anclas. Devuelve los centros, en el mismo orden.
static func apilar(anclas: PackedFloat32Array, paso: float, bajo: float, alto: float) -> PackedFloat32Array:
	var grupos: Array = []
	for i in anclas.size():
		grupos.append([i, i, anclas[i]])
	var seguir := true
	while seguir:
		seguir = false
		for g: Array in grupos:
			var mitad := (int(g[1]) - int(g[0])) * 0.5 * paso
			g[2] = (bajo + alto) * 0.5 if bajo + mitad > alto - mitad else clampf(float(g[2]), bajo + mitad, alto - mitad)
		for k in range(grupos.size() - 1):
			var a: Array = grupos[k]
			var b: Array = grupos[k + 1]
			var arriba_a := float(a[2]) + (int(a[1]) - int(a[0])) * 0.5 * paso
			var abajo_b := float(b[2]) - (int(b[1]) - int(b[0])) * 0.5 * paso
			if abajo_b - arriba_a < paso - 1.0e-7:
				var suma := 0.0
				for i in range(int(a[0]), int(b[1]) + 1):
					suma += anclas[i]
				grupos[k] = [a[0], b[1], suma / (int(b[1]) - int(a[0]) + 1)]
				grupos.remove_at(k + 1)
				seguir = true
				break
	var centros := PackedFloat32Array()
	centros.resize(anclas.size())
	for g: Array in grupos:
		for i in range(int(g[0]), int(g[1]) + 1):
			centros[i] = float(g[2]) + (i - (int(g[0]) + int(g[1])) * 0.5) * paso
	return centros


# --- Vaso de proporción ----------------------------------------------------------------------------

static func _disponer_proporcion(d: Dictionary, vaso: FichaVasoMedidor, forma: VasoMezcla, cfg: ConfiguracionRutina, resalte: Dictionary) -> void:
	var r_ref: float = d["radio_ref"]
	var n := vaso.tandas()
	var tanda_resalte := int(resalte.get("tanda", 0))
	var color_resalte: Color = resalte.get("color", cfg.color_tinta_vaso)
	var m := cfg.margen_placa_vaso_m
	var placa_num := cfg.alto_numero_vaso_m + 2.0 * m
	var paso := placa_num + cfg.hueco_rotulos_vaso_m
	var alto_vaso := forma.perfil[forma.perfil.size() - 1].x
	var largo := cfg.largo_linea_vaso_m
	var tramo := cfg.tramo_guia_vaso_m
	# Lo más ancho de un número de tanda y de un % (con su placa).
	var ancho_tanda := 0.0
	for t in range(1, n + 1):
		ancho_tanda = maxf(ancho_tanda, medir(str(t), cfg.alto_numero_vaso_m, cfg).x + 2.0 * m)
	var ancho_pct := ancho_tanda
	for t in range(1, n + 1):
		for p in vaso.porcentajes(t):
			ancho_pct = maxf(ancho_pct, medir(_texto_pct(p), cfg.alto_numero_vaso_m, cfg).x + 2.0 * m)
	var mitad_frente := largo + tramo + ancho_tanda
	# --- Arriba, de cara al alumno: la proporción y, debajo, el nombre de cada columna.
	var placa_rel := cfg.alto_relacion_vaso_m + 2.0 * m
	var placa_rot := cfg.alto_rotulo_vaso_m + 2.0 * m
	var h_fila1 := alto_vaso - cfg.margen_vertical_vaso_m - placa_rel * 0.5
	var h_fila2 := h_fila1 - placa_rel * 0.5 - cfg.hueco_rotulos_vaso_m - placa_rot * 0.5
	_rotulo(d, vaso.rotulo_relacion, CLASE_RELACION, 0.0, h_fila1, cfg.alto_relacion_vaso_m, 0, cfg, forma, r_ref)
	var hueco := cfg.hueco_columnas_vaso_m * 0.5
	var ancho_pintura := medir(vaso.rotulo_pintura, cfg.alto_rotulo_vaso_m, cfg).x + 2.0 * m
	var ancho_endurecedor := medir(vaso.rotulo_endurecedor, cfg.alto_rotulo_vaso_m, cfg).x + 2.0 * m
	_rotulo(d, vaso.rotulo_pintura, CLASE_COLUMNA, -hueco - ancho_pintura * 0.5, h_fila2, cfg.alto_rotulo_vaso_m, 0, cfg, forma, r_ref)
	_rotulo(d, vaso.rotulo_endurecedor, CLASE_COLUMNA, hueco + ancho_endurecedor * 0.5, h_fila2, cfg.alto_rotulo_vaso_m, 0, cfg, forma, r_ref)
	# «DILUYENTE %», en la fila de la proporción, sobre la primera columna de reglas de la derecha.
	var x_reglas := mitad_frente + cfg.hueco_columnas_vaso_m
	var ancho_dil := medir(vaso.rotulo_diluyente, cfg.alto_rotulo_vaso_m, cfg).x + 2.0 * m
	_rotulo(d, vaso.rotulo_diluyente, CLASE_COLUMNA, x_reglas + ancho_dil * 0.5, h_fila1, cfg.alto_rotulo_vaso_m, 0, cfg, forma, r_ref)
	var tope_frente := h_fila2 - placa_rot * 0.5 - cfg.hueco_rotulos_vaso_m - paso * 0.5 + cfg.hueco_rotulos_vaso_m * 0.5
	var suelo := cfg.margen_vertical_vaso_m + paso * 0.5 - cfg.hueco_rotulos_vaso_m * 0.5
	# --- La escalera: líneas de pintura (izquierda) y de endurecedor (derecha), el escalón que las une y sus números.
	var h_pintura := PackedFloat32Array()
	var h_endurecedor := PackedFloat32Array()
	for t in range(1, n + 1):
		h_pintura.append(forma.altura_de_ml(vaso.pintura_ml(t)))
		h_endurecedor.append(forma.altura_de_ml(vaso.linea_endurecedor_ml(t)))
	for t in range(1, n + 1):
		var color := color_resalte if t == tanda_resalte else cfg.color_tinta_vaso
		var hp := h_pintura[t - 1]
		var he := h_endurecedor[t - 1]
		_linea(d, -largo, 0.0, hp, hp, cfg.grosor_linea_vaso_m, color, LINEA_PINTURA, t, 0.0, vaso.pintura_ml(t), cfg, r_ref)
		_linea(d, 0.0, largo, he, he, cfg.grosor_linea_vaso_m, color, LINEA_ENDURECEDOR, t, 0.0, vaso.linea_endurecedor_ml(t), cfg, r_ref)
		_segmento(d, Vector2(0.0, hp), Vector2(0.0, he), cfg.grosor_linea_vaso_m, color, LINEA_ESCALON, t, cfg, r_ref)
		_franja(d, -largo, 0.0, hp, hp, cfg, r_ref)
		_franja(d, 0.0, largo, he, he, cfg, r_ref)
	var centros_p := apilar(h_pintura, paso, suelo, tope_frente)
	var centros_e := apilar(h_endurecedor, paso, suelo, tope_frente)
	for t in range(1, n + 1):
		var x_izq := -largo - tramo - ancho_tanda * 0.5
		var x_der := largo + tramo + ancho_tanda * 0.5
		_rotulo(d, str(t), CLASE_TANDA, x_izq, centros_p[t - 1], cfg.alto_numero_vaso_m, t, cfg, forma, r_ref)
		_rotulo(d, str(t), CLASE_TANDA, x_der, centros_e[t - 1], cfg.alto_numero_vaso_m, t, cfg, forma, r_ref)
		_guia(d, -largo, h_pintura[t - 1], -largo - tramo, centros_p[t - 1], cfg, r_ref)
		_guia(d, largo, h_endurecedor[t - 1], largo + tramo, centros_e[t - 1], cfg, r_ref)
	# --- Una columna por tanda con su regla de diluyente: impares a la derecha y pares a la izquierda, las primeras junto a la cara de delante.
	var ancho_columna := cfg.largo_base_regla_vaso_m + tramo + ancho_pct + cfg.hueco_columnas_vaso_m
	var rotulos_arriba: Array = (d["rotulos"] as Array).duplicate()
	for t in range(1, n + 1):
		var k := (t - 1) / 2
		var x0 := x_reglas + k * ancho_columna if t % 2 == 1 else -x_reglas - (k + 1) * ancho_columna + cfg.hueco_columnas_vaso_m
		_regla(d, vaso, forma, cfg, t, x0, ancho_pct, paso, suelo, alto_vaso, rotulos_arriba, tanda_resalte, color_resalte,
				float(resalte.get("pct", -1.0)), r_ref)


## La regla de diluyente de la tanda t en su columna (que empieza en x0, m con el radio de referencia).
static func _regla(d: Dictionary, vaso: FichaVasoMedidor, forma: VasoMezcla, cfg: ConfiguracionRutina, t: int, x0: float, ancho_pct: float,
		paso: float, suelo: float, alto_vaso: float, rotulos_arriba: Array, tanda_resalte: int, color_resalte: Color, pct_resalte: float,
		r_ref: float) -> void:
	var largo_base := cfg.largo_base_regla_vaso_m
	var x_rotulo := x0 + largo_base + cfg.tramo_guia_vaso_m
	var h_base := forma.altura_de_ml(vaso.linea_endurecedor_ml(t))
	var color_base := color_resalte if t == tanda_resalte else cfg.color_tinta_vaso
	_linea(d, x0, x0 + largo_base, h_base, h_base, cfg.grosor_linea_vaso_m, color_base, LINEA_DILUYENTE, t, 0.0, vaso.linea_endurecedor_ml(t), cfg, r_ref)
	var porcentajes := vaso.porcentajes(t)
	var alturas := PackedFloat32Array()
	for p in porcentajes:
		alturas.append(forma.altura_de_ml(vaso.marca_diluyente_ml(t, p)))
	# Las rayas, más finas si están muy juntas (en las tandas pequeñas un 5 % es poco más de 1 mm).
	var separacion := INF
	var anterior := h_base
	for h in alturas:
		separacion = minf(separacion, h - anterior)
		anterior = h
	var total := cfg.grosor_linea_vaso_m + 2.0 * cfg.borde_linea_vaso_m
	var escala := clampf(0.7 * separacion / total, 0.0, 1.0) if separacion < INF else 1.0
	for k in porcentajes.size():
		var larga := k % 2 == 1
		var x1 := x0 + (cfg.largo_marca_larga_vaso_m if larga else cfg.largo_marca_corta_vaso_m)
		var color := color_resalte if t == tanda_resalte and absf(porcentajes[k] - pct_resalte) < 0.01 else cfg.color_tinta_vaso
		_linea(d, x0, x1, alturas[k], alturas[k], cfg.grosor_linea_vaso_m * escala, color, LINEA_DILUYENTE, t, porcentajes[k],
				vaso.marca_diluyente_ml(t, porcentajes[k]), cfg, r_ref, cfg.borde_linea_vaso_m * escala)
	_franja(d, x0, x0 + largo_base, h_base, alturas[alturas.size() - 1] if not alturas.is_empty() else h_base, cfg, r_ref)
	# Los números al lado: el de la tanda (en ámbar, unido a la línea de partida) y los %, apilados sin pisarse y sin tocar los rótulos de arriba.
	var anclas := PackedFloat32Array([h_base])
	anclas.append_array(alturas)
	var tope := alto_vaso - cfg.margen_vertical_vaso_m - paso * 0.5 + cfg.hueco_rotulos_vaso_m * 0.5
	var a0 := x_rotulo / r_ref
	var a1 := (x_rotulo + ancho_pct) / r_ref
	for rotulo: Dictionary in rotulos_arriba:
		var medio := float(rotulo["ancho"]) * 0.5 / radio_exterior(forma, float(rotulo["h"]))
		if float(rotulo["angulo"]) + medio > a0 and float(rotulo["angulo"]) - medio < a1:
			tope = minf(tope, float(rotulo["h"]) - float(rotulo["alto"]) * 0.5 - cfg.hueco_rotulos_vaso_m - paso * 0.5 + cfg.hueco_rotulos_vaso_m * 0.5)
	var centros := apilar(anclas, paso, suelo, tope)
	for k in anclas.size():
		var texto := str(t) if k == 0 else _texto_pct(porcentajes[k - 1])
		var clase := CLASE_TANDA if k == 0 else CLASE_PCT
		var ancho := medir(texto, cfg.alto_numero_vaso_m, cfg).x + 2.0 * cfg.margen_placa_vaso_m
		_rotulo(d, texto, clase, x_rotulo + ancho * 0.5, centros[k], cfg.alto_numero_vaso_m, t, cfg, forma, r_ref, porcentajes[k - 1] if k > 0 else 0.0)
		var x_raya := x0 + (largo_base if k == 0 else (cfg.largo_marca_larga_vaso_m if (k - 1) % 2 == 1 else cfg.largo_marca_corta_vaso_m))
		_guia(d, x_raya, anclas[k], x_rotulo, centros[k], cfg, r_ref, x0 + largo_base)


# --- Vaso graduado ---------------------------------------------------------------------------------

static func _disponer_graduado(d: Dictionary, vaso: FichaVasoMedidor, forma: VasoMezcla, cfg: ConfiguracionRutina) -> void:
	var r_ref: float = d["radio_ref"]
	var m := cfg.margen_placa_vaso_m
	var paso := cfg.alto_numero_vaso_m + 2.0 * m + cfg.hueco_rotulos_vaso_m
	var alto_vaso := forma.perfil[forma.perfil.size() - 1].x
	var largo := cfg.largo_linea_vaso_m
	var tramo := cfg.tramo_guia_vaso_m
	var placa_rel := cfg.alto_relacion_vaso_m + 2.0 * m
	var h_fila1 := alto_vaso - cfg.margen_vertical_vaso_m - placa_rel * 0.5
	_rotulo(d, vaso.rotulo_relacion, CLASE_RELACION, largo * 0.5, h_fila1, cfg.alto_relacion_vaso_m, 0, cfg, forma, r_ref)
	var ancho_base := medir(vaso.rotulo_pintura, cfg.alto_rotulo_vaso_m, cfg).x + 2.0 * m
	var tope := h_fila1 - placa_rel * 0.5 - cfg.hueco_rotulos_vaso_m - paso * 0.5 + cfg.hueco_rotulos_vaso_m * 0.5
	var suelo := cfg.margen_vertical_vaso_m + paso * 0.5 - cfg.hueco_rotulos_vaso_m * 0.5
	var anclas := PackedFloat32Array()
	var textos := PackedStringArray()
	var ancho_num := 0.0
	for marca: Dictionary in vaso.marcas_ml():
		var ml := float(marca["ml"])
		var h := forma.altura_de_ml(ml)
		var numerada := bool(marca["numero"])
		_linea(d, 0.0, largo if numerada else largo * 0.6, h, h, cfg.grosor_linea_vaso_m, cfg.color_tinta_vaso, LINEA_ML, 0, 0.0, ml, cfg, r_ref)
		_franja(d, 0.0, largo, h, h, cfg, r_ref)
		if numerada:
			anclas.append(h)
			textos.append(str(roundi(ml)))
			ancho_num = maxf(ancho_num, medir(str(roundi(ml)), cfg.alto_numero_vaso_m, cfg).x + 2.0 * m)
	var centros := apilar(anclas, paso, suelo, tope)
	for k in anclas.size():
		_rotulo(d, textos[k], CLASE_ML, -tramo - ancho_num * 0.5, centros[k], cfg.alto_numero_vaso_m, 0, cfg, forma, r_ref)
		_guia(d, 0.0, anclas[k], -tramo, centros[k], cfg, r_ref)
	# El nombre de lo que se mide (la base), a la izquierda de la proporción.
	_rotulo(d, vaso.rotulo_pintura, CLASE_COLUMNA, -cfg.hueco_columnas_vaso_m - ancho_base * 0.5, h_fila1, cfg.alto_rotulo_vaso_m, 0, cfg, forma, r_ref)


# --- Piezas ----------------------------------------------------------------------------------------

## Una línea horizontal (x en m con el radio de referencia) con su franja.
static func _linea(d: Dictionary, x0: float, x1: float, h0: float, h1: float, grosor: float, color: Color, tipo: StringName, tanda: int, pct: float,
		ml: float, cfg: ConfiguracionRutina, r_ref: float, borde: float = -1.0) -> void:
	(d["segmentos"] as Array).append({"desde": Vector2(x0 / r_ref, h0), "hasta": Vector2(x1 / r_ref, h1), "grosor": grosor,
			"borde": cfg.borde_linea_vaso_m if borde < 0.0 else borde, "color": color, "tipo": tipo, "tanda": tanda, "pct": pct, "ml": ml})


## Un segmento cualquiera (desde y hasta: Vector2(x en m con el radio de referencia, h)).
static func _segmento(d: Dictionary, desde: Vector2, hasta: Vector2, grosor: float, color: Color, tipo: StringName, tanda: int,
		cfg: ConfiguracionRutina, r_ref: float, borde: float = -1.0) -> void:
	(d["segmentos"] as Array).append({"desde": Vector2(desde.x / r_ref, desde.y), "hasta": Vector2(hasta.x / r_ref, hasta.y), "grosor": grosor,
			"borde": cfg.borde_linea_vaso_m if borde < 0.0 else borde, "color": color, "tipo": tipo, "tanda": tanda, "pct": 0.0, "ml": 0.0})


## La línea guía de una raya (que acaba en x_raya, a la altura h_raya) a su número (cuya placa empieza en x_rotulo, centrado en h_rotulo): un tramo recto
## al salir, uno inclinado y otro recto al llegar. x_salida: hasta dónde va el primer tramo recto (por defecto, TRAMO_RECTO_GUIA más allá de la raya).
static func _guia(d: Dictionary, x_raya: float, h_raya: float, x_rotulo: float, h_rotulo: float, cfg: ConfiguracionRutina, r_ref: float,
		x_salida: float = INF) -> void:
	var sentido := signf(x_rotulo - x_raya)
	var xa := x_raya + sentido * TRAMO_RECTO_GUIA if x_salida == INF else x_salida + sentido * TRAMO_RECTO_GUIA
	var xb := x_rotulo - sentido * TRAMO_RECTO_GUIA
	var grosor := cfg.grosor_guia_vaso_m
	var borde := cfg.borde_linea_vaso_m * 0.5
	_segmento(d, Vector2(x_raya, h_raya), Vector2(xa, h_raya), grosor, cfg.color_tinta_vaso, LINEA_GUIA, 0, cfg, r_ref, borde)
	_segmento(d, Vector2(xa, h_raya), Vector2(xb, h_rotulo), grosor, cfg.color_tinta_vaso, LINEA_GUIA, 0, cfg, r_ref, borde)
	_segmento(d, Vector2(xb, h_rotulo), Vector2(x_rotulo, h_rotulo), grosor, cfg.color_tinta_vaso, LINEA_GUIA, 0, cfg, r_ref, borde)


## Por dónde se lee el nivel alrededor de una línea (o de una regla, de h0 a h1): nada opaco salvo las líneas puede ir aquí.
static func _franja(d: Dictionary, x0: float, x1: float, h0: float, h1: float, cfg: ConfiguracionRutina, r_ref: float) -> void:
	var margen := cfg.grosor_linea_vaso_m * 0.5 + cfg.borde_linea_vaso_m + cfg.media_franja_lectura_m
	(d["franjas"] as Array).append({"angulo0": (x0 - cfg.media_franja_lectura_m) / r_ref, "angulo1": (x1 + cfg.media_franja_lectura_m) / r_ref,
			"h0": h0 - margen, "h1": h1 + margen})


## Un rótulo (texto sobre su placa) centrado en x (m con el radio de referencia) y h.
static func _rotulo(d: Dictionary, texto: String, clase: StringName, x: float, h: float, alto_letra: float, tanda: int, cfg: ConfiguracionRutina,
		forma: VasoMezcla, r_ref: float, pct: float = 0.0) -> void:
	var medida := medir(texto, alto_letra, cfg)
	var m := cfg.margen_placa_vaso_m
	var de_tanda := clase == CLASE_TANDA
	(d["rotulos"] as Array).append({"texto": texto, "clase": clase, "angulo": x / r_ref, "h": h, "ancho": medida.x + 2.0 * m,
			"alto": alto_letra + 2.0 * m, "alto_letra": alto_letra, "trazo": medida.y, "ancho_texto": medida.x,
			"color_texto": cfg.color_tinta_tanda if de_tanda else cfg.color_tinta_vaso, "color_placa": cfg.color_placa_tanda if de_tanda else cfg.color_placa_vaso,
			"tanda": tanda, "pct": pct, "radio": radio_exterior(forma, h)})


## «5», «10»… (los % de la regla son enteros).
static func _texto_pct(p: float) -> String:
	return str(roundi(p))
