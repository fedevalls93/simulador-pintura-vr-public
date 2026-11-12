extends GutTest
## Paneles de menú en 3D: cálculo del rayo y clic simulado (igual en VR y escritorio).

var _panel: PanelMenu3D
var _boton: Button


func before_each() -> void:
	_panel = PanelMenu3D.new()
	_panel.tamano_m = Vector2(0.8, 0.5)
	_panel.resolucion_px = Vector2i(800, 500)
	var raiz := Control.new()
	_boton = Button.new()
	_boton.text = "Pulsar"
	_boton.position = Vector2(500, 300)
	_boton.size = Vector2(200, 100)
	raiz.add_child(_boton)
	_panel.establecer_contenido(raiz)
	add_child_autofree(_panel)
	_panel.position = Vector3(0.0, 1.5, -1.0)


## Punto global del panel que corresponde a un píxel de su interfaz (coordenadas de la
## maqueta, las de los controles: con la resolución reducida no son las del dibujo).
func _punto_de_pixel(pixel: Vector2) -> Vector3:
	var maqueta := _panel.tamano_maqueta()
	var local := Vector3(
		(pixel.x / maqueta.x - 0.5) * _panel.tamano_m.x,
		(0.5 - pixel.y / maqueta.y) * _panel.tamano_m.y, 0.0)
	return _panel.global_transform * local


func test_rayo_al_centro() -> void:
	var corte := _panel.interseccion_rayo(Vector3(0.0, 1.5, 0.0), Vector3.FORWARD)
	assert_false(corte.is_empty())
	assert_almost_eq(float(corte["distancia"]), 1.0, 0.0001)
	assert_almost_eq((corte["pixel"] as Vector2).x, 400.0, 0.01)
	assert_almost_eq((corte["pixel"] as Vector2).y, 250.0, 0.01)


func test_esquina_superior_izquierda_es_el_pixel_cero() -> void:
	var corte := _panel.interseccion_rayo(Vector3(-0.399, 1.749, 0.0), Vector3.FORWARD)
	assert_false(corte.is_empty())
	assert_almost_eq((corte["pixel"] as Vector2).x, 1.0, 0.1)
	assert_almost_eq((corte["pixel"] as Vector2).y, 1.0, 0.1)


func test_rayo_que_no_corta() -> void:
	assert_true(_panel.interseccion_rayo(Vector3(1.0, 1.5, 0.0), Vector3.FORWARD).is_empty(), "por fuera")
	assert_true(_panel.interseccion_rayo(Vector3(0.0, 1.5, 0.0), Vector3.BACK).is_empty(), "hacia atrás")
	assert_true(_panel.interseccion_rayo(Vector3(0.0, 1.5, -2.0), Vector3.BACK).is_empty(), "por la espalda del panel")


func test_panel_girado() -> void:
	_panel.rotation = Vector3(0.0, deg_to_rad(90.0), 0.0)
	# Girado 90° mira hacia +X: hay que llegarle desde +X.
	var corte := _panel.interseccion_rayo(Vector3(1.0, 1.5, -1.0), Vector3.LEFT)
	assert_false(corte.is_empty())
	assert_almost_eq((corte["pixel"] as Vector2).x, 400.0, 0.01)


func test_el_puntero_elige_el_panel_mas_cercano() -> void:
	var delante := PanelMenu3D.new()
	add_child_autofree(delante)
	delante.position = Vector3(0.0, 1.5, -0.5)
	var encontrado := PunteroMenu.buscar_panel(get_tree(), Vector3(0.0, 1.5, 0.0), Vector3.FORWARD)
	assert_eq(encontrado.get("panel"), delante)
	delante.interactivo = false
	encontrado = PunteroMenu.buscar_panel(get_tree(), Vector3(0.0, 1.5, 0.0), Vector3.FORWARD)
	assert_eq(encontrado.get("panel"), _panel)


func test_clic_con_el_rayo_pulsa_el_boton() -> void:
	await wait_process_frames(2)
	watch_signals(_boton)
	var objetivo := _punto_de_pixel(_boton.get_global_rect().get_center())
	var origen := objetivo + Vector3(0.0, 0.0, 1.0)
	var puntero := PunteroMenu.new()
	var impacto := puntero.actualizar(get_tree(), origen, (objetivo - origen).normalized())
	assert_eq(impacto.get("panel"), _panel)
	assert_true(puntero.pulsar(true))
	assert_true(puntero.pulsar(false))
	await wait_process_frames(1)
	assert_signal_emitted(_boton, "pressed", "el clic llega al botón dentro del SubViewport")


