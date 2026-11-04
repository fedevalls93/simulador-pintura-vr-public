class_name GraficaDistancia
extends Control
## Gráfica de la distancia boquilla–pieza de los últimos segundos, con las bandas
## óptima (verde) y aceptable (ámbar) de los criterios de evaluación.

var monitor: MonitorEnVivo = null


func _init() -> void:
	custom_minimum_size = Vector2(0.0, 120.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, Color("0b0d0f"))
	if monitor == null or monitor.criterios == null:
		return
	var c := monitor.criterios
	var maximo := c.distancia_aceptable_max_m * 1.6
	var y_de := func(d: float) -> float: return size.y * (1.0 - clampf(d / maximo, 0.0, 1.0))
	var aceptable := Rect2(0.0, y_de.call(c.distancia_aceptable_max_m), size.x,
		y_de.call(c.distancia_aceptable_min_m) - y_de.call(c.distancia_aceptable_max_m))
	draw_rect(aceptable, Color(TemaIndustrial.AVISO, 0.14))
	var optima := Rect2(0.0, y_de.call(c.distancia_optima_max_m), size.x,
		y_de.call(c.distancia_optima_min_m) - y_de.call(c.distancia_optima_max_m))
	draw_rect(optima, Color(TemaIndustrial.BIEN, 0.22))
	var fuente := TemaIndustrial.fuente_condensada()
	for d: float in [c.distancia_optima_min_m, c.distancia_optima_max_m]:
		draw_string(fuente, Vector2(6.0, y_de.call(d) - 3.0), FormatoUI.centimetros(d, 0),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, TemaIndustrial.TEXTO_SECUNDARIO)
	var puntos := monitor.historia_distancia
	if puntos.size() < 2:
		return
	var fin := puntos[puntos.size() - 1].x
	var linea := PackedVector2Array()
	for p in puntos:
		var x := size.x * (1.0 - (fin - p.x) / MonitorEnVivo.VENTANA_GRAFICA_S)
		linea.append(Vector2(x, y_de.call(p.y)))
	draw_polyline(linea, TemaIndustrial.TEXTO, 2.0, true)
