extends GutTest
## Cabina modelada en Blender (booth/, assets/cabina/): medidas, presupuesto de los .glb, luz
## horneada sin sombreado, reflejos, puntos de pieza y alumno, y respuesta a los presets de calidad.

const ESCENA_CABINA := preload("res://booth/cabina.tscn")
const TOLERANCIA_M := 0.01

var _cabina: Cabina
var _preset_original: PresetCalidad


func before_each() -> void:
	_preset_original = Calidad.preset_actual
	_cabina = ESCENA_CABINA.instantiate()
	add_child_autofree(_cabina)


func after_each() -> void:
	Calidad.aplicar(_preset_original)


func _mallas() -> Array[Node]:
	return _cabina.get_node("Geometria").find_children("*", "MeshInstance3D", true, false)


func test_medidas_de_cabina_industrial() -> void:
	var interior := _cabina.obtener_aabb_interior()
	assert_almost_eq(interior.size.x, 7.0, 0.5, "largo ~7 m")
	assert_almost_eq(interior.size.z, 4.0, 0.5, "ancho ~4 m")
	assert_almost_eq(interior.size.y, 2.8, 0.3, "alto ~2,8 m")
	assert_almost_eq(interior.position.y, 0.0, TOLERANCIA_M, "el suelo está en y = 0")


func test_tiene_modelo_y_focos() -> void:
	var geometria := _cabina.get_node("Geometria")
	assert_true(geometria is CabinaModelada, "la geometría es la cabina modelada en Blender")
	assert_not_null(geometria.get_node_or_null("Modelo"), "el .glb está cargado")
	assert_eq(geometria.get_node("Luces").get_child_count(), 6, "2 filas de 3 focos")
	for nodo: Node in _cabina.find_children("*", "LightmapGI", true, false):
		fail_test("sobra %s" % nodo.name)


## Triángulos de todas las mallas de una escena.
func _triangulos(raiz: Node) -> int:
	var total := 0
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var malla := (nodo as MeshInstance3D).mesh
		for i in malla.get_surface_count():
			var indices: int = malla.surface_get_array_index_len(i)
			total += (indices if indices > 0 else malla.surface_get_array_len(i)) / 3
	return total


## Materiales distintos (por nombre) y la textura del atlas de una escena.
func _materiales(raiz: Node) -> Dictionary:
	var resultado := {}
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var malla := (nodo as MeshInstance3D).mesh
		for i in malla.get_surface_count():
			var material := malla.surface_get_material(i)
			resultado[material.resource_name] = material
	return resultado


func test_los_glb_cargan_y_cumplen_el_presupuesto() -> void:
	var ficha := FichaCabina.por_defecto()
	assert_not_null(ficha, "data/cabina/por_defecto.tres debe ser una FichaCabina")
	var versiones := {
		ficha.ruta_glb_pc: [ficha.triangulos_max_pc, ficha.atlas_px_pc, 100],
		ficha.ruta_glb_pico: [ficha.triangulos_max_pico, ficha.atlas_px_pico, ficha.materiales_max_pico],
	}
	for ruta: String in versiones:
		var escena := load(ruta) as PackedScene
		assert_not_null(escena, "%s debe cargar" % ruta)
		if escena == null:
			continue
		var modelo := escena.instantiate()
		var limites: Array = versiones[ruta]
		var triangulos := _triangulos(modelo)
		gut.p("%s: %d triángulos" % [ruta, triangulos])
		assert_between(triangulos, 1000, limites[0] as int, "%s: triángulos dentro del presupuesto" % ruta)
		var materiales := _materiales(modelo)
		assert_lte(materiales.size(), limites[2] as int, "%s: materiales" % ruta)
		assert_has(materiales, CabinaModelada.MATERIAL_ATLAS)
		assert_has(materiales, CabinaModelada.MATERIAL_LUMINARIA)
		var atlas := (materiales[CabinaModelada.MATERIAL_ATLAS] as BaseMaterial3D).albedo_texture
		assert_not_null(atlas, "%s: lleva el atlas de luz horneada" % ruta)
		if atlas != null:
			assert_eq(atlas.get_width(), limites[1] as int, "%s: lado del atlas" % ruta)
		modelo.free()


func test_puntos_dentro_del_modelo() -> void:
	# Los puntos de pieza y alumno deben quedar dentro de las paredes del .glb (no solo de la ficha).
	var caja := AABB()
	var primera := true
	for nodo: Node in _cabina.get_node("Geometria/Modelo").find_children("*", "MeshInstance3D", true, false):
		var malla := nodo as MeshInstance3D
		var aabb := malla.global_transform * malla.get_aabb()
		caja = aabb if primera else caja.merge(aabb)
		primera = false
	# Lo que sale de la caja interior son los rebajes hacia fuera: hojas de puerta (7 cm) con sus
	# vidrios (3 cm más), cajas de las luminarias (4,5 cm) y el filtro del techo (2 cm).
	var interior := _cabina.obtener_aabb_interior()
	assert_true(caja.grow(0.001).encloses(interior), "el modelo cubre todo el interior")
	assert_true(interior.grow(0.11).encloses(caja), "y no sale más que los rebajes de puertas y luminarias")
	for punto: Vector3 in [_cabina.obtener_punto_pieza().origin, _cabina.obtener_punto_alumno().origin + Vector3.UP * 0.01]:
		assert_true(caja.has_point(punto), "%s dentro del modelo" % punto)


