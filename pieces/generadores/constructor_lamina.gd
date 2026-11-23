class_name ConstructorLamina
extends RefCounted
## Construye la malla de una pieza de chapa a partir de su cara exterior (la
## "lámina"): una lista de vértices (posición, normal, UV) y de triángulos.
##
## Los generadores solo describen la cara exterior. Este constructor:
##   - orienta todos los triángulos como espera Godot (horario visto desde fuera),
##   - separa la cara pintable (superficie 0) de lo que no se pinta en esta práctica
##     (superficie 1, con la trasera de la chapa),
##   - añade el grosor de la chapa: cara trasera y cantos en todos los bordes libres
##     (el contorno y los huecos, como una ventanilla). Una lámina cerrada (un
##     cilindro) no tiene cantos en la costura. El canto de la cara pintable también
##     se pinta (en la realidad se pinta, y la pintura del abanico le llega): va en la
##     superficie 0, con sus UV en una franja pegada al contorno de la isla UV de la
##     cara (ver _uv_cantos) y con la normal de su redondeo (ver _anadir_cantos_pintables),
##   - añade cabezas de remache y piezas pequeñas (hojas y nudillos de bisagra,
##     cierres) con las UV proyectadas sobre la chapa que tapan,
##   - prepara la forma de colisión (chapa lisa, sin cabezas) y las mallas
##     auxiliares (papel de enmascarar, herrajes),
##   - si se pide, centra la pieza en su caja envolvente.
##
## Uso: anadir_vertice() / anadir_rejilla() / anadir_triangulo(), después las
## cabezas y auxiliares, y por último construir(metros_por_uv).

## Separación entre la base de una cabeza y la chapa para evitar parpadeos (m).
const HOLGURA_REMACHE_M := 0.0002
## UV de las superficies que no se pintan (fuera del cuadrado [0, 1]).
const UV_NO_PINTABLE := Vector2(-1.0, -1.0)

## Tipo de cada cuadrilátero de una rejilla (anadir_rejilla).
const HUECO := 0
const PINTABLE := 1
const NO_PINTABLE := 2

## Perfil de una cabeza (anadir_cabeza): casquete elipsoidal (remaches, nudillos).
const PERFIL_CUPULA := &"cupula"
## Perfil de una cabeza: placa de cara plana con el canto achaflanado (hojas de bisagra).
const PERFIL_PLACA := &"placa"

## Anillos del perfil de cúpula (más anillos = cabeza más redonda).
const ANILLOS_CUPULA := 4
## Puntos de una cabeza redonda (o de cada semicírculo + 1 si es alargada).
const SEGMENTOS_CABEZA := 12
## Perfil de placa: (fracción del radio, fracción de la altura) de cada anillo.
const PERFIL_PLACA_PUNTOS := [Vector2(0.0, 1.0), Vector2(0.55, 1.0), Vector2(0.8, 0.85), Vector2(0.93, 0.45), Vector2(1.0, 0.0)]

## Punto (local) que el puesto coloca a la altura de trabajo. null = el punto de la
## cara trasera más cercano al centro de la pieza (donde la sujeta el caballete).
var anclaje_m: Variant = null
## true: el anclaje es el punto más adelantado del centro de la caja envolvente
## (piezas curvas que el caballete sujeta por un útil, no por su cara trasera).
var anclaje_frontal: bool = false
## Punto (local) donde el caballete sujeta la pieza. null = el punto de la cara
## trasera más cercano al centro (el anclaje por defecto).
var sujecion_m: Variant = null
## Soporte en el que se monta la pieza (PiezaGenerada.SOPORTE_*).
var soporte: StringName = PiezaGenerada.SOPORTE_CABALLETE
## Puntos de sujeción del soporte (locales; se desplazan con la pieza al centrarla).
var puntos_sujecion := PackedVector3Array()
## Radio con el que el soporte giratorio sujeta la pieza por dentro (m).
var radio_sujecion_m: float = 0.0

