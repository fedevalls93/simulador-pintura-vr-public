class_name IconosMenu
extends RefCounted
## Iconos propios del menú principal, dibujados con líneas (sin imágenes ni fuentes de
## iconos de terceros). Mismo trazo que el logotipo: grueso, esquinas redondeadas.

const PRACTICA := &"practica"
const PRACTICA_RAPIDA := &"practica_rapida"
const TUTORIAL := &"tutorial"
const REPETICION := &"repeticion"
const FERIA := &"feria"
const PROFESOR := &"profesor"
const AJUSTES := &"ajustes"
const SALIR := &"salir"
const VOLUMEN := &"volumen"
const MANO := &"mano"
const ESTATURA := &"estatura"


## Dibuja el icono "id" dentro de "caja" (en el CanvasItem "lienzo").
static func dibujar(lienzo: CanvasItem, id: StringName, caja: Rect2, color: Color, grosor: float = 3.0) -> void:
	var c := caja.get_center()
	var s := minf(caja.size.x, caja.size.y) / 2.0
	match id:
		PRACTICA:
			_pistola(lienzo, c, s, color, grosor)
		PRACTICA_RAPIDA:
			var rayo := PackedVector2Array([
				c + Vector2(0.15, -0.95) * s, c + Vector2(-0.5, 0.1) * s, c + Vector2(-0.02, 0.1) * s,
				c + Vector2(-0.18, 0.95) * s, c + Vector2(0.55, -0.15) * s, c + Vector2(0.06, -0.15) * s])
			_cerrado(lienzo, rayo, color, grosor)
		TUTORIAL:
			# Libro abierto con el lomo en el centro.
			for lado: float in [-1.0, 1.0]:
				var hoja := PackedVector2Array([
					c + Vector2(0.0, -0.55) * s, c + Vector2(0.85 * lado, -0.75) * s,
					c + Vector2(0.85 * lado, 0.6) * s, c + Vector2(0.0, 0.8) * s])
				_cerrado(lienzo, hoja, color, grosor)
				for k in 2:
					var y := -0.3 + k * 0.35
					lienzo.draw_line(c + Vector2(0.22 * lado, y) * s, c + Vector2(0.62 * lado, y - 0.08) * s, color, grosor * 0.7, true)
		REPETICION:
			lienzo.draw_arc(c, s * 0.82, deg_to_rad(-60.0), deg_to_rad(250.0), 28, color, grosor, true)
			var punta := c + Vector2(cos(deg_to_rad(-60.0)), sin(deg_to_rad(-60.0))) * s * 0.82
			lienzo.draw_colored_polygon(PackedVector2Array([
				punta + Vector2(0.28, 0.0) * s, punta + Vector2(-0.12, -0.3) * s, punta + Vector2(-0.18, 0.22) * s]), color)
			lienzo.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-0.22, -0.32) * s, c + Vector2(0.34, 0.0) * s, c + Vector2(-0.22, 0.32) * s]), color)
		FERIA:
			# Podio con tres escalones y una estrella encima: el visitante que gana la nota del día.
			_cerrado(lienzo, PackedVector2Array([
				c + Vector2(-0.95, 0.9) * s, c + Vector2(-0.95, 0.35) * s, c + Vector2(-0.32, 0.35) * s,
				c + Vector2(-0.32, 0.05) * s, c + Vector2(0.32, 0.05) * s, c + Vector2(0.32, 0.5) * s,
				c + Vector2(0.95, 0.5) * s, c + Vector2(0.95, 0.9) * s]), color, grosor)
			var estrella := PackedVector2Array()
			for k in 10:
				var angulo := -PI / 2.0 + TAU * k / 10.0
				var r := s * (0.5 if k % 2 == 0 else 0.22)
				estrella.append(c + Vector2(0.0, -0.45) * s + Vector2(cos(angulo), sin(angulo)) * r)
			_cerrado(lienzo, estrella, color, grosor * 0.8)
		PROFESOR:
			# Portapapeles con una gráfica.
			_cerrado(lienzo, _rectangulo(c + Vector2(-0.68, -0.72) * s, Vector2(1.36, 1.6) * s), color, grosor)
			_cerrado(lienzo, _rectangulo(c + Vector2(-0.3, -0.92) * s, Vector2(0.6, 0.32) * s), color, grosor)
			lienzo.draw_polyline(PackedVector2Array([
				c + Vector2(-0.42, 0.5) * s, c + Vector2(-0.12, 0.1) * s, c + Vector2(0.1, 0.3) * s,
				c + Vector2(0.42, -0.25) * s]), color, grosor, true)
		AJUSTES:
			var dientes := PackedVector2Array()
			for k in 16:
				var angulo := TAU * k / 16.0
				var r := s * (0.92 if k % 2 == 0 else 0.68)
				dientes.append(c + Vector2(cos(angulo), sin(angulo)) * r)
			_cerrado(lienzo, dientes, color, grosor)
			lienzo.draw_arc(c, s * 0.3, 0.0, TAU, 20, color, grosor, true)
		SALIR:
			lienzo.draw_arc(c, s * 0.78, deg_to_rad(-55.0), deg_to_rad(235.0), 26, color, grosor, true)
			lienzo.draw_line(c + Vector2(0.0, -0.98) * s, c + Vector2(0.0, -0.1) * s, color, grosor, true)
		VOLUMEN:
			_cerrado(lienzo, PackedVector2Array([
				c + Vector2(-0.85, -0.3) * s, c + Vector2(-0.45, -0.3) * s, c + Vector2(0.05, -0.75) * s,
				c + Vector2(0.05, 0.75) * s, c + Vector2(-0.45, 0.3) * s, c + Vector2(-0.85, 0.3) * s]), color, grosor)
			for k in 2:
				var r := s * (0.45 + k * 0.38)
				lienzo.draw_arc(c + Vector2(0.05, 0.0) * s, r, deg_to_rad(-45.0), deg_to_rad(45.0), 10, color, grosor, true)
		MANO:
			_pistola(lienzo, c, s * 0.9, color, grosor)
			lienzo.draw_arc(c + Vector2(0.0, 0.1) * s, s * 0.98, deg_to_rad(200.0), deg_to_rad(340.0), 14, color, grosor * 0.6, true)
		ESTATURA:
			lienzo.draw_line(c + Vector2(0.45, -0.95) * s, c + Vector2(0.45, 0.95) * s, color, grosor, true)
			for k in 5:
				var y := -0.95 + k * 0.475
				var largo := 0.35 if k % 2 == 0 else 0.2
				lienzo.draw_line(c + Vector2(0.45, y) * s, c + Vector2(0.45 - largo, y) * s, color, grosor * 0.8, true)
			lienzo.draw_circle(c + Vector2(-0.4, -0.62) * s, s * 0.2, color)
			lienzo.draw_line(c + Vector2(-0.4, -0.35) * s, c + Vector2(-0.4, 0.95) * s, color, grosor * 1.6, true)


