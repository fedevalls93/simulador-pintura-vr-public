class_name MallasSimples
extends RefCounted
## Mallas pequeñas para la mesa de preparación: se juntan varias piezas (cajas, cilindros, rectángulos y textos) en UNA sola malla
## con el color de cada una en los vértices, de modo que toda la mesa se dibuja con un solo material sin sombreado y en pocas
## llamadas de dibujo (las Pico van justas de GPU). Sin texturas, sin luces, sin sombras. Los textos que van sobre un bote redondo
## (etiquetas, escalas del vaso, rótulo de la copa) son geometría (TextMesh) enrollada sobre el cilindro: se leen pegados al bote y
## no añaden ni una llamada de dibujo ni transparencia (cuestan unos 18 triángulos por letra).


## Una pieza para fusionar. envolver_radio > 0: la pieza (centrada en x = 0, cara hacia +Z) se enrolla sobre un cilindro vertical de
## ese radio (su x pasa a ser el arco), antes de aplicar la pose. Con la clave «mapa» (un Callable de Vector3 a Vector3), cada vértice se
## lleva a donde diga el mapa en vez de enrollarlo y aplicar la pose (las marcas del vaso medidor, pegadas a su pared de tronco de cono).
static func parte(malla: PrimitiveMesh, pose: Transform3D, color: Color, envolver_radio: float = 0.0) -> Dictionary:
	return {"malla": malla, "pose": pose, "color": color, "envolver": envolver_radio}


## Rectángulo plano (cara hacia +Z) de ese ancho y alto: 2 triángulos.
static func rectangulo(tamano: Vector2) -> QuadMesh:
	var m := QuadMesh.new()
	m.size = tamano
	return m


## Texto como geometría plana (cara hacia +Z, centrado), con letras de `alto_m` de alto (mayúsculas). Varias líneas con «\n».
## Con `fuente` (p. ej. una negrita), el tamaño se calibra con la mayúscula de ESA fuente (alto_mayuscula_px) en vez de suponer la de la
## fuente por defecto.
static func texto(cadena: String, alto_m: float, fuente: Font = null) -> TextMesh:
	var m := TextMesh.new()
	m.text = cadena
	m.font_size = 16
	if fuente != null:
		m.font = fuente
		m.pixel_size = alto_m / maxf(alto_mayuscula_px(fuente), 0.001)
	else:
		# Con font_size 16, una mayúscula mide unos 0,75 × 16 píxeles de la fuente por defecto.
		m.pixel_size = alto_m / 12.0
	m.depth = 0.0
	m.curve_step = 2.0
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return m


## Alto (en unidades de TextMesh con pixel_size 1 y font_size 16) de una mayúscula de esa fuente: se mide con la «H».
static func alto_mayuscula_px(fuente: Font) -> float:
	var h := TextMesh.new()
	h.text = "H"
	h.font = fuente
	h.font_size = 16
	h.pixel_size = 1.0
	h.depth = 0.0
	return h.get_aabb().size.y


static func caja(tamano: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = tamano
	return m


## Cilindro (o cono si los radios difieren): su centro está a media altura.
static func cilindro(radio_sup: float, radio_inf: float, alto: float, segmentos: int = 16, tapa_arriba: bool = true,
		tapa_abajo: bool = true) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radio_sup
	m.bottom_radius = radio_inf
	m.height = alto
	m.radial_segments = segmentos
	# Sin anillos intermedios: cada lado es un solo rectángulo (2 triángulos por segmento).
	m.rings = 0
	m.cap_top = tapa_arriba
	m.cap_bottom = tapa_abajo
	return m


## Junta las piezas en una sola malla con el color de cada una en los vértices.
static func fusionar(partes: Array) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colores := PackedColorArray()
	var indices := PackedInt32Array()
	for p: Dictionary in partes:
		var malla: PrimitiveMesh = p["malla"]
		var pose: Transform3D = p["pose"]
		var radio := float(p.get("envolver", 0.0))
		var mapa: Callable = p.get("mapa", Callable())
		var arrays := malla.get_mesh_arrays()
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var base := vertices.size()
		for punto in v:
			if mapa.is_valid():
				vertices.append(mapa.call(punto))
				colores.append(p["color"])
				continue
			if radio > 0.0:
				var angulo := punto.x / radio
				punto = Vector3(sin(angulo) * (radio + punto.z), punto.y, cos(angulo) * (radio + punto.z))
			vertices.append(pose * punto)
			colores.append(p["color"])
		var i: Variant = arrays[Mesh.ARRAY_INDEX]
		if i is PackedInt32Array and not (i as PackedInt32Array).is_empty():
			for k in (i as PackedInt32Array):
				indices.append(base + k)
		else:
			for k in v.size():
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
