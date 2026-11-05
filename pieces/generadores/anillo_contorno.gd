class_name AnilloContorno
extends RefCounted
## Une un lazo cerrado de vértices de la lámina con un rectángulo de esquinas
## redondeadas, trabajando en coordenadas desarrolladas (s, t) de la chapa.
##
## Sirve para dos cosas:
##   - un hueco redondeado (ventanilla): el lazo es el borde de un hueco
##     rectangular de la rejilla y el rectángulo redondeado queda dentro;
##   - un contorno redondeado (puerta con esquinas redondas): el lazo es el borde
##     de la rejilla y el rectángulo redondeado queda fuera.
##
## Cada vértice del lazo se une con el punto del contorno que está en la misma
## semirrecta desde el centro, con `anillos` vueltas intermedias. En una chapa
## plana o desarrollable (cilindro) la posición sale de (s, t) sin deformar, así
## que las UV de estos triángulos tienen la misma densidad de texel que la rejilla.


## Distancia con signo de un punto al rectángulo redondeado (negativa dentro).
static func distancia(p: Vector2, centro: Vector2, semiejes: Vector2, radio: float) -> float:
	var q := (p - centro).abs() - semiejes + Vector2(radio, radio)
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - radio


## Punto del contorno del rectángulo redondeado en la semirrecta que sale del
## centro hacia `direccion`.
static func punto_en_contorno(centro: Vector2, semiejes: Vector2, radio: float, direccion: Vector2) -> Vector2:
	var d := direccion.normalized()
	var dentro := 0.0
	var fuera := semiejes.length() + radio + 1.0
	for _paso in 50:
		var medio := (dentro + fuera) * 0.5
		if distancia(centro + d * medio, centro, semiejes, radio) < 0.0:
			dentro = medio
		else:
			fuera = medio
	return centro + d * (dentro + fuera) * 0.5


## Área del rectángulo redondeado (m²).
static func area(semiejes: Vector2, radio: float) -> float:
	return 4.0 * semiejes.x * semiejes.y - (4.0 - PI) * radio * radio


## Puntos del contorno (en sentido horario en (s, t)) con una separación máxima.
static func contorno(centro: Vector2, semiejes: Vector2, radio: float, paso_m: float) -> PackedVector2Array:
	var puntos := PackedVector2Array()
	var interior := semiejes - Vector2(radio, radio)
	# Esquinas en orden: arriba-derecha, abajo-derecha, abajo-izquierda, arriba-izquierda
	# (t crece hacia abajo, así que "arriba" es t menor).
	var esquinas := [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]
	var angulo_inicio := [-PI * 0.5, 0.0, PI * 0.5, PI]
	for k in 4:
		var c: Vector2 = centro + interior * (esquinas[k] as Vector2)
		var desde: float = angulo_inicio[k]
		for angulo in ConstructorRejilla.repartir(desde, desde + PI * 0.5, paso_m / maxf(radio, 1e-6)):
			var p := c + Vector2(cos(angulo), sin(angulo)) * radio
			if puntos.is_empty() or puntos[puntos.size() - 1].distance_to(p) > PerfilSeccion.DISTANCIA_MINIMA_M:
				puntos.append(p)
		var siguiente: Vector2 = centro + interior * (esquinas[(k + 1) % 4] as Vector2)
		var fin_arco := c + Vector2(cos(desde + PI * 0.5), sin(desde + PI * 0.5)) * radio
		var inicio_siguiente := siguiente + Vector2(cos(desde + PI * 0.5), sin(desde + PI * 0.5)) * radio
		var largo := fin_arco.distance_to(inicio_siguiente)
		if largo > PerfilSeccion.DISTANCIA_MINIMA_M:
			var tramos := ConstructorRejilla.repartir(0.0, 1.0, paso_m / largo)
			for f in tramos.slice(1, tramos.size() - 1):
				puntos.append(fin_arco.lerp(inicio_siguiente, f))
	if puntos[0].distance_to(puntos[puntos.size() - 1]) < PerfilSeccion.DISTANCIA_MINIMA_M:
		puntos.remove_at(puntos.size() - 1)
	return puntos


## Índices (y coordenadas (s, t)) del borde del rectángulo de rejilla formado por
## las columnas i0..i1 y las filas j0..j1, en sentido horario en (s, t):
## arriba de izquierda a derecha, bajando por la derecha, abajo de derecha a
## izquierda y subiendo por la izquierda.
static func lazo_rejilla(primero: int, columnas: int, valores_s: PackedFloat64Array,
		valores_t: PackedFloat64Array, i0: int, i1: int, j0: int, j1: int) -> Dictionary:
	var recorrido: Array[Vector2i] = []
	for i in range(i0, i1):
		recorrido.append(Vector2i(i, j0))
	for j in range(j0, j1):
		recorrido.append(Vector2i(i1, j))
	for i in range(i1, i0, -1):
		recorrido.append(Vector2i(i, j1))
	for j in range(j1, j0, -1):
		recorrido.append(Vector2i(i0, j))
	var indices := PackedInt32Array()
	var st := PackedVector2Array()
	for celda in recorrido:
		indices.append(primero + celda.y * columnas + celda.x)
		st.append(Vector2(valores_s[celda.x], valores_t[celda.y]))
	return {"indices": indices, "st": st}


## Une el lazo con el contorno redondeado añadiendo `anillos` vueltas de vértices.
## punto_de(s, t) -> [posición, normal exterior]; uv_de(s, t) -> Vector2.
## Devuelve los índices de los vértices del contorno (en el orden del lazo).
static func unir(lamina: ConstructorLamina, lazo: PackedInt32Array, lazo_st: PackedVector2Array,
		centro: Vector2, semiejes: Vector2, radio: float, anillos: int,
		punto_de: Callable, uv_de: Callable, pintable: bool = true) -> PackedInt32Array:
	var n := lazo.size()
	var destino := PackedVector2Array()
	for k in n:
		destino.append(punto_en_contorno(centro, semiejes, radio, lazo_st[k] - centro))
	var anterior := lazo
	for m in range(1, anillos + 1):
		var f := float(m) / anillos
		var actual := PackedInt32Array()
		for k in n:
			var st := lazo_st[k].lerp(destino[k], f)
			var datos: Array = punto_de.call(st.x, st.y)
			actual.append(lamina.anadir_vertice(datos[0], datos[1], uv_de.call(st.x, st.y)))
		for k in n:
			var k2 := (k + 1) % n
			lamina.anadir_triangulo(anterior[k], anterior[k2], actual[k2], pintable)
			lamina.anadir_triangulo(anterior[k], actual[k2], actual[k], pintable)
		anterior = actual
	return anterior
