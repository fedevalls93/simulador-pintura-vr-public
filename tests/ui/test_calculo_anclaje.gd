extends GutTest
## Lógica pura del anclaje de los paneles a la pared (ui/anclaje/calculo_anclaje.gd): paredes, sitio y
## tamaño del panel acoplado, imán, decisión al soltar y qué es «a la vista». Sin escena.

## Una cabina como la del proyecto: 7 × 2,8 × 4 m con el alumno en x = 0,1 mirando hacia +X.
func _contexto() -> ContextoAnclaje:
	var c := ContextoAnclaje.new()
	c.interior = AABB(Vector3(-3.5, 0.0, -2.0), Vector3(7.0, 2.8, 4.0))
	c.pie = Transform3D(Basis.looking_at(Vector3.RIGHT, Vector3.UP), Vector3(0.1, 0.0, 0.0))
	c.altura_ojos_m = 1.6
	c.altura_pared_m = 2.2
	return c


func _config() -> ConfiguracionAnclajes:
	return ConfiguracionAnclajes.por_defecto()


func _ficha() -> FichaAnclajePanel:
	var f := FichaAnclajePanel.new()
	f.id = RegistroPaneles.MENU
	f.adelante_m = 1.4
	f.altura_sobre_ojos_m = -0.3
	f.distancia_ref_m = 1.0
	f.escala_ref = 1.0
	f.factor_tamano = 1.0
	return f


func test_los_datos_por_defecto_son_validos() -> void:
	assert_eq(_config().validar(), PackedStringArray())


func test_cada_panel_del_registro_tiene_ficha_y_todas_son_validas() -> void:
	var c := _config()
	for id: StringName in RegistroPaneles.IDS:
		var f := c.ficha(id)
		assert_not_null(f, "falta la ficha de «%s»" % id)
		if f != null:
			assert_eq(f.validar(), PackedStringArray(), String(id))
	assert_eq(c.paneles.size(), RegistroPaneles.IDS.size(), "ni una ficha de más")


func test_validar_dice_lo_que_esta_mal() -> void:
	var c := _config().duplicate() as ConfiguracionAnclajes
	c.pared_por_defecto = &"techo"
	c.radio_acople_m = 2.0
	c.regla_cambio_de_pantalla = &"nunca"
	assert_gte(c.validar().size(), 3)


func test_las_cuatro_paredes_se_ven_desde_el_alumno() -> void:
	var pie := _contexto().pie
	assert_true(CalculoAnclaje.direccion_pared(pie, CalculoAnclaje.PARED_FONDO).is_equal_approx(Vector3.RIGHT), "fondo: delante, hacia la pieza")
	assert_true(CalculoAnclaje.direccion_pared(pie, CalculoAnclaje.PARED_ENTRADA).is_equal_approx(Vector3.LEFT))
	# Mirando a +X, su derecha es +Z.
	assert_true(CalculoAnclaje.direccion_pared(pie, CalculoAnclaje.PARED_DERECHA).is_equal_approx(Vector3.BACK))
	assert_true(CalculoAnclaje.direccion_pared(pie, CalculoAnclaje.PARED_IZQUIERDA).is_equal_approx(Vector3.FORWARD))


func test_la_distancia_a_cada_pared_sale_de_la_caja() -> void:
	var c := _contexto()
	var ojos := c.ojos()
	assert_almost_eq(CalculoAnclaje.distancia_a_pared(c.interior, ojos, Vector3.BACK), 2.0, 0.001)
	assert_almost_eq(CalculoAnclaje.distancia_a_pared(c.interior, ojos, Vector3.FORWARD), 2.0, 0.001)
	assert_almost_eq(CalculoAnclaje.distancia_a_pared(c.interior, ojos, Vector3.RIGHT), 3.4, 0.001)
	assert_almost_eq(CalculoAnclaje.distancia_a_pared(c.interior, ojos, Vector3.LEFT), 3.6, 0.001)


func test_el_panel_acoplado_esta_pegado_a_la_pared_y_mira_hacia_dentro() -> void:
	var c := _contexto()
	var cfg := _config().duplicate() as ConfiguracionAnclajes
	for pared: StringName in CalculoAnclaje.PAREDES:
		cfg.pared_por_defecto = pared
		var pose := CalculoAnclaje.pose_en_pared(c, cfg, _ficha())
		var hacia := CalculoAnclaje.direccion_pared(c.pie, pared)
		# Su cara visible (+Z) mira hacia dentro: al revés que la dirección a la pared.
		assert_true(pose.basis.z.is_equal_approx(-hacia), "%s: la cara visible mira al interior" % pared)
		# A separacion_pared_m del plano de la pared.
		var plano := c.interior.end if hacia.dot(Vector3.ONE) > 0.0 else c.interior.position
		var eje := 0 if absf(hacia.x) > 0.5 else 2
		assert_almost_eq(absf(pose.origin[eje] - plano[eje]), cfg.separacion_pared_m, 0.001, "%s: pegado a la pared" % pared)
		assert_true(c.interior.has_point(pose.origin), "%s: dentro de la cabina" % pared)
		assert_almost_eq(pose.origin.y, c.ojos().y - 0.3, 0.001, "%s: a la altura de los ojos menos lo que dice la ficha" % pared)


