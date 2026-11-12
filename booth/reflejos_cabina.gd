class_name ReflejosCabina
extends RefCounted
## Reflejos de la cabina en la pieza: la panorámica 360° que renderiza Cycles desde el centro de
## la pieza (tools/blender/crear_cabina.py, assets/cabina/) puesta como cielo de un Environment.
## El cielo no se dibuja (el fondo es un color y la cabina lo tapa todo): solo se usa para los
## reflejos. Godot lo convierte una vez en un mapa de radiancia y leerlo cuesta poco en cada píxel
## de la pieza. La luz ambiente sigue siendo un color fijo: si saliera del cielo, las luminarias,
## muy brillantes, iluminarían toda la pieza.
##
## La usan Cabina (su Entorno) y la portada (el entorno de sus cámaras).

static var _cielos := {}


## Cielo con la panorámica de la ruta indicada (la de data/cabina/ si va vacía). Se carga una vez.
static func cielo(ruta: String = "") -> Sky:
	if ruta.is_empty():
		ruta = FichaCabina.por_defecto().ruta_panoramica
	if _cielos.has(ruta):
		return _cielos[ruta]
	var textura := load(ruta) as Texture2D
	if textura == null:
		push_error("ReflejosCabina: no se puede cargar la panorámica %s." % ruta)
		return null
	var material := PanoramaSkyMaterial.new()
	material.panorama = textura
	var resultado := Sky.new()
	resultado.sky_material = material
	# Se calcula una vez (el cielo no cambia) con muestreo de calidad: las luminarias son puntos muy
	# brillantes y con el muestreo rápido salen motas en los reflejos borrosos.
	resultado.process_mode = Sky.PROCESS_MODE_QUALITY
	resultado.radiance_size = Sky.RADIANCE_SIZE_256
	_cielos[ruta] = resultado
	return resultado


## Pone (activado = true) o quita los reflejos de la panorámica en un entorno.
static func aplicar(entorno: Environment, activado: bool, ruta: String = "") -> void:
	var sky := cielo(ruta) if activado else null
	if sky != null:
		entorno.sky = sky
		entorno.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	else:
		entorno.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
