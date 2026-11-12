extends GutTest
## El modelo 3D de la pistola (assets/pistola/*.glb, generado con Blender por
## tools/blender/convertir_pistola.py): carga, presupuesto de triángulos, escala en metros, ejes,
## mapas horneados y punta de la boquilla.

const ESCENA_PISTOLA := preload("res://gun/pistola.tscn")
## Distancia máxima entre PuntaBoquilla y la punta real de la malla.
const TOLERANCIA_PUNTA_M := 0.005

var _ficha: FichaModeloPistola


class FuenteFalsa:
	extends RefCounted
	var apertura: float = 0.0

	func obtener_apertura_gatillo() -> float:
		return apertura


func before_all() -> void:
	_ficha = FichaModeloPistola.por_defecto()


# --- Utilidades ----------------------------------------------------------------------------

func _instanciar(ruta: String) -> Node3D:
	var escena := load(ruta) as PackedScene
	assert_not_null(escena, "%s debe cargar como escena" % ruta)
	var raiz := escena.instantiate() as Node3D
	add_child_autofree(raiz)
	return raiz


func _mallas(nodo: Node) -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	for hijo in nodo.find_children("*", "MeshInstance3D", true, false):
		lista.append(hijo as MeshInstance3D)
	return lista


func _triangulos(nodo: Node) -> int:
	var total := 0
	for malla in _mallas(nodo):
		for s in malla.mesh.get_surface_count():
			var arrays := malla.mesh.surface_get_arrays(s)
			total += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return total


## Todos los vértices de las mallas, en el sistema del nodo raíz.
func _vertices(raiz: Node3D) -> PackedVector3Array:
	var todos := PackedVector3Array()
	for malla in _mallas(raiz):
		var t := raiz.global_transform.affine_inverse() * malla.global_transform
		for s in malla.mesh.get_surface_count():
			var vs := malla.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array
			for v in vs:
				todos.append(t * v)
	return todos


func _caja(vertices: PackedVector3Array) -> AABB:
	var caja := AABB(vertices[0], Vector3.ZERO)
	for v in vertices:
		caja = caja.expand(v)
	return caja


# --- Ficha y presets -----------------------------------------------------------------------

func test_la_ficha_del_modelo_carga_y_tiene_sentido() -> void:
	assert_not_null(_ficha, "data/modelo_pistola/por_defecto.tres debe ser una FichaModeloPistola")
	assert_gt(_ficha.factor_escala_m_por_unidad, 0.0)
	assert_gt(_ficha.triangulos_max_pc, _ficha.triangulos_max_pico, "PC con más detalle que Pico")
	assert_lte(_ficha.triangulos_max_pc, 50000, "CLAUDE.md/PR: PC ≤ 50.000 triángulos")
	assert_lte(_ficha.triangulos_max_pico, 10000, "Pico ≤ 10.000 triángulos")
	for ruta: String in [_ficha.ruta_glb_pc, _ficha.ruta_glb_pico]:
		assert_true(ResourceLoader.exists(ruta), "%s debe existir (tools/blender/convertir_pistola.py)" % ruta)


func test_cada_preset_de_calidad_elige_su_modelo() -> void:
	var pc := Calidad.cargar_preset(Calidad.PRESET_PC)
	var pico := Calidad.cargar_preset(Calidad.PRESET_PICO)
	assert_eq(ModeloPistola.ruta_para(pc), _ficha.ruta_glb_pc)
	assert_eq(ModeloPistola.ruta_para(pico), _ficha.ruta_glb_pico)
	assert_eq(ModeloPistola.ruta_para(null), ModeloPistola.RUTA_POR_DEFECTO, "sin preset: el de PC")
	assert_eq(ModeloPistola.RUTA_POR_DEFECTO, _ficha.ruta_glb_pc)


func test_la_escena_de_la_pistola_carga_el_modelo_del_preset_activo() -> void:
	var pistola := ESCENA_PISTOLA.instantiate() as Pistola
	add_child_autofree(pistola)
	var modelo := pistola.get_node("Modelo")
	assert_not_null(modelo.get_node_or_null("Geometria"), "ModeloPistola cuelga el .glb como hijo")
	var maximo := _ficha.triangulos_max_pico if Calidad.preset_actual.id == Calidad.PRESET_PICO \
			else _ficha.triangulos_max_pc
	assert_gt(_triangulos(modelo), 1000)
	assert_lte(_triangulos(modelo), maximo)


# --- El .glb ------------------------------------------------------------------------------

func test_los_glb_cargan_y_cumplen_el_presupuesto_de_triangulos() -> void:
	var comprobaciones := {
		_ficha.ruta_glb_pc: _ficha.triangulos_max_pc,
		_ficha.ruta_glb_pico: _ficha.triangulos_max_pico,
	}
	for ruta: String in comprobaciones:
		var triangulos := _triangulos(_instanciar(ruta))
		assert_gt(triangulos, 1000, "%s: no debería estar casi vacío" % ruta)
		assert_lte(triangulos, comprobaciones[ruta], "%s: se pasa del presupuesto" % ruta)