func test_clic_fuera_del_boton_no_lo_pulsa() -> void:
	await wait_process_frames(2)
	watch_signals(_boton)
	var objetivo := _punto_de_pixel(Vector2(100, 100))
	var origen := objetivo + Vector3(0.0, 0.0, 1.0)
	var puntero := PunteroMenu.new()
	puntero.actualizar(get_tree(), origen, Vector3.FORWARD)
	puntero.pulsar(true)
	puntero.pulsar(false)
	await wait_process_frames(1)
	assert_signal_not_emitted(_boton, "pressed")


func test_sin_panel_no_hay_pulsacion() -> void:
	var puntero := PunteroMenu.new()
	puntero.actualizar(get_tree(), Vector3(5.0, 5.0, 5.0), Vector3.UP)
	assert_false(puntero.pulsar(true))


func test_rayo_del_mando_avisa_al_entrar_y_salir_del_panel() -> void:
	# Con gafas, core/principal bloquea el gatillo de la pistola mientras el rayo
	# de su mano apunta a un panel: se fía de esta señal.
	await wait_process_frames(2)
	var mando := Node3D.new()
	add_child_autofree(mando)
	var puntero := PunteroMando.new()
	mando.add_child(puntero)
	watch_signals(puntero)
	mando.position = _panel.position + Vector3(0.0, 0.0, 1.0)  # delante del panel, mirando a −Z
	await wait_process_frames(2)
	assert_true(puntero.apunta_a_panel())
	assert_signal_emitted_with_parameters(puntero, "apuntando_a_panel_cambiado", [true])
	mando.rotation_degrees = Vector3(0.0, 180.0, 0.0)  # de espaldas al panel
	await wait_process_frames(2)
	assert_false(puntero.apunta_a_panel())
	assert_signal_emitted_with_parameters(puntero, "apuntando_a_panel_cambiado", [false])


## Panel maquetado a 800 × 500 y dibujado con menos píxeles (preset de las Pico): el
## rayo sigue pulsando el mismo botón.
func test_resolucion_reducida_mantiene_la_maqueta_y_los_clics() -> void:
	var pulsado := [false]
	_boton.pressed.connect(func() -> void: pulsado[0] = true)
	_panel.establecer_resolucion(Vector2i(600, 375))
	assert_eq(_panel.viewport.size, Vector2i(600, 375))
	assert_eq(_panel.viewport.size_2d_override, Vector2i(800, 500), "la maqueta no cambia")
	await wait_process_frames(2)
	var centro_boton := _boton.position + _boton.size * 0.5
	var origen := _punto_de_pixel(centro_boton) + Vector3(0.0, 0.0, 1.0)
	var corte := _panel.interseccion_rayo(origen, Vector3.FORWARD)
	assert_false(corte.is_empty())
	_panel.enviar_movimiento(corte["pixel"], false)
	_panel.enviar_boton(corte["pixel"], true)
	_panel.enviar_boton(corte["pixel"], false)
	assert_true(pulsado[0], "el botón recibe el clic en su sitio")
	# El píxel dibujado es el de la resolución reducida (600 × 375), no el de la maqueta.
	assert_almost_eq(corte["pixel"].x, centro_boton.x * 0.75, 0.5, "interseccion_rayo da el píxel dibujado")


func test_oculto_no_se_dibuja() -> void:
	_panel.visible = false
	assert_eq(_panel.viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "cerrado no gasta GPU")
	_panel.visible = true
	assert_ne(_panel.viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED)


func test_paneles_flotantes_mas_pequenos_en_las_pico() -> void:
	var pico := load("res://data/calidad/pico_standalone.tres") as PresetCalidad
	var pc := load("res://data/calidad/pc_alta.tres") as PresetCalidad
	assert_lt(pico.escala_paneles_flotantes, 1.0, "las Pico dibujan los menús de pausa y de mano con menos píxeles")
	assert_eq(pc.escala_paneles_flotantes, 1.0)
	# Legible: el texto pequeño de la maqueta (TAM_PEQUENO) no baja de ~16 px reales.
	assert_gte(TemaIndustrial.TAM_PEQUENO * pico.escala_paneles_flotantes, 16.0)
