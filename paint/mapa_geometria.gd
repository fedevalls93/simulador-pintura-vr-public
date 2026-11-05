class_name MapaGeometria
extends RefCounted
## Geometría de la pieza "horneada" en espacio UV.
##
## Para cada texel del mapa de espesor guarda el punto de la pieza (coordenadas
## globales, m), su normal y el área de superficie que representa (m²). Así el
## shader de depósito trabaja texel a texel sin volver a mirar la malla.
##
## Se calcula rasterizando los triángulos de la malla en espacio UV (CPU). La pieza
## no debe moverse durante la práctica. Normalmente lo hace HorneadoPieza en otro
## hilo en cuanto se monta la pieza: extraer_superficies() en el hilo principal (lo
## único que toca la malla) y hornear_superficies() en el otro hilo (solo datos).
## Una vez horneada no se modifica: varias superficies pueden compartirla.
##
## Texels de relleno: alrededor de cada isla UV se añaden `margen` texels con la
## posición extrapolada sobre el plano del triángulo más cercano. Reciben pintura
## (para que el filtrado de la textura no muestre costuras) pero tienen área 0:
## no cuentan en el volumen depositado ni en la evaluación.

var ancho: int = 0
var alto: int = 0
## 4 floats por texel: posición global (x, y, z) y área (m²; 0 = relleno o vacío).
var posicion_area := PackedFloat32Array()
## 4 floats por texel: normal global (x, y, z) y 1 si el texel tiene geometría, 0 si está vacío.
var normal_valido := PackedFloat32Array()
## Superficies de la malla con UV pintables (las que tienen triángulos con área en UV).
## Las de UV negativas o degeneradas (trasera y cantos de pieces/) no están.
var superficies_pintables := PackedInt32Array()

## Resúmenes ya calculados (lado medio, centro, normal media, caja): cada uno
## recorre todo el mapa, así que se calcula una vez. Se vacía al hornear.
var _resumenes: Dictionary = {}


## Rasteriza todas las superficies de la malla. Devuelve false si no hay nada que pintar.
## Lo mismo que hornear_superficies(extraer_superficies(malla), …), todo en este hilo.
func hornear(malla: Mesh, transformacion: Transform3D, ancho_: int, alto_: int,
		canal_uv: int, margen: int) -> bool:
	if malla == null:
		_reservar(ancho_, alto_)
		return false
	return hornear_superficies(extraer_superficies(malla), transformacion, ancho_, alto_, canal_uv, margen)


## Arrays de cada superficie de la malla (los de Mesh.surface_get_arrays), o un array
## vacío para las que no son de triángulos. Toca la malla (y el servidor de render):
## solo en el hilo principal.
static func extraer_superficies(malla: Mesh) -> Array:
	var superficies := []
	if malla == null:
		return superficies
	for superficie in malla.get_surface_count():
		if malla is ArrayMesh and (malla as ArrayMesh).surface_get_primitive_type(superficie) != Mesh.PRIMITIVE_TRIANGLES:
			superficies.append([])
		elif malla is PrimitiveMesh:
			# Las mallas primitivas guardan sus datos en el servidor de render, que en
			# headless no los devuelve; get_mesh_arrays() los genera en CPU.
			superficies.append((malla as PrimitiveMesh).get_mesh_arrays())
		else:
			superficies.append(malla.surface_get_arrays(superficie))
	return superficies


## Rasteriza las superficies que dio extraer_superficies(). Solo trabaja con datos:
## se puede llamar desde otro hilo. avisar = false: sin push_error si no hay nada
## que pintar (lo avisa quien vuelva a intentarlo en el hilo principal).
func hornear_superficies(superficies: Array, transformacion: Transform3D, ancho_: int, alto_: int,
		canal_uv: int, margen: int, avisar: bool = true) -> bool:
	_reservar(ancho_, alto_)
	if ancho <= 0 or alto <= 0:
		return false
	var n := ancho * alto
	var base_normal := transformacion.basis.inverse().transposed()
	var triangulos: Array[Dictionary] = []
	superficies_pintables = PackedInt32Array()
	for superficie in superficies.size():
		var de_superficie := _triangulos_de(superficies[superficie], transformacion, base_normal, canal_uv)
		if de_superficie.any(_tiene_area_uv):
			superficies_pintables.append(superficie)
			triangulos.append_array(de_superficie)
	if triangulos.is_empty():
		if avisar:
			push_error("MapaGeometria: la malla no tiene triángulos con coordenadas UV.")
		return false
	for tri in triangulos:
		_rasterizar(tri, 0.0, true)
	if margen > 0:
		var distancia_relleno := PackedFloat32Array()
		distancia_relleno.resize(n)
		distancia_relleno.fill(INF)
		for tri in triangulos:
			_rasterizar(tri, float(margen), false, distancia_relleno)
	return area_total_m2() > 0.0


