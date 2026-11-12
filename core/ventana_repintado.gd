class_name VentanaRepintado
extends RefCounted
## La ventana de tiempo de secado antes de volver a pintar encima de un producto, sacada de su
## ficha (FichaProducto, data/productos/), y cómo se juzga lo que el alumno ha dejado secar.
##
##   entre manos del mismo producto:  de tiempo_oreo_s a tiempo_repintado_max_s
##   antes de la capa siguiente:      de tiempo_repintado_min_s a tiempo_repintado_max_s
## Un máximo de 0 = la hoja técnica no da máximo: solo se mira el mínimo.
##
## No hay esperas reales: el alumno decide cuánto deja secar con «Dejar secar» (una lista de
## tiempos fijos de data/secado/) y el tiempo salta de golpe.

const ENTRE_MANOS := "manos"
const ENTRE_CAPAS := "capas"
## Resultado de juzgar un secado.
const BIEN := ""
const CORTO := "corto"
const LARGO := "largo"


## Ventana (s) del producto: Vector2(mínimo, máximo); máximo 0 = sin máximo.
static func de(producto: FichaProducto, entre: String) -> Vector2:
	if producto == null:
		return Vector2.ZERO
	var minimo := producto.tiempo_oreo_s if entre == ENTRE_MANOS else producto.repintado_minimo_s()
	return Vector2(minimo, producto.tiempo_repintado_max_s)


## BIEN, CORTO (menos del mínimo) o LARGO (más del máximo, si hay máximo).
static func juzgar(secado_s: float, ventana: Vector2) -> String:
	if secado_s < ventana.x:
		return CORTO
	if ventana.y > 0.0 and secado_s > ventana.y:
		return LARGO
	return BIEN


## «entre 5 h y 48 h» o «al menos 15 min» (sin máximo).
static func texto(ventana: Vector2) -> String:
	if ventana.y > 0.0:
		return "entre %s y %s" % [texto_tiempo(ventana.x), texto_tiempo(ventana.y)]
	return "al menos %s" % texto_tiempo(ventana.x)


## «45 s», «3 min», «1,5 min», «5 h», «1 h 20 min», «48 h», «7 días» (horas hasta 48 h).
static func texto_tiempo(segundos: float) -> String:
	var s := maxf(segundos, 0.0)
	if s < 60.0:
		return "%d s" % roundi(s)
	if s < 3600.0:
		var minutos := s / 60.0
		if minutos < 10.0 and absf(minutos - roundf(minutos)) > 0.05:
			return "%s min" % String.num(minutos, 1).replace(".", ",")
		return "%d min" % roundi(minutos)
	if s <= 86400.0 * 2.0 + 0.5:
		var horas := floori(s / 3600.0)
		var resto := roundi((s - horas * 3600.0) / 60.0)
		return "%d h" % horas if resto == 0 else "%d h %d min" % [horas, resto]
	var dias := s / 86400.0
	if absf(dias - roundf(dias)) < 0.01:
		return "%d día%s" % [roundi(dias), "" if roundi(dias) == 1 else "s"]
	return "%s días" % String.num(dias, 1).replace(".", ",")


## Lee un tiempo escrito por el profesor: «15 min», «1,5 h», «7 d», «30 s» o un número (min).
## Devuelve −1 si no se entiende.
static func leer_tiempo(texto_tiempo_: String) -> float:
	var t := texto_tiempo_.strip_edges().to_lower().replace(",", ".")
	var unidades := [["días", 86400.0], ["dias", 86400.0], ["día", 86400.0], ["dia", 86400.0], ["d", 86400.0],
		["min", 60.0], ["h", 3600.0], ["s", 1.0]]
	for par: Array in unidades:
		if t.ends_with(par[0]):
			var numero := t.trim_suffix(par[0]).strip_edges()
			return numero.to_float() * float(par[1]) if numero.is_valid_float() else -1.0
	return t.to_float() * 60.0 if t.is_valid_float() else -1.0


## Hoja técnica resumida del producto para el alumno (ayuda del nivel Medio): espesor, manos,
## oreo y ventana de repintado. Da los datos, no dice qué opción elegir.
static func hoja_tecnica(producto: FichaProducto) -> String:
	if producto == null:
		return ""
	var minimo := "%s µm" % String.num(producto.espesor_seco_min_um, 1).replace(".", ",").trim_suffix(",0")
	var maximo := "%s µm" % String.num(producto.espesor_seco_max_um, 1).replace(".", ",").trim_suffix(",0")
	var lineas := PackedStringArray([
		"HOJA TÉCNICA · %s" % producto.nombre.to_upper(),
		"Espesor seco: %s–%s en %d mano%s" % [minimo.trim_suffix(" µm"), maximo, producto.manos_recomendadas,
			"" if producto.manos_recomendadas == 1 else "s"],
		"Oreo entre manos: %s mínimo" % texto_tiempo(producto.tiempo_oreo_s),
		"Repintado: %s mínimo%s" % [texto_tiempo(producto.repintado_minimo_s()),
			(", %s máximo" % texto_tiempo(producto.tiempo_repintado_max_s)) if producto.tiempo_repintado_max_s > 0.0 else ", sin máximo"],
	])
	return "\n".join(lineas)
