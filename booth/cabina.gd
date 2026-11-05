class_name Cabina
extends Node3D
## Cabina de pintura: el escenario estático donde se pinta.
##
## Interfaz pública (lo único que deben usar los demás módulos):
##   obtener_punto_pieza()  -> dónde se coloca la pieza.
##   obtener_punto_alumno() -> dónde aparece el alumno.
##   obtener_aabb_interior() -> caja interior de la cabina (suelo a techo).
##   luces() / luz_simple()  -> luces del techo y luz única de las Pico.
## No usa EventBus. Escucha Calidad.preset_aplicado para ajustar luces, sonda de
## reflejos, materiales y entorno (aplicar_calidad).
##
## La geometría y las luces cuelgan del nodo "Geometria", que es lo que se
## sustituye cuando llegue la cabina de Blender (ver booth/README.md).

@onready var _geometria: Node3D = $Geometria
@onready var _punto_pieza: Marker3D = $PuntoPieza
@onready var _punto_alumno: Marker3D = $PuntoAlumno
@onready var _entorno: WorldEnvironment = $Entorno
@onready var _sonda: ReflectionProbe = $SondaReflejos
@onready var _luz_simple: DirectionalLight3D = $LuzSimple

## Cómo eran los materiales de la cabina antes de simplificarlos:
## material -> [shading_mode, specular_mode, metallic]. Para poder volver atrás.
var _materiales_originales: Dictionary = {}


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


## Las luces del techo de la cabina (también las generadas por código). Son las
## que se hornean. No incluye la luz simple (luz_simple()).
func luces() -> Array[Light3D]:
	var resultado: Array[Light3D] = []
	for nodo: Node in _geometria.find_children("*", "Light3D", true, false):
		resultado.append(nodo as Light3D)
	return resultado


## Luz direccional única, sin sombras, que sustituye a las del techo cuando el
## preset pide iluminación simple (Pico). No entra en el horneado.
func luz_simple() -> DirectionalLight3D:
	return _luz_simple


## Ajusta luces, sonda de reflejos, materiales y entorno al preset de calidad.
func aplicar_calidad(preset: PresetCalidad) -> void:
	for luz: Light3D in luces():
		luz.visible = not preset.iluminacion_simple
		luz.shadow_enabled = preset.sombras_activadas
	_luz_simple.visible = preset.iluminacion_simple
	_luz_simple.shadow_enabled = false
	_sonda.visible = preset.sonda_reflejos_activada
	_simplificar_materiales(preset.materiales_cabina_simples)
	if _entorno.environment != null:
		_entorno.environment.glow_enabled = preset.glow_activado


## Materiales de la cabina por vértice, sin brillo especular ni metal (si = true), o
## como eran (si = false). Solo toca los StandardMaterial3D de "Geometria".
func _simplificar_materiales(si: bool) -> void:
	for material: BaseMaterial3D in _materiales_cabina():
		if si:
			if not _materiales_originales.has(material):
				_materiales_originales[material] = [material.shading_mode, material.specular_mode,
					material.metallic]
			material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
			material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			material.metallic = 0.0
		elif _materiales_originales.has(material):
			var original: Array = _materiales_originales[material]
			material.shading_mode = original[0]
			material.specular_mode = original[1]
			material.metallic = original[2]
	if not si:
		_materiales_originales.clear()


## Materiales (BaseMaterial3D) de las mallas de la cabina, sin repetir.
func _materiales_cabina() -> Array[BaseMaterial3D]:
	var vistos := {}
	var resultado: Array[BaseMaterial3D] = []
	for nodo: Node in _geometria.find_children("*", "MeshInstance3D", true, false):
		var malla := nodo as MeshInstance3D
		if malla.mesh == null:
			continue
		for i in malla.mesh.get_surface_count():
			var material := malla.get_active_material(i) as BaseMaterial3D
			if material != null and not vistos.has(material):
				vistos[material] = true
				resultado.append(material)
	return resultado
