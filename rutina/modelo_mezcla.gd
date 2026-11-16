class_name ModeloMezcla
extends RefCounted
## De la mezcla del alumno a una viscosidad (fase 3d, paso «Mezclar»). Solo cuentas, sin nodos: se prueban en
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
