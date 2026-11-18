class_name CabinaModelada
extends Node3D
## Geometría de la cabina modelada en Blender (tools/blender/crear_cabina.py) y las luces que
## iluminan la pieza y la pistola. Es el nodo "Geometria" de booth/cabina.tscn.
##
## Carga el .glb que toca según el preset de calidad (PC: atlas de 4096 px; Pico: 2048 px y menos
## triángulos), como la pistola. La luz de la cabina ya viene HORNEADA con Cycles en el atlas, así
## que la cabina se dibuja SIN sombreado: ninguna luz en tiempo real la toca (no cuesta nada por
## luz) y no proyecta sombras. Los difusores de las luminarias se pintan muy brillantes
## (booth/luminaria.gdshader) para que el barniz los refleje.
##
## Las luces de "Luces" (focos del techo) solo iluminan, en tiempo real, lo que se mueve: la
## pieza y la pistola. No se hornean (light_bake_mode = desactivado): el horneado es el de Blender.

## Nombres de los materiales del .glb (los pone crear_cabina.py).
const MATERIAL_ATLAS := "cabina"
const MATERIAL_LUMINARIA := "luminaria"
const SHADER_LUMINARIA := preload("res://booth/luminaria.gdshader")

## Datos de la cabina (medidas, rutas de los .glb, brillo de las luminarias).
@export var ficha: FichaCabina

var _ruta_cargada := ""
var _modelo: Node3D = null


func _ready() -> void:
	if ficha == null:
		ficha = FichaCabina.por_defecto()
	var calidad := get_node_or_null(^"/root/Calidad")
	var preset: PresetCalidad = calidad.get("preset_actual") if calidad != null else null
	_cargar(ruta_para(preset))
	if calidad != null:
		calidad.preset_aplicado.connect(func(p: PresetCalidad) -> void: _cargar(ruta_para(p)))


## Qué .glb toca para un preset (PresetCalidad.ruta_modelo_cabina); el de PC si no indica ninguno.
func ruta_para(preset: PresetCalidad) -> String:
	if preset != null and not preset.ruta_modelo_cabina.is_empty():
		return preset.ruta_modelo_cabina
	return ficha.ruta_glb_pc


## Caja interior (suelo a techo) en las coordenadas de la cabina. La usa Cabina.
func aabb_interior() -> AABB:
	return ficha.aabb_interior()


## Hasta dónde sube la pared recta (m): por encima, las paredes laterales se doblan en chaflán hacia el
## techo. La usa Cabina.
func altura_pared_recta_m() -> float:
	return ficha.altura_chaflan_m


## El modelo cargado ahora (nodo "Modelo"), o null.
func modelo() -> Node3D:
	return _modelo


func _cargar(ruta: String) -> void:
	if ruta == _ruta_cargada and _modelo != null:
		return
	var escena := load(ruta) as PackedScene
	if escena == null:
		push_error("CabinaModelada: no se puede cargar %s." % ruta)
		return
	if _modelo != null:
		remove_child(_modelo)
		_modelo.queue_free()
	_modelo = escena.instantiate() as Node3D
	_modelo.name = "Modelo"
	add_child(_modelo)
	_ruta_cargada = ruta
	_preparar_mallas(_modelo)


## Materiales sin sombreado (atlas horneado y luminarias), sin sombras y fuera de la GI de Godot.
func _preparar_mallas(raiz: Node) -> void:
	var atlas_por_textura := {}
	var luminaria := ShaderMaterial.new()
	luminaria.shader = SHADER_LUMINARIA
	luminaria.set_shader_parameter(&"energia", ficha.energia_luminarias)
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var malla := nodo as MeshInstance3D
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		malla.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for i in malla.mesh.get_surface_count():
			var original := malla.mesh.surface_get_material(i)
			var nombre := original.resource_name if original != null else ""
			if nombre == MATERIAL_LUMINARIA:
				malla.set_surface_override_material(i, luminaria)
			elif nombre == MATERIAL_ATLAS and original is BaseMaterial3D:
				var textura := (original as BaseMaterial3D).albedo_texture
				if not atlas_por_textura.has(textura):
					atlas_por_textura[textura] = _material_atlas(textura)
				malla.set_surface_override_material(i, atlas_por_textura[textura])
			else:
				push_warning("CabinaModelada: material inesperado '%s' en %s." % [nombre, malla.name])


func _material_atlas(textura: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = MATERIAL_ATLAS
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = textura
	# El suelo y el techo se ven muy de lado: sin filtrado anisótropo la rejilla se emborrona.
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material
