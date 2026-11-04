class_name ConstructorRejilla
extends RefCounted
## Construye la malla de una pieza de chapa a partir de una rejilla de puntos.
##
## Los generadores solo calculan la cara pintable como una rejilla de
## columnas (i, dirección U, de izquierda a derecha) × filas (j, dirección V,
## de arriba abajo), con posición, normal y UV en cada punto. Este constructor
## añade el grosor de la chapa (cara trasera y cantos), los remaches y orienta
## todos los triángulos como espera Godot (horario visto desde fuera).

## Separación entre la base de un remache y la chapa para evitar parpadeos (m).
const HOLGURA_REMACHE_M := 0.0002
## UV de las superficies que no se pintan (fuera del cuadrado [0, 1]).
const UV_NO_PINTABLE := Vector2(-1.0, -1.0)

var _posiciones := PackedVector3Array()
var _normales := PackedVector3Array()
var _uvs := PackedVector2Array()
var _columnas: int = 0
var _filas: int = 0
var _espesor_m: float = 0.0
var _remaches: Array[Dictionary] = []


## Lee un parámetro del generador desde la ficha. Si falta y no hay valor por
## defecto, avisa por consola y devuelve 0.
static func parametro(ficha: FichaPieza, clave: String, defecto: Variant = null) -> Variant:
	if ficha.parametros_generador.has(clave):
		return ficha.parametros_generador[clave]
	if defecto == null:
		push_error("Pieza '%s': falta el parámetro de generador '%s'." % [ficha.id, clave])
		return 0.0
	return defecto


## Lado del cuadrado UV en metros. Si la ficha no lo fija ("lado_uv_m"), se usa
## la dimensión mayor de la superficie desarrollada más un 5 % de margen.
static func lado_uv(ficha: FichaPieza, desarrollo_m: Vector2) -> float:
	var minimo := maxf(desarrollo_m.x, desarrollo_m.y)
	var lado := float(parametro(ficha, "lado_uv_m", minimo * 1.05))
	if lado < minimo:
		push_error("Pieza '%s': lado_uv_m (%.3f) es menor que la pieza desarrollada (%.3f)." % [ficha.id, lado, minimo])
		lado = minimo * 1.05
	return lado


## UV de un punto de la superficie desarrollada (s desde el borde izquierdo,
## t desde el borde superior, en metros). La pieza queda centrada en el cuadrado UV.
static func uv_desarrollo(s_m: float, t_m: float, desarrollo_m: Vector2, lado_m: float) -> Vector2:
	return Vector2((lado_m - desarrollo_m.x) * 0.5 + s_m, (lado_m - desarrollo_m.y) * 0.5 + t_m) / lado_m


## Valores repartidos uniformemente entre desde y hasta (en cualquier sentido)
## con un paso máximo.
static func repartir(desde: float, hasta: float, paso_maximo: float) -> PackedFloat64Array:
	var tramos := maxi(1, ceili(absf(hasta - desde) / paso_maximo - 0.0001))
	var valores := PackedFloat64Array()
	for k in tramos + 1:
		valores.append(lerpf(desde, hasta, float(k) / tramos))
	return valores


## Prepara la rejilla. Las tres listas tienen columnas × filas elementos,
## en orden índice = fila * columnas + columna.
func _init(posiciones: PackedVector3Array, normales: PackedVector3Array, uvs: PackedVector2Array,
		columnas: int, filas: int, espesor_m: float) -> void:
	assert(posiciones.size() == columnas * filas and normales.size() == posiciones.size() and uvs.size() == posiciones.size())
	_posiciones = posiciones
	_normales = normales
	_uvs = uvs
	_columnas = columnas
	_filas = filas
	_espesor_m = espesor_m


## Añade un remache de cabeza abombada sobre la cara pintable.
## eje_u / eje_v: direcciones (unitarias) en las que crecen U y V en ese punto.
func anadir_remache(centro: Vector3, normal: Vector3, eje_u: Vector3, eje_v: Vector3,
		uv_centro: Vector2, metros_por_uv: float, diametro_m: float, altura_m: float) -> void:
	_remaches.append({
		"centro": centro, "normal": normal.normalized(), "eje_u": eje_u.normalized(),
		"eje_v": eje_v.normalized(), "uv": uv_centro, "metros_por_uv": metros_por_uv,
		"radio": diametro_m * 0.5, "altura": altura_m,
	})


