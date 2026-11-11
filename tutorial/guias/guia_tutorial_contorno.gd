class_name GuiaTutorialContorno
extends Node3D
## Guía del paso «Bordes primero»: el contorno de la pieza (el centro de la franja de los
## bordes) dibujado sobre la cara pintable, por tramos: ámbar = falta repasarlo, verde = ya
## repasado. Las esquinas llevan una marca más ancha (son lo primero que se olvida).
##
## Solo dibuja (sin colisión). La malla se rehace únicamente cuando cambia algún tramo, nunca
## por frame. Las coordenadas son las de la pieza (pieces/: origen en el centro, X a la
## derecha, Y hacia arriba, la cara pintable mira a +Z); se pega a la cara con
## separacion_superficie_m (pieza plana: la del tutorial es el panel plano).

@export var anchura_m: float = 0.008
@export var separacion_superficie_m: float = 0.003
@export var color_pendiente: Color = TemaIndustrial.ACENTO
@export var color_hecho: Color = TemaIndustrial.BIEN

## Pieza sobre la que está (null = oculta).
var pieza: Node3D = null
## Tramos dibujados (copia de los del comprobador).
var tramos: PackedByteArray = PackedByteArray()

var _malla: MeshInstance3D = null
var _material: StandardMaterial3D = null
var _comprobador: ComprobadorTutorialBordes = null
var _z: float = 0.0


func _ready() -> void:
	top_level = true
	visible = false
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.render_priority = 1
	_malla = MeshInstance3D.new()
	_malla.name = "Malla"
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malla.material_override = _material
	add_child(_malla)


## Enseña el contorno de la pieza con el estado de los tramos del comprobador.
func mostrar(pieza_montada: Node3D, ficha: FichaPieza, comprobador: ComprobadorTutorialBordes) -> void:
	if pieza_montada == null or ficha == null or comprobador == null:
		ocultar()
		return
	pieza = pieza_montada
	_comprobador = comprobador
	_z = ficha.dimensiones_m.z / 2.0 + separacion_superficie_m
	tramos = PackedByteArray()
	actualizar()
	global_transform = pieza.global_transform
	visible = true


## Rehace la malla si ha cambiado algún tramo.
func actualizar() -> void:
	if _comprobador == null or (tramos == _comprobador.tramos and _malla.mesh != null):
		return
	tramos = _comprobador.tramos.duplicate()
	_construir_malla()


func ocultar() -> void:
	visible = false
	pieza = null
	_comprobador = null


func _process(_delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(pieza) or not pieza.is_inside_tree():
		ocultar()
		return
	global_transform = pieza.global_transform


func _construir_malla() -> void:
	var n := tramos.size()
	if n == 0:
		_malla.mesh = null
		return
	var vertices := PackedVector3Array()
	var colores := PackedColorArray()
	var media := anchura_m / 2.0
	# Varios puntos por tramo para que doble bien en las esquinas.
	const PUNTOS_POR_TRAMO := 4
	for k in n:
		var color := color_hecho if tramos[k] == 1 else color_pendiente
		for j in PUNTOS_POR_TRAMO:
			var f0 := (k + float(j) / PUNTOS_POR_TRAMO) / n
			var f1 := (k + float(j + 1) / PUNTOS_POR_TRAMO) / n
			var a := _comprobador.punto_contorno(f0)
			var b := _comprobador.punto_contorno(f1)
			var dir := (b - a).normalized()
			if dir.is_zero_approx():
				continue
			var lado := Vector2(-dir.y, dir.x) * media
			_quad(vertices, colores, a + lado, a - lado, b + lado, b - lado, color)
	# Esquinas: un cuadrado más ancho.
	for esquina: Vector2 in _comprobador.esquinas():
		var k := _comprobador.tramo_de(esquina)
		var color := color_hecho if k >= 0 and tramos[k] == 1 else color_pendiente
		var r := anchura_m * 1.5
		_quad(vertices, colores, esquina + Vector2(-r, r), esquina + Vector2(-r, -r), esquina + Vector2(r, r),
			esquina + Vector2(r, -r), color)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colores
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_malla.mesh = malla


func _quad(vertices: PackedVector3Array, colores: PackedColorArray, a1: Vector2, a2: Vector2, b1: Vector2,
		b2: Vector2, color: Color) -> void:
	for p: Vector2 in [a1, a2, b1, b1, a2, b2]:
		vertices.append(Vector3(p.x, p.y, _z))
		colores.append(color)
