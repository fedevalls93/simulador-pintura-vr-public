class_name ModeloMezcla
extends RefCounted
## De la mezcla del alumno a una viscosidad (fase 3d, paso «Mezclar») y lo que se lee en el vaso medidor. Solo cuentas, sin nodos: se prueban en
## headless. Ningún valor técnico está aquí: salen de la ficha del producto (relación de mezcla, diluyente
## recomendado, viscosidad) y de data/rutina/ (coeficientes y temperatura).
##
##   viscosidad = viscosidad de la ficha
##                × exp(−k_diluyente   × (diluyente − diluyente recomendado))     fracciones sobre base + endurecedor
##                × exp(−k_endurecedor × (fracción de endurecedor − la de la ficha))
##                × exp(−k_temperatura × (temperatura − 20 °C))
##
## Con la mezcla de la ficha a 20 °C la viscosidad es exactamente la de la ficha (error cero → ningún defecto).
## Más diluyente → menos segundos de copa (descuelga antes); menos diluyente o más frío → más segundos (piel de
## naranja). Esa viscosidad entra en el modelo que ya existe (AjustesPintura.factor_viscosidad_descuelgue y el
## término de piel de naranja por viscosidad): no hay un modelo de pintura nuevo.

const BASE := &"base"
const ENDURECEDOR := &"endurecedor"
const DILUYENTE := &"diluyente"
const COMPONENTES: Array[StringName] = [BASE, ENDURECEDOR, DILUYENTE]


## Cuánto multiplica la temperatura del taller a la viscosidad (1 a la temperatura de las fichas).
static func factor_temperatura(cfg: ConfiguracionRutina, temperatura_c: float) -> float:
	return exp(-cfg.k_temperatura * (temperatura_c - cfg.temperatura_referencia_c))


## Viscosidad (s en copa Ford 4) de una mezcla. Sin base no hay mezcla: sale la de la ficha con la temperatura.
static func viscosidad_s(producto: FichaProducto, cfg: ConfiguracionRutina, base_ml: float, endurecedor_ml: float,
		diluyente_ml: float, temperatura_c: float) -> float:
	var v := producto.viscosidad_ficha_s()
	var base_y_endurecedor := base_ml + endurecedor_ml
	if base_ml > 0.0 and base_y_endurecedor > 0.0:
		var diluyente := diluyente_ml / base_y_endurecedor
		v *= exp(-cfg.k_diluyente * (diluyente - producto.diluyente_recomendado_pct / 100.0))
		if producto.mezcla_endurecedor > 0.0 and producto.mezcla_base > 0.0:
			var fraccion := endurecedor_ml / base_y_endurecedor
			var de_la_ficha := producto.mezcla_endurecedor / (producto.mezcla_base + producto.mezcla_endurecedor)
			v *= exp(-cfg.k_endurecedor * (fraccion - de_la_ficha))
	return v * factor_temperatura(cfg, temperatura_c)


## Lo que pide la ficha para esa cantidad de base: {"endurecedor": ml, "diluyente": ml}. Es la marca que se
## ilumina en Fácil.
static func objetivos_para_base(producto: FichaProducto, base_ml: float) -> Dictionary:
	var endurecedor := 0.0
	if producto.mezcla_base > 0.0:
		endurecedor = base_ml * producto.mezcla_endurecedor / producto.mezcla_base
	var diluyente := (base_ml + endurecedor) * producto.diluyente_recomendado_pct / 100.0
	return {"endurecedor": endurecedor, "diluyente": diluyente}


## ml de diluyente que hay que AÑADIR a esa mezcla para que, a esa temperatura, tenga la viscosidad objetivo (la de
## la ficha). 0 si ya está por debajo (el diluyente no se puede quitar). Es la ayuda de Fácil tras medir.
static func diluyente_a_anadir_ml(producto: FichaProducto, cfg: ConfiguracionRutina, base_ml: float, endurecedor_ml: float,
		diluyente_ml: float, temperatura_c: float, objetivo_s: float = -1.0) -> float:
	var base_y_endurecedor := base_ml + endurecedor_ml
	if base_ml <= 0.0 or base_y_endurecedor <= 0.0 or cfg.k_diluyente <= 0.0:
		return 0.0
	var meta := objetivo_s if objetivo_s > 0.0 else producto.viscosidad_ficha_s()
	var actual := viscosidad_s(producto, cfg, base_ml, endurecedor_ml, diluyente_ml, temperatura_c)
	if actual <= meta or meta <= 0.0:
		return 0.0
	# viscosidad ∝ exp(−k × diluyente): bajar de «actual» a «meta» pide log(actual ÷ meta) ÷ k más de fracción.
	var fraccion_mas := log(actual / meta) / cfg.k_diluyente
	return fraccion_mas * base_y_endurecedor


