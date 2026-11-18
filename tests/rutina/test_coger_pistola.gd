extends GutTest
## Coger la pistola: que se vea y se entienda (arreglos de la mesa, 18 nov 2026, 2.ª tanda). Cada mando lleva una bola que marca su punto de agarre y
## cambia de color (y vibra) cuando hay algo al alcance; la pistola colgada tiene una zona de agarre generosa que se ve y se resalta cuando la mano
## que puede cogerla está dentro; un cartel junto al gancho dice con qué mano se coge (y «G» sin gafas), y con la otra mano avisa. Se prueba con gestos
## sintéticos con la mano derecha y con la izquierda como mano de la pistola.

const DT := 1.0 / 72.0

var cfg: ConfiguracionRutina
var mesa: ControladorRutina


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	mesa = ControladorRutina.new()
	add_child_autofree(mesa)


func _abrir(pistola_a_la_derecha: bool, con_ayuda := false) -> void:
	mesa.colocar(Transform3D.IDENTITY, pistola_a_la_derecha)
	mesa.abrir(Fichas.producto("imprimacion_epoxi"), 20.0, con_ayuda)


func _mano_de_la_pistola(a_la_derecha: bool) -> StringName:
	return &"derecha" if a_la_derecha else &"izquierda"


func _otra(mano: StringName) -> StringName:
	return &"izquierda" if mano == &"derecha" else &"derecha"


func _agarre_pistola() -> Vector3:
	return mesa.objeto(ControladorRutina.ID_PISTOLA).punto_agarre_global()


func _mano(mano: StringName, posicion: Vector3, agarre: float = 0.0) -> EntradaMano:
	return EntradaMano.crear(mano, Transform3D(Basis.IDENTITY, posicion), agarre)


func test_con_la_mano_derecha_y_con_la_izquierda_se_coge_y_se_cuelga_la_pistola() -> void:
	for a_la_derecha in [true, false]:
		var lado := "derecha" if a_la_derecha else "izquierda"
		var propia := _mano_de_la_pistola(a_la_derecha)
		if mesa.abierta:
			mesa.cerrar()
		_abrir(a_la_derecha)
		watch_signals(mesa)
		var agarre := _agarre_pistola()
		mesa.procesar(DT, [_mano(propia, agarre, 0.0)])
		mesa.procesar(DT, [_mano(propia, agarre, 1.0)])
		assert_true(mesa.pistola_en_mano(), "%s: se coge con el agarre junto al gancho" % lado)
		assert_signal_emitted_with_parameters(mesa, "pistola_cogida", [propia])
		# Con la pistola en la mano, la boca del depósito sale de lo que cuenta la pistola.
		mesa.procesar(DT, [_mano(propia, agarre + Vector3(0.0, 0.1, 0.0), 1.0)])
		assert_true(mesa.pistola_en_mano())
		# Soltar el agarre la cuelga otra vez.
		mesa.procesar(DT, [_mano(propia, agarre, 0.0)])
		assert_false(mesa.pistola_en_mano(), "%s: al soltar el agarre vuelve a su gancho" % lado)
		assert_signal_emitted(mesa, "pistola_soltada")
		assert_eq(mesa.objeto(ControladorRutina.ID_PISTOLA).pose, mesa.objeto(ControladorRutina.ID_PISTOLA).sitio, "%s: colgada, en el gancho" % lado)


func test_con_la_otra_mano_no_se_coge_y_el_aviso_dice_cual_toca() -> void:
	for a_la_derecha in [true, false]:
		var lado := "DERECHA" if a_la_derecha else "IZQUIERDA"
		var propia := _mano_de_la_pistola(a_la_derecha)
		var otra := _otra(propia)
		if mesa.abierta:
			mesa.cerrar()
		_abrir(a_la_derecha)
		watch_signals(mesa)
		var agarre := _agarre_pistola()
		mesa.procesar(DT, [_mano(otra, agarre, 0.0)])
		mesa.procesar(DT, [_mano(otra, agarre, 1.0)])
		assert_false(mesa.pistola_en_mano(), "%s: la pistola no se coge con la otra mano" % lado)
		assert_signal_emitted_with_parameters(mesa, "aviso_mano_pistola", [otra])
		assert_signal_emitted(mesa, "vibracion_pedida", "y el mando vibra")
		var parametros: Array = get_signal_parameters(mesa, "vibracion_pedida", get_signal_emit_count(mesa, "vibracion_pedida") - 1)
		assert_eq(parametros[0], otra, "vibra el mando de la mano equivocada")
		assert_almost_eq(float(parametros[1]), cfg.vibracion_aviso_mano, 0.0001)
		var cartel: String = mesa.estado_visual()["cartel"]
		assert_string_contains(cartel, "¡Con esa mano no!")
		assert_string_contains(cartel, lado, "dice qué mano debe usar")
		# El aviso se va solo y el cartel vuelve a decir cómo se coge.
		mesa.procesar(cfg.segundos_aviso_mano + 0.1, [_mano(otra, agarre + Vector3(1, 0, 0), 0.0)])
		cartel = mesa.estado_visual()["cartel"]
		assert_string_contains(cartel, "Mano de la pistola: %s" % lado)
		assert_false(cartel.contains("Con esa mano no"))


