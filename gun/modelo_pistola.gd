class_name ModeloPistola
extends Node3D
## Geometría de la pistola: carga el .glb que toca según el preset de calidad (PC: ≤ 50.000
## triángulos; Pico: ≤ 10.000) y lo cuelga como hijo. El .glb ya viene en metros, con el
## origen en el agarre, −Z hacia delante y +Y hacia arriba (lo genera tools/blender/convertir_pistola.py).
##
## Si el modelo tiene un nodo llamado "Gatillo", Pistola lo puede mover (ver Pistola.NODO_GATILLO).

## Modelo que se usa si el preset no indica ninguno.
const RUTA_POR_DEFECTO := "res://assets/pistola/pistola_pc.glb"

## Qué .glb toca para un preset (PresetCalidad.ruta_modelo_pistola); el de PC si no hay preset.
static func ruta_para(preset: PresetCalidad) -> String:
	if preset != null and not preset.ruta_modelo_pistola.is_empty():
		return preset.ruta_modelo_pistola
	return RUTA_POR_DEFECTO


func _ready() -> void:
	var calidad := get_node_or_null("/root/Calidad")
	var preset: PresetCalidad = calidad.get("preset_actual") if calidad != null else null
	var escena := load(ruta_para(preset)) as PackedScene
	if escena == null:
		push_error("ModeloPistola: no se puede cargar %s." % ruta_para(preset))
		return
	var modelo := escena.instantiate()
	modelo.name = "Geometria"
	add_child(modelo)