# --- El vaso medidor: qué tanda se ha echado y qué se lee en su escala (data/rutina/vasos/) -------------------------

## Pasos de la lectura del vaso.
const PASO_PINTURA := &"pintura"
const PASO_ENDURECEDOR := &"endurecedor"
const PASO_DILUYENTE := &"diluyente"


## La tanda que se ha echado: la de la línea de pintura más cercana al nivel de la pintura, entre 1 y las del vaso (0 sin pintura o en el graduado).
static func tanda_de(vaso: FichaVasoMedidor, pintura_ml: float) -> int:
	if vaso == null or vaso.graduado() or pintura_ml <= 0.0 or vaso.ml_por_tanda <= 0.0:
		return 0
	return clampi(roundi(pintura_ml / vaso.ml_por_tanda), 1, vaso.tandas())


## Lo que se lee en el vaso medidor en cada paso, en el orden en que se echa (pintura → endurecedor → diluyente): el NIVEL alcanzado (la altura del
## líquido con lo echado hasta ese paso, con la forma real del vaso) leído contra la línea que toca de la tanda (y de la ficha: el % de diluyente que
## pide). Solo cambia de dónde salen las medidas (el nivel en la escala); la viscosidad sigue saliendo de viscosidad_s(). Devuelve
## {"vaso": id, "relacion": «5:1» o «ml», "graduado": bool, "tanda": t (0 sin tanda), "pasos": [{"paso" (PASO_*), "leido_ml", "objetivo_ml",
## "error_ml" (+ te pasaste, − te faltó), "tolerancia_ml", "bien": bool, "pct": % de diluyente que pide la ficha, "en_regla": si esa marca está en la
## regla de la tanda}]}. Sin pintura, sin pasos.
static func lectura_vaso(vaso: FichaVasoMedidor, forma: VasoMezcla, producto: FichaProducto, base_ml: float, endurecedor_ml: float,
		diluyente_ml: float) -> Dictionary:
	var lectura := {"vaso": vaso.id if vaso != null else "", "relacion": vaso.rotulo_relacion if vaso != null else "",
			"graduado": vaso != null and vaso.graduado(), "tanda": 0, "pasos": []}
	if vaso == null or forma == null or producto == null or base_ml <= 0.0:
		return lectura
	var nivel := func(ml: float) -> float: return forma.volumen_hasta_ml(forma.altura_de_ml(ml))
	var pasos: Array = lectura["pasos"]
	var pct := producto.diluyente_recomendado_pct
	var leido_pintura: float = nivel.call(base_ml)
	if vaso.graduado():
		# Sin tandas: la base, la que se quiera; el diluyente, su % sobre ella.
		pasos.append(_paso(vaso, PASO_PINTURA, leido_pintura, leido_pintura, 0.0, false))
		if pct > 0.0 or diluyente_ml > 0.0:
			pasos.append(_paso(vaso, PASO_DILUYENTE, nivel.call(base_ml + diluyente_ml), leido_pintura * (1.0 + pct / 100.0), pct, false))
		return lectura
	var t := tanda_de(vaso, leido_pintura)
	lectura["tanda"] = t
	pasos.append(_paso(vaso, PASO_PINTURA, leido_pintura, vaso.pintura_ml(t), 0.0, false))
	pasos.append(_paso(vaso, PASO_ENDURECEDOR, nivel.call(base_ml + endurecedor_ml), vaso.linea_endurecedor_ml(t), 0.0, false))
	if pct > 0.0 or diluyente_ml > 0.0:
		pasos.append(_paso(vaso, PASO_DILUYENTE, nivel.call(base_ml + endurecedor_ml + diluyente_ml), vaso.marca_diluyente_ml(t, pct), pct,
				_en_regla(vaso, t, pct)))
	return lectura


