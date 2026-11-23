class_name ZonasMapa
extends RefCounted
## Zona de evaluación de cada texel del mapa de espesor.
##
## Sale de las zonas de la ficha de la pieza (FichaPieza.zonas), rasterizadas con
## ZonaEvaluacion.rasterizar() a la resolución del mapa. Las zonas de una ficha
## pueden solaparse ("general" cubre toda la chapa y "bordes" solo una franja):
## cada texel se queda con la ÚLTIMA zona de la lista que lo contiene, por eso las
## fichas ponen primero la zona general y después las particulares.
## Los cantos de la chapa (pieces/ConstructorLamina) están en el mapa como una franja
## pegada al contorno de la cara, justo fuera de los rectángulos de las zonas: cada
## texel de canto se queda con la zona del texel de la cara más cercano (a menos de
## `distancia_cantos_m`), así el canto del borde cuenta en la zona "bordes" como el
## borde mismo (cobertura, sin cubrir…).
## Los texels de la pieza que no caen en ninguna zona van a una zona "resto"
## (peso 1, no crítica) que solo existe si hace falta.

## Índice de los texels que no son de la pieza (área 0 en el mapa).
const SIN_PIEZA := 255
const ID_RESTO := "resto"
## Como mucho 255 zonas: el índice 255 está reservado para SIN_PIEZA.
const MAXIMO_ZONAS := 255

## Índice de zona de cada texel (posición en `zonas`) o SIN_PIEZA.
var indices := PackedByteArray()
## Zonas que aparecen en el mapa, en el orden de la ficha (más "resto" al final si hace falta).
var zonas: Array[ZonaEvaluacion] = []


## Zonas de la pieza sobre un mapa de espesor. distancia_cantos_m: hasta qué distancia
## (m) un texel fuera de las zonas de la ficha se une a la zona más cercana (los cantos;
## CriteriosEvaluacion.distancia_canto_m). 0 = no se une ninguno.
static func desde_pieza(pieza: FichaPieza, mapa: MapaEspesor, distancia_cantos_m: float = 0.0) -> ZonasMapa:
	var resultado := ZonasMapa.new()
	var n := mapa.num_texels()
	resultado.indices.resize(n)
	resultado.indices.fill(SIN_PIEZA)
	var propias: Array[ZonaEvaluacion] = []
	if pieza != null:
		for zona: ZonaEvaluacion in pieza.zonas:
			if zona != null:
				propias.append(zona)
	if propias.size() >= MAXIMO_ZONAS:
		push_error("ZonasMapa: la pieza '%s' tiene demasiadas zonas (máximo %d)." % [pieza.id, MAXIMO_ZONAS - 1])
		propias.resize(MAXIMO_ZONAS - 1)
	resultado.zonas = propias
	for z in propias.size():
		var mascara := propias[z].rasterizar(mapa.ancho, mapa.alto).get_data()
		for i in n:
			if mascara[i] >= 128 and mapa.area_m2[i] > 0.0:
				resultado.indices[i] = z
	resultado._unir_cantos(mapa, distancia_cantos_m)
	var resto := -1
	for i in n:
		if mapa.area_m2[i] > 0.0 and resultado.indices[i] == SIN_PIEZA:
			if resto < 0:
				resultado.zonas.append(zona_resto())
				resto = resultado.zonas.size() - 1
			resultado.indices[i] = resto
	return resultado


## Texels con área sin zona a menos de distancia_m (en pasos de texel) de uno con zona:
## toman la zona de ese (crecimiento por capas desde las zonas, con los 8 vecinos para
## que las esquinas del canto lleguen igual que los lados).
func _unir_cantos(mapa: MapaEspesor, distancia_m: float) -> void:
	if distancia_m <= 0.0 or mapa.ancho <= 0 or mapa.alto <= 0 or mapa.tamano_m.x <= 0.0 or mapa.tamano_m.y <= 0.0:
		return
	var lado_m := 0.5 * (mapa.tamano_m.x / mapa.ancho + mapa.tamano_m.y / mapa.alto)
	var pasos := floori(distancia_m / lado_m)
	var frente := PackedInt32Array()
	for i in indices.size():
		if indices[i] != SIN_PIEZA:
			frente.append(i)
	for paso in pasos:
		var siguiente := PackedInt32Array()
		var nuevos := {}
		for i in frente:
			var x := i % mapa.ancho
			@warning_ignore("integer_division")
			var y := i / mapa.ancho
			for vecino: Vector2i in [Vector2i(x + 1, y), Vector2i(x - 1, y), Vector2i(x, y + 1), Vector2i(x, y - 1),
					Vector2i(x + 1, y + 1), Vector2i(x - 1, y + 1), Vector2i(x + 1, y - 1), Vector2i(x - 1, y - 1)]:
				if vecino.x < 0 or vecino.y < 0 or vecino.x >= mapa.ancho or vecino.y >= mapa.alto:
					continue
				var j := mapa.indice(vecino.x, vecino.y)
				if indices[j] == SIN_PIEZA and mapa.area_m2[j] > 0.0 and not nuevos.has(j):
					nuevos[j] = indices[i]
					siguiente.append(j)
		if siguiente.is_empty():
			return
		for j: int in nuevos:
			indices[j] = nuevos[j]
		frente = siguiente


## Zona para los texels de la pieza que no están en ninguna zona de la ficha.
static func zona_resto() -> ZonaEvaluacion:
	var zona := ZonaEvaluacion.new()
	zona.id = ID_RESTO
	zona.nombre = "Resto de la pieza"
	zona.tipo = "general"
	zona.peso = 1.0
	zona.critica = false
	return zona


func num_zonas() -> int:
	return zonas.size()


## Zona del texel i (SIN_PIEZA si no es de la pieza).
func zona_de(i: int) -> int:
	return indices[i]


func zona(z: int) -> ZonaEvaluacion:
	return zonas[z] if z >= 0 and z < zonas.size() else null


func id(z: int) -> String:
	var zona_z := zona(z)
	return zona_z.id if zona_z != null else ""


func nombre(z: int) -> String:
	var zona_z := zona(z)
	if zona_z == null:
		return "zona %d" % z
	return zona_z.nombre if not zona_z.nombre.is_empty() else zona_z.id


func peso(z: int) -> float:
	var zona_z := zona(z)
	return zona_z.peso if zona_z != null else 1.0


func es_critica(z: int) -> bool:
	var zona_z := zona(z)
	return zona_z != null and zona_z.critica