var _espesor_m: float = 0.0
## Radio del redondeo del canto (m): ver _anadir_cantos_pintables.
var _radio_canto_m: float = 0.0
# Cara exterior de la chapa.
var _posiciones := PackedVector3Array()
var _normales := PackedVector3Array()
var _uvs := PackedVector2Array()
# Triángulos ya orientados (3 índices cada uno) y si se pintan (1 byte cada uno).
var _triangulos := PackedInt32Array()
var _pintables := PackedByteArray()
# Cabezas pintables: malla indexada propia (se añade detrás de la chapa en la superficie 0).
var _cabeza_posiciones := PackedVector3Array()
var _cabeza_normales := PackedVector3Array()
var _cabeza_uvs := PackedVector2Array()
var _cabeza_indices := PackedInt32Array()
var _area_extra_cabezas: float = 0.0
# Cabezas no pintables: triángulos sueltos (posición y normal por vértice).
var _cabeza_resto_posiciones := PackedVector3Array()
var _cabeza_resto_normales := PackedVector3Array()
var _remaches_uv := PackedVector2Array()
var _remaches_m := PackedVector3Array()
# Mallas auxiliares: {"nombre", "posiciones", "normales", "material", "colision"}.
var _auxiliares: Array[Dictionary] = []


## radio_canto_m: radio del redondeo de la arista exterior de los cantos (los cantos
## de las piezas reales están desbarbados; FichaPieza.parametros_generador
## "radio_canto_m"). 0 = arista viva.
func _init(espesor_m: float, radio_canto_m: float) -> void:
	_espesor_m = espesor_m
	_radio_canto_m = clampf(radio_canto_m, 0.0, espesor_m)


## Añade un vértice de la cara exterior. Devuelve su índice.
func anadir_vertice(posicion_m: Vector3, normal_exterior: Vector3, uv: Vector2) -> int:
	_posiciones.append(posicion_m)
	_normales.append(normal_exterior.normalized())
	_uvs.append(uv)
	return _posiciones.size() - 1


func num_vertices() -> int:
	return _posiciones.size()


func posicion(k: int) -> Vector3:
	return _posiciones[k]


## Triángulo de la cara exterior, en cualquier sentido (se orienta con las normales).
## Los triángulos sin área no se añaden.
func anadir_triangulo(a: int, b: int, c: int, pintable: bool = true) -> void:
	var cruz := (_posiciones[b] - _posiciones[a]).cross(_posiciones[c] - _posiciones[a])
	if cruz.length_squared() < 1e-20:
		return
	_triangulos.append(a)
	if cruz.dot(_normales[a] + _normales[b] + _normales[c]) > 0.0:
		_triangulos.append(c)
		_triangulos.append(b)
	else:
		_triangulos.append(b)
		_triangulos.append(c)
	_pintables.append(1 if pintable else 0)


## Cuadrilátero de una rejilla: a = (i, j), b = (i + 1, j), c = (i, j + 1), d = (i + 1, j + 1).
func anadir_quad(a: int, b: int, c: int, d: int, pintable: bool = true) -> void:
	anadir_triangulo(a, b, d, pintable)
	anadir_triangulo(a, d, c, pintable)


## Une en cuadriláteros una rejilla de columnas × filas vértices consecutivos a
## partir de `primero` (índice = primero + fila * columnas + columna).
## tipo_quad(i, j) -> HUECO, PINTABLE o NO_PINTABLE para el cuadrilátero que empieza
## en la columna i y la fila j (sin Callable: todo pintable).
## cerrada_en_v: la última fila se une con la primera (secciones cerradas).
func anadir_rejilla(primero: int, columnas: int, filas: int, tipo_quad: Callable = Callable(),
		cerrada_en_v: bool = false) -> void:
	var filas_de_quads := filas if cerrada_en_v else filas - 1
	for j in filas_de_quads:
		var j2 := (j + 1) % filas
		for i in columnas - 1:
			var tipo := PINTABLE if not tipo_quad.is_valid() else int(tipo_quad.call(i, j))
			if tipo == HUECO:
				continue
			var a := primero + j * columnas + i
			var c := primero + j2 * columnas + i
			anadir_quad(a, a + 1, c, c + 1, tipo == PINTABLE)


## Remache de cabeza abombada (universal) sobre la chapa.
## eje_u / eje_v: cuánto se mueve el punto por metro de U y de V (∂P/∂s, ∂P/∂t).
## En una chapa desarrollable son las direcciones unitarias y perpendiculares de U y V.
func anadir_remache(centro: Vector3, normal_exterior: Vector3, eje_u: Vector3, eje_v: Vector3,
		uv_centro: Vector2, metros_por_uv: float, diametro_m: float, altura_m: float,
		pintable: bool = true) -> void:
	anadir_cabeza(centro, normal_exterior, eje_u, eje_v, uv_centro, metros_por_uv,
		0.0, diametro_m, altura_m, PERFIL_CUPULA, pintable)
	if pintable:
		_remaches_uv.append(uv_centro)
		_remaches_m.append(centro)


