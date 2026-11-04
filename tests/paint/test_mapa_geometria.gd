extends GutTest
## Horneado de la geometría de la pieza en espacio UV (MapaGeometria).
## Las normales se comparan con tolerancia 1e-4: Godot las guarda comprimidas.

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")


func test_panel_completo() -> void:
	var mapa := MapaGeometria.new()
	assert_true(mapa.hornear(Ayudas.malla_panel(), Transform3D.IDENTITY, 64, 64, 0, 2))
	assert_almost_eq(mapa.area_total_m2(), 0.5, 1e-4, "1 × 0,5 m")
	var centro := mapa.indice(32, 32)
	assert_true(mapa.tiene_geometria(centro))
	assert_almost_eq(mapa.normal(centro), Vector3.BACK, Vector3.ONE * 1e-4)
	# Centro del texel (32, 32): u = v = 32,5 / 64.
	assert_almost_eq(mapa.posicion(centro).x, -0.5 + 32.5 / 64.0, 1e-5)
	assert_almost_eq(mapa.posicion(centro).y, 0.25 - 0.5 * 32.5 / 64.0, 1e-5)
	assert_almost_eq(mapa.area_m2(centro), 0.5 / (64.0 * 64.0), 1e-9)


func test_transformacion_global() -> void:
	var mapa := MapaGeometria.new()
	var transformacion := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(2, 1, 0))
	mapa.hornear(Ayudas.malla_panel(), transformacion, 32, 32, 0, 0)
	var centro := mapa.indice(16, 16)
	assert_almost_eq(mapa.normal(centro), Vector3.RIGHT, Vector3.ONE * 1e-4, "+Z girado 90° sobre Y es +X")
	assert_almost_eq(mapa.posicion(centro).x, 2.0, 1e-5)
	assert_almost_eq(mapa.area_total_m2(), 0.5, 1e-4)


func test_relleno_alrededor_de_la_isla_uv() -> void:
	var mapa := MapaGeometria.new()
	mapa.hornear(Ayudas.malla_panel(1.0, 0.5, Vector2(0.25, 0.25), Vector2(0.75, 0.75)),
			Transform3D.IDENTITY, 64, 64, 0, 2)
	assert_almost_eq(mapa.area_total_m2(), 0.5, 1e-4, "el relleno no suma área")
	var relleno := mapa.indice(15, 32)  # justo a la izquierda de la isla (empieza en x = 16)
	assert_true(mapa.tiene_geometria(relleno))
	assert_eq(mapa.area_m2(relleno), 0.0)
	assert_lt(mapa.posicion(relleno).x, -0.5, "posición extrapolada fuera del panel")
	assert_false(mapa.tiene_geometria(mapa.indice(5, 32)), "lejos de la isla no hay nada")


func test_malla_primitiva() -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2(2.0, 1.0)
	var mapa := MapaGeometria.new()
	assert_true(mapa.hornear(plano, Transform3D.IDENTITY, 32, 32, 0, 1))
	assert_almost_eq(mapa.area_total_m2(), 2.0, 1e-3)
	assert_almost_eq(mapa.normal(mapa.indice(16, 16)), Vector3.UP, Vector3.ONE * 1e-4)


func test_malla_sin_uv_no_se_puede_pintar() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mapa := MapaGeometria.new()
	assert_false(mapa.hornear(malla, Transform3D.IDENTITY, 16, 16, 0, 1))
	assert_push_error("no tiene triángulos con coordenadas UV")
