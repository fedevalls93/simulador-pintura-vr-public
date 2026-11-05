class_name LineaTiempoRepeticion
extends Control
## Barra de tiempo de la repetición: toda la práctica de izquierda a derecha, con
## los tramos en los que salía pintura, lo ya visto, la posición actual y los
## defectos numerados en el momento en que se produjeron. Pulsar o arrastrar
## (ratón o rayo del mando) salta a ese instante.

## El usuario ha pulsado o arrastrado hasta el instante t (s).
signal tiempo_elegido(tiempo_s: float)

const COLOR_FONDO := Color("0b0d0f")
const COLOR_PINTURA := Color("3a434b")
const COLOR_VISTO := Color(0.949, 0.718, 0.0196, 0.22)
## Defectos por exceso (descuelgue, exceso de espesor) y por falta (falta de espesor, sin cubrir).
const COLOR_EXCESO := Color("ef5350")
const COLOR_FALTA := Color("58a6ff")
const TIPOS_EXCESO := ["descuelgue", "exceso_espesor"]

var reproductor: ReproductorRepeticion = null
## Margen a izquierda y derecha para que los extremos y las marcas no se corten (px).
var margen_px: float = 14.0

var _arrastrando: bool = false


func _init(reproductor_: ReproductorRepeticion = null, alto: float = 64.0) -> void:
	reproductor = reproductor_
	custom_minimum_size = Vector2(0.0, alto)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


## Instante (s) que corresponde a una x de la barra.
func tiempo_en_x(x: float) -> float:
	if reproductor == null:
		return 0.0
	var ancho := maxf(size.x - 2.0 * margen_px, 1.0)
	var f := clampf((x - margen_px) / ancho, 0.0, 1.0)
	return lerpf(reproductor.inicio_s(), reproductor.fin_s(), f)


## x de la barra que corresponde al instante t.
func x_de_tiempo(t: float) -> float:
	if reproductor == null:
		return margen_px
	var duracion := reproductor.fin_s() - reproductor.inicio_s()
	var f := clampf((t - reproductor.inicio_s()) / duracion, 0.0, 1.0) if duracion > 0.0 else 0.0
	return margen_px + f * maxf(size.x - 2.0 * margen_px, 1.0)


func _gui_input(evento: InputEvent) -> void:
	if reproductor == null or not reproductor.esta_cargada():
		return
	var boton := evento as InputEventMouseButton
	if boton != null and boton.button_index == MOUSE_BUTTON_LEFT:
		_arrastrando = boton.pressed
		if boton.pressed:
			tiempo_elegido.emit(tiempo_en_x(boton.position.x))
		accept_event()
		return
	var movimiento := evento as InputEventMouseMotion
	if movimiento != null and _arrastrando and (movimiento.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		tiempo_elegido.emit(tiempo_en_x(movimiento.position.x))
		accept_event()


func _notification(que: int) -> void:
	if que == NOTIFICATION_MOUSE_EXIT:
		_arrastrando = false


func _draw() -> void:
	var alto := size.y
	var banda := Rect2(margen_px, alto * 0.38, maxf(size.x - 2.0 * margen_px, 1.0), alto * 0.34)
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_FONDO)
	if reproductor == null or not reproductor.esta_cargada():
		return
	var g := reproductor.grabacion
	# Tramos con el gatillo apretado (sale pintura).
	for tramo in g.tramos_gatillo():
		var x0 := x_de_tiempo(tramo.x)
		var x1 := maxf(x_de_tiempo(tramo.y), x0 + 1.0)
		draw_rect(Rect2(x0, banda.position.y, x1 - x0, banda.size.y), COLOR_PINTURA)
	# Lo ya visto.
	var x_actual := x_de_tiempo(reproductor.tiempo_s)
	draw_rect(Rect2(banda.position.x, banda.position.y, x_actual - banda.position.x, banda.size.y), COLOR_VISTO)
	# Defectos: triángulo con su número encima de la barra.
	var fuente := get_theme_default_font()
	var tamano_letra := maxi(int(alto * 0.28), 10)
	for k in g.marcas.size():
		var momento := g.momento_marca(k)
		if momento < 0.0:
			continue
		var x := x_de_tiempo(momento)
		var color := COLOR_EXCESO if TIPOS_EXCESO.has(str(g.marcas[k].get("tipo", ""))) else COLOR_FALTA
		var seleccionada := k == reproductor.marca_seleccionada
		var lado := alto * (0.2 if seleccionada else 0.15)
		draw_line(Vector2(x, banda.position.y), Vector2(x, banda.end.y), color, 3.0 if seleccionada else 2.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - lado * 0.7, banda.position.y - lado), Vector2(x + lado * 0.7, banda.position.y - lado),
			Vector2(x, banda.position.y)]), color)
		if fuente != null:
			var texto := str(k + 1)
			var ancho_texto := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano_letra).x
			draw_string(fuente, Vector2(x - ancho_texto * 0.5, banda.position.y - lado - 3.0), texto,
					HORIZONTAL_ALIGNMENT_LEFT, -1, tamano_letra, color)
	# Posición actual.
	draw_rect(Rect2(x_actual - 2.0, alto * 0.22, 4.0, alto * 0.66), TemaIndustrial.ACENTO)
	draw_circle(Vector2(x_actual, banda.get_center().y), alto * 0.12, TemaIndustrial.ACENTO)
