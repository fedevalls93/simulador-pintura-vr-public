class_name PiezaMontada
extends Node3D
## Pieza ya construida: malla, colisión para el rayo de la pistola y capas de
## visualización (mapa de calor, zonas críticas). La crea CatalogoPiezas.crear().
##
## Interfaz para otros módulos:
##   - Está en el grupo "pieza". Su StaticBody3D está en la capa de física 2,
##     "piezas" (project.godot): es con la que choca el rayo de medida de gun/.
##   - obtener_malla(): el MeshInstance3D; la superficie 0 es la cara pintable.
##   - Si existe la clase global SuperficiePintable (paint/), se le añade como
##     hija de la malla al entrar en escena.

const GRUPO := &"pieza"
## Capa de física de las piezas (número de capa, 1–32). Se llama "piezas" en project.godot.
const CAPA_FISICA_PIEZAS := 2
const SHADER_SUPERPOSICION := preload("res://pieces/materiales/superposicion.gdshader")
const MATERIAL_CHAPA := preload("res://pieces/materiales/chapa_aluminio.tres")

## Ficha de la que sale la pieza.
var ficha: FichaPieza = null
## Metros por unidad UV de la cara pintable (0 si no se conoce).
var metros_por_unidad_uv: float = 0.0
## Punto local por donde la sujeta el caballete.
var anclaje_m: Vector3 = Vector3.ZERO

var _malla_instancia: MeshInstance3D = null
var _material_superposicion: ShaderMaterial = null


## Prepara los nodos hijos. Se llama antes de añadir la pieza al árbol.
func configurar(ficha_pieza: FichaPieza, malla: ArrayMesh, metros_uv: float, anclaje: Vector3) -> void:
	ficha = ficha_pieza
	metros_por_unidad_uv = metros_uv
	anclaje_m = anclaje
	name = "Pieza_%s" % ficha_pieza.id
	add_to_group(GRUPO)

	_malla_instancia = MeshInstance3D.new()
	_malla_instancia.name = "Malla"
	_malla_instancia.mesh = malla
	for superficie in malla.get_surface_count():
		_malla_instancia.set_surface_override_material(superficie, MATERIAL_CHAPA)
	add_child(_malla_instancia)

	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Cuerpo"
	# Solo en la capa "piezas" y sin detectar nada: es un blanco para el rayo de gun/.
	cuerpo.collision_layer = 0
	cuerpo.set_collision_layer_value(CAPA_FISICA_PIEZAS, true)
	cuerpo.collision_mask = 0
	var colision := CollisionShape3D.new()
	colision.name = "Colision"
	colision.shape = malla.create_trimesh_shape()
	cuerpo.add_child(colision)
	add_child(cuerpo)

	_material_superposicion = ShaderMaterial.new()
	_material_superposicion.shader = SHADER_SUPERPOSICION


func _ready() -> void:
	_anadir_superficie_pintable()


func obtener_malla() -> MeshInstance3D:
	return _malla_instancia


## Pinta encima de la cara pintable una textura en espacio UV (mapa de calor,
## zonas…). opacidad 1 = tapa el acabado por completo.
func mostrar_superposicion(textura: Texture2D, opacidad: float = 1.0) -> void:
	if _malla_instancia == null or textura == null:
		return
	_material_superposicion.set_shader_parameter(&"textura", textura)
	_material_superposicion.set_shader_parameter(&"opacidad", opacidad)
	_malla_instancia.material_overlay = _material_superposicion


func ocultar_superposicion() -> void:
	if _malla_instancia != null:
		_malla_instancia.material_overlay = null


func superposicion_visible() -> bool:
	return _malla_instancia != null and _malla_instancia.material_overlay != null


## Añade el componente de paint/ si ya existe en el proyecto.
func _anadir_superficie_pintable() -> void:
	if _malla_instancia == null:
		return
	for clase: Dictionary in ProjectSettings.get_global_class_list():
		if clase.get("class") == &"SuperficiePintable":
			var script := load(str(clase["path"])) as Script
			if script != null and script.can_instantiate():
				var componente: Object = script.new()
				if componente is Node:
					(componente as Node).name = "SuperficiePintable"
					_malla_instancia.add_child(componente)
				elif componente != null and not (componente is RefCounted):
					componente.free()
			return
