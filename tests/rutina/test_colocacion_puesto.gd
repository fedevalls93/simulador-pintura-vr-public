extends GutTest
## Dónde está el puesto de preparación (rutina/colocacion_puesto.gd), lógica pura sin escena: el marco sale de la pared y del cartel, no del
## caballete; la posición del gancho y del filtro se espeja con la mano; lo que ocupa en el suelo; y el alcance desde donde se está de pie.

var _cfg: ConfiguracionRutina


func before_each() -> void:
	_cfg = ConfiguracionRutina.por_defecto()


## Un cartel como el de la cabina: en la pared z = −2, mirando hacia +Z, con el origen a 1,8 m de altura en x = 0,2.
func _cartel(x := 0.2) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, 1.8, -2.0))


func test_la_ficha_tiene_los_datos_del_puesto_y_es_valida() -> void:
	assert_eq(_cfg.validar(), PackedStringArray())
	assert_gt(_cfg.distancia_pared_mesa_m, 0.0)
	assert_gt(_cfg.alcance_brazo_m, 0.0)
	assert_gt(_cfg.radio_zona_juego_m, 0.0)


func test_el_marco_esta_en_el_suelo_bajo_el_cartel_pegado_a_la_pared_y_mira_hacia_dentro() -> void:
	var m := ColocacionPuesto.marco(_cartel(), 0.0, _cfg)
	assert_almost_eq(m.origin.x, 0.2 + _cfg.desplazamiento_cartel_m, 0.0001, "bajo el cartel")
	assert_almost_eq(m.origin.y, 0.0, 0.0001, "en el suelo")
	assert_almost_eq(m.origin.z, -2.0 + _cfg.distancia_pared_mesa_m + _cfg.tamano_mesa_m.y * 0.5, 0.0001, "el borde de atrás de la mesa, a distancia_pared_mesa_m de la pared")
	assert_true(m.basis.z.is_equal_approx(Vector3.BACK), "+Z hacia el alumno (hacia dentro de la cabina)")
	assert_true(m.basis.x.is_equal_approx(Vector3.RIGHT), "+X a la derecha de quien mira la pared")
	assert_true(m.basis.y.is_equal_approx(Vector3.UP))
	assert_eq(m.basis.determinant() > 0.0, true, "sin espejo")


func test_el_marco_sigue_al_cartel_y_a_su_desplazamiento() -> void:
	var a := ColocacionPuesto.marco(_cartel(0.2), 0.0, _cfg)
	var b := ColocacionPuesto.marco(_cartel(1.0), 0.0, _cfg)
	assert_almost_eq(b.origin.x - a.origin.x, 0.8, 0.0001, "si se mueve el cartel, el puesto va con él")
	assert_almost_eq(b.origin.z, a.origin.z, 0.0001)
	var otra := _cfg.duplicate() as ConfiguracionRutina
	otra.desplazamiento_cartel_m = 0.3
	assert_almost_eq(ColocacionPuesto.marco(_cartel(), 0.0, otra).origin.x - a.origin.x, 0.3, 0.0001)
	otra.distancia_pared_mesa_m = 0.25
	assert_almost_eq(ColocacionPuesto.marco(_cartel(), 0.0, otra).origin.z - a.origin.z, 0.25 - _cfg.distancia_pared_mesa_m, 0.0001)


func test_la_pared_queda_a_la_distancia_de_data_detras_de_la_mesa() -> void:
	assert_almost_eq(ColocacionPuesto.z_pared_local(_cfg), -(_cfg.tamano_mesa_m.y * 0.5 + _cfg.distancia_pared_mesa_m), 0.0001)


