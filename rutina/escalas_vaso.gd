class_name EscalasVaso
extends RefCounted
## Dónde va cada cosa impresa en un vaso medidor (data/rutina/vasos/): las líneas de pintura y de endurecedor de cada tanda, la regla de diluyente
## de cada tanda, los números de tanda y la proporción. Solo cuentas, sin nodos: ModelosMesa lo convierte en malla y los tests miden con esto mismo
## la legibilidad (tamaño angular y contraste), que nada opaco tape la franja por donde se lee el nivel, que nada se pise y que cada regla quepa.
##
## Cómo está dispuesto (el dibujo de Fede, con las marcas a la altura REAL de su volumen; decisiones del 25 nov 2026):
##   - la escalera: la columna de PINTURA a la izquierda (su número de tanda a su izquierda) y la de ENDURECEDOR desplazada a la derecha (su número
##     en su escalón, entre su línea y la de la tanda de abajo), unidas por el escalón;
##   - justo encima de la línea de endurecedor de cada tanda, su regla de DILUYENTE, sin números (en las tandas pequeñas un 5 % es ~1 mm: no caben):
##     una raya por 5 %, corta en los 5 y larga en los 10. Si una regla larga llegara a la de la tanda siguiente, las reglas van en varias columnas
##     (columnas_reglas()): la tanda t, en la columna (t − 1) mod k, con su línea de endurecedor alargada (fina) hasta ella;
##   - la proporción («3:1»), en grande, a la izquierda de los números de la pintura y centrada en lo que ocupa la escala (no añade altura al vaso);
##   - el vaso graduado (sin endurecedor): rayas cada marca_ml con su número a la izquierda y «ml» en grande.
## Todo gira para que la zona de medida y la proporción queden de cara al alumno (_centrar()). Las posiciones a lo largo de la pared son ángulos
## (radianes, 0 = de cara al alumno, + a su derecha); los anchos se reparten con el radio del fondo (el más pequeño), así que más arriba sobra sitio.
## Las alturas, m desde el fondo por dentro.
##
## Todos los tamaños y colores salen de data/rutina/ (ConfiguracionRutina, «Rótulos de los vasos medidores») y de la ficha del vaso.

## Qué es cada rótulo (para los tests y los colores).
const CLASE_TANDA := &"tanda"
const CLASE_ML := &"ml"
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
## Hasta dónde se aparta de la cara de delante (°, a cada lado) lo que se lee: la escalera y las reglas de diluyente.
const MEDIDA_DE_FRENTE_GRADOS := 55.0
## Tramo recto de una línea guía al salir de su raya y al llegar a su número (m).
const TRAMO_RECTO_GUIA := 0.0015

## Medidas de los textos ya calculadas: "texto|alto|fuente" -> Vector2(ancho, trazo).
static var _medidas: Dictionary = {}
static var _fuentes: Dictionary = {}


## La disposición de un vaso: {"segmentos", "rotulos", "franjas", "radio_ref"}.
##   segmentos: [{"desde": Vector2(ángulo, h), "hasta": Vector2(ángulo, h), "grosor", "borde" (m), "color", "tipo" (LINEA_*), "tanda", "pct", "ml"}]
##   rotulos: [{"texto", "clase" (CLASE_*), "angulo", "h" (centro de la placa), "ancho", "alto" (de la placa, m), "alto_letra", "trazo" (m),
##             "color_texto", "color_placa", "tanda"}]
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
	_centrar(d)
	return d


