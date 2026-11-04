class_name ZonasMapa
extends RefCounted
## Zona de evaluación de cada texel del mapa de espesor.
##
## Sale de las zonas de la ficha de la pieza (FichaPieza.zonas), rasterizadas con
## ZonaEvaluacion.rasterizar() a la resolución del mapa. Las zonas de una ficha
## pueden solaparse ("general" cubre toda la chapa y "bordes" solo una franja):
## cada texel se queda con la ÚLTIMA zona de la lista que lo contiene, por eso las
## fichas ponen primero la zona general y después las particulares.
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


## Zonas de la pieza sobre un mapa de espesor.
static func desde_pieza(pieza: FichaPieza, mapa: MapaEspesor) -> ZonasMapa:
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
	var resto := -1
	for i in n:
		if mapa.area_m2[i] > 0.0 and resultado.indices[i] == SIN_PIEZA:
			if resto < 0:
				resultado.zonas.append(zona_resto())
				resto = resultado.zonas.size() - 1
			resultado.indices[i] = resto
	return resultado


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
