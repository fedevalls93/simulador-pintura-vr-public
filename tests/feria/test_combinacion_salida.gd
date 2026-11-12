extends GutTest
## CombinacionSalida (feria/combinacion_salida.gd): salir del modo feria (o entrar en él desde la
## portada) pide mantener varios botones a la vez unos segundos.

const BOTONES := ["izquierda:grip_click", "derecha:grip_click", "izquierda:menu_button"]


func _combinacion(segundos: float = 5.0) -> CombinacionSalida:
	return CombinacionSalida.new(PackedStringArray(BOTONES), segundos)


func _todos() -> Dictionary:
	return {"izquierda:grip_click": true, "derecha:grip_click": true, "izquierda:menu_button": true}


func test_se_completa_al_mantener_todos_los_botones_el_tiempo_pedido() -> void:
	var c := _combinacion(5.0)
	watch_signals(c)
	for i in 49:
		assert_false(c.actualizar(_todos(), 0.1), "a los %.1f s todavía no" % ((i + 1) * 0.1))
	assert_true(c.actualizar(_todos(), 0.2))
	assert_signal_emit_count(c, "completada", 1)


func test_un_boton_suelto_no_vale() -> void:
	var c := _combinacion(2.0)
	var dos := _todos()
	dos["izquierda:menu_button"] = false
	for i in 100:
		assert_false(c.actualizar(dos, 0.1))
	assert_eq(c.mantenida_s(), 0.0)


func test_soltar_un_instante_reinicia_el_tiempo() -> void:
	var c := _combinacion(3.0)
	for i in 20:
		c.actualizar(_todos(), 0.1)
	assert_gt(c.progreso(), 0.5)
	c.actualizar({}, 0.1)
	assert_eq(c.progreso(), 0.0)
	for i in 20:
		assert_false(c.actualizar(_todos(), 0.1), "hay que empezar de nuevo")


func test_solo_salta_una_vez_por_pulsacion() -> void:
	var c := _combinacion(1.0)
	watch_signals(c)
	for i in 50:
		c.actualizar(_todos(), 0.1)
	assert_signal_emit_count(c, "completada", 1)
	c.actualizar({}, 0.1)
	for i in 15:
		c.actualizar(_todos(), 0.1)
	assert_signal_emit_count(c, "completada", 2, "otra pulsación completa, otra vez")


func test_los_botones_que_faltan_en_el_diccionario_cuentan_como_sueltos() -> void:
	var c := _combinacion(1.0)
	assert_false(c.actualizar({"izquierda:grip_click": true}, 5.0))


func test_sin_botones_nunca_se_completa() -> void:
	var c := CombinacionSalida.new(PackedStringArray(), 1.0)
	assert_false(c.actualizar({}, 10.0))


func test_las_de_data_feria_vienen_de_la_ficha() -> void:
	var config := ConfiguracionFeria.por_defecto()
	var vr := CombinacionSalida.para_gafas(config)
	assert_eq(vr.botones, config.combinacion_salida_vr)
	assert_eq(vr.segundos, config.segundos_salida)
	var pc := CombinacionSalida.para_escritorio(config)
	assert_eq(pc.botones, PackedStringArray(["tecla:%s" % config.tecla_salida_escritorio]))
