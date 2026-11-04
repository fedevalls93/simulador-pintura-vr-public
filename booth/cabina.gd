class_name Cabina
extends Node3D
## Cabina de pintura: el escenario estático donde se pinta.
##
## Interfaz pública (lo único que deben usar los demás módulos):
##   obtener_punto_pieza()  -> dónde se coloca la pieza.
##   obtener_punto_alumno() -> dónde aparece el alumno.
##   obtener_aabb_interior() -> caja interior de la cabina (suelo a techo).
## No usa EventBus. Escucha Calidad.preset_aplicado para ajustar sus luces y su entorno.
##
## La geometría y las luces cuelgan del nodo "Geometria", que es lo que se
## sustituye cuando llegue la cabina de Blender (ver booth/README.md).

@onready var _geometria: Node3D = $Geometria
@onready var _punto_pieza: Marker3D = $PuntoPieza
@onready var _punto_alumno: Marker3D = $PuntoAlumno
@onready var _entorno: WorldEnvironment = $Entorno


func _ready() -> void:
	var calidad := get_node_or_null(^"/root/Calidad")
	if calidad == null:
		return
	calidad.preset_aplicado.connect(aplicar_calidad)
	if calidad.preset_actual != null:
		aplicar_calidad(calidad.preset_actual)


## Transform global del sitio de la pieza: su origen es el centro de la pieza y su
## eje -Z (el "delante" de Godot) mira hacia el alumno.
func obtener_punto_pieza() -> Transform3D:
	return _punto_pieza.global_transform


## Transform global del sitio del alumno: su origen está en el suelo y su eje -Z
## mira hacia la pieza.
func obtener_punto_alumno() -> Transform3D:
	return _punto_alumno.global_transform


## Caja interior de la cabina en coordenadas globales.
func obtener_aabb_interior() -> AABB:
	if _geometria.has_method(&"aabb_interior"):
		return global_transform * (_geometria.call(&"aabb_interior") as AABB)
	return AABB()


## Todas las luces de la cabina (también las generadas por código).
func luces() -> Array[Light3D]:
	var resultado: Array[Light3D] = []
	for nodo: Node in _geometria.find_children("*", "Light3D", true, false):
		resultado.append(nodo as Light3D)
	return resultado


## Ajusta luces y entorno al preset de calidad.
func aplicar_calidad(preset: PresetCalidad) -> void:
	for luz: Light3D in luces():
		luz.shadow_enabled = preset.sombras_activadas
	if _entorno.environment != null:
		_entorno.environment.glow_enabled = preset.glow_activado
