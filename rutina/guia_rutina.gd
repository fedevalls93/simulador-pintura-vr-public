class_name GuiaRutina
extends RefCounted
## La guía del cuadro de la mesa: en qué paso de la rutina está el alumno y qué toca. NO es una lista de casillas: el paso actual se DEDUCE de lo
## que el simulador ya ha visto hacer (mezcla, medida, depósito, purga, prueba de abanico, trapo antiestático), sin que el alumno pulse nada, y no bloquea ni obliga
## a ningún orden: solo orienta. Es el primer paso de la lista (data/rutina/, guia_orden) que aún no está hecho.
##
## Lógica pura, sin nodos: recibe unos «hechos» (los cuenta ControladorRutina) y la ficha del producto, y devuelve el id del paso. Los títulos
## y los textos están en data/rutina/ (guia_pasos); cuánto se enseña de ellos depende del nivel (ConfiguracionRutina.modo_guia).

const PASO_MEZCLAR := &"mezclar"
const PASO_VISCOSIDAD := &"viscosidad"
const PASO_AJUSTAR := &"ajustar"
const PASO_LLENAR := &"llenar"
const PASO_PURGAR := &"purgar"
const PASO_ABANICO := &"abanico"
const PASO_LIMPIAR := &"limpiar"
const PASO_ANTIESTATICO := &"antiestatico"
const PASO_LISTO := &"listo"


## El paso en que está el alumno. hechos:
##   "base_ml", "endurecedor_ml", "diluyente_ml": lo mezclado (vaso + depósito);
##   "medida_valida": se ha medido bien con la copa; "medida_real_s": los segundos reales de esa medida;
##   "viscosidad_s": la viscosidad que tiene ahora la mezcla del vaso;
##   "deposito_ml": lo que hay en el depósito de la pistola;
##   "purga_buena", "probeta_veces", "probeta_torcida", "boquilla_limpia": lo hecho con la pistola (la prueba, en el cartón);
##   "antiestatico_hecho": se ha pasado el trapo antiestático por la pieza;
##   "con_pistola": false si la pistola no se puede coger (se rellena pintando: no se purga ni se prueba).
static func paso_actual(cfg: ConfiguracionRutina, producto: FichaProducto, hechos: Dictionary) -> StringName:
	var con_pistola: bool = bool(hechos.get("con_pistola", true))
	for id in cfg.guia_orden:
		if not _esta_hecho(StringName(id), cfg, producto, hechos, con_pistola):
			return StringName(id)
	return PASO_LISTO


## true si ese paso ya está hecho (o no toca).
static func _esta_hecho(id: StringName, cfg: ConfiguracionRutina, producto: FichaProducto, hechos: Dictionary, con_pistola: bool) -> bool:
	match id:
		PASO_MEZCLAR:
			var base := float(hechos.get("base_ml", 0.0))
			var con_endurecedor := producto == null or producto.mezcla_endurecedor <= 0.0 or float(hechos.get("endurecedor_ml", 0.0)) > 0.0
			return base >= cfg.base_minima_ml and con_endurecedor
		PASO_VISCOSIDAD:
			return bool(hechos.get("medida_valida", false))
		PASO_AJUSTAR:
			# Solo toca si la última medida salió fuera de la ficha y la mezcla del vaso sigue fuera.
			if not bool(hechos.get("medida_valida", false)) or producto == null:
				return true
			return not (fuera_de_la_ficha(producto, float(hechos.get("medida_real_s", 0.0)))
					and fuera_de_la_ficha(producto, float(hechos.get("viscosidad_s", 0.0))))
		PASO_LLENAR:
			return float(hechos.get("deposito_ml", 0.0)) >= cfg.fraccion_deposito_minima * cfg.capacidad_deposito_ml
		PASO_PURGAR:
			return not con_pistola or bool(hechos.get("purga_buena", false))
		PASO_ABANICO:
			return not con_pistola or int(hechos.get("probeta_veces", 0)) > 0
		PASO_LIMPIAR:
			# Solo toca si la mancha de la probeta salió torcida y la boquilla sigue sin limpiar.
			return not con_pistola or not bool(hechos.get("probeta_torcida", false)) or bool(hechos.get("boquilla_limpia", false))
		PASO_ANTIESTATICO:
			# Rellenando pintando no toca: la pieza ya se limpió antes de empezar.
			return not con_pistola or bool(hechos.get("antiestatico_hecho", false))
	return true


## true si esos segundos de copa están fuera del rango de la ficha (con un margen de 0,05 s, como EstadoRutina.estado_viscosidad).
static func fuera_de_la_ficha(producto: FichaProducto, segundos: float) -> bool:
	if producto == null or producto.viscosidad_min_ford4_s <= 0.0 or segundos <= 0.0:
		return false
	return segundos < producto.viscosidad_min_ford4_s - 0.05 or segundos > producto.viscosidad_max_ford4_s + 0.05


## Lo que enseña el cuadro de un paso en ese modo de guía (ConfiguracionRutina.GUIA_*): {"titulo": …, "texto": …}; vacíos si no hay guía.
static func textos(cfg: ConfiguracionRutina, id: StringName, modo: int) -> Dictionary:
	if modo == ConfiguracionRutina.GUIA_NINGUNA:
		return {"titulo": "", "texto": ""}
	var paso: Dictionary = cfg.guia_pasos.get(String(id), {})
	return {"titulo": String(paso.get("titulo", "")), "texto": String(paso.get("texto", "")) if modo == ConfiguracionRutina.GUIA_COMPLETA else ""}
