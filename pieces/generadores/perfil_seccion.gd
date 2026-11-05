class_name PerfilSeccion
extends RefCounted
## Sección 2D de una pieza que se extruye a lo largo de X: borde de ataque,
## superficie de mando, compuerta de tren, sección de fuselaje.
##
## Los puntos están en el plano (z, y) — Vector2.x = z (hacia el alumno),
## Vector2.y = y (hacia arriba) — y se recorren en el sentido en que crece V
## (de arriba abajo por la cara que ve el alumno). La normal exterior es la
## tangente girada 90°: (−tangente.y, tangente.x).
##
## Una extrusión es una superficie desarrollable: con U = posición a lo largo de X
## y V = longitud de arco de la sección, la densidad de texel es exacta.
## Las esquinas deben ir redondeadas (radio de plegado): en un vértice la normal
## es la media de los dos tramos.

## Dos puntos más cerca que esto se consideran el mismo (m). Vector2 guarda los
## números con 32 bits: un mismo punto calculado de dos formas puede diferir en 1e-8 m.
const DISTANCIA_MINIMA_M := 1e-6

## Puntos de la sección (z, y), sin repetir el primero al final si es cerrada.
var puntos := PackedVector2Array()
## Longitud de arco desde el primer punto hasta cada punto (m).
var arcos := PackedFloat64Array()
## Tangente unitaria (sentido en que crece el arco) y normal exterior en cada punto.
var tangentes := PackedVector2Array()
var normales := PackedVector2Array()
## La sección es un lazo cerrado (el último punto se une con el primero).
var cerrada: bool = false
## Longitud total (incluye el tramo de cierre si es cerrada).
var longitud: float = 0.0


## Añade un punto (se ignora si repite el último).
func anadir(punto: Vector2) -> void:
	if puntos.is_empty() or puntos[puntos.size() - 1].distance_to(punto) > DISTANCIA_MINIMA_M:
		puntos.append(punto)


## Añade un arco de circunferencia (centro, radio) desde el ángulo `desde` hasta
## `hasta` (radianes, en el plano (z, y)), con un paso máximo de longitud y de ángulo.
func anadir_arco(centro: Vector2, radio: float, desde: float, hasta: float,
		paso_m: float, paso_angular: float = PI / 30.0) -> void:
	var paso := minf(paso_angular, paso_m / maxf(radio, 1e-6))
	for angulo in ConstructorRejilla.repartir(desde, hasta, paso):
		anadir(centro + Vector2(cos(angulo), sin(angulo)) * radio)


## Añade un tramo recto hasta `hasta` con un paso máximo.
func anadir_recta(hasta: Vector2, paso_m: float) -> void:
	if puntos.is_empty():
		anadir(hasta)
		return
	var desde := puntos[puntos.size() - 1]
	for f in ConstructorRejilla.repartir(0.0, 1.0, paso_m / maxf(desde.distance_to(hasta), 1e-9)):
		anadir(desde.lerp(hasta, f))


## Calcula arcos, tangentes y normales. Llamar después de añadir los puntos.
func preparar(es_cerrada: bool = false) -> void:
	cerrada = es_cerrada
	if cerrada and puntos.size() > 1 and puntos[0].distance_to(puntos[puntos.size() - 1]) < DISTANCIA_MINIMA_M:
		puntos.remove_at(puntos.size() - 1)
	var n := puntos.size()
	arcos = PackedFloat64Array()
	arcos.resize(n)
	for k in range(1, n):
		arcos[k] = arcos[k - 1] + puntos[k].distance_to(puntos[k - 1])
	longitud = arcos[n - 1] + (puntos[0].distance_to(puntos[n - 1]) if cerrada else 0.0)
	tangentes = PackedVector2Array()
	normales = PackedVector2Array()
	for k in n:
		var antes := puntos[(k - 1 + n) % n] if (cerrada or k > 0) else puntos[k]
		var despues := puntos[(k + 1) % n] if (cerrada or k < n - 1) else puntos[k]
		var tangente := (despues - antes).normalized()
		tangentes.append(tangente)
		normales.append(Vector2(-tangente.y, tangente.x))


func numero() -> int:
	return puntos.size()


## Índice del punto cuyo arco es el más cercano a t (m).
func indice_en_arco(t: float) -> int:
	var mejor := 0
	for k in puntos.size():
		if absf(arcos[k] - t) < absf(arcos[mejor] - t):
			mejor = k
	return mejor


## Punto, normal y tangente interpolados a una longitud de arco t (m).
func marco_en(t: float) -> Dictionary:
	var n := puntos.size()
	var t_lim := fposmod(t, longitud) if cerrada else clampf(t, 0.0, arcos[n - 1])
	var k := 0
	while k < n - 1 and arcos[k + 1] < t_lim:
		k += 1
	var k2 := (k + 1) % n
	var fin := arcos[k + 1] if k < n - 1 else longitud
	var f := clampf((t_lim - arcos[k]) / maxf(fin - arcos[k], 1e-12), 0.0, 1.0)
	return {
		"punto": puntos[k].lerp(puntos[k2], f),
		"normal": normales[k].lerp(normales[k2], f).normalized(),
		"tangente": tangentes[k].lerp(tangentes[k2], f).normalized(),
	}


## Caja de la sección en el plano (z, y): x = z, y = y.
func caja() -> Rect2:
	var rect := Rect2(puntos[0], Vector2.ZERO)
	for p in puntos:
		rect = rect.expand(p)
	return rect


## Contorno de la cara interior (cada punto desplazado `retranqueo` m hacia dentro),
## recortado para quedarse con z ≥ z_minimo. Es el perfil del útil de montaje
## (costilla) con el que el caballete sujeta una pieza curva por dentro. El último
## punto se une con el primero (sección abierta: el corte o la abertura de atrás).
func contorno_interior(retranqueo: float, z_minimo: float = -INF) -> PackedVector2Array:
	var interior := PackedVector2Array()
	for k in puntos.size():
		interior.append(puntos[k] - normales[k] * retranqueo)
	var resultado := PackedVector2Array()
	for k in interior.size():
		var a := interior[k]
		if a.x >= z_minimo:
			resultado.append(a)
		if k + 1 < interior.size():
			var b := interior[k + 1]
			if (a.x >= z_minimo) != (b.x >= z_minimo):
				resultado.append(a.lerp(b, (z_minimo - a.x) / (b.x - a.x)))
	return resultado


## Punto 3D de la extrusión a la posición x (m).
static func punto_3d(x: float, p: Vector2) -> Vector3:
	return Vector3(x, p.y, p.x)


## Dirección 3D de un vector de la sección (normal o tangente).
static func vector_3d(v: Vector2) -> Vector3:
	return Vector3(0.0, v.y, v.x)


## Añade a la lámina la rejilla de la extrusión: columnas = xs, filas = puntos
## de la sección (índice = primero + fila * columnas + columna).
## uv_de(s, t) -> Vector2, con s = xs[i] − xs[0] y t = arco del punto.
## Devuelve el índice del primer vértice.
func extruir(lamina: ConstructorLamina, xs: PackedFloat64Array, uv_de: Callable) -> int:
	var primero := lamina.num_vertices()
	for j in puntos.size():
		var normal := vector_3d(normales[j])
		for x in xs:
			lamina.anadir_vertice(punto_3d(x, puntos[j]), normal, uv_de.call(x - xs[0], arcos[j]))
	return primero
