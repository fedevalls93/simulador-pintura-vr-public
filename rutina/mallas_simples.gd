class_name MallasSimples
extends RefCounted
## Mallas pequeñas para la mesa de preparación: se juntan varias piezas (cajas y cilindros) en UNA sola malla con
## el color de cada una en los vértices, de modo que toda la mesa se dibuja con un solo material sin sombreado y en
## pocas llamadas de dibujo (las Pico van justas de GPU). Sin texturas, sin luces, sin sombras.


## Una pieza para fusionar.
static func parte(malla: PrimitiveMesh, pose: Transform3D, color: Color) -> Dictionary:
	return {"malla": malla, "pose": pose, "color": color}


static func caja(tamano: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = tamano
	return m


## Cilindro (o cono si los radios difieren): su centro está a media altura.
static func cilindro(radio_sup: float, radio_inf: float, alto: float, segmentos: int = 16) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radio_sup
	m.bottom_radius = radio_inf
	m.height = alto
	m.radial_segments = segmentos
	m.rings = 1
	return m


## Junta las piezas en una sola malla con el color de cada una en los vértices.
static func fusionar(partes: Array) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colores := PackedColorArray()
	var indices := PackedInt32Array()
	for p: Dictionary in partes:
		var malla: PrimitiveMesh = p["malla"]
		var pose: Transform3D = p["pose"]
		var arrays := malla.get_mesh_arrays()
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var i: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var base := vertices.size()
		for punto in v:
			vertices.append(pose * punto)
			colores.append(p["color"])
		for k in i:
			indices.append(base + k)
	var arrays_finales := []
	arrays_finales.resize(Mesh.ARRAY_MAX)
	arrays_finales[Mesh.ARRAY_VERTEX] = vertices
	arrays_finales[Mesh.ARRAY_COLOR] = colores
	arrays_finales[Mesh.ARRAY_INDEX] = indices
	var resultado := ArrayMesh.new()
	resultado.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_finales)
	return resultado


## Material sin sombreado que dibuja el color de los vértices. Sin culling (las mallas son diminutas).
static func material_opaco() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Material sin sombreado de un solo color (con transparencia si el color la lleva).
static func material_color(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
