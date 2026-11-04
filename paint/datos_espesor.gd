class_name DatosEspesor
extends RefCounted
## Mapa de espesor como datos, a resolución reducida, para evaluation/.
##
## Cada celda agrupa un bloque de texels del mapa completo:
##   - espesor_humedo_um: media del espesor húmedo ponderada por área (µm),
##   - area_m2: superficie de pieza que representa la celda (0 = fuera de la pieza).
## La celda (x, y) está en el índice y · ancho + x; y = 0 es la fila de v = 0
## del mapa UV. El volumen total (Σ espesor · área) es el mismo que en el mapa completo.

var ancho: int = 0
var alto: int = 0
var espesor_humedo_um := PackedFloat32Array()
var area_m2 := PackedFloat32Array()
## Sólidos en volumen / 100 del producto: espesor seco = húmedo × fraccion_solidos.
var fraccion_solidos: float = 0.0


## Agrupa un mapa completo (ancho_mapa × alto_mapa) en celdas de hasta lado_maximo por lado.
static func desde_mapa(espesor: PackedFloat32Array, areas: PackedFloat32Array,
		ancho_mapa: int, alto_mapa: int, lado_maximo: int, fraccion_solidos_: float) -> DatosEspesor:
	var datos := DatosEspesor.new()
	var bloque := maxi(ceili(float(maxi(ancho_mapa, alto_mapa)) / maxf(lado_maximo, 1)), 1)
	datos.ancho = ceili(float(ancho_mapa) / bloque)
	datos.alto = ceili(float(alto_mapa) / bloque)
	datos.fraccion_solidos = fraccion_solidos_
	var n := datos.ancho * datos.alto
	var volumen := PackedFloat64Array()
	volumen.resize(n)
	var area := PackedFloat64Array()
	area.resize(n)
	for y in alto_mapa:
		@warning_ignore("integer_division")
		var fila := (y / bloque) * datos.ancho
		for x in ancho_mapa:
			var i := y * ancho_mapa + x
			var a := areas[i]
			if a <= 0.0:
				continue
			@warning_ignore("integer_division")
			var celda := fila + x / bloque
			volumen[celda] += espesor[i] * a
			area[celda] += a
	datos.espesor_humedo_um.resize(n)
	datos.area_m2.resize(n)
	for c in n:
		datos.area_m2[c] = area[c]
		datos.espesor_humedo_um[c] = volumen[c] / area[c] if area[c] > 0.0 else 0.0
	return datos


func indice(x: int, y: int) -> int:
	return y * ancho + x


func pertenece_a_pieza(i: int) -> bool:
	return area_m2[i] > 0.0


func espesor_seco_um(i: int) -> float:
	return espesor_humedo_um[i] * fraccion_solidos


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
		total += espesor_humedo_um[i] * area_m2[i]
	return total


## Espesor húmedo medio sobre la pieza (µm), ponderado por área.
func espesor_humedo_medio_um() -> float:
	var area := area_total_m2()
	return volumen_humedo_ml() / area if area > 0.0 else 0.0


## Imagen de un canal (FORMAT_RF) con el espesor húmedo (µm) de cada celda.
func imagen_espesor_humedo() -> Image:
	return Image.create_from_data(ancho, alto, false, Image.FORMAT_RF, espesor_humedo_um.to_byte_array())