func test_la_escala_esta_en_metros_y_los_ejes_son_los_de_godot() -> void:
	for ruta: String in [_ficha.ruta_glb_pc, _ficha.ruta_glb_pico]:
		var caja := _caja(_vertices(_instanciar(ruta)))
		# Proporciones corregidas (gun/README.md): unos 17 cm de largo sin taza y ~37 cm de alto con
		# taza y racor. Si sale de aquí, la escala de la ficha no tiene sentido (¿cm por m?).
		assert_between(caja.size.y, 0.30, 0.42, "%s: alto con taza y racor (m)" % ruta)
		assert_between(caja.size.z, 0.15, 0.25, "%s: largo de la boquilla a lo más atrasado (m)" % ruta)
		assert_between(caja.size.x, 0.05, 0.11, "%s: ancho (la taza es lo más ancho, m)" % ruta)
		# +Y arriba: casi toda la pistola (la taza) está por encima del agarre.
		assert_gt(caja.end.y, 0.15, "%s: la taza queda arriba (+Y)" % ruta)
		assert_lt(caja.position.y, -0.03, "%s: el racor de aire queda por debajo del agarre" % ruta)
		# −Z delante: la boquilla sobresale por delante, los pomos quedan detrás.
		assert_lt(caja.position.z, -0.05, "%s: la boquilla sale hacia −Z" % ruta)
		assert_gt(caja.end.z, 0.01, "%s: los pomos están detrás (+Z)" % ruta)
		# Origen = agarre: dentro de la caja del modelo, no en una esquina.
		assert_true(caja.has_point(Vector3.ZERO), "%s: el origen (agarre) está dentro del modelo" % ruta)


func test_cuerpo_y_taza_tienen_materiales_pbr_distintos() -> void:
	var raiz := _instanciar(_ficha.ruta_glb_pc)
	var materiales: Array[BaseMaterial3D] = []
	for malla in _mallas(raiz):
		var m := malla.mesh.surface_get_material(0) as BaseMaterial3D
		assert_not_null(m, "%s lleva un material PBR" % malla.name)
		if m != null:
			assert_null(m.albedo_texture, "sin texturas de color, textos ni marcas")
			assert_true(m.normal_enabled and m.normal_texture != null,
					"%s: mapa de normales horneado (el detalle del STL sin gastar triángulos)" % malla.name)
			materiales.append(m)
	assert_eq(materiales.size(), 2, "cuerpo y taza")
	if materiales.size() == 2:
		assert_ne(materiales[0].albedo_color, materiales[1].albedo_color)
		assert_gt(materiales[0].metallic, 0.5, "el cuerpo es grafito metálico")


# --- PuntaBoquilla ------------------------------------------------------------------------

func test_la_punta_de_la_boquilla_esta_en_la_punta_de_la_malla() -> void:
	var pistola := ESCENA_PISTOLA.instantiate() as Pistola
	add_child_autofree(pistola)
	var punta := (pistola.get_node("PuntaBoquilla") as Node3D).position
	for ruta: String in [_ficha.ruta_glb_pc, _ficha.ruta_glb_pico]:
		var distancia := INF
		for v in _vertices(_instanciar(ruta)):
			distancia = minf(distancia, v.distance_to(punta))
		assert_lt(distancia, TOLERANCIA_PUNTA_M,
				"%s: PuntaBoquilla a %.1f mm del vértice más cercano (máx. 5 mm)" % [ruta, distancia * 1000.0])


func test_la_ficha_y_la_escena_dicen_lo_mismo_de_la_punta() -> void:
	var pistola := ESCENA_PISTOLA.instantiate() as Pistola
	add_child_autofree(pistola)
	var punta := (pistola.get_node("PuntaBoquilla") as Node3D).position
	assert_lt(punta.distance_to(_ficha.punta_boquilla_m), 0.001,
			"pistola.tscn y data/modelo_pistola/ deben coincidir (tools/blender/convertir_pistola.py los sincroniza)")
	assert_eq(pistola.posicion_boquilla_local(), punta)
	assert_lt(punta.z, -0.05, "la boquilla está delante del agarre")


func test_el_eje_de_pulverizacion_sigue_siendo_hacia_delante() -> void:
	var pistola := ESCENA_PISTOLA.instantiate() as Pistola
	pistola.set_physics_process(false)
	add_child_autofree(pistola)
	var m := pistola.procesar_muestra(0.01)
	assert_almost_eq(m.direccion.distance_to(Vector3.FORWARD), 0.0, 0.00001)


# --- Gatillo opcional ---------------------------------------------------------------------

func test_sin_nodo_gatillo_la_pistola_funciona_igual() -> void:
	var pistola := ESCENA_PISTOLA.instantiate() as Pistola
	pistola.set_physics_process(false)
	add_child_autofree(pistola)
	var fuente := FuenteFalsa.new()
	fuente.apertura = 1.0
	pistola.establecer_fuente_entrada(fuente)
	var m := pistola.procesar_muestra(0.01)
	assert_almost_eq(m.apertura_gatillo, 1.0, 0.0001)
	assert_null(pistola.find_child(Pistola.NODO_GATILLO, true, false), "el modelo actual tiene el gatillo fijo")


func test_si_el_modelo_tiene_un_nodo_gatillo_se_mueve_con_el_gatillo() -> void:
	var pistola := ESCENA_PISTOLA.instantiate() as Pistola
	pistola.set_physics_process(false)
	var gatillo := Node3D.new()
	gatillo.name = Pistola.NODO_GATILLO
	pistola.get_node("Modelo").add_child(gatillo)
	add_child_autofree(pistola)
	var fuente := FuenteFalsa.new()
	pistola.establecer_fuente_entrada(fuente)
	fuente.apertura = 0.0
	pistola.procesar_muestra(0.01)
	assert_almost_eq(gatillo.rotation.x, 0.0, 0.0001)
	fuente.apertura = 1.0
	pistola.procesar_muestra(0.01)
	assert_almost_eq(gatillo.rotation.x, deg_to_rad(pistola.ajustes.giro_gatillo_grados), 0.0001)