## Genera la malla y rellena los datos comunes de PiezaGenerada.
func construir(metros_por_uv: float) -> PiezaGenerada:
	var resultado := PiezaGenerada.new()
	resultado.metros_por_unidad_uv = metros_por_uv
	var malla := ArrayMesh.new()

	# Superficie 0: cara pintable (rejilla + remaches).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in _posiciones.size():
		st.set_normal(_normales[k])
		st.set_uv(_uvs[k])
		st.add_vertex(_posiciones[k])
	var area := 0.0
	for j in _filas - 1:
		for i in _columnas - 1:
			var a := j * _columnas + i
			var b := a + 1
			var c := a + _columnas
			var d := c + 1
			var normal_quad := (_normales[a] + _normales[b] + _normales[c] + _normales[d]).normalized()
			area += _anadir_triangulo_indexado(st, a, b, d, normal_quad)
			area += _anadir_triangulo_indexado(st, a, d, c, normal_quad)
	resultado.indices_rejilla = (_filas - 1) * (_columnas - 1) * 6
	var siguiente := _posiciones.size()
	for remache: Dictionary in _remaches:
		var datos := _anadir_cabeza_remache(st, remache, siguiente)
		siguiente += int(datos["vertices"])
		area += float(datos["area_extra"])
		resultado.remaches_uv.append(remache["uv"])
		resultado.remaches_m.append(remache["centro"])
	st.generate_tangents()
	st.commit(malla)
	malla.surface_set_name(0, "cara_pintable")

	# Superficie 1: trasera y cantos.
	var st_resto := SurfaceTool.new()
	st_resto.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_resto.set_uv(UV_NO_PINTABLE)
	for j in _filas - 1:
		for i in _columnas - 1:
			var a := j * _columnas + i
			var quad := [_trasera(a), _trasera(a + 1), _trasera(a + _columnas + 1), _trasera(a + _columnas)]
			var normal_quad := -(_normales[a] + _normales[a + 1] + _normales[a + _columnas] + _normales[a + _columnas + 1]).normalized()
			_anadir_quad_plano(st_resto, quad, normal_quad)
	_anadir_cantos(st_resto)
	st_resto.commit(malla)
	malla.surface_set_name(1, "trasera_y_cantos")

	resultado.malla = malla
	resultado.area_pintable_m2 = area
	resultado.anclaje_m = _trasera(_indice_mas_centrado())
	return resultado


## Punto de la rejilla más cercano (en X e Y) al centro de la caja envolvente.
func _indice_mas_centrado() -> int:
	var caja := AABB(_posiciones[0], Vector3.ZERO)
	for p in _posiciones:
		caja = caja.expand(p)
	var centro := Vector2(caja.get_center().x, caja.get_center().y)
	var mejor := 0
	var mejor_distancia := INF
	for k in _posiciones.size():
		var distancia := Vector2(_posiciones[k].x, _posiciones[k].y).distance_squared_to(centro)
		if distancia < mejor_distancia:
			mejor_distancia = distancia
			mejor = k
	return mejor


func _trasera(k: int) -> Vector3:
	return _posiciones[k] - _normales[k] * _espesor_m


## Añade un triángulo por índices orientado según la normal. Devuelve su área (m²).
func _anadir_triangulo_indexado(st: SurfaceTool, a: int, b: int, c: int, normal: Vector3) -> float:
	var pa := _posiciones[a]
	var pb := _posiciones[b]
	var pc := _posiciones[c]
	var cruz := (pb - pa).cross(pc - pa)
	if cruz.dot(normal) > 0.0:
		st.add_index(a)
		st.add_index(c)
		st.add_index(b)
	else:
		st.add_index(a)
		st.add_index(b)
		st.add_index(c)
	return cruz.length() * 0.5


## Triángulo sin índices (sombreado plano) orientado según la normal.
static func _anadir_triangulo_plano(st: SurfaceTool, pa: Vector3, pb: Vector3, pc: Vector3, normal: Vector3) -> void:
	if (pb - pa).cross(pc - pa).dot(normal) > 0.0:
		var temporal := pb
		pb = pc
		pc = temporal
	st.set_normal(normal)
	st.add_vertex(pa)
	st.set_normal(normal)
	st.add_vertex(pb)
	st.set_normal(normal)
	st.add_vertex(pc)


static func _anadir_quad_plano(st: SurfaceTool, quad: Array, normal: Vector3) -> void:
	_anadir_triangulo_plano(st, quad[0], quad[1], quad[2], normal)
	_anadir_triangulo_plano(st, quad[0], quad[2], quad[3], normal)


