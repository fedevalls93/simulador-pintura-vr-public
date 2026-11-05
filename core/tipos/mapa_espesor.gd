class_name MapaEspesor
extends RefCounted
## Mapa de espesor de una pieza: la ÚNICA fuente de verdad de la práctica.
##
## Lo produce paint/ (SuperficiePintable.obtener_mapa()) y lo publica al terminar
## la práctica con EventBus.mapa_espesor_listo. evaluation/ saca de él las
## métricas de espesor, los defectos, la nota, el mapa de calor y el informe.
##
## Está en el espacio UV de la cara pintable de la pieza (el mismo de pieces/ y
## de las zonas de evaluación de la ficha): el texel (x, y) está en el índice
## y * ancho + x y cubre el centro UV ((x + 0.5) / ancho, (y + 0.5) / alto);
## y = 0 es la fila de v = 0 (arriba, convención de Godot).
##
## Datos de cada texel:
##   humedo_um   espesor de película HÚMEDA (µm). Seco = húmedo × fraccion_solidos.
##   area_m2     superficie de pieza que representa (m²). 0 = fuera de la pieza
##               (huecos del atlas UV y relleno de costuras): no cuenta para nada.
##   posicion_m  punto de la pieza en coordenadas globales (m). Opcional: sirve
##               para saber sobre qué texel apuntaba la pistola en cada instante.
## El volumen de pintura es Σ espesor × área (µm × m² = ml).

## UV que devuelve proyectar() cuando el punto no cae sobre la pieza.
const UV_INVALIDA := Vector2(-1.0, -1.0)
## Un punto se proyecta en el texel más cercano si está a menos de este número
## de texels de su centro (el punto de impacto está sobre la superficie).
const TEXELS_MAXIMOS_PROYECCION := 2.0

var ancho: int = 0
var alto: int = 0
## Espesor de película húmeda por texel (µm).
var humedo_um := PackedFloat32Array()
## Superficie de pieza por texel (m²); 0 = el texel no es de la pieza.
var area_m2 := PackedFloat32Array()
## Punto de la pieza en cada texel (coordenadas globales, m). Vacío = no se conoce.
var posicion_m := PackedVector3Array()
## Sólidos en volumen del producto / 100: espesor seco = húmedo × fraccion_solidos.
var fraccion_solidos: float = 0.0
## Metros que abarca el cuadrado UV (0–1) en u y en v. Pasa distancias del mapa a metros.
var tamano_m: Vector2 = Vector2.ZERO
## Pintura que salió por la boquilla mientras se pintaba este mapa (ml), según
## paint/. Con el volumen del mapa da la eficiencia de transferencia. Negativo = no se sabe.
var volumen_emitido_ml: float = -1.0
## Proyección de un punto global de la pieza a UV: Callable(Vector3) -> Vector2.
## Si no se asigna y hay posicion_m, proyectar() busca el texel más cercano.
var mundo_a_uv: Callable = Callable()

## Índice espacial de posicion_m para proyectar(): celda (Vector3i) -> texels.
var _celdas: Dictionary = {}
var _lado_celda_m: float = 0.0


## Mapa de ancho × alto texels sin pintura en el que todos los texels son de la
## pieza y miden lo mismo (tamano_m repartido entre todos). Para piezas planas y tests.
static func crear(ancho_texels: int, alto_texels: int, tamano: Vector2, fraccion_solidos_: float = 1.0) -> MapaEspesor:
	var mapa := MapaEspesor.new()
	mapa.ancho = ancho_texels
	mapa.alto = alto_texels
	mapa.tamano_m = tamano
	mapa.fraccion_solidos = fraccion_solidos_
	var n := maxi(ancho_texels * alto_texels, 0)
	mapa.humedo_um.resize(n)
	mapa.humedo_um.fill(0.0)
	mapa.area_m2.resize(n)
	mapa.area_m2.fill(tamano.x * tamano.y / float(n) if n > 0 else 0.0)
	return mapa