func test_el_gancho_y_el_filtro_van_en_lados_contrarios_y_se_espejan_con_la_mano() -> void:
	var g_derecha := ColocacionPuesto.posicion_gancho(_cfg, 1.0)
	var g_izquierda := ColocacionPuesto.posicion_gancho(_cfg, -1.0)
	assert_almost_eq(g_derecha.x, -g_izquierda.x, 0.0001, "el gancho cambia de lado")
	assert_almost_eq(g_derecha.y, g_izquierda.y, 0.0001, "a la misma altura")
	assert_gt(g_derecha.x, 0.0, "con la pistola a la derecha, el gancho a la derecha")
	assert_gt(g_derecha.x, _cfg.tamano_mesa_m.x * 0.5, "fuera de la tapa, a su lado")
	var h_derecha := ColocacionPuesto.huellas_suelo(_cfg, 1.0)
	var h_izquierda := ColocacionPuesto.huellas_suelo(_cfg, -1.0)
	assert_eq(h_derecha["mesa"], h_izquierda["mesa"], "la mesa no se mueve")
	assert_lt((h_derecha["filtro"] as Rect2).get_center().x, 0.0, "con la pistola a la derecha, el filtro a la izquierda")
	assert_gt((h_izquierda["filtro"] as Rect2).get_center().x, 0.0)
	assert_gt((h_derecha["gancho"] as Rect2).get_center().x * (h_derecha["filtro"] as Rect2).get_center().x, -1.0)
	assert_lt((h_derecha["gancho"] as Rect2).get_center().x * (h_derecha["filtro"] as Rect2).get_center().x, 0.0, "gancho y filtro, en lados contrarios")


func test_las_huellas_no_se_pisan_entre_si_y_el_gancho_esta_sobre_su_poste() -> void:
	for espejo: float in [1.0, -1.0]:
		var h := ColocacionPuesto.huellas_suelo(_cfg, espejo)
		assert_false((h["mesa"] as Rect2).intersects(h["gancho"]), "la mesa y el gancho no se pisan")
		assert_false((h["mesa"] as Rect2).intersects(h["filtro"]), "ni la mesa y el filtro")
		assert_false((h["gancho"] as Rect2).intersects(h["filtro"]), "ni el gancho y el filtro")
		assert_almost_eq((h["gancho"] as Rect2).get_center().x, ColocacionPuesto.posicion_gancho(_cfg, espejo).x, 0.0001, "el poste, bajo el gancho")
		assert_gt((h["gancho"] as Rect2).position.y, ColocacionPuesto.z_pared_local(_cfg), "y delante de la pared")
		var total := ColocacionPuesto.huella_total(_cfg, espejo)
		for r: Rect2 in h.values():
			assert_true(total.grow(0.0001).encloses(r))
		assert_lt(total.size.x, 2.0, "el bloque entero cabe en menos de 2 m de pared")


func test_el_punto_de_pie_esta_delante_de_la_mesa_y_los_hombros_a_los_lados() -> void:
	var p := ColocacionPuesto.punto_de_pie(_cfg)
	assert_almost_eq(p.z, _cfg.tamano_mesa_m.y * 0.5 + _cfg.distancia_de_pie_m, 0.0001)
	var derecho := ColocacionPuesto.hombro(_cfg, 1.6, true)
	var izquierdo := ColocacionPuesto.hombro(_cfg, 1.6, false)
	assert_almost_eq(derecho.x - izquierdo.x, 2.0 * _cfg.semiancho_hombros_m, 0.0001)
	assert_almost_eq(derecho.y, 1.6 - _cfg.bajada_hombros_m, 0.0001)
	assert_gt(derecho.x, 0.0, "la derecha de quien mira la pared es +X")


func test_el_alcance_es_el_de_data() -> void:
	var hombro := Vector3(0.0, 1.4, 0.5)
	assert_true(ColocacionPuesto.alcanza(_cfg, hombro, hombro + Vector3(0.0, 0.0, -_cfg.alcance_brazo_m + 0.01)))
	assert_false(ColocacionPuesto.alcanza(_cfg, hombro, hombro + Vector3(0.0, 0.0, -_cfg.alcance_brazo_m - 0.01)))
	assert_true(ColocacionPuesto.alcanza(_cfg, hombro, hombro + Vector3(0.0, 0.0, -_cfg.alcance_brazo_m - 0.01), 0.05), "con la holgura de la boquilla sí")