func test_el_cartel_y_el_gancho_cambian_de_lado_al_cambiar_la_mano_de_la_pistola() -> void:
	_abrir(true)
	var gancho_derecha := mesa.punto_gancho().global_position
	assert_string_contains(mesa.estado_visual()["cartel"], "Mano de la pistola: DERECHA")
	assert_string_contains(mesa.estado_visual()["cartel"], "acércala al gancho y aprieta el agarre")
	assert_gt(gancho_derecha.x, 0.0, "el gancho, del lado de la mano de la pistola (derecha)")
	mesa.colocar(Transform3D.IDENTITY, false)
	assert_string_contains(mesa.estado_visual()["cartel"], "Mano de la pistola: IZQUIERDA")
	assert_lt(mesa.punto_gancho().global_position.x, 0.0, "y pasa al lado izquierdo")
	assert_almost_eq(mesa.punto_gancho().global_position.x, -gancho_derecha.x, 0.0001, "espejado")
	assert_eq(mesa.objeto(ControladorRutina.ID_PISTOLA).solo_mano, &"izquierda", "y solo la coge la mano izquierda")
	var cartel := mesa.get_node("Gancho/CartelGancho") as Label3D
	assert_true(cartel.is_visible_in_tree(), "el cartel se ve mientras la mesa está abierta")
	assert_almost_eq(cartel.pixel_size * 0.72 * cartel.font_size, cfg.alto_letra_cartel_m, 0.0001, "con la letra grande de data/rutina/")


func test_sin_gafas_el_cartel_dice_g_y_la_tecla_sigue_cogiendo_y_colgando() -> void:
	_abrir(true)
	mesa.establecer_modo_escritorio(true)
	assert_string_contains(mesa.estado_visual()["cartel"], "tecla G")
	assert_true(mesa.coger_pistola(), "la tecla G coge la pistola del gancho")
	assert_true(mesa.pistola_en_mano())
	assert_string_contains(mesa.estado_visual()["cartel"], "pulsa G para colgarla")
	mesa.colgar_pistola()
	assert_false(mesa.pistola_en_mano())
	assert_string_contains(mesa.estado_visual()["cartel"], "tecla G")
	mesa.establecer_modo_escritorio(false)
	assert_string_contains(mesa.estado_visual()["cartel"], "aprieta el agarre", "con gafas, el del mando")


func test_el_radio_de_agarre_de_la_pistola_es_generoso() -> void:
	_abrir(true)
	var radio := mesa.objeto(ControladorRutina.ID_PISTOLA).radio_efectivo(cfg.radio_agarre_m)
	assert_almost_eq(radio, cfg.radio_agarre_pistola_m, 0.0001)
	assert_gt(radio, cfg.radio_agarre_m, "más que el de los demás objetos")
	var propia := &"derecha"
	var lejos := _agarre_pistola() + Vector3(cfg.radio_agarre_pistola_m + 0.03, 0.0, 0.0)
	mesa.procesar(DT, [_mano(propia, lejos, 0.0)])
	mesa.procesar(DT, [_mano(propia, lejos, 1.0)])
	assert_false(mesa.pistola_en_mano(), "fuera de la zona, no se coge")
	mesa.procesar(DT, [_mano(propia, lejos, 0.0)])
	var cerca := _agarre_pistola() + Vector3(cfg.radio_agarre_pistola_m - 0.02, 0.0, 0.0)
	assert_gt(cerca.distance_to(_agarre_pistola()), cfg.radio_agarre_m, "(a más distancia de la que vale para un bote)")
	mesa.procesar(DT, [_mano(propia, cerca, 0.0)])
	mesa.procesar(DT, [_mano(propia, cerca, 1.0)])
	assert_true(mesa.pistola_en_mano(), "dentro de la zona, sí")