func test_la_cabina_va_sin_sombreado_ni_sombras() -> void:
	# La luz de la cabina está horneada en el atlas: ninguna luz en tiempo real la ilumina.
	var mallas := _mallas()
	assert_gt(mallas.size(), 0)
	for nodo: Node in mallas:
		var malla := nodo as MeshInstance3D
		assert_eq(malla.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s sin sombras" % malla.name)
		for i in malla.mesh.get_surface_count():
			var material := malla.get_active_material(i)
			if material is BaseMaterial3D:
				assert_eq((material as BaseMaterial3D).shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED,
						"%s: el atlas va sin sombreado" % malla.name)
				assert_not_null((material as BaseMaterial3D).albedo_texture)
			else:
				var shader := material as ShaderMaterial
				assert_not_null(shader, "%s: material desconocido" % malla.name)
				if shader != null:
					assert_eq(shader.shader.resource_path, "res://booth/luminaria.gdshader")


func test_las_luces_iluminan_solo_lo_que_se_mueve_y_estan_en_el_techo() -> void:
	var luces := _cabina.luces()
	assert_eq(luces.size(), 6)
	var interior := _cabina.obtener_aabb_interior()
	for luz: Light3D in luces:
		assert_eq(luz.light_bake_mode, Light3D.BAKE_DISABLED, "%s: el horneado es el de Blender" % luz.name)
		var posicion := luz.global_position
		assert_true(interior.grow(TOLERANCIA_M).has_point(posicion), "%s dentro de la cabina" % luz.name)
		var direccion := -luz.global_basis.z
		assert_almost_eq(direccion.dot(Vector3.DOWN), 1.0, 0.001, "%s apunta al suelo" % luz.name)
	# Cada foco, justo delante de una luminaria de los chaflanes (de ahí viene la luz en la cabina
	# horneada, y de ahí cuelgan los haces de luz de la portada).
	var centros := FichaCabina.por_defecto().centros_luminarias()
	assert_eq(centros.size(), luces.size(), "un foco por luminaria del techo")
	for luz: Light3D in luces:
		var cerca := INF
		for c: Vector3 in centros:
			cerca = minf(cerca, (_cabina.global_transform * c).distance_to(luz.global_position))
		assert_lt(cerca, 0.05, "%s delante de una luminaria" % luz.name)


func test_reflejos_de_la_panoramica() -> void:
	assert_null(_cabina.get_node_or_null("SondaReflejos"), "sin sonda: los reflejos salen de la panorámica")
	var entorno := (_cabina.get_node("Entorno") as WorldEnvironment).environment
	assert_not_null(entorno)
	var ficha := FichaCabina.por_defecto()
	assert_true(ResourceLoader.exists(ficha.ruta_panoramica), "existe la panorámica %s" % ficha.ruta_panoramica)
	var panoramica := load(ficha.ruta_panoramica) as Texture2D
	assert_not_null(panoramica)
	if panoramica != null:
		assert_eq(panoramica.get_width(), panoramica.get_height() * 2, "equirectangular (2:1)")
	Calidad.aplicar(Calidad.cargar_preset(Calidad.PRESET_PC))
	assert_eq(entorno.reflected_light_source, Environment.REFLECTION_SOURCE_SKY, "PC: reflejos del cielo")
	assert_true(entorno.sky != null and entorno.sky.sky_material is PanoramaSkyMaterial, "el cielo es la panorámica")
	assert_eq(entorno.background_mode, Environment.BG_COLOR, "el cielo no se dibuja")
	assert_eq(entorno.ambient_light_source, Environment.AMBIENT_SOURCE_COLOR,
			"la luz ambiente es un color fijo: las luminarias brillantes no iluminan toda la pieza")
	Calidad.aplicar(Calidad.cargar_preset(Calidad.PRESET_PICO))
	assert_eq(entorno.reflected_light_source, Environment.REFLECTION_SOURCE_DISABLED,
			"Pico: sin reflejos de la panorámica hasta medirlo con gafas")


func test_la_panoramica_tiene_las_luminarias_muy_brillantes() -> void:
	# Sin esto el barniz no las refleja: refleja ~4 % de lo que tiene delante.
	var imagen := (load(FichaCabina.por_defecto().ruta_panoramica) as Texture2D).get_image()
	if imagen.is_compressed():
		imagen.decompress()
	var maximo := 0.0
	for y in range(0, imagen.get_height(), 4):
		for x in range(0, imagen.get_width(), 4):
			maximo = maxf(maximo, imagen.get_pixel(x, y).get_luminance())
	assert_gt(maximo, 5.0, "las luminarias quedan muy por encima del blanco (HDR)")


func test_puntos_de_pieza_y_alumno() -> void:
	var interior := _cabina.obtener_aabb_interior()
	var pieza := _cabina.obtener_punto_pieza()
	var alumno := _cabina.obtener_punto_alumno()
	assert_true(interior.has_point(pieza.origin), "la pieza está dentro de la cabina")
	assert_true(interior.grow(TOLERANCIA_M).has_point(alumno.origin), "el alumno está dentro")
	assert_almost_eq(alumno.origin.y, 0.0, TOLERANCIA_M, "el alumno está en el suelo")
	var hacia_pieza := pieza.origin - alumno.origin
	hacia_pieza.y = 0.0
	assert_between(hacia_pieza.length(), 0.5, 2.0, "distancia razonable alumno–pieza")
	hacia_pieza = hacia_pieza.normalized()
	assert_almost_eq((-alumno.basis.z).dot(hacia_pieza), 1.0, 0.001, "el alumno mira a la pieza")
	assert_almost_eq((-pieza.basis.z).dot(-hacia_pieza), 1.0, 0.001, "la pieza mira al alumno")


func test_luminarias_que_se_reflejan_en_el_barniz() -> void:
	# Difusores muy por encima del blanco, dentro de la cabina: son lo que refleja el barniz.
	var interior := _cabina.obtener_aabb_interior()
	var encontradas := 0
	for nodo: Node in _mallas():
		var malla := nodo as MeshInstance3D
		for i in malla.mesh.get_surface_count():
			var material := malla.get_active_material(i) as ShaderMaterial
			if material == null:
				continue
			encontradas += 1
			assert_gt(float(material.get_shader_parameter(&"energia")), 10.0, "mucho más brillantes que la chapa")
			var vertices: PackedVector3Array = malla.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var caja := AABB(vertices[0], Vector3.ZERO)
			for v: Vector3 in vertices:
				caja = caja.expand(v)
			caja = malla.global_transform * caja
			# Los difusores están al fondo de su caja, 4,5 cm detrás de la chapa.
			assert_true(interior.grow(0.05).encloses(caja), "luminarias en las paredes de la cabina")
	assert_gt(encontradas, 0, "hay luminarias")
	assert_eq(_cabina.find_children("*", "Light3D", true, false).size(), _cabina.luces().size() + 1,
			"las luminarias no añaden luces en tiempo real (solo los focos y la luz simple)")


func test_responde_a_los_presets_de_calidad() -> void:
	var pico := Calidad.cargar_preset(Calidad.PRESET_PICO)
	var pc := Calidad.cargar_preset(Calidad.PRESET_PC)
	var entorno := (_cabina.get_node("Entorno") as WorldEnvironment).environment
	Calidad.aplicar(pico)
	for luz: Light3D in _cabina.luces():
		assert_eq(luz.shadow_enabled, pico.sombras_activadas, "sombras de %s (Pico)" % luz.name)
	assert_eq(entorno.glow_enabled, pico.glow_activado)
	Calidad.aplicar(pc)
	for luz: Light3D in _cabina.luces():
		assert_eq(luz.shadow_enabled, pc.sombras_activadas, "sombras de %s (PC)" % luz.name)
	assert_eq(entorno.glow_enabled, pc.glow_activado)


func test_en_las_pico_una_sola_luz_y_la_cabina_ligera() -> void:
	var pico := Calidad.cargar_preset(Calidad.PRESET_PICO)
	var pc := Calidad.cargar_preset(Calidad.PRESET_PC)
	var geometria := _cabina.get_node("Geometria") as CabinaModelada
	var luz := _cabina.luz_simple()
	assert_not_null(luz)
	assert_eq(luz.light_bake_mode, Light3D.BAKE_DISABLED, "la luz simple no entra en el horneado")
	assert_lt((-luz.global_basis.z).y, -0.5, "la luz simple ilumina desde arriba")
	var hacia_pieza := (_cabina.obtener_punto_pieza().origin - _cabina.obtener_punto_alumno().origin)
	hacia_pieza.y = 0.0
	assert_gt((-luz.global_basis.z).dot(hacia_pieza.normalized()), 0.3,
		"y desde detrás del alumno, para que se vea la cara de la pieza")

	Calidad.aplicar(pico)
	for foco: Light3D in _cabina.luces():
		assert_false(foco.visible, "%s apagada en las Pico" % foco.name)
	assert_true(luz.visible)
	assert_false(luz.shadow_enabled, "luz simple sin sombras")
	assert_eq(geometria.modelo().scene_file_path, FichaCabina.por_defecto().ruta_glb_pico, "cabina ligera")

	Calidad.aplicar(pc)
	for foco: Light3D in _cabina.luces():
		assert_true(foco.visible, "%s encendida en el PC" % foco.name)
	assert_false(luz.visible)
	assert_eq(geometria.modelo().scene_file_path, FichaCabina.por_defecto().ruta_glb_pc)
