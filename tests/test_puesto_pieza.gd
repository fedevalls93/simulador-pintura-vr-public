extends GutTest
## Caballete con la pieza montada: altura, cambio de pieza y capas de visualización.

const ESCENA := preload("res://pieces/puesto_pieza.tscn")

var _puesto: PuestoPieza


func before_each() -> void:
	GestorSesion.restablecer()
	_puesto = ESCENA.instantiate()
	add_child_autofree(_puesto)


func after_all() -> void:
	GestorSesion.restablecer()


func test_monta_la_pieza_con_el_anclaje_a_la_altura_pedida() -> void:
	var pieza := _puesto.montar_pieza(Fichas.pieza("panel_plano"))
	assert_not_null(pieza)
	_puesto.establecer_altura(1.3)
	assert_almost_eq(_puesto.altura_m, 1.3, 0.0001)
	var anclaje := pieza.position + pieza.anclaje_m
	assert_almost_eq(anclaje.y, 1.3, 0.0001, "el punto de sujeción queda a la altura pedida")
	assert_almost_eq(anclaje.z, 0.0, 0.0001, "y justo delante de la placa del caballete")
	assert_eq(_puesto.obtener_pieza(), pieza)


func test_colision_en_la_capa_piezas() -> void:
	var pieza := _puesto.montar_pieza(Fichas.pieza("panel_plano"))
	var cuerpo := pieza.find_child("Cuerpo", false, false) as StaticBody3D
	assert_not_null(cuerpo)
	assert_eq(cuerpo.collision_layer, 1 << (PiezaMontada.CAPA_FISICA_PIEZAS - 1), "solo en la capa 2")
	assert_eq(cuerpo.collision_mask, 0)
	assert_eq(ProjectSettings.get_setting("layer_names/3d_physics/layer_2"), "piezas")
	# El rayo de la pistola (capas_piezas de gun/) busca justo esa capa.
	var pistola := (load("res://gun/pistola.tscn") as PackedScene).instantiate() as Pistola
	assert_eq(pistola.capas_piezas, cuerpo.collision_layer)
	pistola.free()


func test_altura_limitada_a_la_mecanica_del_caballete() -> void:
	watch_signals(_puesto)
	_puesto.establecer_altura(10.0)
	assert_eq(_puesto.altura_m, _puesto.altura_maxima_m)
	_puesto.establecer_altura(-1.0)
	assert_eq(_puesto.altura_m, _puesto.altura_minima_m)
	assert_signal_emit_count(_puesto, "altura_cambiada", 2)


func test_pieza_seleccionada_cambia_la_pieza_y_su_altura() -> void:
	watch_signals(_puesto)
	var ficha := Fichas.pieza("panel_remachado")
	EventBus.pieza_seleccionada.emit(ficha)
	assert_signal_emitted(_puesto, "pieza_cambiada")
	assert_eq(_puesto.obtener_pieza().ficha.id, "panel_remachado")
	assert_almost_eq(_puesto.altura_m, ficha.altura_trabajo_m, 0.0001, "GestorSesion aplica la altura de trabajo de la ficha")
	# Volver a elegir la misma pieza no la reconstruye (paint/ conserva su estado).
	var misma := _puesto.obtener_pieza()
	EventBus.pieza_seleccionada.emit(ficha)
	assert_eq(_puesto.obtener_pieza(), misma)


func test_vista_de_espesor_muestra_el_mapa_de_calor() -> void:
	var pieza := _puesto.montar_pieza(Fichas.pieza("panel_plano"))
	var resultado := ResultadoEvaluacion.new()
	resultado.mapa_calor = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	EventBus.evaluacion_lista.emit(resultado)
	assert_true(_puesto.tiene_mapa_calor())
	_puesto.establecer_vista(PuestoPieza.VISTA_ESPESOR)
	assert_true(pieza.superposicion_visible())
	_puesto.establecer_vista(PuestoPieza.VISTA_ACABADO)
	assert_false(pieza.superposicion_visible())


func test_sin_mapa_de_calor_la_vista_de_espesor_no_tapa_la_pieza() -> void:
	var pieza := _puesto.montar_pieza(Fichas.pieza("panel_plano"))
	_puesto.establecer_vista(PuestoPieza.VISTA_ESPESOR)
	assert_false(pieza.superposicion_visible())


