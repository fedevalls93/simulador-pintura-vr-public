class_name ResumenAhorro
extends RefCounted
## Lo que se ha ahorrado haciendo la práctica en el simulador en vez de en la cabina
## real: tiempo, pintura, dinero y COV (compuestos orgánicos volátiles que no se han
## emitido). Solo cálculo (se prueba en headless).
##
## Práctica real equivalente:
##   pintura = la gastada en el simulador, pero como mínimo lo que se mezcla para una
##             práctica (ParametrosAhorro.volumen_minimo_mezcla_ml: lo que sobra se tira),
##             más la mezcla tirada al pulsar «Empezar la mezcla de nuevo» en la mesa
##             (tirada_ml: en el taller también se tiraría; mismo precio y COV del producto)
##   coste   = pintura × precio del producto + disolvente de limpieza × su precio + consumibles
##   COV     = pintura × COV del producto + disolvente × COV del disolvente
##   tiempo  = preparación + lo que se ha pintado + limpieza
## Precio y COV de cada producto: data/productos/. El resto: data/ahorro/.


## Diccionario con: tiempo_pintando_s, tiempo_real_min, pintura_gastada_ml,
## pintura_real_ml, pintura_tirada_ml, disolvente_ml, coste_eur, cov_g, y los detalles coste_pintura_eur,
## coste_disolvente_eur, consumibles_eur, cov_pintura_g, cov_disolvente_g.
static func calcular(producto: FichaProducto, pintura_gastada_ml: float, tiempo_pintando_s: float,
		parametros: ParametrosAhorro, tirada_ml: float = 0.0) -> Dictionary:
	if parametros == null:
		parametros = ParametrosAhorro.new()
	var gastada := maxf(pintura_gastada_ml, 0.0)
	var tirada := maxf(tirada_ml, 0.0)
	var pintura_real_ml := maxf(gastada, parametros.volumen_minimo_mezcla_ml) + tirada
	var precio := producto.precio_eur_litro if producto != null else 0.0
	var cov := producto.cov_g_l if producto != null else 0.0
	var coste_pintura := pintura_real_ml / 1000.0 * precio
	var coste_disolvente := parametros.disolvente_limpieza_ml / 1000.0 * parametros.precio_disolvente_eur_litro
	var cov_pintura := pintura_real_ml / 1000.0 * cov
	var cov_disolvente := parametros.disolvente_limpieza_ml / 1000.0 * parametros.cov_disolvente_g_l
	return {
		"tiempo_pintando_s": maxf(tiempo_pintando_s, 0.0),
		"tiempo_real_min": parametros.minutos_preparacion + maxf(tiempo_pintando_s, 0.0) / 60.0 + parametros.minutos_limpieza,
		"pintura_gastada_ml": gastada,
		"pintura_real_ml": pintura_real_ml,
		"pintura_tirada_ml": tirada,
		"disolvente_ml": parametros.disolvente_limpieza_ml,
		"coste_pintura_eur": coste_pintura,
		"coste_disolvente_eur": coste_disolvente,
		"consumibles_eur": parametros.consumibles_eur,
		"coste_eur": coste_pintura + coste_disolvente + parametros.consumibles_eur,
		"cov_pintura_g": cov_pintura,
		"cov_disolvente_g": cov_disolvente,
		"cov_g": cov_pintura + cov_disolvente,
	}


## Suma de varios resúmenes (p. ej. todas las prácticas del historial).
static func sumar(resumenes: Array) -> Dictionary:
	var total := {"practicas": 0, "tiempo_real_min": 0.0, "pintura_real_ml": 0.0, "coste_eur": 0.0, "cov_g": 0.0}
	for r: Variant in resumenes:
		if not r is Dictionary:
			continue
		total["practicas"] = int(total["practicas"]) + 1
		for clave: String in ["tiempo_real_min", "pintura_real_ml", "coste_eur", "cov_g"]:
			total[clave] = float(total[clave]) + float((r as Dictionary).get(clave, 0.0))
	return total


## Una línea para el alumno: "Ahorrado: 27 min, 150 ml de pintura, 11,40 € y 136 g de COV".
static func texto(resumen: Dictionary) -> String:
	if resumen.is_empty():
		return ""
	return "Ahorrado frente a pintar de verdad: %s min, %s ml de pintura, %s € y %s g de COV%s" % [
		FormatoEs.num(float(resumen.get("tiempo_real_min", 0.0)), 0),
		FormatoEs.num(float(resumen.get("pintura_real_ml", 0.0)), 0),
		FormatoEs.num(float(resumen.get("coste_eur", 0.0)), 2),
		FormatoEs.num(float(resumen.get("cov_g", 0.0)), 0),
		texto_tirada(resumen)]


## « (tiraste 120 ml al reiniciar)» si se tiró mezcla al empezar de nuevo; vacío si no.
static func texto_tirada(resumen: Dictionary) -> String:
	var tirada := float(resumen.get("pintura_tirada_ml", 0.0))
	return " (tiraste %s ml al reiniciar)" % FormatoEs.num(tirada, 0) if tirada >= 0.5 else ""
