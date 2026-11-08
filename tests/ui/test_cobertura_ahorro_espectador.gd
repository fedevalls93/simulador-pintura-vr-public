extends GutTest
## Panel de cobertura en directo (VR, aprendizaje), resumen de ahorro al terminar y
## vista de espectador del PC.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")


func after_each() -> void:
	GestorSesion.restablecer()


# --- Cobertura en directo ------------------------------------------------------------

func test_lectura_de_cobertura() -> void:
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(0, 0, 50, 50), 0.0)
	Fabrica.rellenar(mapa, Rect2i(90, 0, 10, 10), 45.0)
	var lectura := CoberturaEnVivo.calcular(mapa, Fabrica.pieza(), Fabrica.producto(), Fabrica.criterios())
	assert_almost_eq(float(lectura["sin_cubrir_pct"]), 50.0, 0.5, "la mitad sin pintar")
	assert_almost_eq(float(lectura["exceso_pct"]), 2.0, 0.5)
	assert_almost_eq(float(lectura["objetivo_um"]), 20.0, 0.001)
	assert_gt((lectura["avisos"] as PackedStringArray).size(), 0, "avisa del riesgo de descuelgue")
	var imagen: Image = lectura["imagen"]
	assert_eq(imagen.get_size(), Vector2i(mapa.ancho, mapa.alto), "mapa de calor del mismo tamaño (pequeño)")


func test_el_panel_solo_en_aprendizaje() -> void:
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	assert_true(PanelCobertura.se_muestra())
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	assert_false(PanelCobertura.se_muestra(), "nunca en examen")
	GestorSesion.establecer_modo(GestorSesion.MODO_TUTORIAL)
	assert_false(PanelCobertura.se_muestra())


func test_el_panel_no_lee_el_mapa_en_cada_frame() -> void:
	var panel := PanelCobertura.new()
	panel.intervalo_s = 0.5
	add_child_autofree(panel)
	var pedidas := [0]
	var contar := func(_lado: int) -> void: pedidas[0] += 1
	EventBus.lectura_mapa_pedida.connect(contar)
	GestorSesion.estado = GestorSesion.ESTADO_PINTANDO
	# 3 s de frames a 72 Hz.
	for k in 216:
		panel._process(1.0 / 72.0)
	GestorSesion.estado = GestorSesion.ESTADO_MENU
	EventBus.lectura_mapa_pedida.disconnect(contar)
	assert_between(pedidas[0], 6, 7, "una lectura cada 0,5 s, no 216")


func test_el_panel_calcula_en_otro_hilo_y_lo_enseña() -> void:
	assert_true(GestorSesion.establecer_alumno("Alumno Cobertura"))
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	var panel := PanelCobertura.new()
	add_child_autofree(panel)
	await wait_process_frames(1)
	var mapa := Fabrica.mapa_uniforme(20.0)
	var inicio := Time.get_ticks_usec()
	EventBus.lectura_mapa_lista.emit(mapa)
	var ms := (Time.get_ticks_usec() - inicio) / 1000.0
	assert_lt(ms, 4.0, "recibir la lectura no para el frame (%.2f ms)" % ms)
	await wait_until(func() -> bool: return not panel.lectura.is_empty(), 10.0)
	assert_false(panel.lectura.is_empty())
	assert_string_contains(panel.etiqueta_espesor.text, "µm")
	assert_not_null(panel.mapa_calor.texture, "con su mapa de calor")


func test_la_pantalla_de_pintar_lleva_el_panel_en_aprendizaje() -> void:
	assert_true(GestorSesion.establecer_alumno("Alumno Cobertura"))
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	var pantalla := PantallaPintando.new()
	add_child_autofree(pantalla)
	assert_not_null(pantalla.cobertura)
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	var examen := PantallaPintando.new()
	add_child_autofree(examen)
	assert_null(examen.cobertura, "en examen no")


# --- Ahorro --------------------------------------------------------------------------