func test_la_bola_de_cada_mano_cambia_de_color_y_el_mando_vibra_un_pulso_al_tener_algo_al_alcance() -> void:
	_abrir(true)
	watch_signals(mesa)
	var lejos := Vector3(0.0, 2.0, 2.0)
	mesa.procesar(DT, [_mano(&"derecha", lejos), _mano(&"izquierda", lejos + Vector3(0.3, 0, 0))])
	var visual := mesa.estado_visual()
	assert_true((visual["bola_derecha"] as Color).is_equal_approx(cfg.color_bola_mano), "sin nada al alcance, el color de siempre")
	assert_true((visual["bola_izquierda"] as Color).is_equal_approx(cfg.color_bola_mano))
	assert_signal_not_emitted(mesa, "vibracion_pedida")
	# La mano izquierda se acerca a una lata.
	var lata := mesa.pose_objeto(ControladorRutina.ID_LATA_BASE) * mesa.objeto(ControladorRutina.ID_LATA_BASE).punto_agarre
	mesa.procesar(DT, [_mano(&"derecha", lejos), _mano(&"izquierda", lata)])
	visual = mesa.estado_visual()
	assert_true((visual["bola_izquierda"] as Color).is_equal_approx(cfg.color_bola_alcance), "con algo al alcance de esa mano, cambia de color")
	assert_true((visual["bola_derecha"] as Color).is_equal_approx(cfg.color_bola_mano), "la de la otra mano, no")
	assert_signal_emit_count(mesa, "vibracion_pedida", 1, "y vibra un pulso")
	var parametros: Array = get_signal_parameters(mesa, "vibracion_pedida", 0)
	assert_eq(parametros[0], &"izquierda")
	assert_almost_eq(float(parametros[1]), cfg.vibracion_alcance, 0.0001)
	# Sigue al alcance: no vuelve a vibrar en cada fotograma.
	mesa.procesar(DT, [_mano(&"derecha", lejos), _mano(&"izquierda", lata)])
	assert_signal_emit_count(mesa, "vibracion_pedida", 1, "un pulso al llegar, no una vibración continua")
	# Al cogerla, la bola se oculta (la mano lleva el objeto).
	mesa.procesar(DT, [_mano(&"derecha", lejos), _mano(&"izquierda", lata, 1.0)])
	assert_eq((mesa.estado_visual()["bola_izquierda"] as Color).a, 0.0, "con el objeto en la mano, la bola no estorba")


func test_la_zona_de_agarre_de_la_pistola_se_ve_y_se_resalta_con_la_mano_que_puede_cogerla() -> void:
	for a_la_derecha in [true, false]:
		var propia := _mano_de_la_pistola(a_la_derecha)
		if mesa.abierta:
			mesa.cerrar()
		_abrir(a_la_derecha)
		var lejos := Vector3(0.0, 2.5, 2.5)
		mesa.procesar(DT, [_mano(propia, lejos), _mano(_otra(propia), lejos)])
		assert_true((mesa.estado_visual()["halo"] as Color).is_equal_approx(cfg.color_halo_pistola), "la zona de agarre se ve siempre (tenue)")
		mesa.procesar(DT, [_mano(propia, _agarre_pistola() + Vector3(0.1, 0, 0)), _mano(_otra(propia), lejos)])
		assert_true((mesa.estado_visual()["halo"] as Color).is_equal_approx(cfg.color_halo_alcance), "con la mano de la pistola dentro, se resalta")
		mesa.procesar(DT, [_mano(propia, lejos), _mano(_otra(propia), _agarre_pistola())])
		assert_true((mesa.estado_visual()["halo"] as Color).is_equal_approx(cfg.color_halo_pistola), "con la otra mano dentro, no")
		# Con la pistola en la mano, ya no hay zona que enseñar.
		mesa.procesar(DT, [_mano(propia, _agarre_pistola(), 0.0)])
		mesa.procesar(DT, [_mano(propia, _agarre_pistola(), 1.0)])
		assert_eq((mesa.estado_visual()["halo"] as Color).a, 0.0, "cogida, la zona desaparece")
	# Sin gafas la zona de agarre no se dibuja (se coge con la tecla G).
	mesa.cerrar()
	_abrir(true)
	mesa.establecer_modo_escritorio(true)
	mesa.procesar(DT, [_mano(&"derecha", Vector3(0, 2.5, 2.5))])
	assert_eq((mesa.estado_visual()["halo"] as Color).a, 0.0)


func test_la_mano_izquierda_del_raton_no_lleva_bola() -> void:
	_abrir(true)
	var gatillo := EntradaMano.crear(&"izquierda", Transform3D.IDENTITY, 0.0)
	gatillo.con_marca = false
	mesa.procesar(DT, [_mano(&"derecha", Vector3(0, 2.5, 2.5)), gatillo])
	assert_eq((mesa.estado_visual()["bola_izquierda"] as Color).a, 0.0, "la «mano» del teclado (cronómetro) no es una mano: sin bola en el origen del mundo")
	assert_gt((mesa.estado_visual()["bola_derecha"] as Color).a, 0.0)