## Gira todo lo impreso para que la zona de MEDIDA (las franjas por donde se lee el nivel: la escalera y las reglas de diluyente) y la proporción queden
## de cara al alumno.
static func _centrar(d: Dictionary) -> void:
	var minimo := INF
	var maximo := -INF
	for f: Dictionary in d["franjas"]:
		minimo = minf(minimo, float(f["angulo0"]))
		maximo = maxf(maximo, float(f["angulo1"]))
	var maximo_medida := maximo
	var minimo_medida := minimo
	# Con la proporción, que también se lea de frente; pero lo que se lee (la medida) no pasa de MEDIDA_DE_FRENTE a cada lado.
	for r: Dictionary in d["rotulos"]:
		if r["clase"] == CLASE_RELACION:
			minimo = minf(minimo, float(r["angulo"]) - float(r["ancho"]) * 0.5 / float(r["radio"]))
	if minimo > maximo:
		return
	var centro := clampf((minimo + maximo) * 0.5, maximo_medida - deg_to_rad(MEDIDA_DE_FRENTE_GRADOS), minimo_medida + deg_to_rad(MEDIDA_DE_FRENTE_GRADOS))
	for r: Dictionary in d["rotulos"]:
		r["angulo"] = float(r["angulo"]) - centro
	for s: Dictionary in d["segmentos"]:
		s["desde"] = (s["desde"] as Vector2) - Vector2(centro, 0.0)
		s["hasta"] = (s["hasta"] as Vector2) - Vector2(centro, 0.0)
	for f: Dictionary in d["franjas"]:
		f["angulo0"] = float(f["angulo0"]) - centro
		f["angulo1"] = float(f["angulo1"]) - centro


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
	var pct_resalte := float(resalte.get("pct", -1.0))
	var m := cfg.margen_placa_vaso_m
	var placa_num := cfg.alto_numero_vaso_m + 2.0 * m
	var paso := placa_num + cfg.hueco_rotulos_vaso_m
	var alto_vaso := forma.perfil[forma.perfil.size() - 1].x
	var largo := cfg.largo_linea_vaso_m
	var hueco := cfg.hueco_columnas_vaso_m
	var franja := cfg.grosor_linea_vaso_m * 0.5 + cfg.borde_linea_vaso_m + cfg.media_franja_lectura_m
	var ancho_tanda := 0.0
	for t in range(1, n + 1):
		ancho_tanda = maxf(ancho_tanda, medir(str(t), cfg.alto_numero_vaso_m, cfg).x + 2.0 * m)
	# Sin rótulos de proporción ni de columna (prueba de Fede, 25 nov 2026): solo los números de tanda y la regla de ejemplo.
	var tope := alto_vaso - cfg.margen_vertical_vaso_m - placa_num * 0.5
	var suelo := cfg.margen_vertical_vaso_m + placa_num * 0.5
	# --- La escalera, como en el dibujo: la pintura a la izquierda (su número a la izquierda) y el endurecedor a la derecha, unidos por el escalón;
	# el número de la columna derecha va debajo de su línea, junto al escalón (fuera de la franja de lectura).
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
	var centros_p := apilar(h_pintura, paso, suelo, tope)
	for t in range(1, n + 1):
		_rotulo(d, str(t), CLASE_TANDA, -largo - hueco - ancho_tanda * 0.5, centros_p[t - 1], cfg.alto_numero_vaso_m, t, cfg, forma, r_ref)
		_guia(d, -largo, h_pintura[t - 1], -largo - hueco, centros_p[t - 1], cfg, r_ref)
		# En su escalón: entre su línea de endurecedor y la de la tanda de abajo (o el fondo), como en el dibujo.
		var debajo := h_endurecedor[t - 2] + franja if t > 1 else 0.0
		var arriba := h_endurecedor[t - 1] - franja
		_rotulo(d, str(t), CLASE_TANDA, hueco * 0.5 + ancho_tanda * 0.5, clampf((debajo + arriba) * 0.5, suelo, arriba - placa_num * 0.5),
				cfg.alto_numero_vaso_m, t, cfg, forma, r_ref)
	# --- Las reglas de diluyente, a escala real y sin números: cada una sale de la línea de endurecedor de su tanda. En las columnas que hagan falta
	# (columnas_reglas()) para que en una columna ninguna regla llegue a la de la tanda que va encima: la tanda t va en la columna (t − 1) mod k.
	var columnas := columnas_reglas(vaso, forma, cfg)
	var x_primera := largo + hueco
	var paso_columna := cfg.largo_base_regla_vaso_m + hueco
	for t in range(1, n + 1):
		var x0 := x_primera + ((t - 1) % columnas) * paso_columna
		var he := h_endurecedor[t - 1]
		if x0 > largo:
			# La línea de endurecedor sigue (fina) hasta la regla de su tanda.
			_segmento(d, Vector2(largo, he), Vector2(x0, he), cfg.grosor_guia_vaso_m, cfg.color_tinta_vaso, LINEA_GUIA, t, cfg, r_ref,
					cfg.borde_linea_vaso_m * 0.5)
		_regla_real(d, vaso, forma, cfg, t, x0, he, tanda_resalte, color_resalte, pct_resalte, r_ref)
	# --- La proporción («3:1»), en grande a la izquierda de los números de la pintura, centrada en lo que ocupa la escala: no añade altura al vaso.
	var ancho_rel := medir(vaso.rotulo_relacion, cfg.alto_relacion_vaso_m, cfg).x + 2.0 * m
	var h_rel := (h_pintura[0] + forma.altura_de_ml(vaso.marca_mas_alta_ml())) * 0.5
	_rotulo(d, vaso.rotulo_relacion, CLASE_RELACION, -largo - hueco - ancho_tanda - 2.0 * hueco - ancho_rel * 0.5, h_rel, cfg.alto_relacion_vaso_m, 0,
			cfg, forma, r_ref)


