class_name SitiosDefectos
extends RefCounted
## Sitios donde puede salir un defecto que sale con el chorro (motas; en el PR 3d-3, también cráteres): el «camino B» de
## docs/propuesta-fase-3d.md (apartado 3.6).
##
## Al montar la pieza se reparten al azar (con una semilla por intento: repetible) sitios posibles sobre su mapa UV, con una densidad
## máxima por dm² de pieza, y cada uno lleva un número al azar `u` entre 0 y 1. Mientras se pinta, la pistola lleva una «carga de
## suciedad» `s` entre 0 y 1. Un sitio se convierte en mota si le llega pintura mientras `s > u`: así el número de motas es
## proporcional a `s`, solo salen donde se ha pintado y, si `s` baja con la pintura que se gasta (la purga), solo salen en las
## primeras pasadas. Los motores de pintura (CPU y GPU) leen `u_por_texel`.
##
## Los sitios NO dependen de la resolución del mapa: se reparten por celdas de una rejilla de referencia en UV (`rejilla`), con un
## número de sitios por celda que sale de su superficie y de una semilla, así que el PC (2048) y las Pico (512) tienen los mismos
## y la cuenta es la misma. Solo cambia en qué texel cae cada uno; si dos caen en el mismo texel (solo pasa con mapas muy bajos),
## el texel guarda el de menor `u`.

## Valor de `u_por_texel` donde no hay sitio (mayor que cualquier `s`).
const SIN_SITIO := 2.0
## Cuántas veces se intenta otro punto de la celda si el elegido no está sobre la pieza.
const INTENTOS_POR_SITIO := 8

## `u` de cada texel del mapa (fila a fila); SIN_SITIO donde no hay sitio.
var u_por_texel := PackedFloat32Array()
## Todos los sitios: el texel donde caen y su `u`.
var texels := PackedInt32Array()
var valores_u := PackedFloat32Array()
## Tamaño del mapa para el que se han repartido.
var ancho: int = 0
var alto: int = 0


## Reparte los sitios sobre la geometría de una pieza. densidad_por_dm2: sitios por dm² de superficie (0 = ninguno).
static func generar(geometria: MapaGeometria, densidad_por_dm2: float, semilla: int, rejilla: int) -> SitiosDefectos:
	var sitios := SitiosDefectos.new()
	sitios.ancho = geometria.ancho
	sitios.alto = geometria.alto
	sitios.u_por_texel.resize(geometria.ancho * geometria.alto)
	sitios.u_por_texel.fill(SIN_SITIO)
	if densidad_por_dm2 <= 0.0 or rejilla < 1 or geometria.ancho < 1 or geometria.alto < 1:
		return sitios
	var areas_celda := _areas_por_celda(geometria, rejilla)
	var base := _mezclar(semilla)
	for celda in rejilla * rejilla:
		var area_m2 := areas_celda[celda]
		if area_m2 <= 0.0:
			continue
		# 1 m² = 100 dm². El número de sitios de la celda: la parte entera de lo esperado y un sorteo para el resto.
		var esperados := densidad_por_dm2 * area_m2 * 100.0
		var cuantos := int(floorf(esperados + _azar(base, celda, 0)))
		for k in cuantos:
			sitios._anadir(geometria, base, celda, k, rejilla)
	return sitios


## Cuántos sitios hay en total.
func numero() -> int:
	return valores_u.size()


## Cuántos sitios se activarían con una carga de suciedad `s` (los de `u` menor que `s`), estén o no pintados.
func numero_con_carga(s: float) -> int:
	var n := 0
	for u in valores_u:
		if u < s:
			n += 1
	return n


## Superficie (m²) de cada celda de la rejilla, de la geometría (a la resolución que tenga: el total no depende de ella).
static func _areas_por_celda(geometria: MapaGeometria, rejilla: int) -> PackedFloat32Array:
	var imagen := Image.create_from_data(geometria.ancho, geometria.alto, false, Image.FORMAT_RF,
			geometria.areas().to_byte_array())
	var por_celda_x := float(geometria.ancho) / rejilla
	var por_celda_y := float(geometria.alto) / rejilla
	# Cada reducción a la mitad promedia 2 × 2 texels exactos; si no se llega justo, la última ajusta con mipmaps.
	while imagen.get_width() >= 2 * rejilla and imagen.get_width() % 2 == 0 \
			and imagen.get_height() >= 2 * rejilla and imagen.get_height() % 2 == 0:
		imagen.resize(imagen.get_width() / 2, imagen.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	if imagen.get_width() != rejilla or imagen.get_height() != rejilla:
		imagen.resize(rejilla, rejilla, Image.INTERPOLATE_TRILINEAR)
	var medias := imagen.get_data().to_float32_array()
	# La media por texel × los texels que tiene la celda = la superficie de la celda.
	var texels_celda := por_celda_x * por_celda_y
	var areas := PackedFloat32Array()
	areas.resize(rejilla * rejilla)
	for i in areas.size():
		areas[i] = medias[i] * texels_celda
	return areas


func _anadir(geometria: MapaGeometria, base: int, celda: int, k: int, rejilla: int) -> void:
	var cx := celda % rejilla
	var cy := celda / rejilla
	var u := _azar(base, celda, 1 + 4 * k)
	for intento in INTENTOS_POR_SITIO:
		var fx := _azar(base, celda, 2 + 4 * k + 1000 * intento)
		var fy := _azar(base, celda, 3 + 4 * k + 1000 * intento)
		var x := clampi(int((cx + fx) * geometria.ancho / rejilla), 0, geometria.ancho - 1)
		var y := clampi(int((cy + fy) * geometria.alto / rejilla), 0, geometria.alto - 1)
		var i := y * geometria.ancho + x
		if not geometria.tiene_geometria(i):
			continue
		texels.append(i)
		valores_u.append(u)
		u_por_texel[i] = minf(u_por_texel[i], u)
		return


## Número al azar (0 ≤ x < 1) que solo depende de la semilla, la celda y el índice: siempre el mismo con los mismos datos.
static func _azar(base: int, celda: int, indice: int) -> float:
	return float(_mezclar(_mezclar(base + celda * 0x9E3779B1) + indice * 0x85EBCA6B)) / 4294967296.0


static func _mezclar(valor: int) -> int:
	var x := valor & 0xFFFFFFFF
	x = ((x ^ (x >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	x = ((x ^ (x >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	return (x ^ (x >> 16)) & 0xFFFFFFFF