## Calcula ya los resúmenes que usan los motores y la niebla al preparar la pieza
## (lado_medio_m, centro_m, normal_media, caja_m), para que no cuesten en el hilo
## principal. Lo llama HorneadoPieza en su hilo, tras hornear.
func precalcular_resumenes() -> void:
	lado_medio_m()
	centro_m()
	normal_media()
	caja_m()


func indice(x: int, y: int) -> int:
	return y * ancho + x


func tiene_geometria(i: int) -> bool:
	return normal_valido[i * 4 + 3] > 0.5


func area_m2(i: int) -> float:
	return posicion_area[i * 4 + 3]


func posicion(i: int) -> Vector3:
	return Vector3(posicion_area[i * 4], posicion_area[i * 4 + 1], posicion_area[i * 4 + 2])


func normal(i: int) -> Vector3:
	return Vector3(normal_valido[i * 4], normal_valido[i * 4 + 1], normal_valido[i * 4 + 2])


## Área total de la pieza representada en el mapa (m²).
func area_total_m2() -> float:
	var total := 0.0
	for i in ancho * alto:
		total += posicion_area[i * 4 + 3]
	return total


## Lado medio (m) de los texels con área: √(área total / número de texels con área).
func lado_medio_m() -> float:
	if _resumenes.has(&"lado_medio"):
		return _resumenes[&"lado_medio"]
	var total := 0.0
	var cuenta := 0
	for i in ancho * alto:
		var a := posicion_area[i * 4 + 3]
		if a > 0.0:
			total += a
			cuenta += 1
	var lado := sqrt(total / cuenta) if cuenta > 0 else 0.0
	_resumenes[&"lado_medio"] = lado
	return lado


## Centro de la pieza (m): media de los puntos de los texels ponderada por su área.
func centro_m() -> Vector3:
	if _resumenes.has(&"centro"):
		return _resumenes[&"centro"]
	var suma := Vector3.ZERO
	var total := 0.0
	for i in ancho * alto:
		var a := posicion_area[i * 4 + 3]
		if a > 0.0:
			suma += posicion(i) * a
			total += a
	var centro := suma / total if total > 0.0 else Vector3.ZERO
	_resumenes[&"centro"] = centro
	return centro


## Normal media de la cara pintable (unitaria): hacia dónde "mira" la pieza.
func normal_media() -> Vector3:
	if _resumenes.has(&"normal_media"):
		return _resumenes[&"normal_media"]
	var suma := Vector3.ZERO
	for i in ancho * alto:
		var a := posicion_area[i * 4 + 3]
		if a > 0.0:
			suma += normal(i) * a
	var media := suma.normalized() if suma.length_squared() > 0.0 else Vector3.BACK
	_resumenes[&"normal_media"] = media
	return media


## Caja envolvente (m) de los puntos de la pieza.
func caja_m() -> AABB:
	if _resumenes.has(&"caja"):
		return _resumenes[&"caja"]
	var caja := AABB()
	var primera := true
	for i in ancho * alto:
		if posicion_area[i * 4 + 3] <= 0.0:
			continue
		if primera:
			caja = AABB(posicion(i), Vector3.ZERO)
			primera = false
		else:
			caja = caja.expand(posicion(i))
	_resumenes[&"caja"] = caja
	return caja


## Áreas por texel (m²) como array plano.
func areas() -> PackedFloat32Array:
	var resultado := PackedFloat32Array()
	resultado.resize(ancho * alto)
	for i in ancho * alto:
		resultado[i] = posicion_area[i * 4 + 3]
	return resultado


## Vector de posición entre texels vecinos (m por texel) en la dirección (dx, dy),
## con diferencias centradas si se puede. Lo usan los descuelgues para saber hacia
## dónde es "abajo" en el mapa UV. Misma lógica que derivada() en shaders/descuelgue.glsl.
func derivada(x: int, y: int, dx: int, dy: int) -> Vector3:
	var hay_mas := _valido_en(x + dx, y + dy)
	var hay_menos := _valido_en(x - dx, y - dy)
	if hay_mas and hay_menos:
		return (posicion(indice(x + dx, y + dy)) - posicion(indice(x - dx, y - dy))) * 0.5
	if hay_mas:
		return posicion(indice(x + dx, y + dy)) - posicion(indice(x, y))
	if hay_menos:
		return posicion(indice(x, y)) - posicion(indice(x - dx, y - dy))
	return Vector3.ZERO


func _reservar(ancho_: int, alto_: int) -> void:
	ancho = ancho_
	alto = alto_
	var n := ancho * alto
	posicion_area = PackedFloat32Array()
	posicion_area.resize(n * 4)
	normal_valido = PackedFloat32Array()
	normal_valido.resize(n * 4)
	_resumenes = {}


