class_name Manometro
extends Control
## Esfera de manómetro (bar) con aguja que gira, como el de la entrada de aire de la
## pistola. Marca en verde el rango del producto (si se sabe) o la zona de la presión
## recomendada. Solo dibuja: el valor lo ponen el menú de mano y la preparación del equipo.

## Ángulo de la escala (grados, desde la vertical): de −ANGULO a +ANGULO.
const ANGULO_ESCALA := 135.0

var minimo_bar: float = 0.0
var maximo_bar: float = 4.0
var recomendada_bar: float = 2.0
## Rango de presión de la hoja técnica del producto (0 = no se sabe: se marca ±10 % del
## rango alrededor de la recomendada).
var minimo_producto_bar: float = 0.0:
	set(v):
		minimo_producto_bar = v
		queue_redraw()
var maximo_producto_bar: float = 0.0:
	set(v):
		maximo_producto_bar = v
		queue_redraw()
var valor_bar: float = 2.0:
	set(v):
		valor_bar = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(170.0, 170.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Ángulo de la aguja (grados desde la vertical, + a la derecha) para una presión.
func angulo_para(presion_bar: float) -> float:
	if maximo_bar <= minimo_bar:
		return 0.0
	var t := clampf((presion_bar - minimo_bar) / (maximo_bar - minimo_bar), 0.0, 1.0)
	return lerpf(-ANGULO_ESCALA, ANGULO_ESCALA, t)


func _draw() -> void:
	var centro := size * 0.5
	var radio := minf(size.x, size.y) * 0.5 - 4.0
	draw_circle(centro, radio, TemaIndustrial.SUPERFICIE_ALTA)
	draw_arc(centro, radio, 0.0, TAU, 64, TemaIndustrial.LINEA, 4.0, true)
	# En verde, el rango del producto o, si no se sabe, ±10 % del rango alrededor de la recomendada.
	if maximo_producto_bar > minimo_producto_bar:
		_arco_valores(centro, radio - 12.0, minimo_producto_bar, maximo_producto_bar, TemaIndustrial.BIEN, 8.0)
	else:
		var margen := (maximo_bar - minimo_bar) * 0.1
		_arco_valores(centro, radio - 12.0, recomendada_bar - margen, recomendada_bar + margen, TemaIndustrial.BIEN, 8.0)
	# Rayas cada 0,5 bar; más largas en los enteros.
	var paso := 0.5
	var p := ceilf(minimo_bar / paso) * paso
	while p <= maximo_bar + 0.0001:
		var direccion := _direccion(angulo_para(p))
		var largo := 18.0 if is_equal_approx(fmod(p, 1.0), 0.0) else 9.0
		draw_line(centro + direccion * (radio - 4.0), centro + direccion * (radio - 4.0 - largo),
				TemaIndustrial.TEXTO_SECUNDARIO, 3.0, true)
		p += paso
	# Aguja.
	var punta := centro + _direccion(angulo_para(valor_bar)) * (radio - 22.0)
	draw_line(centro, punta, TemaIndustrial.ACENTO, 6.0, true)
	draw_circle(centro, 11.0, TemaIndustrial.ACENTO)


func _arco_valores(centro: Vector2, radio: float, desde_bar: float, hasta_bar: float, color: Color, grosor: float) -> void:
	# En Control, el ángulo 0 es a la derecha y crece en sentido horario; la escala se
	# mide desde la vertical (arriba = −90°).
	var a := deg_to_rad(angulo_para(desde_bar) - 90.0)
	var b := deg_to_rad(angulo_para(hasta_bar) - 90.0)
	draw_arc(centro, radio, a, b, 24, color, grosor, true)


static func _direccion(grados: float) -> Vector2:
	var r := deg_to_rad(grados)
	return Vector2(sin(r), -cos(r))
