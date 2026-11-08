extends GutTest
## En la escena principal nada que no sea la vista de las gafas se dibuja en multivista
## (ningún SubViewport con use_xr). El error multivista de las gafas («Layers of our
## texture doesn't match view count…») se arregló apagando el foveado submuestreado
## (project.godot); esto vigila que no vuelva por una vista nueva mal configurada.

const ESCENA := preload("res://core/principal.tscn")


func test_en_la_escena_principal_solo_la_ventana_usa_la_vista_de_las_gafas() -> void:
	# Lo único que se dibuja en multivista (los dos ojos a la vez) es la ventana
	# principal cuando hay gafas. Paneles de menú, ventana del profesor y cualquier
	# otra vista se dibujan en una sola vista, sin 3D si no lo necesitan y sin
	# sombreado variable (VRS).
	var principal: Node = ESCENA.instantiate()
	add_child_autofree(principal)
	await wait_physics_frames(3)
	var vistas := get_tree().root.find_children("*", "SubViewport", true, false)
	assert_gt(vistas.size(), 0)
	for nodo: Node in vistas:
		var vista := nodo as SubViewport
		var ruta := str(get_tree().root.get_path_to(vista))
		assert_false(vista.use_xr, "%s no debe dibujarse en multivista" % ruta)
		assert_eq(vista.vrs_mode, Viewport.VRS_DISABLED, "%s sin VRS" % ruta)
	for panel: Node in get_tree().get_nodes_in_group(PanelMenu3D.GRUPO):
		assert_true((panel as PanelMenu3D).viewport.disable_3d, "los paneles de menú son solo 2D")
	assert_false(get_viewport().use_xr, "sin gafas, tampoco la ventana")