func test_adelante_avanza_hacia_la_pieza_a_lo_largo_de_la_pared() -> void:
	var c := _contexto()
	var cfg := _config().duplicate() as ConfiguracionAnclajes
	cfg.retroceso_paneles_m = 0.0
	cfg.pared_por_defecto = CalculoAnclaje.PARED_DERECHA
	var f := _ficha()
	f.adelante_m = 0.0
	var a := CalculoAnclaje.pose_en_pared(c, cfg, f).origin
	f.adelante_m = 1.0
	var b := CalculoAnclaje.pose_en_pared(c, cfg, f).origin
	assert_almost_eq(b.x - a.x, 1.0, 0.001, "a lo largo de la pared, hacia +X (la pieza)")
	cfg.pared_por_defecto = CalculoAnclaje.PARED_IZQUIERDA
	f.adelante_m = 0.0
	a = CalculoAnclaje.pose_en_pared(c, cfg, f).origin
	f.adelante_m = 1.0
	b = CalculoAnclaje.pose_en_pared(c, cfg, f).origin
	assert_almost_eq(b.x - a.x, 1.0, 0.001, "en la pared izquierda también hacia la pieza")
	# En la pared del fondo no hay «adelante» a lo largo: corre por su derecha.
	cfg.pared_por_defecto = CalculoAnclaje.PARED_FONDO
	f.adelante_m = 1.0
	assert_gt(absf(CalculoAnclaje.pose_en_pared(c, cfg, f).origin.z), 0.99)


func test_el_retroceso_comun_mueve_todos_los_paneles_hacia_el_alumno() -> void:
	var c := _contexto()
	var cfg := _config().duplicate() as ConfiguracionAnclajes
	cfg.pared_por_defecto = CalculoAnclaje.PARED_DERECHA
	cfg.retroceso_paneles_m = 0.0
	var antes := {}
	for f in cfg.paneles:
		antes[f.id] = CalculoAnclaje.pose_en_pared(c, cfg, f).origin
	cfg.retroceso_paneles_m = 0.8
	for f in cfg.paneles:
		var despues := CalculoAnclaje.pose_en_pared(c, cfg, f).origin
		assert_almost_eq((antes[f.id] as Vector3).x - despues.x, 0.8, 0.001, "%s: 0,8 m hacia atrás (hacia el alumno)" % f.id)
		assert_almost_eq((antes[f.id] as Vector3).z, despues.z, 0.001, "%s: sigue pegado a la misma pared" % f.id)
		assert_almost_eq((antes[f.id] as Vector3).y, despues.y, 0.001, "%s: a la misma altura" % f.id)


func test_los_menus_de_la_ficha_por_defecto_quedan_unos_0_8_m_mas_atras() -> void:
	var cfg := ConfiguracionAnclajes.por_defecto()
	assert_almost_eq(cfg.retroceso_paneles_m, 0.8, 0.001, "valor inicial de unos 0,8 m, uno solo para todos los paneles")
	assert_eq(cfg.validar(), PackedStringArray())


func test_la_escala_crece_con_la_distancia_para_mantener_el_angulo_visual() -> void:
	var f := _ficha()
	f.distancia_ref_m = 1.0
	f.escala_ref = 1.0
	f.factor_tamano = 1.0
	var ojos := Vector3(0.0, 1.6, 0.0)
	var cerca := CalculoAnclaje.escala_en_pared(f, ojos, Vector3(0.0, 1.6, -1.0))
	var lejos := CalculoAnclaje.escala_en_pared(f, ojos, Vector3(0.0, 1.6, -2.5))
	assert_almost_eq(cerca, 1.0, 0.001, "a la distancia de referencia, la escala de referencia")
	assert_almost_eq(lejos, 2.5, 0.001)
	# Mismo ángulo visual: tamaño / distancia.
	var ancho_cerca := 1.1 * cerca
	var ancho_lejos := 1.1 * lejos
	assert_almost_eq(ConfiguracionLegibilidad.angulo_grados(ancho_cerca, 1.0), ConfiguracionLegibilidad.angulo_grados(ancho_lejos, 2.5), 0.001)
	f.factor_tamano = 0.5
	assert_almost_eq(CalculoAnclaje.escala_en_pared(f, ojos, Vector3(0.0, 1.6, -2.5)), 1.25, 0.001, "el factor lo encoge")


func test_la_transformacion_acoplada_lleva_la_escala_dentro() -> void:
	var c := _contexto()
	var cfg := _config()
	var f := cfg.ficha(RegistroPaneles.MENU)
	var t := CalculoAnclaje.transformacion_acoplada(c, cfg, f)
	var esperada := CalculoAnclaje.escala_en_pared(f, c.ojos(), t.origin)
	assert_almost_eq(t.basis.get_scale().x, esperada, 0.001)
	assert_almost_eq(t.basis.get_scale().y, esperada, 0.001)
	assert_gt(esperada, 1.5, "a unos 2,5 m de los ojos, mucho más grande que el panel suelto")