## Cabeza sobre la chapa: redonda (largo_m = 0) o alargada en la dirección
## `eje_largo` (forma de estadio: rectángulo con los extremos redondos; sin
## eje_largo, a lo largo de eje_u), de anchura `ancho_m` y altura `altura_m`.
## Sirve para remaches, cierres, nudillos y hojas de bisagra. `largo_m` es la parte
## recta: el largo total es largo_m + ancho_m.
## Las UV proyectan la cabeza sobre la chapa que tapa (como si se mirase de frente).
## eje_u / eje_v: cuánto se mueve el punto por metro de U y de V (∂P/∂s, ∂P/∂t); no
## hace falta que sean perpendiculares (superficies de revolución con cizalla).
func anadir_cabeza(centro: Vector3, normal_exterior: Vector3, eje_u: Vector3, eje_v: Vector3,
		uv_centro: Vector2, metros_por_uv: float, largo_m: float, ancho_m: float, altura_m: float,
		perfil: StringName = PERFIL_CUPULA, pintable: bool = true, eje_largo: Vector3 = Vector3.ZERO) -> void:
	var n := normal_exterior.normalized()
	# Proyección UV: un desplazamiento d en el plano tangente es a·pu + b·pv, con
	# (a, b) los metros de U y V que hay que sumar. Se resuelve con la matriz de Gram.
	var pu := eje_u - n * eje_u.dot(n)
	var pv := eje_v - n * eje_v.dot(n)
	var g11 := pu.dot(pu)
	var g12 := pu.dot(pv)
	var g22 := pv.dot(pv)
	var determinante := g11 * g22 - g12 * g12
	# Ejes de la forma: eu a lo largo, ev a lo ancho.
	var direccion := eje_u if eje_largo.is_zero_approx() else eje_largo
	var eu := (direccion - n * direccion.dot(n)).normalized()
	var ev := n.cross(eu)
	var r := ancho_m * 0.5
	var h := altura_m
	var medio := largo_m * 0.5
	var redonda := largo_m < 1e-6
	# Base de cada punto del contorno: centro de su semicírculo y dirección radial.
	var bases := PackedVector3Array()
	var radiales := PackedVector3Array()
	if redonda:
		for s in SEGMENTOS_CABEZA:
			var theta := TAU * s / SEGMENTOS_CABEZA
			bases.append(centro)
			radiales.append(eu * cos(theta) + ev * sin(theta))
	else:
		var por_semicirculo := SEGMENTOS_CABEZA / 2
		for lado in 2:
			var base := centro + eu * (medio if lado == 0 else -medio)
			for s in por_semicirculo + 1:
				var theta := -PI * 0.5 + PI * lado + PI * s / por_semicirculo
				bases.append(base)
				radiales.append(eu * cos(theta) + ev * sin(theta))
	# Anillos del perfil: (radio, altura, normal en el plano radial-normal).
	var anillos: Array[Dictionary] = []
	if perfil == PERFIL_PLACA:
		var puntos: Array[Vector2] = []
		for p: Vector2 in PERFIL_PLACA_PUNTOS:
			puntos.append(Vector2(p.x * r, p.y * h))
		for k in puntos.size():
			var antes := puntos[maxi(k - 1, 0)]
			var despues := puntos[mini(k + 1, puntos.size() - 1)]
			var tangente := despues - antes
			var normal_perfil := Vector2(-tangente.y, tangente.x).normalized() if k > 0 else Vector2(0.0, 1.0)
			if normal_perfil.y < 0.0:
				normal_perfil = -normal_perfil
			anillos.append({"rho": puntos[k].x, "z": puntos[k].y, "normal": normal_perfil})
	else:
		for k in ANILLOS_CUPULA + 1:
			# Reparto en ángulo para que el borde (más inclinado) tenga más anillos.
			var angulo := float(k) / ANILLOS_CUPULA * PI * 0.5
			var rho := r * sin(angulo)
			var z := h * cos(angulo)
			# Normal del elipsoide rho²/r² + z²/h² = 1.
			anillos.append({"rho": rho, "z": z, "normal": Vector2(rho / (r * r), z / (h * h)).normalized()})

	var posiciones := PackedVector3Array()
	var normales := PackedVector3Array()
	# Índice local de cada punto de cada anillo; el anillo 0 (cúspide) se comparte.
	var indices_anillo: Array[PackedInt32Array] = []
	var cuspide := PackedInt32Array()
	var cuspides_vistas := {}
	for m in bases.size():
		var clave := bases[m]
		if not cuspides_vistas.has(clave):
			cuspides_vistas[clave] = posiciones.size()
			posiciones.append(clave + n * (anillos[0]["z"] + HOLGURA_REMACHE_M))
			normales.append(n)
		cuspide.append(cuspides_vistas[clave])
	indices_anillo.append(cuspide)
	for k in range(1, anillos.size()):
		var anillo: Dictionary = anillos[k]
		var normal_perfil: Vector2 = anillo["normal"]
		var indices := PackedInt32Array()
		for m in bases.size():
			indices.append(posiciones.size())
			posiciones.append(bases[m] + radiales[m] * float(anillo["rho"]) + n * (float(anillo["z"]) + HOLGURA_REMACHE_M))
			normales.append((radiales[m] * normal_perfil.x + n * normal_perfil.y).normalized())
		indices_anillo.append(indices)

	var triangulos := PackedInt32Array()
	var area := 0.0
	var contorno := bases.size()
	for k in indices_anillo.size() - 1:
		var interior := indices_anillo[k]
		var exterior := indices_anillo[k + 1]
		for m in contorno:
			var m2 := (m + 1) % contorno
			if interior[m] == interior[m2]:
				area += _triangulo_cabeza(triangulos, posiciones, normales, interior[m], exterior[m], exterior[m2])
			else:
				area += _triangulo_cabeza(triangulos, posiciones, normales, interior[m], interior[m2], exterior[m2])
				area += _triangulo_cabeza(triangulos, posiciones, normales, interior[m], exterior[m2], exterior[m])
	# La cabeza tapa su huella en la chapa: el área pintable crece en la diferencia.
	var huella := PI * r * r + 2.0 * r * largo_m

	if pintable:
		var base_indice := _cabeza_posiciones.size()
		for k in posiciones.size():
			var relativo := posiciones[k] - centro
			var r1 := relativo.dot(pu)
			var r2 := relativo.dot(pv)
			var metros_uv := Vector2(g22 * r1 - g12 * r2, g11 * r2 - g12 * r1) / determinante
			_cabeza_posiciones.append(posiciones[k])
			_cabeza_normales.append(normales[k])
			_cabeza_uvs.append(uv_centro + metros_uv / metros_por_uv)
		for indice in triangulos:
			_cabeza_indices.append(base_indice + indice)
		_area_extra_cabezas += area - huella
	else:
		for indice in triangulos:
			_cabeza_resto_posiciones.append(posiciones[indice])
			_cabeza_resto_normales.append(normales[indice])