## Mapa a partir de los texels de paint/, agrupados en bloques para que el lado
## mayor no pase de lado_maximo (0 = sin agrupar). En cada bloque el espesor es la
## media ponderada por área, el área es la suma y la posición la media ponderada:
## el volumen total (Σ espesor × área) es exactamente el del mapa original.
##   espesor:       espesor húmedo (µm) de cada texel (ancho_texels × alto_texels).
##   posicion_area: 4 floats por texel: posición global (x, y, z) y área (m²).
## tamano_m sale de la distancia real entre texels vecinos de la pieza en u y en v
## (medida sobre la superficie: vale también para piezas curvas o plegadas).
static func desde_texels(espesor: PackedFloat32Array, posicion_area: PackedFloat32Array,
		ancho_texels: int, alto_texels: int, lado_maximo: int, fraccion_solidos_: float) -> MapaEspesor:
	var mapa := MapaEspesor.new()
	mapa.fraccion_solidos = fraccion_solidos_
	var bloque := 1
	if lado_maximo > 0:
		bloque = maxi(ceili(float(maxi(ancho_texels, alto_texels)) / lado_maximo), 1)
	mapa.ancho = ceili(float(ancho_texels) / bloque)
	mapa.alto = ceili(float(alto_texels) / bloque)
	var n := mapa.ancho * mapa.alto
	var volumen := PackedFloat64Array()
	volumen.resize(n)
	var area := PackedFloat64Array()
	area.resize(n)
	var px := PackedFloat64Array()
	px.resize(n)
	var py := PackedFloat64Array()
	py.resize(n)
	var pz := PackedFloat64Array()
	pz.resize(n)
	for y in alto_texels:
		@warning_ignore("integer_division")
		var fila := (y / bloque) * mapa.ancho
		for x in ancho_texels:
			var i := y * ancho_texels + x
			var b := i * 4
			var a := posicion_area[b + 3]
			if a <= 0.0:
				continue
			@warning_ignore("integer_division")
			var celda := fila + x / bloque
			volumen[celda] += espesor[i] * a
			area[celda] += a
			px[celda] += posicion_area[b] * a
			py[celda] += posicion_area[b + 1] * a
			pz[celda] += posicion_area[b + 2] * a
	mapa.humedo_um.resize(n)
	mapa.area_m2.resize(n)
	mapa.posicion_m.resize(n)
	for c in n:
		var a := area[c]
		mapa.area_m2[c] = a
		if a > 0.0:
			mapa.humedo_um[c] = volumen[c] / a
			mapa.posicion_m[c] = Vector3(px[c] / a, py[c] / a, pz[c] / a)
		else:
			mapa.humedo_um[c] = 0.0
	mapa.tamano_m = _medida_uv_m(posicion_area, ancho_texels, alto_texels)
	return mapa


## Metros que abarca el cuadrado UV en u y en v: distancia media entre texels vecinos
## de la pieza (en una muestra de filas y columnas) por el número de texels.
static func _medida_uv_m(posicion_area: PackedFloat32Array, ancho_texels: int, alto_texels: int) -> Vector2:
	var paso := maxi(1, floori(mini(ancho_texels, alto_texels) / 64.0))
	var suma := Vector2.ZERO
	var cuenta := Vector2.ZERO
	for y in range(0, alto_texels, paso):
		for x in range(0, ancho_texels, paso):
			var i := y * ancho_texels + x
			if posicion_area[i * 4 + 3] <= 0.0:
				continue
			var p := Vector3(posicion_area[i * 4], posicion_area[i * 4 + 1], posicion_area[i * 4 + 2])
			if x + 1 < ancho_texels and posicion_area[(i + 1) * 4 + 3] > 0.0:
				var b := (i + 1) * 4
				suma.x += p.distance_to(Vector3(posicion_area[b], posicion_area[b + 1], posicion_area[b + 2]))
				cuenta.x += 1.0
			if y + 1 < alto_texels and posicion_area[(i + ancho_texels) * 4 + 3] > 0.0:
				var b := (i + ancho_texels) * 4
				suma.y += p.distance_to(Vector3(posicion_area[b], posicion_area[b + 1], posicion_area[b + 2]))
				cuenta.y += 1.0
	if cuenta.x <= 0.0 or cuenta.y <= 0.0:
		return Vector2.ZERO
	return Vector2(suma.x / cuenta.x * ancho_texels, suma.y / cuenta.y * alto_texels)


func num_texels() -> int:
	return ancho * alto


func indice(x: int, y: int) -> int:
	return y * ancho + x


## UV del centro del texel (x, y).
func uv_de(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) / float(ancho), (y + 0.5) / float(alto))


func pertenece_a_pieza(i: int) -> bool:
	return area_m2[i] > 0.0


func espesor_seco_um(i: int) -> float:
	return humedo_um[i] * fraccion_solidos


## Superficie total de la pieza (m²).
func area_total_m2() -> float:
	var total := 0.0
	for a in area_m2:
		total += a
	return total


## Volumen de pintura húmeda sobre la pieza (ml).
func volumen_humedo_ml() -> float:
	var total := 0.0
	for i in area_m2.size():
		total += humedo_um[i] * area_m2[i]
	return total