## Cantos de la chapa: tiras que unen la cara pintable con la trasera en los 4 bordes.
func _anadir_cantos(st: SurfaceTool) -> void:
	var bordes: Array[PackedInt32Array] = []
	var arriba := PackedInt32Array()
	var abajo := PackedInt32Array()
	for i in _columnas:
		arriba.append(i)
		abajo.append((_filas - 1) * _columnas + i)
	var izquierda := PackedInt32Array()
	var derecha := PackedInt32Array()
	for j in _filas:
		izquierda.append(j * _columnas)
		derecha.append(j * _columnas + _columnas - 1)
	bordes.append_array([arriba, abajo, izquierda, derecha])
	var centro := Vector3.ZERO
	for p in _posiciones:
		centro += p
	centro /= maxf(1.0, _posiciones.size())
	for borde: PackedInt32Array in bordes:
		for n in borde.size() - 1:
			var k0 := borde[n]
			var k1 := borde[n + 1]
			var quad := [_posiciones[k0], _posiciones[k1], _trasera(k1), _trasera(k0)]
			var tangente := _posiciones[k1] - _posiciones[k0]
			var hacia_dentro := _normales[k0]
			var fuera := tangente.cross(hacia_dentro).normalized()
			# Hacia fuera = alejándose del interior de la rejilla.
			var interior := _vecino_interior(k0)
			if fuera.dot(_posiciones[k0] - _posiciones[interior]) < 0.0:
				fuera = -fuera
			if fuera.is_zero_approx():
				fuera = (_posiciones[k0] - centro).normalized()
			_anadir_quad_plano(st, quad, fuera)


## Índice de un punto vecino hacia el interior de la rejilla.
func _vecino_interior(k: int) -> int:
	var i := k % _columnas
	var j := floori(float(k) / _columnas)
	var i2 := clampi(i + (1 if i == 0 else (-1 if i == _columnas - 1 else 0)), 0, _columnas - 1)
	var j2 := clampi(j + (1 if j == 0 else (-1 if j == _filas - 1 else 0)), 0, _filas - 1)
	return j2 * _columnas + i2


## Cabeza de remache: casquete elipsoidal (radio en la base, altura en el centro).
## Las UV proyectan la cabeza sobre el disco de chapa que tapa.
func _anadir_cabeza_remache(st: SurfaceTool, remache: Dictionary, base_indice: int) -> Dictionary:
	const ANILLOS := 4
	const SEGMENTOS := 12
	var centro: Vector3 = remache["centro"]
	var n: Vector3 = remache["normal"]
	var eu: Vector3 = remache["eje_u"]
	var ev: Vector3 = remache["eje_v"]
	var uv0: Vector2 = remache["uv"]
	var mpu: float = remache["metros_por_uv"]
	var r: float = remache["radio"]
	var h: float = remache["altura"]
	var posiciones := PackedVector3Array()
	# Vértice 0: cúspide.
	posiciones.append(centro + n * (h + HOLGURA_REMACHE_M))
	st.set_normal(n)
	st.set_uv(uv0)
	st.add_vertex(posiciones[0])
	for anillo in range(1, ANILLOS + 1):
		var fraccion := float(anillo) / ANILLOS
		# Reparto en ángulo para que el borde (más inclinado) tenga más anillos.
		var angulo := fraccion * PI * 0.5
		var rho := r * sin(angulo)
		var z := h * cos(angulo)
		for s in SEGMENTOS:
			var theta := TAU * s / SEGMENTOS
			var radial := eu * cos(theta) + ev * sin(theta)
			var p := centro + radial * rho + n * (z + HOLGURA_REMACHE_M)
			# Normal del elipsoide x²/r² + z²/h² = 1.
			var normal := (radial * (rho / (r * r)) + n * (z / (h * h))).normalized()
			posiciones.append(p)
			st.set_normal(normal)
			st.set_uv(uv0 + Vector2(cos(theta), sin(theta)) * rho / mpu)
			st.add_vertex(p)
	var area_cabeza := 0.0
	# Abanico central.
	for s in SEGMENTOS:
		var a := 1 + s
		var b := 1 + (s + 1) % SEGMENTOS
		area_cabeza += _triangulo_local(st, posiciones, base_indice, 0, a, b, n)
	for anillo in range(1, ANILLOS):
		var inicio := 1 + (anillo - 1) * SEGMENTOS
		var siguiente := inicio + SEGMENTOS
		for s in SEGMENTOS:
			var a := inicio + s
			var b := inicio + (s + 1) % SEGMENTOS
			var c := siguiente + s
			var d := siguiente + (s + 1) % SEGMENTOS
			var radial := (posiciones[a] + posiciones[d]) * 0.5 - centro
			var normal_quad := (radial.normalized() + n).normalized()
			area_cabeza += _triangulo_local(st, posiciones, base_indice, a, b, d, normal_quad)
			area_cabeza += _triangulo_local(st, posiciones, base_indice, a, d, c, normal_quad)
	# La cabeza tapa un disco de chapa: el área pintable crece en la diferencia.
	return {"vertices": posiciones.size(), "area_extra": area_cabeza - PI * r * r}


static func _triangulo_local(st: SurfaceTool, posiciones: PackedVector3Array, base: int,
		a: int, b: int, c: int, normal: Vector3) -> float:
	var cruz := (posiciones[b] - posiciones[a]).cross(posiciones[c] - posiciones[a])
	if cruz.dot(normal) > 0.0:
		var temporal := b
		b = c
		c = temporal
	st.add_index(base + a)
	st.add_index(base + b)
	st.add_index(base + c)
	return cruz.length() * 0.5
