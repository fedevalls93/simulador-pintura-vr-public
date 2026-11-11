extends GutTest
## Poder cubriente y fondo (Fase 2): el material de la pieza mezcla el color del producto con el del
## fondo (el aluminio o la capa anterior del sistema de pintado) según la curva de opacidad del
## producto (data/productos/). Solo mezcla de color: los mismos parámetros en PC y en las Pico.
## Lee las fichas reales de data/ (el sistema de pintado es dato, no código).

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")


func test_los_parametros_del_material_existen_en_el_shader() -> void:
	var ajustes := AjustesPintura.por_defecto()
	var producto := Fichas.producto("barniz_2k")
	var parametros := SuperficiePintable.parametros_material(ajustes, producto, Fichas.pieza("panel_carenado"))
	var uniformes := {}
	for u: Dictionary in SuperficiePintable.SHADER_ACABADO.get_shader_uniform_list():
		uniformes[u["name"]] = true
	for nombre: String in parametros:
		assert_true(uniformes.has(nombre), "el shader de acabado no tiene el parámetro «%s»" % nombre)
	for nombre in ["color_fondo", "rugosidad_fondo", "metalico_fondo", "espesor_cubricion_total_um", "opacidad_maxima",
			"forma_curva_cubricion"]:
		assert_true(parametros.has(nombre), "falta %s" % nombre)
	assert_false(uniformes.has("color_metal"), "el fondo ya no es siempre el metal")


func test_el_barniz_deja_ver_la_base_y_la_epoxi_el_aluminio() -> void:
	var ajustes := AjustesPintura.por_defecto()
	var barniz := SuperficiePintable.parametros_material(ajustes, Fichas.producto("barniz_2k"), Fichas.pieza("panel_carenado"))
	var base := Fichas.producto("base_bicapa")
	assert_eq(barniz["color_fondo"], base.color, "debajo del barniz está la base de color")
	assert_eq(barniz["metalico_fondo"], 0.0, "una capa de pintura no es metálica")
	assert_eq(barniz["rugosidad_fondo"], ajustes.rugosidad_seca(base), "la base sin barnizar con su aspecto (mate)")
	assert_lt(float(barniz["opacidad_maxima"]), 0.2, "el barniz es transparente")
	var epoxi := SuperficiePintable.parametros_material(ajustes, Fichas.producto("imprimacion_epoxi"), Fichas.pieza("panel_plano"))
	assert_eq(epoxi["color_fondo"], ajustes.color_metal, "la imprimación va sobre el aluminio")
	assert_eq(epoxi["metalico_fondo"], 1.0)


func test_cada_producto_tiene_su_curva_y_su_fondo() -> void:
	var ajustes := AjustesPintura.por_defecto()
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		var p := Fichas.producto(id)
		assert_gt(p.espesor_cubricion_total_um, 0.0, "%s: espesor de cubrición" % id)
		var fondo := ajustes.fondo(p)
		assert_eq(str(fondo["producto_id"]), p.capa_anterior_id, "%s: fondo = capa anterior de la ficha" % id)
		if p.opacidad_maxima >= 0.99:
			# Un producto opaco tapa del todo con su espesor de cubrición y no con la mitad.
			assert_almost_eq(p.opacidad(p.espesor_cubricion_total_um, ajustes.forma_curva_cubricion), 1.0, 1e-5, id)
			assert_lt(p.opacidad(0.5 * p.espesor_cubricion_total_um, ajustes.forma_curva_cubricion), 0.99, id)


func test_aspecto_mate_o_brillante_por_producto() -> void:
	var ajustes := AjustesPintura.por_defecto()
	assert_false(AjustesPintura.es_brillante(Fichas.producto("aparejo_2k")), "el aparejo seca mate (hoja técnica)")
	assert_false(AjustesPintura.es_brillante(Fichas.producto("base_bicapa")), "la base sin barnizar es mate")
	assert_true(AjustesPintura.es_brillante(Fichas.producto("barniz_2k")))
	assert_true(AjustesPintura.es_brillante(Fichas.producto("acabado_poliuretano")))
	assert_false(AjustesPintura.es_brillante(Fichas.producto("imprimacion_epoxi")))
	assert_eq(ajustes.rugosidad_seca(Fichas.producto("aparejo_2k")), ajustes.rugosidad_seca_imprimacion)


func test_el_material_de_la_pieza_lleva_la_curva_del_producto() -> void:
	var malla := MeshInstance3D.new()
	malla.mesh = Ayudas.malla_panel()
	var superficie := SuperficiePintable.new()
	superficie.escuchar_bus = false
	superficie.forzar_cpu = true
	superficie.ajustes = Ayudas.ajustes()
	superficie.calidad = Ayudas.calidad()
	malla.add_child(superficie)
	add_child_autofree(malla)
	var producto := Ayudas.producto()
	assert_true(superficie.inicializar(Ayudas.pieza(33), producto, Ayudas.pistola()))
	var material := malla.get_surface_override_material(0) as ShaderMaterial
	assert_almost_eq(float(material.get_shader_parameter("espesor_cubricion_total_um")), producto.espesor_cubricion_total_um, 1e-6)
	assert_eq(material.get_shader_parameter("color_fondo"), superficie.ajustes.color_metal)