## Espesor húmedo medio sobre la pieza (µm), ponderado por área.
func espesor_humedo_medio_um() -> float:
	var area := area_total_m2()
	return volumen_humedo_ml() / area if area > 0.0 else 0.0


## Imagen de un canal (FORMAT_RF) con el espesor húmedo (µm) de cada texel.
func imagen_espesor_humedo() -> Image:
	return Image.create_from_data(ancho, alto, false, Image.FORMAT_RF, humedo_um.to_byte_array())


## Pieza plana: UV (0, 0) en "origen"; u crece a lo largo de eje_u_m y v a lo largo
## de eje_v_m, y la longitud de cada eje es lo que mide el cuadrado UV en ese lado.
func configurar_plano(origen: Vector3, eje_u_m: Vector3, eje_v_m: Vector3) -> void:
	tamano_m = Vector2(eje_u_m.length(), eje_v_m.length())
	var u2 := eje_u_m.length_squared()
	var v2 := eje_v_m.length_squared()
	mundo_a_uv = func(punto: Vector3) -> Vector2:
		var relativo := punto - origen
		return Vector2(relativo.dot(eje_u_m) / u2, relativo.dot(eje_v_m) / v2)


## true si se puede pasar un punto de la pieza a UV (con mundo_a_uv o con posicion_m).
func tiene_proyeccion() -> bool:
	return mundo_a_uv.is_valid() or (num_texels() > 0 and posicion_m.size() == num_texels())


## UV de un punto global de la pieza (UV_INVALIDA si no cae sobre ella o no hay
## proyección). Sin mundo_a_uv, usa el texel de la pieza más cercano al punto.
@warning_ignore("integer_division")
func proyectar(punto: Vector3) -> Vector2:
	if mundo_a_uv.is_valid():
		return mundo_a_uv.call(punto)
	if posicion_m.size() != num_texels() or num_texels() == 0:
		return UV_INVALIDA
	if _celdas.is_empty():
		_construir_indice()
	if _lado_celda_m <= 0.0:
		return UV_INVALIDA
	var celda := Vector3i((punto / _lado_celda_m).floor())
	var mejor := -1
	var mejor_d2 := INF
	for dz in range(-1, 2):
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var texels: Variant = _celdas.get(celda + Vector3i(dx, dy, dz))
				if texels == null:
					continue
				for i: int in texels:
					var d2 := posicion_m[i].distance_squared_to(punto)
					if d2 < mejor_d2:
						mejor_d2 = d2
						mejor = i
	if mejor < 0 or mejor_d2 > _lado_celda_m * _lado_celda_m:
		return UV_INVALIDA
	return uv_de(mejor % ancho, mejor / ancho)


## Lista de problemas de coherencia (vacía si el mapa se puede usar).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if ancho <= 0 or alto <= 0:
		errores.append("El mapa de espesor no tiene resolución.")
	if humedo_um.size() != ancho * alto:
		errores.append("El mapa tiene %d espesores y su resolución pide %d." % [humedo_um.size(), ancho * alto])
	if area_m2.size() != ancho * alto:
		errores.append("El mapa tiene %d áreas y su resolución pide %d." % [area_m2.size(), ancho * alto])
	if not posicion_m.is_empty() and posicion_m.size() != ancho * alto:
		errores.append("Las posiciones no tienen el mismo tamaño que el mapa.")
	if tamano_m.x <= 0.0 or tamano_m.y <= 0.0:
		errores.append("Falta el tamaño real (m) del mapa.")
	if fraccion_solidos <= 0.0 or fraccion_solidos > 1.0:
		errores.append("La fracción de sólidos debe estar en (0, 1].")
	return errores


## Reparte los texels de la pieza en celdas cúbicas del tamaño de la distancia
## máxima de proyección: el texel más cercano está en la celda del punto o en una vecina.
func _construir_indice() -> void:
	_celdas.clear()
	var lado_texel := maxf(tamano_m.x / maxf(ancho, 1), tamano_m.y / maxf(alto, 1))
	_lado_celda_m = lado_texel * TEXELS_MAXIMOS_PROYECCION
	if _lado_celda_m <= 0.0:
		return
	for i in num_texels():
		if area_m2[i] <= 0.0:
			continue
		var celda := Vector3i((posicion_m[i] / _lado_celda_m).floor())
		if not _celdas.has(celda):
			_celdas[celda] = PackedInt32Array()
		var lista: PackedInt32Array = _celdas[celda]
		lista.append(i)
		_celdas[celda] = lista
