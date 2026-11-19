class_name EscalasVaso
extends RefCounted
## Las marcas impresas del vaso de mezcla (vaso medidor de taller, como los Mafer, Würth y Novol): la escala de ml y la ESCALERA de relaciones. Solo
## cuentas, sin nodos, para probarlas en headless. Ningún número está aquí: salen de data/rutina/ (ConfiguracionRutina) y las alturas, de la forma
## real del vaso (VasoMezcla.altura_de_ml: volumen en función de la altura), no a ojo.
##
## La escalera tiene una PARTE fija (la del segundo componente, el endurecedor: escalera_parte_ml). Para la relación n : 1:
##   - el PRIMER componente (la base) se vierte hasta n partes, medido desde el fondo;
##   - el SEGUNDO componente (el endurecedor) hasta n + 1 partes;
##   - a la derecha, la regla de DILUYENTE: marcas al 5, 10, 15… % del volumen base + endurecedor, empezando en la línea del segundo componente:
##     la marca del p % está a (n + 1) partes × (1 + p/100).
## La línea del segundo componente de una relación es la del primer componente de la siguiente: los escalones de una escalera. Con eso se aprende
## contando: «la base hasta el 3, el endurecedor hasta el 3 de la derecha».

const TIPO_PRIMERO := &"primero"
const TIPO_SEGUNDO := &"segundo"
const TIPO_DILUYENTE := &"diluyente"


## Los escalones de la escalera, de abajo arriba. Cada uno:
## {"indice", "razon" (n de n : 1), "etiqueta" ("3:1"), "primera_ml" (n partes), "segunda_ml" ((n + 1) partes), "marcas_pct" (lista de abajo arriba)}.
## Cada marca de diluyente: {"pct", "ml", "rotulada": bool, "extra": bool}.
static func escalera(cfg: ConfiguracionRutina) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var parte := cfg.escalera_parte_ml
	for i in cfg.escalera_razones.size():
		var n := cfg.escalera_razones[i]
		var segunda := (n + 1.0) * parte
		var marcas: Array[Dictionary] = []
		for p in cfg.escalera_porcentajes:
			marcas.append({"pct": p, "ml": segunda * (1.0 + p / 100.0), "rotulada": cfg.escalera_rotulados.has(p), "extra": false})
		for k in mini(cfg.escalera_extras_razon.size(), cfg.escalera_extras_pct.size()):
			if absf(cfg.escalera_extras_razon[k] - n) < 0.01:
				var p := cfg.escalera_extras_pct[k]
				marcas.append({"pct": p, "ml": segunda * (1.0 + p / 100.0), "rotulada": true, "extra": true})
		marcas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ml"]) < float(b["ml"]))
		lista.append({"indice": i, "razon": n, "etiqueta": "%s:1" % texto_numero(n), "primera_ml": n * parte, "segunda_ml": segunda, "marcas_pct": marcas})
	return lista


## Alturas (m desde el fondo) de las líneas de un escalón: [primera, segunda].
static func alturas_lineas(vaso: VasoMezcla, escalon: Dictionary) -> PackedFloat32Array:
	return PackedFloat32Array([vaso.altura_de_ml(float(escalon["primera_ml"])), vaso.altura_de_ml(float(escalon["segunda_ml"]))])


## Alturas (m) de las marcas de diluyente de un escalón, en el orden de sus marcas.
static func alturas_pct(vaso: VasoMezcla, escalon: Dictionary) -> PackedFloat32Array:
	var h := PackedFloat32Array()
	for marca: Dictionary in escalon["marcas_pct"]:
		h.append(vaso.altura_de_ml(float(marca["ml"])))
	return h


## Un número para una etiqueta: sin decimales si es entero y con coma si no («2,5»).
static func texto_numero(valor: float) -> String:
	var t := String.num(snappedf(valor, 0.1), 1)
	if t.ends_with(".0"):
		t = t.substr(0, t.length() - 2)
	return t.replace(".", ",")


## El escalón (y la marca de diluyente) que pide la ficha de un producto, o {} si el vaso no lo tiene (sin endurecedor, u otra relación):
## {"escalon": índice, "razon", "primera_ml", "segunda_ml", "hasta_ml": hasta dónde se llena (la marca más alta que pide), "marca_pct": índice de la marca
## de diluyente (−1 si la ficha no pide diluyente o no hay marca de ese %), "pct_ml": su volumen (0 si no hay), "pct": diluyente de la ficha}.
static func marca_de_ficha(cfg: ConfiguracionRutina, producto: FichaProducto) -> Dictionary:
	if producto == null or producto.mezcla_endurecedor <= 0.0 or producto.mezcla_base <= 0.0:
		return {}
	var n := producto.mezcla_base / producto.mezcla_endurecedor
	var pct := producto.diluyente_recomendado_pct
	for e: Dictionary in escalera(cfg):
		if absf(float(e["razon"]) - n) >= 0.01:
			continue
		var marcas: Array = e["marcas_pct"]
		var elegida := -1
		if pct > cfg.tolerancia_porcentaje_pt:
			var mejor := cfg.tolerancia_porcentaje_pt
			for i in marcas.size():
				var d := absf(float((marcas[i] as Dictionary)["pct"]) - pct)
				if d <= mejor:
					mejor = d
					elegida = i
		var pct_ml := float((marcas[elegida] as Dictionary)["ml"]) if elegida >= 0 else 0.0
		return {"escalon": e["indice"], "razon": n, "primera_ml": e["primera_ml"], "segunda_ml": e["segunda_ml"],
				"hasta_ml": pct_ml if elegida >= 0 else float(e["segunda_ml"]), "marca_pct": elegida, "pct_ml": pct_ml, "pct": pct}
	return {}
