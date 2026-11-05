extends GutTest
## Cabina provisional (booth/): medidas, preparación para el horneado de luz,
## reflejos, puntos de pieza y alumno, y respuesta a los presets de calidad.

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


func test_tiene_todas_las_partes() -> void:
	var geometria := _cabina.get_node("Geometria")
	for ruta: String in ["Suelo", "Paredes/LateralIzquierda", "Paredes/LateralDerecha",
			"Paredes/Delantera", "Paredes/Trasera", "FiltrosExtraccion", "Puertas/HojaIzquierda",
			"Puertas/HojaDerecha", "Puertas/HojaPersonal", "Techo/Plafon", "Techo/FiltroPlenum", "Luces"]:
		assert_not_null(geometria.get_node_or_null(ruta), "falta %s" % ruta)
	assert_eq(geometria.get_node("FiltrosExtraccion").get_child_count(), 8, "banco de 4 × 2 filtros")
	var suelo := geometria.get_node("Suelo") as MeshInstance3D
	var material := suelo.mesh.surface_get_material(0) as ShaderMaterial
	assert_not_null(material, "el suelo usa el shader de rejilla")
	if material != null:
		assert_eq(material.shader.resource_path, "res://booth/provisional/rejilla.gdshader")


func test_las_mallas_estan_preparadas_para_hornear() -> void:
	var mallas := _mallas()
	assert_gt(mallas.size(), 20)
	for nodo: Node in mallas:
		var malla := nodo as MeshInstance3D
		assert_eq(malla.gi_mode, GeometryInstance3D.GI_MODE_STATIC, "%s debe ser estática" % malla.name)
		var primitiva := malla.mesh as PrimitiveMesh
		assert_true(primitiva != null and primitiva.add_uv2, "%s necesita UV2 para el lightmap" % malla.name)


func test_lo_generado_tiene_dueno_para_que_se_hornee() -> void:
	# LightmapGI se salta al hornear los nodos sin owner (scene/3d/lightmap_gi.cpp).
	var geometria := _cabina.get_node("Geometria")
	var nodos := geometria.find_children("*", "", true, false)
	assert_gt(nodos.size(), 0)
	for nodo: Node in nodos:
		assert_not_null(nodo.owner, "%s necesita owner" % geometria.get_path_to(nodo))


func test_las_luces_son_fijas_y_estan_en_el_techo() -> void:
	var luces := _cabina.luces()
	assert_gt(luces.size(), 0)
	var interior := _cabina.obtener_aabb_interior()
	for luz: Light3D in luces:
		assert_eq(luz.light_bake_mode, Light3D.BAKE_STATIC, "%s debe hornearse" % luz.name)
		var posicion := luz.global_position
		assert_true(interior.grow(TOLERANCIA_M).has_point(posicion), "%s dentro de la cabina" % luz.name)
		assert_gt(posicion.y, interior.end.y - 0.2, "%s pegada al techo" % luz.name)
		var direccion := -luz.global_basis.z
		assert_almost_eq(direccion.dot(Vector3.DOWN), 1.0, 0.001, "%s apunta al suelo" % luz.name)


func test_horneado_y_reflejos() -> void:
	var horneado := _cabina.get_node("IluminacionHorneada") as LightmapGI
	assert_not_null(horneado)
	assert_true(horneado.interior, "LightmapGI en modo interior")
	var sonda := _cabina.get_node("SondaReflejos") as ReflectionProbe
	assert_not_null(sonda)
	assert_true(sonda.box_projection, "reflejos con proyección de caja (interior)")
	assert_true(sonda.interior)
	assert_eq(sonda.update_mode, ReflectionProbe.UPDATE_ONCE, "la cabina es estática: se captura una vez")
	var caja_sonda := AABB(sonda.global_position - sonda.size / 2.0, sonda.size)
	var interior := _cabina.obtener_aabb_interior()
	assert_almost_eq(caja_sonda.position, interior.position, Vector3.ONE * TOLERANCIA_M,
		"la sonda cubre exactamente el interior")
	assert_almost_eq(caja_sonda.end, interior.end, Vector3.ONE * TOLERANCIA_M)
	var entorno := _cabina.get_node("Entorno") as WorldEnvironment
	assert_not_null(entorno.environment)
	assert_eq(entorno.environment.reflected_light_source, Environment.REFLECTION_SOURCE_DISABLED,
		"los reflejos salen de la sonda, no de un cielo que no existe")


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