func test_resumen_de_ahorro() -> void:
	var producto := Fichas.producto("acabado_poliuretano")
	var parametros := ParametrosAhorro.por_defecto()
	assert_eq(parametros.validar(), PackedStringArray())
	var poca := ResumenAhorro.calcular(producto, 40.0, 120.0, parametros)
	assert_almost_eq(float(poca["pintura_real_ml"]), parametros.volumen_minimo_mezcla_ml, 0.001,
			"de verdad se mezcla como mínimo eso (lo que sobra se tira)")
	var mucha := ResumenAhorro.calcular(producto, 400.0, 120.0, parametros)
	assert_almost_eq(float(mucha["pintura_real_ml"]), 400.0, 0.001)
	var coste_esperado := 0.4 * producto.precio_eur_litro \
			+ parametros.disolvente_limpieza_ml / 1000.0 * parametros.precio_disolvente_eur_litro + parametros.consumibles_eur
	assert_almost_eq(float(mucha["coste_eur"]), coste_esperado, 0.001)
	var cov_esperado := 0.4 * producto.cov_g_l + parametros.disolvente_limpieza_ml / 1000.0 * parametros.cov_disolvente_g_l
	assert_almost_eq(float(mucha["cov_g"]), cov_esperado, 0.001)
	assert_almost_eq(float(mucha["tiempo_real_min"]),
			parametros.minutos_preparacion + 2.0 + parametros.minutos_limpieza, 0.001)
	var total := ResumenAhorro.sumar([poca, mucha])
	assert_eq(int(total["practicas"]), 2)
	assert_string_contains(ResumenAhorro.texto(mucha), "g de COV")


func test_el_resultado_y_el_informe_llevan_el_ahorro() -> void:
	var r := Evaluador.evaluar(Fabrica.sesion(Fabrica.zigzag(Fabrica.alturas_buenas())), Fabrica.mapa_uniforme(20.0))
	assert_false(r.ahorro.is_empty())
	assert_gt(float(r.ahorro["coste_eur"]), 0.0)
	assert_true(r.a_diccionario().has("ahorro"))
	assert_string_contains(ExportadorInforme.a_csv(r), "COV no emitidos")
	assert_string_contains(PantallaResultados.texto_ahorro(r.ahorro), "COV")


# --- Vista de espectador -------------------------------------------------------------

func _vista() -> VistaEspectador:
	var vista := VistaEspectador.new()
	# Sin pantalla no hay ventanas nativas: se prueba como ventana dentro de la principal.
	vista.force_native = false
	add_child_autofree(vista)
	return vista


func test_solo_en_el_pc() -> void:
	var vista := _vista()
	vista.configurar(Calidad.cargar_preset(Calidad.PRESET_PC))
	assert_true(vista.disponible())
	assert_eq(vista.vista.size, Calidad.cargar_preset(Calidad.PRESET_PC).resolucion_vista_espectador)
	vista.configurar(Calidad.cargar_preset(Calidad.PRESET_PICO))
	assert_false(vista.disponible(), "en las Pico no hay monitor")
	assert_false(vista.abrir())


func test_cerrada_no_dibuja_y_abierta_dibuja_a_su_frecuencia() -> void:
	var vista := _vista()
	var preset := Calidad.cargar_preset(Calidad.PRESET_PC)
	vista.configurar(preset)
	assert_eq(vista.vista.render_target_update_mode, SubViewport.UPDATE_DISABLED, "cerrada no gasta")
	assert_true(vista.abrir())
	var dibujos := 0
	for k in 90:
		vista.vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vista._process(1.0 / 90.0)
		if vista.vista.render_target_update_mode == SubViewport.UPDATE_ONCE:
			dibujos += 1
	assert_between(dibujos, 29, 31, "30 imágenes en 1 s a 90 Hz, no 90")
	vista.cerrar()
	assert_eq(vista.vista.render_target_update_mode, SubViewport.UPDATE_DISABLED)


func test_sigue_la_cabeza_del_alumno_suavizada_y_cambia_de_camara() -> void:
	var vista := _vista()
	vista.configurar(Calidad.cargar_preset(Calidad.PRESET_PC))
	var cabeza := Node3D.new()
	add_child_autofree(cabeza)
	cabeza.global_position = Vector3(0.0, 1.6, 1.0)
	vista.establecer_camara_alumno(cabeza)
	vista.colocar_camara(1.0 / 30.0)
	assert_almost_eq(vista.camara.global_position, cabeza.global_position, Vector3.ONE * 0.001, "la primera vez, ya")
	cabeza.global_position = Vector3(0.2, 1.6, 1.0)
	vista.colocar_camara(1.0 / 30.0)
	var x := vista.camara.global_position.x
	assert_gt(x, 0.0, "se mueve hacia la cabeza…")
	assert_lt(x, 0.2, "…pero suavizado (en el proyector no tiembla)")
	watch_signals(vista)
	vista.alternar_camara()
	assert_eq(vista.camara_activa, VistaEspectador.CAMARA_EXTERIOR)
	assert_signal_emitted(vista, "camara_cambiada")
