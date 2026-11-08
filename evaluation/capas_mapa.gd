class_name CapasMapa
extends RefCounted
## Lee las capas de la aplicación que paint/ manda con el mapa de espesor como
## metadato (CapasPintura.META: pulverizado seco, manos, chorreras, presión…).
## Si el mapa no las trae (tests con mapas fabricados, mapas antiguos), todo vale 0
## y no hay chorreras.

const META := &"capas_pintura"


## Las capas del mapa (diccionario vacío si no trae).
static func de(mapa: MapaEspesor) -> Dictionary:
	if mapa == null or not mapa.has_meta(META):
		return {}
	var capas: Variant = mapa.get_meta(META)
	return capas if capas is Dictionary else {}


## Una capa por texel (vacía si no está o no tiene el tamaño del mapa).
static func capa(mapa: MapaEspesor, nombre: String) -> PackedFloat32Array:
	var valores: Variant = de(mapa).get(nombre)
	if valores is PackedFloat32Array and (valores as PackedFloat32Array).size() == mapa.num_texels():
		return valores
	return PackedFloat32Array()


## Lo que ha caído la pintura en cada texel (m): las chorreras. Vacío si no hay capas.
static func chorreras_m(mapa: MapaEspesor) -> PackedFloat32Array:
	return capa(mapa, "descuelgue_m")


## Un dato de la práctica que viaja con las capas (p. ej. "presion_aire_bar").
static func dato(mapa: MapaEspesor, clave: String, por_defecto: Variant = null) -> Variant:
	return de(mapa).get(clave, por_defecto)