func test_regenerar_da_los_mismos_nodos() -> void:
	# LightmapGI encuentra sus mallas por nombre: la generación debe ser siempre igual.
	var geometria := _cabina.get_node("Geometria") as CabinaProvisional
	var antes := _rutas(geometria)
	geometria.regenerar()
	assert_eq(_rutas(geometria), antes)


func _rutas(raiz: Node) -> PackedStringArray:
	var rutas := PackedStringArray()
	for nodo: Node in raiz.find_children("*", "", true, false):
		rutas.append(str(raiz.get_path_to(nodo)))
	return rutas


func test_luminarias_que_se_reflejan_en_el_barniz() -> void:
	var geometria := _cabina.get_node("Geometria")
	var interior := _cabina.obtener_aabb_interior()
	var sonda := _cabina.get_node("SondaReflejos") as ReflectionProbe
	var caja_sonda := AABB(sonda.global_position - sonda.size / 2.0, sonda.size)
	var luminarias := geometria.get_node("Luminarias").get_children()
	assert_eq(luminarias.size(), 2 + 2 * 3, "dos junto a la puerta y tres por lateral")
	for nodo: Node in luminarias:
		var malla := nodo as MeshInstance3D
		var material := (malla.mesh as PrimitiveMesh).material as StandardMaterial3D
		assert_true(material.emission_enabled, "%s emite luz" % malla.name)
		assert_gt(material.emission_energy_multiplier, 10.0, "%s es mucho más brillante que la chapa" % malla.name)
		assert_true(caja_sonda.grow(0.01).has_point(malla.global_position), "%s queda dentro de la sonda" % malla.name)
		assert_true(interior.grow(0.01).has_point(malla.global_position), "%s queda dentro de la cabina" % malla.name)
	# Las de la puerta están en la pared que el alumno tiene detrás: son las que ve
	# reflejadas en una chapa vertical mirándola de frente.
	var hacia_la_pieza := -_cabina.obtener_punto_alumno().basis.z
	var puerta := geometria.get_node("Luminarias/PuertaIzquierda") as Node3D
	assert_lt((puerta.global_position - _cabina.obtener_punto_pieza().origin).dot(hacia_la_pieza), 0.0,
			"la luminaria de la puerta está detrás del alumno")
	assert_eq(geometria.find_children("*", "Light3D", true, false).size(), _cabina.luces().size(),
			"las luminarias no añaden luces en tiempo real")


func test_la_sonda_da_reflejos_sin_disparar_la_luz_ambiente() -> void:
	var sonda := _cabina.get_node("SondaReflejos") as ReflectionProbe
	assert_eq(sonda.update_mode, ReflectionProbe.UPDATE_ONCE, "se captura una sola vez (no cuesta por frame)")
	assert_true(sonda.box_projection)
	assert_eq(sonda.ambient_mode, ReflectionProbe.AMBIENT_COLOR,
			"la luz ambiente es un color fijo: las luminarias brillantes no iluminan toda la pieza")
	assert_eq(int(ProjectSettings.get_setting("rendering/reflections/reflection_atlas/reflection_count")), 4)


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


func test_en_las_pico_una_sola_luz_sin_sonda_y_materiales_simples() -> void:
	var pico := Calidad.cargar_preset(Calidad.PRESET_PICO)
	var pc := Calidad.cargar_preset(Calidad.PRESET_PC)
	var sonda := _cabina.get_node("SondaReflejos") as ReflectionProbe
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
	assert_false(sonda.visible, "sin sonda de reflejos en las Pico")
	var materiales := 0
	for malla: Node in _mallas():
		var material := (malla as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if material == null:
			continue
		materiales += 1
		assert_eq(material.shading_mode, BaseMaterial3D.SHADING_MODE_PER_VERTEX, "%s por vértice" % malla.name)
		assert_eq(material.specular_mode, BaseMaterial3D.SPECULAR_DISABLED)
		assert_eq(material.metallic, 0.0)
	assert_gt(materiales, 0)

	Calidad.aplicar(pc)
	for foco: Light3D in _cabina.luces():
		assert_true(foco.visible, "%s encendida en el PC" % foco.name)
	assert_false(luz.visible)
	assert_true(sonda.visible)
	var metalicos := 0
	for malla: Node in _mallas():
		var material := (malla as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if material == null:
			continue
		assert_eq(material.shading_mode, BaseMaterial3D.SHADING_MODE_PER_PIXEL, "%s vuelve a por píxel" % malla.name)
		if material.metallic > 0.0:
			metalicos += 1
	assert_gt(metalicos, 0, "los materiales metálicos recuperan su metal")