## Cuántas columnas de reglas de diluyente hacen falta para que, en cada columna, la raya más alta de una tanda quede por debajo de la línea de partida de
## la siguiente regla de esa columna (con el margen de la franja de lectura): 1 si caben todas una encima de otra, como en el dibujo.
static func columnas_reglas(vaso: FichaVasoMedidor, forma: VasoMezcla, cfg: ConfiguracionRutina) -> int:
	var n := vaso.tandas()
	var margen := 2.0 * (cfg.grosor_linea_vaso_m * 0.5 + cfg.borde_linea_vaso_m + cfg.media_franja_lectura_m)
	for k in range(1, n + 1):
		var vale := true
		for t in range(1, n - k + 1):
			var p := vaso.porcentajes(t)
			var arriba := forma.altura_de_ml(vaso.marca_diluyente_ml(t, p[p.size() - 1]) if not p.is_empty() else vaso.linea_endurecedor_ml(t))
			if arriba + margen > forma.altura_de_ml(vaso.linea_endurecedor_ml(t + k)):
				vale = false
				break
		if vale:
			return k
	return n


## Una regla de diluyente a escala real (sin números): la línea de partida (a la altura de la de endurecedor de la tanda t) y una raya por %, corta en
## los 5 y larga en los 10 (se cuentan como en una regla).
static func _regla_real(d: Dictionary, vaso: FichaVasoMedidor, forma: VasoMezcla, cfg: ConfiguracionRutina, t: int, x0: float, h_base: float,
		tanda_resalte: int, color_resalte: Color, pct_resalte: float, r_ref: float) -> void:
	var largo_base := cfg.largo_base_regla_vaso_m
	var color_base := color_resalte if t == tanda_resalte else cfg.color_tinta_vaso
	_linea(d, x0, x0 + largo_base, h_base, h_base, cfg.grosor_linea_vaso_m, color_base, LINEA_DILUYENTE, t, 0.0, vaso.linea_endurecedor_ml(t), cfg, r_ref)
	var porcentajes := vaso.porcentajes(t)
	var alturas := PackedFloat32Array()
	for p in porcentajes:
		alturas.append(forma.altura_de_ml(vaso.marca_diluyente_ml(t, p)))
	var separacion := INF
	var anterior := h_base
	for h in alturas:
		separacion = minf(separacion, h - anterior)
		anterior = h
	var total := cfg.grosor_linea_vaso_m + 2.0 * cfg.borde_linea_vaso_m
	var escala := clampf(0.7 * separacion / total, 0.0, 1.0) if separacion < INF else 1.0
	for k in porcentajes.size():
		var larga := _es_larga(porcentajes[k])
		var x1 := x0 + (cfg.largo_marca_larga_vaso_m if larga else cfg.largo_marca_corta_vaso_m)
		var color := color_resalte if t == tanda_resalte and absf(porcentajes[k] - pct_resalte) < 0.01 else cfg.color_tinta_vaso
		_linea(d, x0, x1, alturas[k], alturas[k], cfg.grosor_linea_vaso_m * escala, color, LINEA_DILUYENTE, t, porcentajes[k],
				vaso.marca_diluyente_ml(t, porcentajes[k]), cfg, r_ref, cfg.borde_linea_vaso_m * escala)
	_franja(d, x0, x0 + largo_base, h_base, alturas[alturas.size() - 1] if not alturas.is_empty() else h_base, cfg, r_ref)


