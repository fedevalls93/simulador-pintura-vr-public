extends GutTest
## Coger y soltar sin física (fase 3d): agarre por encima de un umbral con la mano cerca del punto de agarre, histéresis al soltar,
## el objeto sigue a la mano con el desfase que tenía, y al soltarlo vuelve solo a su sitio.

var cfg: ConfiguracionRutina
var agarre: AgarreObjetos
var sitio_a := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.9, 0.0))
var sitio_b := Transform3D(Basis.IDENTITY, Vector3(0.3, 0.9, 0.0))


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	agarre = AgarreObjetos.new(cfg)
	agarre.registrar(&"a", sitio_a)
	agarre.registrar(&"b", sitio_b)


func _mano(donde: Vector3, apretado: float, mano: StringName = &"derecha") -> Array:
	return [EntradaMano.crear(mano, Transform3D(Basis.IDENTITY, donde), apretado)]


func test_se_coge_al_apretar_con_la_mano_cerca() -> void:
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.02), 0.0), 0.014)
	assert_false(agarre.objeto(&"a").esta_llevado())
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.02), 1.0), 0.014)
	assert_true(agarre.objeto(&"a").esta_llevado())
	assert_eq(agarre.objeto(&"a").mano, &"derecha")


func test_con_la_mano_lejos_no_se_coge() -> void:
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 0.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.0, 1.2, 0.0), 1.0), 0.014)
	assert_false(agarre.objeto(&"a").esta_llevado(), "a 30 cm no llega (el radio es de %d cm)" % roundi(cfg.radio_agarre_m * 100.0))


func test_apretar_un_poco_no_basta() -> void:
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 0.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), cfg.umbral_coger - 0.05), 0.014)
	assert_false(agarre.objeto(&"a").esta_llevado())


func test_no_se_coge_al_acercar_una_mano_que_ya_estaba_apretada() -> void:
	# Solo se coge al APRETAR con la mano cerca: así no se arrastra algo sin querer con el agarre ya hecho.
	agarre.actualizar(_mano(Vector3(0.0, 1.5, 0.0), 1.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 1.0), 0.014)
	assert_false(agarre.objeto(&"a").esta_llevado())
	# Soltando y apretando otra vez, sí.
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 0.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 1.0), 0.014)
	assert_true(agarre.objeto(&"a").esta_llevado())


func test_coge_el_mas_cercano() -> void:
	agarre.objeto(&"b").pose = Transform3D(Basis.IDENTITY, Vector3(0.05, 0.9, 0.0))
	agarre.actualizar(_mano(Vector3(0.04, 0.9, 0.0), 0.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.04, 0.9, 0.0), 1.0), 0.014)
	assert_true(agarre.objeto(&"b").esta_llevado(), "b está a 1 cm; a, a 4 cm")
	assert_false(agarre.objeto(&"a").esta_llevado())


func test_histeresis_no_se_cae_por_apretar_un_poco_menos() -> void:
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 0.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 1.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), (cfg.umbral_coger + cfg.umbral_soltar) * 0.5), 0.014)
	assert_true(agarre.objeto(&"a").esta_llevado(), "entre los dos umbrales sigue cogido")
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), cfg.umbral_soltar - 0.05), 0.014)
	assert_false(agarre.objeto(&"a").esta_llevado(), "por debajo del umbral de soltar, se suelta")


func test_lo_que_se_lleva_sigue_a_la_mano_con_su_desfase() -> void:
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.03), 0.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.03), 1.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.5, 1.2, 0.03), 1.0), 0.014)
	var o := agarre.objeto(&"a")
	assert_almost_eq(o.pose.origin, Vector3(0.5, 1.2, 0.0), Vector3.ONE * 0.0001, "se mueve igual que la mano")
	# Y gira con ella.
	var giro := Transform3D(Basis(Vector3.BACK, deg_to_rad(40.0)), Vector3(0.5, 1.2, 0.03))
	agarre.actualizar([EntradaMano.crear(&"derecha", giro, 1.0)], 0.014)
	assert_almost_eq(Vertido.inclinacion_grados(o.pose.basis.y), 40.0, 0.01)


func test_al_soltar_vuelve_solo_a_su_sitio() -> void:
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 0.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 1.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.6, 1.4, 0.2), 1.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.6, 1.4, 0.2), 0.0), 0.014)
	var o := agarre.objeto(&"a")
	assert_false(o.esta_llevado())
	assert_true(o.volviendo)
	var pasos := ceili(cfg.segundos_volver_al_sitio / 0.014) + 2
	for k in pasos:
		agarre.actualizar(_mano(Vector3(0.6, 1.4, 0.2), 0.0), 0.014)
	assert_eq(o.pose, sitio_a, "vuelve a su sitio: nada se cae al suelo")
	assert_false(o.volviendo)


func test_dos_manos_cogen_cada_una_lo_suyo_y_cualquiera_coge_cualquiera() -> void:
	var entradas := [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.9, 0.0)), 0.0),
			EntradaMano.crear(&"izquierda", Transform3D(Basis.IDENTITY, Vector3(0.3, 0.9, 0.0)), 0.0)]
	agarre.actualizar(entradas, 0.014)
	entradas = [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.9, 0.0)), 1.0),
			EntradaMano.crear(&"izquierda", Transform3D(Basis.IDENTITY, Vector3(0.3, 0.9, 0.0)), 1.0)]
	agarre.actualizar(entradas, 0.014)
	assert_eq(agarre.objeto(&"a").mano, &"derecha")
	assert_eq(agarre.objeto(&"b").mano, &"izquierda")
	assert_eq(agarre.llevado_por(&"izquierda").id, &"b")


func test_una_mano_sin_seguimiento_no_coge_y_suelta() -> void:
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 0.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 1.0), 0.014)
	assert_true(agarre.objeto(&"a").esta_llevado())
	var sin_senal := EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.9, 0.0)), 1.0, 0.0, Vector3.ZERO, false)
	agarre.actualizar([sin_senal], 0.014)
	assert_false(agarre.objeto(&"a").esta_llevado(), "sin señal del mando se suelta")


func test_las_senales_avisan_de_lo_que_se_coge_y_se_suelta() -> void:
	watch_signals(agarre)
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 0.0), 0.014)
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 1.0), 0.014)
	assert_signal_emitted_with_parameters(agarre, "cogido", [&"a", &"derecha"])
	agarre.actualizar(_mano(Vector3(0.0, 0.9, 0.0), 0.0), 0.014)
	assert_signal_emitted_with_parameters(agarre, "soltado", [&"a", &"derecha"])
