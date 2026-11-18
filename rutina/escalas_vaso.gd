class_name EscalasVaso
extends RefCounted
## Las marcas impresas del vaso de mezcla (referencia: vasos de mezcla Würth y Novol con escalas integradas): la escala de ml y las
## columnas de relación (2 : 1 a 5 : 1, más las de la ficha que lleva diluyente, como 2 : 1 : 1). Solo cuentas, sin nodos, para probarlas en
## headless. Ningún número está aquí: salen de data/rutina/ (ConfiguracionRutina) y las alturas, de la forma real del vaso
## (VasoMezcla.altura_de_ml: volumen en función de la altura), no a ojo.
##
## Una columna n : 1 con base V (ml) tiene:
##   - la marca de la BASE, a V ml desde el fondo;
##   - la marca de BASE + ENDURECEDOR, a V × (1 + 1/n) ml;
##   - encima, las marcas de DILUYENTE al 5, 10 y 20 % (porcentajes_diluyente) del volumen de la mezcla (base + endurecedor):
##     a V × (1 + 1/n) × (1 + p/100) ml.
## Las columnas con diluyente en la relación (columnas_diluyente_*) llevan en vez de eso una tercera marca, con todo el diluyente de la
## ficha: V × (1 + 1/n) × (1 + pct/100) (2 : 1 : 1 con V = 200: 200, 300 y 400 ml).

const TIPO_BASE := &"base"
const TIPO_ENDURECEDOR := &"endurecedor"
const TIPO_DILUYENTE := &"diluyente"


## Las columnas del vaso, en el orden en que se reparten alrededor (primero las n : 1 y después las de la ficha con diluyente). Cada una:
## {"indice", "razon" (n de n : 1), "base_ml", "etiqueta" ("2:1", "2:1:1"), "diluyente_pct" (0 en las n : 1), "marcas" (lista, de abajo arriba)}.
## Cada marca: {"tipo", "ml", "pct" (solo diluyente)}.
static func columnas(cfg: ConfiguracionRutina) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for k in cfg.columnas_mezcla_razon.size():
		var n := cfg.columnas_mezcla_razon[k]
		var v := cfg.columnas_mezcla_base_ml[k]
		var v2 := v * (1.0 + 1.0 / n)
		var marcas: Array[Dictionary] = [{"tipo": TIPO_BASE, "ml": v}, {"tipo": TIPO_ENDURECEDOR, "ml": v2}]
		for p in cfg.porcentajes_diluyente:
			marcas.append({"tipo": TIPO_DILUYENTE, "ml": v2 * (1.0 + p / 100.0), "pct": p})
		lista.append({"indice": lista.size(), "razon": n, "base_ml": v, "etiqueta": "%s:1" % texto_numero(n), "diluyente_pct": 0.0,
				"marcas": marcas})
	for j in cfg.columnas_diluyente_razon.size():
		var n := cfg.columnas_diluyente_razon[j]
		var v := cfg.columnas_diluyente_base_ml[j]
		var pct := cfg.columnas_diluyente_pct[j]
		var v2 := v * (1.0 + 1.0 / n)
		lista.append({"indice": lista.size(), "razon": n, "base_ml": v, "etiqueta": etiqueta_con_diluyente(n, pct), "diluyente_pct": pct,
				"marcas": [{"tipo": TIPO_BASE, "ml": v}, {"tipo": TIPO_ENDURECEDOR, "ml": v2},
				{"tipo": TIPO_DILUYENTE, "ml": v2 * (1.0 + pct / 100.0), "pct": pct}]})
	return lista


## Alturas (m desde el fondo) de las marcas de una columna, en el mismo orden que sus marcas.
static func alturas(vaso: VasoMezcla, columna: Dictionary) -> PackedFloat32Array:
	var h := PackedFloat32Array()
	for marca: Dictionary in columna["marcas"]:
		h.append(vaso.altura_de_ml(float(marca["ml"])))
	return h


## «2:1:1»: el diluyente en partes por cada parte de endurecedor (el % del diluyente sobre base + endurecedor × (n + 1)).
static func etiqueta_con_diluyente(razon: float, pct: float) -> String:
	return "%s:1:%s" % [texto_numero(razon), texto_numero(pct / 100.0 * (razon + 1.0))]


## Un número para una etiqueta: sin decimales si es entero y con coma si no («2,5»).
static func texto_numero(valor: float) -> String:
	var t := String.num(snappedf(valor, 0.1), 1)
	if t.ends_with(".0"):
		t = t.substr(0, t.length() - 2)
	return t.replace(".", ",")


## La columna (y la marca de diluyente) que pide la ficha de un producto, o {} si el vaso no la tiene (sin endurecedor, u otra relación).
## {"columna": índice, "base_ml": su volumen de base V, "hasta_ml": hasta dónde se llena (la marca más alta que pide), "marca_diluyente": índice de la marca de diluyente
## (−1 si la ficha no pide diluyente o no hay marca de ese %), "pct": diluyente de la ficha}. Busca la columna n : 1 de la relación de la ficha;
## si pide diluyente, la marca de ese % en esa columna o, si no, una columna con diluyente de esa relación y ese %.
static func columna_de_ficha(cfg: ConfiguracionRutina, producto: FichaProducto) -> Dictionary:
	if producto == null or producto.mezcla_endurecedor <= 0.0 or producto.mezcla_base <= 0.0:
		return {}
	var n := producto.mezcla_base / producto.mezcla_endurecedor
	var pct := producto.diluyente_recomendado_pct
	var lista := columnas(cfg)
	var candidata := -1
	for c: Dictionary in lista:
		if absf(float(c["razon"]) - n) >= 0.01:
			continue
		if float(c["diluyente_pct"]) > 0.0:
			# Columna con diluyente: solo si es el de la ficha.
			if absf(float(c["diluyente_pct"]) - pct) <= cfg.tolerancia_porcentaje_pt:
				return {"columna": c["indice"], "base_ml": c["base_ml"], "hasta_ml": float((c["marcas"] as Array)[2]["ml"]), "marca_diluyente": 2, "pct": pct}
		elif candidata < 0:
			candidata = int(c["indice"])
	if candidata < 0:
		return {}
	var columna: Dictionary = lista[candidata]
	var marcas: Array = columna["marcas"]
	var marca := -1
	if pct > cfg.tolerancia_porcentaje_pt:
		for i in marcas.size():
			var m: Dictionary = marcas[i]
			if m["tipo"] == TIPO_DILUYENTE and absf(float(m["pct"]) - pct) <= cfg.tolerancia_porcentaje_pt:
				marca = i
				break
	var hasta: float = float(marcas[marca]["ml"]) if marca >= 0 else float(marcas[1]["ml"])
	return {"columna": candidata, "base_ml": columna["base_ml"], "hasta_ml": hasta, "marca_diluyente": marca, "pct": pct}
