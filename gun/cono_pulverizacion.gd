class_name ConoPulverizacion
extends MeshInstance3D
## Dibujo semitransparente del abanico de pulverización (modo de aprendizaje).
##
## Es solo una ayuda visual: no interviene en la pintura ni en la evaluación.
## Va colgado de la punta de la boquilla. Convención de ejes (la de la punta):
## -Z = eje de pulverización, +X = eje mayor del abanico.
##
## La malla es un cono elíptico unidad (vértice en el origen, base de radio 1
## en z = -1) y se escala en cada frame a las medidas reales del abanico.

## Color del cono (el alfa lo pone el gatillo).
@export var color: Color = Color(0.45, 0.75, 1.0)
## Opacidad con el gatillo suelto.
@export_range(0.0, 1.0) var opacidad_reposo: float = 0.06
## Opacidad con el gatillo a fondo.
@export_range(0.0, 1.0) var opacidad_maxima: float = 0.3
## Largo del cono cuando la pistola no apunta a la pieza (m).
@export var longitud_sin_impacto_m: float = 0.25
## Número de lados de la elipse.
@export_range(8, 128) var segmentos: int = 32

const _ESCALA_MINIMA := 0.0001

var _material: StandardMaterial3D


func _ready() -> void:
	mesh = crear_malla_cono(segmentos)
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.albedo_color = Color(color, opacidad_reposo)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ajusta el cono a la muestra actual.
## semi_ancho_por_metro / semi_alto_por_metro: semiejes de la elipse a 1 m de la boquilla.
## longitud_m: hasta dónde se dibuja (≤ 0 → longitud_sin_impacto_m).
## apertura: gatillo 0–1 (más opaco cuanto más apretado).
func actualizar(semi_ancho_por_metro: float, semi_alto_por_metro: float, longitud_m: float, apertura: float) -> void:
	var largo := longitud_m if longitud_m > 0.0 else longitud_sin_impacto_m
	scale = Vector3(
		maxf(semi_ancho_por_metro * largo, _ESCALA_MINIMA),
		maxf(semi_alto_por_metro * largo, _ESCALA_MINIMA),
		maxf(largo, _ESCALA_MINIMA))
	if _material != null:
		_material.albedo_color = Color(color, lerpf(opacidad_reposo, opacidad_maxima, clampf(apertura, 0.0, 1.0)))


## Cono elíptico unidad: vértice en el origen y base circular de radio 1 en z = -1.
static func crear_malla_cono(n_segmentos: int) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var centro_base := Vector3(0.0, 0.0, -1.0)
	for i in n_segmentos:
		var a0 := TAU * i / n_segmentos
		var a1 := TAU * (i + 1) / n_segmentos
		var p0 := Vector3(cos(a0), sin(a0), -1.0)
		var p1 := Vector3(cos(a1), sin(a1), -1.0)
		# Lateral.
		vertices.append(Vector3.ZERO)
		vertices.append(p0)
		vertices.append(p1)
		# Base (la huella del abanico sobre la pieza).
		vertices.append(centro_base)
		vertices.append(p1)
		vertices.append(p0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malla