## Malla que no se pinta, con su propio material (papel de enmascarar, herrajes…).
## Triángulos sueltos: 3 posiciones y 3 normales por triángulo, en cualquier sentido.
func anadir_auxiliar(nombre: String, posiciones: PackedVector3Array, normales: PackedVector3Array,
		material: Material, con_colision: bool) -> void:
	assert(posiciones.size() == normales.size() and posiciones.size() % 3 == 0)
	_auxiliares.append({
		"nombre": nombre, "posiciones": posiciones, "normales": normales,
		"material": material, "colision": con_colision,
	})


## Genera la malla y los datos de PiezaGenerada. centrar = true desplaza todo para
## que el centro de la caja envolvente de la malla quede en el origen.
func construir(metros_por_uv: float, centrar: bool = false) -> PiezaGenerada:
	var resultado := PiezaGenerada.new()
	resultado.metros_por_unidad_uv = metros_por_uv
	var desplazamiento := _desplazamiento_para_centrar() if centrar else Vector3.ZERO
	if not desplazamiento.is_zero_approx():
		_desplazar(desplazamiento)

	var malla := ArrayMesh.new()
	var caras := PackedVector3Array()

	# Superficie 0: cara pintable (chapa + cabezas). Solo los vértices que usa.
	var nuevo_indice := PackedInt32Array()
	nuevo_indice.resize(_posiciones.size())
	nuevo_indice.fill(-1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var usados := 0
	for t in _pintables.size():
		if _pintables[t] == 0:
			continue
		for v in 3:
			var k := _triangulos[t * 3 + v]
			if nuevo_indice[k] < 0:
				nuevo_indice[k] = usados
				usados += 1
	var orden := PackedInt32Array()
	orden.resize(usados)
	for k in _posiciones.size():
		if nuevo_indice[k] >= 0:
			orden[nuevo_indice[k]] = k
	for k in orden:
		st.set_normal(_normales[k])
		st.set_uv(_uvs[k])
		st.add_vertex(_posiciones[k])
	for k in _cabeza_posiciones.size():
		st.set_normal(_cabeza_normales[k])
		st.set_uv(_cabeza_uvs[k])
		st.add_vertex(_cabeza_posiciones[k])
	var area := 0.0
	var indices_chapa := 0
	for t in _pintables.size():
		if _pintables[t] == 0:
			continue
		var a := _triangulos[t * 3]
		var b := _triangulos[t * 3 + 1]
		var c := _triangulos[t * 3 + 2]
		st.add_index(nuevo_indice[a])
		st.add_index(nuevo_indice[b])
		st.add_index(nuevo_indice[c])
		caras.append_array(PackedVector3Array([_posiciones[a], _posiciones[b], _posiciones[c]]))
		area += (_posiciones[b] - _posiciones[a]).cross(_posiciones[c] - _posiciones[a]).length() * 0.5
		indices_chapa += 3
	for indice in _cabeza_indices:
		st.add_index(usados + indice)
	var aristas := _aristas_libres()
	resultado.vertices_sin_cantos = usados + _cabeza_posiciones.size()
	_anadir_cantos_pintables(st, caras, aristas, usados + _cabeza_posiciones.size(), metros_por_uv)
	if usados == 0:
		push_error("ConstructorLamina: la pieza no tiene ninguna cara pintable.")
	st.generate_tangents()
	st.commit(malla)
	malla.surface_set_name(0, "cara_pintable")
	resultado.indices_rejilla = indices_chapa
	resultado.area_pintable_m2 = area + _area_extra_cabezas

	# Superficie 1: lo que no se pinta: trasera y cantos de las partes no pintables.
	var st_resto := SurfaceTool.new()
	st_resto.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in _pintables.size():
		var a := _triangulos[t * 3]
		var b := _triangulos[t * 3 + 1]
		var c := _triangulos[t * 3 + 2]
		if _pintables[t] == 0:
			_triangulo_suave(st_resto, caras, [_posiciones[a], _posiciones[b], _posiciones[c]],
				[_normales[a], _normales[b], _normales[c]])
		_triangulo_suave(st_resto, caras, [_trasera(a), _trasera(b), _trasera(c)],
			[-_normales[a], -_normales[b], -_normales[c]])
	for k in range(0, _cabeza_resto_posiciones.size(), 3):
		_triangulo_suave(st_resto, caras,
			[_cabeza_resto_posiciones[k], _cabeza_resto_posiciones[k + 1], _cabeza_resto_posiciones[k + 2]],
			[_cabeza_resto_normales[k], _cabeza_resto_normales[k + 1], _cabeza_resto_normales[k + 2]], false)
	_anadir_cantos(st_resto, caras, aristas)
	st_resto.commit(malla)
	malla.surface_set_name(1, "trasera_y_resto")

	for auxiliar: Dictionary in _auxiliares:
		var malla_auxiliar := _malla_auxiliar(auxiliar)
		resultado.mallas_auxiliares.append({
			"nombre": auxiliar["nombre"], "malla": malla_auxiliar,
			"material": auxiliar["material"], "colision": auxiliar["colision"],
		})
		if auxiliar["colision"]:
			caras.append_array(malla_auxiliar.get_faces())

	resultado.malla = malla
	resultado.caras_colision = caras
	var trasera_centrada := _trasera(_indice_mas_centrado())
	if anclaje_frontal:
		var caja := malla.get_aabb()
		resultado.anclaje_m = Vector3(caja.get_center().x, caja.get_center().y, caja.end.z)
	else:
		resultado.anclaje_m = anclaje_m if anclaje_m != null else trasera_centrada
	resultado.sujecion_m = sujecion_m if sujecion_m != null else trasera_centrada
	resultado.soporte = soporte
	resultado.puntos_sujecion = puntos_sujecion
	resultado.radio_sujecion_m = radio_sujecion_m
	resultado.remaches_uv = _remaches_uv
	resultado.remaches_m = _remaches_m
	return resultado


func _trasera(k: int) -> Vector3:
	return _posiciones[k] - _normales[k] * _espesor_m


## Desplazamiento que lleva el centro de la caja envolvente de la malla al origen.
func _desplazamiento_para_centrar() -> Vector3:
	var caja: Variant = null
	var usados := PackedByteArray()
	usados.resize(_posiciones.size())
	for indice in _triangulos:
		usados[indice] = 1
	for k in _posiciones.size():
		if usados[k] == 0:
			continue
		for p in [_posiciones[k], _trasera(k)]:
			caja = AABB(p, Vector3.ZERO) if caja == null else (caja as AABB).expand(p)
	for lista in [_cabeza_posiciones, _cabeza_resto_posiciones]:
		for p: Vector3 in lista:
			caja = AABB(p, Vector3.ZERO) if caja == null else (caja as AABB).expand(p)
	return Vector3.ZERO if caja == null else -(caja as AABB).get_center()


func _desplazar(desplazamiento: Vector3) -> void:
	for k in _posiciones.size():
		_posiciones[k] += desplazamiento
	for k in _cabeza_posiciones.size():
		_cabeza_posiciones[k] += desplazamiento
	for k in _cabeza_resto_posiciones.size():
		_cabeza_resto_posiciones[k] += desplazamiento
	for k in _remaches_m.size():
		_remaches_m[k] += desplazamiento
	for k in puntos_sujecion.size():
		puntos_sujecion[k] += desplazamiento
	if anclaje_m != null:
		anclaje_m = (anclaje_m as Vector3) + desplazamiento
	if sujecion_m != null:
		sujecion_m = (sujecion_m as Vector3) + desplazamiento
	for auxiliar: Dictionary in _auxiliares:
		var posiciones: PackedVector3Array = auxiliar["posiciones"]
		for k in posiciones.size():
			posiciones[k] += desplazamiento
		auxiliar["posiciones"] = posiciones


## Vértice usado de la chapa más cercano (en X e Y) al centro de su caja envolvente.
func _indice_mas_centrado() -> int:
	var usados := PackedByteArray()
	usados.resize(_posiciones.size())
	for indice in _triangulos:
		usados[indice] = 1
	var caja: Variant = null
	for k in _posiciones.size():
		if usados[k] == 1:
			caja = AABB(_posiciones[k], Vector3.ZERO) if caja == null else (caja as AABB).expand(_posiciones[k])
	if caja == null:
		return 0
	var centro := Vector2((caja as AABB).get_center().x, (caja as AABB).get_center().y)
	var mejor := 0
	var mejor_distancia := INF
	for k in _posiciones.size():
		if usados[k] == 0:
			continue
		var distancia := Vector2(_posiciones[k].x, _posiciones[k].y).distance_squared_to(centro)
		if distancia < mejor_distancia:
			mejor_distancia = distancia
			mejor = k
	return mejor


## Aristas libres de la cara exterior (las que solo usa un triángulo: contorno de la
## pieza y bordes de los huecos). Cada una: {"desde", "hasta", "opuesto" (vértice del
## triángulo que no está en la arista), "pintable" (si su triángulo se pinta),
## "fuera" (dirección 3D del canto, hacia fuera de la chapa)}.
func _aristas_libres() -> Array[Dictionary]:
	var n := _posiciones.size()
	# clave de arista -> [veces usada, desde, hasta, vértice opuesto, triángulo]
	var usos := {}
	for t in _pintables.size():
		for v in 3:
			var desde := _triangulos[t * 3 + v]
			var hasta := _triangulos[t * 3 + (v + 1) % 3]
			var clave := mini(desde, hasta) * n + maxi(desde, hasta)
			if usos.has(clave):
				usos[clave][0] += 1
			else:
				usos[clave] = [1, desde, hasta, _triangulos[t * 3 + (v + 2) % 3], t]
	var resultado: Array[Dictionary] = []
	for clave: int in usos:
		var uso: Array = usos[clave]
		if uso[0] != 1:
			continue
		var k0: int = uso[1]
		var k1: int = uso[2]
		var medio := (_posiciones[k0] + _posiciones[k1]) * 0.5
		var fuera := (_posiciones[k1] - _posiciones[k0]).cross(_normales[k0] + _normales[k1]).normalized()
		if fuera.dot(medio - _posiciones[uso[3]]) < 0.0:
			fuera = -fuera
		resultado.append({"desde": k0, "hasta": k1, "opuesto": uso[3], "pintable": _pintables[uso[4]] == 1,
				"fuera": fuera})
	return resultado


## Cantos que no se pintan (los de las partes no pintables): una tira de sombreado
## plano entre la cara exterior y la trasera, en la superficie 1.
func _anadir_cantos(st: SurfaceTool, caras: PackedVector3Array, aristas: Array[Dictionary]) -> void:
	for arista in aristas:
		if arista["pintable"]:
			continue
		var k0: int = arista["desde"]
		var k1: int = arista["hasta"]
		var fuera: Vector3 = arista["fuera"]
		_triangulo_plano(st, caras, _posiciones[k0], _posiciones[k1], _trasera(k1), fuera)
		_triangulo_plano(st, caras, _posiciones[k0], _trasera(k1), _trasera(k0), fuera)


## Cantos de la cara pintable, en la superficie 0 (índices desde `primero`).
## Cada canto va de la arista exterior (k0, k1) a la trasera, con:
##   - UV: la arista exterior tiene las UV de la cara; la trasera, esas UV desplazadas
##     hacia fuera de la isla el grosor de la chapa (ver _uv_cantos). Así el canto
##     sigue a la cara en el mapa de espesor, sin costura, con la misma densidad.
##   - Normales del redondeo: un canto real está desbarbado (un radio pequeño, no una
##     arista viva). En la arista exterior la normal es la bisectriz entre la de la
##     cara y la del canto (45°), y pasa a ser la del canto a `_radio_canto_m` de
##     profundidad (una fila de vértices más); de ahí a la trasera, la del canto. Así
##     la pintura que llega en la bisectriz (pistola a 45°) le cae de frente al
##     redondeo, y una pasada de frente a la cara (coseno 0 en el canto) solo alcanza
##     el redondeo, no el canto plano. Con radio 0, arista viva: todo con la del canto.
##     La geometría (posiciones y colisión) no cambia.
func _anadir_cantos_pintables(st: SurfaceTool, caras: PackedVector3Array, aristas: Array[Dictionary],
		primero: int, metros_por_uv: float) -> void:
	var anchura_uv := _espesor_m / metros_por_uv if metros_por_uv > 0.0 else 0.0
	var desplazamiento_uv := _uv_cantos(aristas)
	# Filas del canto: fracción del grosor (0 = arista exterior, 1 = trasera) y si su normal es la bisectriz.
	var filas := [[0.0, _radio_canto_m > 0.0]]
	if _radio_canto_m > 0.0 and _radio_canto_m < _espesor_m:
		filas.append([_radio_canto_m / _espesor_m, false])
	filas.append([1.0, false])
	var siguiente := primero
	for arista in aristas:
		if not arista["pintable"]:
			continue
		var fuera: Vector3 = arista["fuera"]
		var vertices := []  # [posición, normal, uv]: dos por fila (k0 y k1)
		for fila: Array in filas:
			var f: float = fila[0]
			for k: int in [arista["desde"], arista["hasta"]]:
				var normal: Vector3 = (_normales[k] + fuera).normalized() if fila[1] else fuera
				vertices.append([_posiciones[k] - _normales[k] * _espesor_m * f, normal,
						_uvs[k] + (desplazamiento_uv[k] as Vector2) * anchura_uv * f])
		for vertice: Array in vertices:
			st.set_normal(vertice[1])
			st.set_uv(vertice[2])
			st.add_vertex(vertice[0])
		for fila in filas.size() - 1:
			var a := fila * 2
			for tri: Array in [[a, a + 1, a + 3], [a, a + 3, a + 2]]:
				var p: Array = [vertices[tri[0]][0], vertices[tri[1]][0], vertices[tri[2]][0]]
				# Horario visto desde fuera (como _triangulo_suave).
				var orden: Array = tri if (p[1] - p[0]).cross(p[2] - p[0]).dot(fuera) <= 0.0 else [tri[0], tri[2], tri[1]]
				for v: int in orden:
					st.add_index(siguiente + v)
					caras.append(vertices[v][0])
		siguiente += vertices.size()


## Hacia dónde va en UV el canto de cada vértice del contorno (por unidad de anchura de
## la franja): hacia fuera de la isla UV, perpendicular a cada arista. En un vértice donde
## se juntan dos aristas va por la bisectriz y se alarga (inglete, como mucho ×2) para que
## la franja tenga la misma anchura en las dos y no queden huecos ni solapes entre cantos.
func _uv_cantos(aristas: Array[Dictionary]) -> Dictionary:
	var direcciones := {}  # vértice -> Array de direcciones UV hacia fuera de sus aristas
	for arista in aristas:
		if not arista["pintable"]:
			continue
		var k0: int = arista["desde"]
		var k1: int = arista["hasta"]
		var tramo := _uvs[k1] - _uvs[k0]
		var fuera_uv := Vector2(-tramo.y, tramo.x).normalized()
		if fuera_uv.dot((_uvs[k0] + _uvs[k1]) * 0.5 - _uvs[arista["opuesto"]]) < 0.0:
			fuera_uv = -fuera_uv
		for k: int in [k0, k1]:
			if not direcciones.has(k):
				direcciones[k] = []
			direcciones[k].append(fuera_uv)
	var resultado := {}
	for k: int in direcciones:
		var suma := Vector2.ZERO
		for d: Vector2 in direcciones[k]:
			suma += d
		var bisectriz := suma.normalized() if suma.length_squared() > 1e-12 else (direcciones[k][0] as Vector2)
		var coseno := 1.0
		for d: Vector2 in direcciones[k]:
			coseno = minf(coseno, bisectriz.dot(d))
		resultado[k] = bisectriz / maxf(coseno, 0.5)
	return resultado


## Triángulo sin índices con una normal por vértice, orientado según las normales.
## Con con_colision también se añade a `caras` (forma de colisión).
static func _triangulo_suave(st: SurfaceTool, caras: PackedVector3Array, p: Array, normales: Array,
		con_colision: bool = true) -> void:
	var orden := [0, 1, 2]
	var suma: Vector3 = normales[0] + normales[1] + normales[2]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(suma) > 0.0:
		orden = [0, 2, 1]
	for v: int in orden:
		st.set_normal(normales[v])
		st.set_uv(UV_NO_PINTABLE)
		st.add_vertex(p[v])
	if con_colision:
		for v: int in orden:
			caras.append(p[v])


## Triángulo sin índices de sombreado plano (normal única), orientado según la normal.
static func _triangulo_plano(st: SurfaceTool, caras: PackedVector3Array, pa: Vector3, pb: Vector3,
		pc: Vector3, normal: Vector3) -> void:
	_triangulo_suave(st, caras, [pa, pb, pc], [normal, normal, normal])


## Añade un triángulo de una cabeza orientado con sus normales. Devuelve su área.
static func _triangulo_cabeza(triangulos: PackedInt32Array, posiciones: PackedVector3Array,
		normales: PackedVector3Array, a: int, b: int, c: int) -> float:
	var cruz := (posiciones[b] - posiciones[a]).cross(posiciones[c] - posiciones[a])
	if cruz.length_squared() < 1e-24:
		return 0.0
	triangulos.append(a)
	if cruz.dot(normales[a] + normales[b] + normales[c]) > 0.0:
		triangulos.append(c)
		triangulos.append(b)
	else:
		triangulos.append(b)
		triangulos.append(c)
	return cruz.length() * 0.5


static func _malla_auxiliar(auxiliar: Dictionary) -> ArrayMesh:
	var posiciones: PackedVector3Array = auxiliar["posiciones"]
	var normales: PackedVector3Array = auxiliar["normales"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(0, posiciones.size(), 3):
		var orden := [k, k + 1, k + 2]
		var suma := normales[k] + normales[k + 1] + normales[k + 2]
		if (posiciones[k + 1] - posiciones[k]).cross(posiciones[k + 2] - posiciones[k]).dot(suma) > 0.0:
			orden = [k, k + 2, k + 1]
		for v: int in orden:
			st.set_normal(normales[v])
			st.add_vertex(posiciones[v])
	var malla := ArrayMesh.new()
	st.commit(malla)
	malla.surface_set_name(0, String(auxiliar["nombre"]))
	return malla