func _valido_en(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < ancho and y < alto and tiene_geometria(indice(x, y))


func _triangulos_de(arrays: Array, transformacion: Transform3D, base_normal: Basis,
		canal_uv: int) -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	if arrays.is_empty():
		return resultado
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uvs_variant: Variant = arrays[Mesh.ARRAY_TEX_UV2 if canal_uv == 1 else Mesh.ARRAY_TEX_UV]
	if uvs_variant == null:
		return resultado
	var uvs: PackedVector2Array = uvs_variant
	if uvs.size() != vertices.size():
		return resultado
	var indices: PackedInt32Array
	if arrays[Mesh.ARRAY_INDEX] != null:
		indices = arrays[Mesh.ARRAY_INDEX]
	else:
		indices = PackedInt32Array(range(vertices.size()))
	var escala := Vector2(ancho, alto)
	for t in range(0, indices.size() - 2, 3):
		var ia := indices[t]
		var ib := indices[t + 1]
		var ic := indices[t + 2]
		var pa := transformacion * vertices[ia]
		var pb := transformacion * vertices[ib]
		var pc := transformacion * vertices[ic]
		var na: Vector3
		var nb: Vector3
		var nc: Vector3
		if normales.size() == vertices.size():
			na = (base_normal * normales[ia]).normalized()
			nb = (base_normal * normales[ib]).normalized()
			nc = (base_normal * normales[ic]).normalized()
		else:
			# Godot: caras delanteras en sentido horario -> normal = (c - a) × (b - a).
			na = (pc - pa).cross(pb - pa).normalized()
			nb = na
			nc = na
		resultado.append({
			"t": [uvs[ia] * escala, uvs[ib] * escala, uvs[ic] * escala],
			"p": [pa, pb, pc],
			"n": [na, nb, nc],
		})
	return resultado


func _tiene_area_uv(tri: Dictionary) -> bool:
	var t0: Vector2 = tri["t"][0]
	return absf((tri["t"][1] - t0).cross(tri["t"][2] - t0)) >= 1e-12


## Rellena los texels de un triángulo.
## interior = true: texels cuyo centro cae dentro (con área).
## interior = false: texels vacíos a menos de `margen` texels (relleno, sin área);
## gana el triángulo más cercano.
func _rasterizar(tri: Dictionary, margen: float, interior: bool,
		distancia_relleno: PackedFloat32Array = PackedFloat32Array()) -> void:
	var t0: Vector2 = tri["t"][0]
	var t1: Vector2 = tri["t"][1]
	var t2: Vector2 = tri["t"][2]
	var doble_area := (t1 - t0).cross(t2 - t0)
	if absf(doble_area) < 1e-12:
		return
	var p0: Vector3 = tri["p"][0]
	var p1: Vector3 = tri["p"][1]
	var p2: Vector3 = tri["p"][2]
	var n0: Vector3 = tri["n"][0]
	var n1: Vector3 = tri["n"][1]
	var n2: Vector3 = tri["n"][2]
	var area_por_texel := 0.5 * (p1 - p0).cross(p2 - p0).length() / (0.5 * absf(doble_area))
	# Altura (texels) sobre cada lado: convierte coordenada baricéntrica en distancia.
	var altura0 := absf(doble_area) / maxf((t2 - t1).length(), 1e-12)
	var altura1 := absf(doble_area) / maxf((t0 - t2).length(), 1e-12)
	var altura2 := absf(doble_area) / maxf((t1 - t0).length(), 1e-12)
	var x_min := maxi(floori(minf(t0.x, minf(t1.x, t2.x)) - margen), 0)
	var x_max := mini(ceili(maxf(t0.x, maxf(t1.x, t2.x)) + margen), ancho - 1)
	var y_min := maxi(floori(minf(t0.y, minf(t1.y, t2.y)) - margen), 0)
	var y_max := mini(ceili(maxf(t0.y, maxf(t1.y, t2.y)) + margen), alto - 1)
	var inv := 1.0 / doble_area
	for y in range(y_min, y_max + 1):
		var cy := y + 0.5
		for x in range(x_min, x_max + 1):
			var c := Vector2(x + 0.5, cy)
			var w0 := (t2 - t1).cross(c - t1) * inv
			var w1 := (t0 - t2).cross(c - t2) * inv
			var w2 := 1.0 - w0 - w1
			var i := y * ancho + x
			if interior:
				if w0 < -1e-6 or w1 < -1e-6 or w2 < -1e-6:
					continue
			else:
				if normal_valido[i * 4 + 3] > 0.5 and distancia_relleno[i] == INF:
					continue  # ya es un texel interior
				var distancia := -minf(w0 * altura0, minf(w1 * altura1, w2 * altura2))
				if distancia > margen or distancia >= distancia_relleno[i]:
					continue
				distancia_relleno[i] = distancia
			var p := p0 * w0 + p1 * w1 + p2 * w2
			var nn := (n0 * w0 + n1 * w1 + n2 * w2).normalized()
			if nn == Vector3.ZERO:
				nn = n0
			var b := i * 4
			posicion_area[b] = p.x
			posicion_area[b + 1] = p.y
			posicion_area[b + 2] = p.z
			posicion_area[b + 3] = area_por_texel if interior else 0.0
			normal_valido[b] = nn.x
			normal_valido[b + 1] = nn.y
			normal_valido[b + 2] = nn.z
			normal_valido[b + 3] = 1.0