func test_el_iman_atrae_solo_dentro_de_su_radio_y_cada_vez_mas() -> void:
	var cfg := _config()
	assert_eq(CalculoAnclaje.peso_iman(cfg.radio_iman_m + 0.1, cfg), 0.0, "fuera del radio no atrae")
	var lejos := CalculoAnclaje.peso_iman(cfg.radio_iman_m - 0.05, cfg)
	var medio := CalculoAnclaje.peso_iman((cfg.radio_iman_m + cfg.radio_acople_m) * 0.5, cfg)
	var dentro := CalculoAnclaje.peso_iman(cfg.radio_acople_m, cfg)
	assert_gt(lejos, 0.0)
	assert_gt(medio, lejos)
	assert_gt(dentro, medio)
	assert_almost_eq(dentro, cfg.fuerza_iman, 0.001, "al llegar al radio de acople, la fuerza del imán")
	assert_almost_eq(CalculoAnclaje.peso_iman(0.0, cfg), cfg.fuerza_iman, 0.001, "y dentro no pasa de ahí: suave")
	assert_lt(cfg.fuerza_iman, 1.0, "suave: no lo pega solo")


func test_soltar_cerca_acopla_y_lejos_lo_deja() -> void:
	var cfg := _config()
	assert_eq(CalculoAnclaje.decision_al_soltar(cfg.radio_acople_m - 0.01, cfg), CalculoAnclaje.SOLTAR_ACOPLAR)
	assert_eq(CalculoAnclaje.decision_al_soltar(cfg.radio_acople_m, cfg), CalculoAnclaje.SOLTAR_ACOPLAR, "justo en el borde, acopla")
	assert_eq(CalculoAnclaje.decision_al_soltar(cfg.radio_acople_m + 0.01, cfg), CalculoAnclaje.SOLTAR_DEJAR)


func test_mezclar_poses_va_de_una_a_otra() -> void:
	var a := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.0), Vector3.ZERO)
	var b := Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 3.0), Vector3(2.0, 0.0, 0.0))
	assert_eq(CalculoAnclaje.mezclar(a, b, 0.0), a)
	assert_eq(CalculoAnclaje.mezclar(a, b, 1.0), b)
	var m := CalculoAnclaje.mezclar(a, b, 0.5)
	assert_almost_eq(m.origin.x, 1.0, 0.001)
	assert_almost_eq(m.basis.get_scale().x, 2.0, 0.001)
	assert_almost_eq(m.basis.orthonormalized().get_euler().y, PI * 0.25, 0.01)


func test_la_pared_esta_a_la_vista_si_el_angulo_es_menor_que_el_de_los_datos() -> void:
	var ojos := Vector3(0.0, 1.6, 0.0)
	var mirada := Vector3.RIGHT
	assert_almost_eq(CalculoAnclaje.angulo_a_mirada(ojos, mirada, ojos + Vector3(1.0, 0.0, 1.0)), 45.0, 0.01)
	assert_true(CalculoAnclaje.a_la_vista(ojos, mirada, ojos + Vector3(1.0, 0.0, 1.0), 70.0))
	assert_false(CalculoAnclaje.a_la_vista(ojos, mirada, ojos + Vector3(-1.0, 0.0, 1.0), 70.0), "detrás: no se ve")
	assert_false(CalculoAnclaje.a_la_vista(ojos, mirada, ojos + Vector3(0.0, 0.0, 1.0), 70.0), "a 90°: no se ve")


func test_delante_de_los_ojos_no_se_tumba_aunque_se_mire_al_suelo() -> void:
	var ojos := Vector3(0.0, 1.6, 0.0)
	var t := CalculoAnclaje.pose_delante(ojos, Vector3(1.0, -1.0, 0.0), 0.75, 0.08, 1.0)
	assert_true(t.basis.y.is_equal_approx(Vector3.UP), "derecho")
	assert_almost_eq(t.origin.distance_to(ojos), Vector2(0.75, 0.08).length(), 0.001)
	assert_gt(t.basis.z.dot(-Vector3.RIGHT), 0.99, "la cara visible mira a los ojos")


func test_los_puntos_del_panel_son_el_centro_y_los_cuatro_rincones() -> void:
	var t := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 2.0), Vector3(0.0, 1.0, 0.0))
	var puntos := CalculoAnclaje.puntos_del_panel(t, Vector2(1.0, 0.5))
	assert_eq(puntos.size(), 5)
	assert_eq(puntos[0], Vector3(0.0, 1.0, 0.0))
	assert_true(puntos.has(Vector3(1.0, 1.5, 0.0)))
	assert_true(puntos.has(Vector3(-1.0, 0.5, 0.0)))