func test_zonas_criticas_como_ayuda_visual() -> void:
	var pieza := _puesto.montar_pieza(Fichas.pieza("panel_remachado"))
	_puesto.mostrar_zonas(VisualizacionZonas.MODO_CONTORNO)
	assert_true(pieza.superposicion_visible())
	_puesto.mostrar_zonas(PuestoPieza.ZONAS_NINGUNA)
	assert_false(pieza.superposicion_visible())


func test_imagen_de_zonas_solo_pinta_zonas_criticas() -> void:
	var ficha := Fichas.pieza("panel_remachado")
	var imagen := VisualizacionZonas.crear_imagen(ficha, 128, VisualizacionZonas.MODO_RELLENO)
	var remaches := ficha.zonas.filter(func(z: ZonaEvaluacion) -> bool: return z.id == "remaches")[0] as ZonaEvaluacion
	var centro := remaches.regiones_uv[0].get_center() * 128.0
	assert_gt(imagen.get_pixelv(Vector2i(centro)).a, 0.2, "la hilera de remaches se ve")
	var color := imagen.get_pixelv(Vector2i(centro))
	assert_almost_eq(color.b, VisualizacionZonas.color_de("remaches").b, 0.02)
	assert_eq(imagen.get_pixel(64, 64).a, 0.0, "el centro del alma no es zona crítica")


func test_ayudas_solo_en_modo_aprendizaje() -> void:
	var pieza := _puesto.montar_pieza(Fichas.pieza("panel_plano"))
	GestorSesion.modo = GestorSesion.MODO_EXAMEN
	GestorSesion.estado_cambiado.emit(GestorSesion.ESTADO_PINTANDO)
	assert_false(pieza.superposicion_visible(), "examen: sin ayudas")
	GestorSesion.modo = GestorSesion.MODO_APRENDIZAJE
	GestorSesion.estado_cambiado.emit(GestorSesion.ESTADO_PINTANDO)
	assert_true(pieza.superposicion_visible(), "aprendizaje: contorno de zonas críticas")
	GestorSesion.estado_cambiado.emit(GestorSesion.ESTADO_RESULTADOS)
	assert_false(pieza.superposicion_visible())


func test_el_soporte_giratorio_gira_la_pieza_sobre_su_eje() -> void:
	var pieza := _puesto.montar_pieza(Fichas.pieza("seccion_fuselaje"))
	assert_eq(_puesto.tipo_soporte(), PiezaGenerada.SOPORTE_GIRATORIO)
	var a := pieza.transform * pieza.puntos_sujecion_m[0]
	var b := pieza.transform * pieza.puntos_sujecion_m[1]
	var centro_malla := pieza.transform * pieza.obtener_malla().mesh.get_aabb().get_center()
	assert_true(_puesto.girar_pieza(90.0))
	assert_almost_eq(_puesto.giro_grados(), 90.0, 0.001)
	assert_almost_eq(pieza.transform * pieza.puntos_sujecion_m[0], a, Vector3.ONE * 1e-4, "el eje no se mueve")
	assert_almost_eq(pieza.transform * pieza.puntos_sujecion_m[1], b, Vector3.ONE * 1e-4)
	assert_almost_eq((pieza.transform * pieza.obtener_malla().mesh.get_aabb().get_center()).distance_to((a + b) * 0.5),
			centro_malla.distance_to((a + b) * 0.5), 1e-3, "gira alrededor del eje")
	_puesto.girar_pieza(300.0)
	assert_between(_puesto.giro_grados(), -180.0, 180.0, "el ángulo se queda en ±180°")
	_puesto.establecer_altura(_puesto.altura_m + 0.1)
	assert_almost_eq(_puesto.giro_grados(), 30.0, 0.001, "cambiar la altura no quita el giro")
	_puesto.montar_pieza(Fichas.pieza("seccion_fuselaje"))
	assert_eq(_puesto.giro_grados(), 0.0, "una pieza nueva empieza sin girar")


func test_las_demas_piezas_no_giran() -> void:
	_puesto.montar_pieza(Fichas.pieza("panel_plano"))
	assert_false(_puesto.girar_pieza(45.0))
	assert_eq(_puesto.obtener_pieza().transform.basis, Basis.IDENTITY)
