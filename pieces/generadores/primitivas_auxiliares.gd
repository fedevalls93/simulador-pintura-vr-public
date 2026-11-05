class_name PrimitivasAuxiliares
extends RefCounted
## Triángulos sueltos de formas sencillas para las mallas auxiliares de una pieza
## (herrajes de acero, papel de enmascarar). Cada función añade a `posiciones` y
## `normales` 3 vértices por triángulo, listos para ConstructorLamina.anadir_auxiliar().

const MATERIAL_PAPEL := preload("res://pieces/materiales/papel_enmascarar.tres")
const MATERIAL_ACERO := preload("res://pieces/materiales/acero_herraje.tres")


## Caja de `tamano` centrada en `centro`, con los ejes de `base` (sombreado plano).
static func caja(posiciones: PackedVector3Array, normales: PackedVector3Array, centro: Vector3,
		tamano: Vector3, base: Basis = Basis.IDENTITY) -> void:
	var medio := tamano * 0.5
	for eje in 3:
		for signo in [-1.0, 1.0]:
			var n: Vector3 = base[eje] * signo
			var a: Vector3 = base[(eje + 1) % 3] * medio[(eje + 1) % 3]
			var b: Vector3 = base[(eje + 2) % 3] * medio[(eje + 2) % 3]
			var c := centro + n * medio[eje]
			_quad(posiciones, normales, [c - a - b, c + a - b, c + a + b, c - a + b], n)


## Cilindro con tapas de eje `eje` (unitario), radio y largo, centrado en `centro`.
static func cilindro(posiciones: PackedVector3Array, normales: PackedVector3Array, centro: Vector3,
		eje: Vector3, radio: float, largo: float, segmentos: int = 16) -> void:
	var e := eje.normalized()
	var u := e.cross(Vector3.UP if absf(e.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized()
	var v := e.cross(u)
	var mitad := e * largo * 0.5
	for s in segmentos:
		var a0 := TAU * s / segmentos
		var a1 := TAU * (s + 1) / segmentos
		var r0 := u * cos(a0) + v * sin(a0)
		var r1 := u * cos(a1) + v * sin(a1)
		for p in [centro - mitad + r0 * radio, centro - mitad + r1 * radio, centro + mitad + r1 * radio]:
			posiciones.append(p)
		normales.append_array(PackedVector3Array([r0, r1, r1]))
		for p in [centro - mitad + r0 * radio, centro + mitad + r1 * radio, centro + mitad + r0 * radio]:
			posiciones.append(p)
		normales.append_array(PackedVector3Array([r0, r1, r0]))
		for lado in [-1.0, 1.0]:
			var tapa: Vector3 = centro + mitad * lado
			for p in [tapa, tapa + r0 * radio, tapa + r1 * radio]:
				posiciones.append(p)
				normales.append(e * lado)


## Placa de grosor `grosor` (a lo largo de X, centrada en x) con la forma de un
## polígono convexo del plano (z, y) — Vector2.x = z, Vector2.y = y —. Sirve para
## los útiles de montaje con la forma interior de una pieza (costillas).
static func placa_seccion(posiciones: PackedVector3Array, normales: PackedVector3Array,
		contorno: PackedVector2Array, x: float, grosor: float) -> void:
	var centro := Vector2.ZERO
	for p in contorno:
		centro += p / contorno.size()
	var n := contorno.size()
	for k in n:
		var a := contorno[k]
		var b := contorno[(k + 1) % n]
		for lado in [-1.0, 1.0]:
			var xc: float = x + grosor * 0.5 * lado
			posiciones.append_array(PackedVector3Array([Vector3(xc, centro.y, centro.x),
				Vector3(xc, a.y, a.x), Vector3(xc, b.y, b.x)]))
			for _v in 3:
				normales.append(Vector3.RIGHT * lado)
		var tangente := (b - a).normalized()
		var fuera := Vector2(-tangente.y, tangente.x)
		if fuera.dot((a + b) * 0.5 - centro) < 0.0:
			fuera = -fuera
		var normal := Vector3(0.0, fuera.y, fuera.x)
		var x0 := x - grosor * 0.5
		var x1 := x + grosor * 0.5
		_quad(posiciones, normales, [Vector3(x0, a.y, a.x), Vector3(x0, b.y, b.x),
			Vector3(x1, b.y, b.x), Vector3(x1, a.y, a.x)], normal)


## Abanico desde un centro hasta un contorno cerrado (polígono convexo), con una
## normal por punto (superficies curvas suaves, como el papel de una ventanilla).
static func abanico(posiciones: PackedVector3Array, normales: PackedVector3Array, centro: Vector3,
		normal_centro: Vector3, contorno: PackedVector3Array, normales_contorno: PackedVector3Array) -> void:
	var n := contorno.size()
	for k in n:
		var k2 := (k + 1) % n
		posiciones.append_array(PackedVector3Array([centro, contorno[k], contorno[k2]]))
		normales.append_array(PackedVector3Array([normal_centro, normales_contorno[k], normales_contorno[k2]]))


static func _quad(posiciones: PackedVector3Array, normales: PackedVector3Array, puntos: Array, normal: Vector3) -> void:
	for k in [0, 1, 2, 0, 2, 3]:
		posiciones.append(puntos[k])
		normales.append(normal)
