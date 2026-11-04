class_name MapaEspesorEvaluacion
extends RefCounted
## Mapa de espesor tal como lo recibe evaluation/: un array de floats con su
## resolución, una máscara de zonas y la relación entre el mundo y el espacio UV.
##
## No depende de cómo lo calcule paint/: quien termine la sesión (core/) copia
## aquí el mapa (película HÚMEDA, µm) y la máscara de zonas de la pieza.
##
## Convenio de texels: índice = y * ancho + x; el texel (x, y) cubre el centro
## UV ((x + 0.5) / ancho, (y + 0.5) / alto).

## Valor de la máscara para texels que no pertenecen a la pieza (huecos del atlas UV).
const SIN_PIEZA := 255
## UV devuelta por proyectar() cuando un punto no cae en la pieza.
const UV_INVALIDA := Vector2(-1.0, -1.0)

var ancho: int = 0
var alto: int = 0
## Espesor de película húmeda por texel (µm).
var humedo_um: PackedFloat32Array = PackedFloat32Array()
## Índice de zona por texel (posición en nombres_zonas) o SIN_PIEZA.
## Vacía = toda la pieza es la zona 0.
var mascara_zonas: PackedByteArray = PackedByteArray()
## Nombre de cada zona (p. ej. ["general", "borde"]).
var nombres_zonas: PackedStringArray = PackedStringArray(["general"])
## Medidas (m) que abarca el cuadrado UV 0–1 en u y en v. Sirve para pasar
## áreas y distancias del mapa a unidades reales.
var tamano_m: Vector2 = Vector2.ZERO
## Función (Vector3 global) -> Vector2 UV del punto de la pieza. Si no se
## asigna, la evaluación no puede relacionar defectos con la telemetría.
var mundo_a_uv: Callable = Callable()


## Mapa vacío (todo a 0 µm, una sola zona "general").
static func crear(ancho_texels: int, alto_texels: int, tamano: Vector2) -> MapaEspesorEvaluacion:
	var mapa := MapaEspesorEvaluacion.new()
	mapa.ancho = ancho_texels
	mapa.alto = alto_texels
	mapa.tamano_m = tamano
	mapa.humedo_um.resize(ancho_texels * alto_texels)
	mapa.humedo_um.fill(0.0)
	return mapa


## Mapa a partir de una Image de un canal float (FORMAT_RF/RGF/RGBF/RGBAF):
## el canal rojo es el espesor húmedo en µm.
static func desde_imagen(imagen: Image, tamano: Vector2) -> MapaEspesorEvaluacion:
	var mapa := crear(imagen.get_width(), imagen.get_height(), tamano)
	for y in mapa.alto:
		for x in mapa.ancho:
			mapa.humedo_um[y * mapa.ancho + x] = imagen.get_pixel(x, y).r
	return mapa


## Pieza plana: UV (0,0) en "origen", u crece a lo largo de eje_u_m y v a lo
## largo de eje_v_m. La longitud de cada eje es la medida de la pieza en ese lado.
func configurar_plano(origen: Vector3, eje_u_m: Vector3, eje_v_m: Vector3) -> void:
	tamano_m = Vector2(eje_u_m.length(), eje_v_m.length())
	var u2 := eje_u_m.length_squared()
	var v2 := eje_v_m.length_squared()
	mundo_a_uv = func(punto: Vector3) -> Vector2:
		var relativo := punto - origen
		return Vector2(relativo.dot(eje_u_m) / u2, relativo.dot(eje_v_m) / v2)


## Zona de los texels de un rectángulo de la máscara (los demás no se tocan).
func pintar_zona(zona: int, desde: Vector2i, hasta_excluido: Vector2i) -> void:
	_asegurar_mascara()
	for y in range(maxi(desde.y, 0), mini(hasta_excluido.y, alto)):
		for x in range(maxi(desde.x, 0), mini(hasta_excluido.x, ancho)):
			mascara_zonas[y * ancho + x] = zona


## Marca como zona "borde" una franja de anchura_m alrededor de la pieza
## (útil para piezas planas rectangulares).
func marcar_borde(anchura_m: float, nombre_borde: String = "borde") -> void:
	_asegurar_mascara()
	var zona := nombres_zonas.find(nombre_borde)
	if zona < 0:
		nombres_zonas.append(nombre_borde)
		zona = nombres_zonas.size() - 1
	var bx := ceili(anchura_m / tamano_m.x * ancho) if tamano_m.x > 0.0 else 0
	var by := ceili(anchura_m / tamano_m.y * alto) if tamano_m.y > 0.0 else 0
	for y in alto:
		for x in ancho:
			var i := y * ancho + x
			if mascara_zonas[i] == SIN_PIEZA:
				continue
			if x < bx or x >= ancho - bx or y < by or y >= alto - by:
				mascara_zonas[i] = zona


func num_texels() -> int:
	return ancho * alto


## Zona del texel i (SIN_PIEZA si no es de la pieza).
func zona_de(i: int) -> int:
	if mascara_zonas.is_empty():
		return 0
	return mascara_zonas[i]


func nombre_zona(zona: int) -> String:
	if zona >= 0 and zona < nombres_zonas.size():
		return nombres_zonas[zona]
	return "zona %d" % zona


## Área real de un texel (m²).
func area_texel_m2() -> float:
	if ancho <= 0 or alto <= 0:
		return 0.0
	return tamano_m.x * tamano_m.y / float(ancho * alto)


## UV del centro del texel (x, y).
func uv_de(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) / float(ancho), (y + 0.5) / float(alto))


## UV de un punto global de la pieza (UV_INVALIDA si no hay proyección).
func proyectar(punto: Vector3) -> Vector2:
	if not mundo_a_uv.is_valid():
		return UV_INVALIDA
	var uv: Vector2 = mundo_a_uv.call(punto)
	return uv


## Lista de problemas de coherencia (vacía si el mapa se puede evaluar).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if ancho <= 0 or alto <= 0:
		errores.append("El mapa de espesor no tiene resolución.")
	if humedo_um.size() != ancho * alto:
		errores.append("El mapa tiene %d valores y su resolución pide %d." % [humedo_um.size(), ancho * alto])
	if not mascara_zonas.is_empty() and mascara_zonas.size() != ancho * alto:
		errores.append("La máscara de zonas no tiene el mismo tamaño que el mapa.")
	if tamano_m.x <= 0.0 or tamano_m.y <= 0.0:
		errores.append("Falta el tamaño real (m) del mapa.")
	if nombres_zonas.is_empty():
		errores.append("Falta el nombre de las zonas.")
	return errores


func _asegurar_mascara() -> void:
	if mascara_zonas.size() != ancho * alto:
		mascara_zonas.resize(ancho * alto)
		mascara_zonas.fill(0)