static func _paso(vaso: FichaVasoMedidor, paso: StringName, leido: float, objetivo: float, pct: float, en_regla: bool) -> Dictionary:
	var tolerancia := vaso.tolerancia_ml(objetivo)
	return {"paso": paso, "leido_ml": leido, "objetivo_ml": objetivo, "error_ml": leido - objetivo, "tolerancia_ml": tolerancia,
			"bien": absf(leido - objetivo) <= tolerancia, "pct": pct, "en_regla": en_regla}


## true si la regla de diluyente de la tanda t tiene una marca de ese %.
static func _en_regla(vaso: FichaVasoMedidor, t: int, pct: float) -> bool:
	for p in vaso.porcentajes(t):
		if absf(p - pct) < 0.01:
			return true
	return false


## Lo que la ayuda de Fácil pide ahora en el vaso: {"tanda" (0 = aún sin pintura o graduado), "pintura_ml", "endurecedor_ml", "diluyente_ml" (ml de cada
## componente que pide), "pct" (% de diluyente de la ficha), "en_regla", "nivel_ml" (hasta dónde tiene que subir ahora el nivel: la línea del
## paso en que se está: la de pintura hasta que empieza el endurecedor, la de endurecedor hasta que empieza el diluyente y después la marca de
## diluyente)}. La tanda, mientras solo hay pintura, es la de la línea más cercana POR ENCIMA de lo echado (pasarse menos que la tolerancia no
## cambia de tanda); con endurecedor o diluyente, la más cercana. Con el vaso graduado, la mezcla sugerida de data/rutina/
## (volumen_mezcla_sugerido_ml).
static func objetivo_ayuda(vaso: FichaVasoMedidor, producto: FichaProducto, cfg: ConfiguracionRutina, base_ml: float, endurecedor_ml: float,
		diluyente_ml: float) -> Dictionary:
	var pct := producto.diluyente_recomendado_pct if producto != null else 0.0
	var hecho := cfg.fraccion_marca_cumplida
	var objetivo := {"tanda": 0, "pintura_ml": 0.0, "endurecedor_ml": 0.0, "diluyente_ml": 0.0, "pct": pct, "en_regla": false, "nivel_ml": 0.0}
	if vaso == null or producto == null:
		return objetivo
	if vaso.graduado():
		var sugerida := cfg.volumen_mezcla_sugerido_ml / (1.0 + pct / 100.0)
		# La base sugerida hasta echar casi toda (o empezar el diluyente); después, la echada.
		var base := base_ml if base_ml >= hecho * sugerida or diluyente_ml > 0.0 else sugerida
		objetivo["pintura_ml"] = base
		objetivo["diluyente_ml"] = base * pct / 100.0
		objetivo["nivel_ml"] = base * (1.0 + pct / 100.0) if diluyente_ml > 0.0 else base
		return objetivo
	if base_ml <= 0.0:
		return objetivo
	var t := tanda_de(vaso, base_ml) if endurecedor_ml + diluyente_ml > 0.0 \
			else clampi(ceili((base_ml - vaso.tolerancia_ml(base_ml)) / vaso.ml_por_tanda), 1, vaso.tandas())
	objetivo["tanda"] = t
	objetivo["pintura_ml"] = vaso.pintura_ml(t)
	objetivo["endurecedor_ml"] = vaso.endurecedor_ml(t)
	objetivo["diluyente_ml"] = vaso.diluyente_ml(t, pct)
	objetivo["en_regla"] = pct > 0.0 and _en_regla(vaso, t, pct)
	var nivel := vaso.pintura_ml(t)
	if pct > 0.0 and diluyente_ml > 0.0:
		nivel = vaso.marca_diluyente_ml(t, pct)
	elif endurecedor_ml > 0.0 or diluyente_ml > 0.0:
		nivel = vaso.linea_endurecedor_ml(t)
	objetivo["nivel_ml"] = nivel
	return objetivo
