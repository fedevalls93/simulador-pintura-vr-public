class_name LecturaEnVivo
extends RefCounted
## Lo que enseña el menú de mano mientras se pinta: espesor seco medio y cobertura,
## sacados de un mapa de espesor pequeño leído en vivo (EventBus.lectura_mapa_pedida),
## con los mismos umbrales que la evaluación ("sin cubrir" = por debajo de
## objetivo × fraccion_sin_cubrir de data/evaluacion/). Solo para mostrar: la nota la
## calcula evaluation/ con el mapa completo al terminar.

## {"espesor_seco_medio_um": float, "cobertura_pct": float}. Vacío si no hay datos.
static func calcular(mapa: MapaEspesor, pieza: FichaPieza, producto: FichaProducto,
		criterios: CriteriosEvaluacion) -> Dictionary:
	if mapa == null or pieza == null or producto == null or criterios == null:
		return {}
	var umbral_sin_cubrir: float = MetricasEspesor.umbrales(pieza, producto, criterios)["sin_cubrir"]
	var area_total := 0.0
	var area_cubierta := 0.0
	var volumen_seco := 0.0
	for i in mapa.num_texels():
		var area := mapa.area_m2[i]
		if area <= 0.0:
			continue
		var seco := mapa.espesor_seco_um(i)
		area_total += area
		volumen_seco += seco * area
		if seco >= umbral_sin_cubrir:
			area_cubierta += area
	if area_total <= 0.0:
		return {}
	return {
		"espesor_seco_medio_um": volumen_seco / area_total,
		"cobertura_pct": 100.0 * area_cubierta / area_total,
	}