## Las rayas de los múltiplos de 10 % son largas; las demás, cortas.
static func _es_larga(pct: float) -> bool:
	return absf(fposmod(pct, 10.0)) < 0.01 or absf(fposmod(pct, 10.0) - 10.0) < 0.01


# --- Vaso graduado ---------------------------------------------------------------------------------

static func _disponer_graduado(d: Dictionary, vaso: FichaVasoMedidor, forma: VasoMezcla, cfg: ConfiguracionRutina) -> void:
	var r_ref: float = d["radio_ref"]
	var m := cfg.margen_placa_vaso_m
	var placa_num := cfg.alto_numero_vaso_m + 2.0 * m
	var paso := placa_num + cfg.hueco_rotulos_vaso_m
	var alto_vaso := forma.perfil[forma.perfil.size() - 1].x
	var largo := cfg.largo_linea_vaso_m
	var hueco := cfg.hueco_columnas_vaso_m
	var suelo := cfg.margen_vertical_vaso_m + placa_num * 0.5
	var tope := alto_vaso - cfg.margen_vertical_vaso_m - placa_num * 0.5
	# Las rayas a escala real (largas las que llevan número) y, a su izquierda, sus números de ml.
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
		_rotulo(d, textos[k], CLASE_ML, -hueco - ancho_num * 0.5, centros[k], cfg.alto_numero_vaso_m, 0, cfg, forma, r_ref)
		_guia(d, 0.0, anclas[k], -hueco, centros[k], cfg, r_ref)
	# «ml», en grande a la izquierda de los números, centrado en la escala (como la proporción de los demás vasos).
	var ancho_rel := medir(vaso.rotulo_relacion, cfg.alto_relacion_vaso_m, cfg).x + 2.0 * m
	var h_rel := (forma.altura_de_ml(vaso.marca_ml) + forma.altura_de_ml(vaso.escala_max_ml)) * 0.5
	_rotulo(d, vaso.rotulo_relacion, CLASE_RELACION, -hueco - ancho_num - 3.0 * hueco - ancho_rel * 0.5, h_rel, cfg.alto_relacion_vaso_m, 0,
			cfg, forma, r_ref)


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


## La línea guía de una línea (que acaba en x_raya, a la altura h_raya) a su número (cuya placa empieza en x_rotulo, centrado en h_rotulo; si los
## números están muy juntos se apilan y no quedan a la altura de su línea): un tramo recto al salir, uno inclinado y otro recto al llegar.
static func _guia(d: Dictionary, x_raya: float, h_raya: float, x_rotulo: float, h_rotulo: float, cfg: ConfiguracionRutina, r_ref: float) -> void:
	var sentido := signf(x_rotulo - x_raya)
	var xa := x_raya + sentido * TRAMO_RECTO_GUIA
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
		forma: VasoMezcla, r_ref: float) -> void:
	var medida := medir(texto, alto_letra, cfg)
	var m := cfg.margen_placa_vaso_m
	var de_tanda := clase == CLASE_TANDA
	(d["rotulos"] as Array).append({"texto": texto, "clase": clase, "angulo": x / r_ref, "h": h, "ancho": medida.x + 2.0 * m,
			"alto": alto_letra + 2.0 * m, "alto_letra": alto_letra, "trazo": medida.y, "ancho_texto": medida.x,
			"color_texto": cfg.color_tinta_tanda if de_tanda else cfg.color_tinta_vaso, "color_placa": cfg.color_placa_tanda if de_tanda else cfg.color_placa_vaso,
			"tanda": tanda, "radio": radio_exterior(forma, h)})