static func _pistola(lienzo: CanvasItem, c: Vector2, s: float, color: Color, grosor: float) -> void:
	# Pistola de gravedad de perfil (como en el logotipo): cuerpo, boquilla, vaso y empuñadura.
	_cerrado(lienzo, _rectangulo(c + Vector2(-0.6, -0.2) * s, Vector2(0.95, 0.4) * s), color, grosor)
	lienzo.draw_colored_polygon(PackedVector2Array([
		c + Vector2(0.35, -0.12) * s, c + Vector2(0.62, -0.06) * s, c + Vector2(0.62, 0.06) * s, c + Vector2(0.35, 0.12) * s]), color)
	_cerrado(lienzo, PackedVector2Array([
		c + Vector2(-0.4, -0.2) * s, c + Vector2(-0.45, -0.75) * s, c + Vector2(-0.05, -0.75) * s, c + Vector2(-0.1, -0.2) * s]), color, grosor)
	_cerrado(lienzo, PackedVector2Array([
		c + Vector2(-0.55, 0.2) * s, c + Vector2(-0.62, 0.9) * s, c + Vector2(-0.32, 0.9) * s, c + Vector2(-0.28, 0.2) * s]), color, grosor)
	for k in 3:
		var angulo := deg_to_rad(-16.0 + 16.0 * k)
		lienzo.draw_line(c + Vector2(0.72, 0.0) * s, c + Vector2(0.72, 0.0) * s + Vector2(cos(angulo), sin(angulo)) * s * 0.3,
			color, grosor * 0.6, true)


static func _rectangulo(esquina: Vector2, tamano: Vector2) -> PackedVector2Array:
	return PackedVector2Array([esquina, esquina + Vector2(tamano.x, 0.0), esquina + tamano, esquina + Vector2(0.0, tamano.y)])


static func _cerrado(lienzo: CanvasItem, puntos: PackedVector2Array, color: Color, grosor: float) -> void:
	var cerrado := puntos.duplicate()
	cerrado.append(puntos[0])
	lienzo.draw_polyline(cerrado, color, grosor, true)
