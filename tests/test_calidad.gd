extends GutTest
## Presets de calidad (data/calidad/), autoload Calidad y monitor de rendimiento.

const SCRIPT_CALIDAD := preload("res://core/calidad/calidad.gd")

var _proyecto := ConfigFile.new()
var _preset_original: PresetCalidad


func before_all() -> void:
	_proyecto.load("res://project.godot")


func before_each() -> void:
	_preset_original = Calidad.preset_actual


func after_each() -> void:
	# Deja el motor como estaba para los demás tests.
	Calidad.aplicar(_preset_original)


func _preset(id: String) -> PresetCalidad:
	return SCRIPT_CALIDAD.cargar_preset(id)


func test_los_presets_cargan_y_son_coherentes() -> void:
	for id: String in [SCRIPT_CALIDAD.PRESET_PC, SCRIPT_CALIDAD.PRESET_PICO]:
		var preset := _preset(id)
		assert_not_null(preset, "%s debe ser un PresetCalidad" % id)
		if preset == null:
			continue
		assert_eq(preset.id, id, "el id debe coincidir con el nombre del fichero")
		var errores := preset.validar()
		assert_true(errores.is_empty(), "%s: %s" % [id, " ".join(errores)])


func test_preset_pico_cumple_lo_pedido_para_android() -> void:
	var pico := _preset(SCRIPT_CALIDAD.PRESET_PICO)
	assert_almost_eq(pico.frecuencia_objetivo_hz, 72.0, 0.001, "Pico standalone: 72 Hz")
	assert_gt(pico.foveacion_nivel, 0, "Pico standalone: renderizado foveado activado")
	assert_false(pico.glow_activado, "CLAUDE.md: sin post-procesado pesado en Android")
	var pc := _preset(SCRIPT_CALIDAD.PRESET_PC)
	assert_lte(pico.resolucion_mapa_pintura_max, pc.resolucion_mapa_pintura_max,
		"el mapa de pintura de las Pico no debe ser mayor que el del PC")


func test_preset_pico_tiene_los_recortes_de_la_primera_prueba_con_gafas() -> void:
	# 24 FPS en el menú, limitado por la GPU (docs/rendimiento.md).
	var pico := _preset(SCRIPT_CALIDAD.PRESET_PICO)
	assert_false(pico.sombras_activadas, "sin sombras dinámicas")
	assert_eq(pico.tamano_atlas_sombras, 0)
	assert_true(pico.iluminacion_simple, "una sola luz en vez de los focos del techo")
	assert_false(pico.sonda_reflejos_activada, "sin sonda de reflejos")
	assert_true(pico.materiales_cabina_simples, "materiales simples en la cabina")
	assert_lte(pico.msaa_3d, 1, "MSAA bajo (2× como mucho)")
	# Primera prueba con gafas (5 nov 2026): con 0,8 iba a 72 FPS y GPU 4,5 ms en el
	# menú, así que se subió a 1,0. No debe pasar de la recomendada por las gafas.
	assert_lte(pico.escala_resolucion, 1.0, "resolución como mucho la recomendada")
	assert_gte(pico.escala_resolucion, 0.5)
	var pc := _preset(SCRIPT_CALIDAD.PRESET_PC)
	assert_false(pc.iluminacion_simple, "en el PC, los focos del techo")
	assert_true(pc.sonda_reflejos_activada, "en el PC, con reflejos")
	assert_false(pc.materiales_cabina_simples)
	assert_almost_eq(pc.escala_resolucion, 1.0, 0.001)


func test_ajustes_de_openxr_para_las_pico() -> void:
	# Los tres que hicieron falta en la primera prueba con la Pico 4 Enterprise (runtime
	# Pico XRT 3.0.1). Motivos en docs/dependencias.md. Tienen que estar ESCRITOS en
	# project.godot: si el editor de Godot los quita al guardar, este test avisa.
	for clave: String in ["openxr/foveation_eye_tracked", "openxr/foveation_with_subsampled_images",
			"openxr/target_api_version"]:
		assert_true(_proyecto.has_section_key("xr", clave),
			"project.godot, sección [xr], debe tener escrito %s (ver docs/dependencias.md)" % clave)
	assert_eq(_proyecto.get_value("xr", "openxr/foveation_eye_tracked", true), false,
		"la Pico 4 no tiene seguimiento de ojos: con foveado por ojos el runtime se cae")
	assert_eq(_proyecto.get_value("xr", "openxr/foveation_with_subsampled_images", true), false,
		"con imágenes submuestreadas la imagen sale deformada e ilegible en la Pico")
	assert_eq(_proyecto.get_value("xr", "openxr/target_api_version", ""), "1.0.0",
		"con OpenXR 1.1 los mandos de la Pico no tienen señal y la pistola se queda en el suelo")
	assert_true(_proyecto.has_section_key("xr", "openxr/extensions/hand_tracking"),
		"debe estar escrito en project.godot: si no, el plugin de Pico avisa 'Property not found'")
	assert_eq(_proyecto.get_value("xr", "openxr/extensions/hand_tracking", true), false,
		"sin seguimiento de manos (se usan los mandos)")


func test_los_ajustes_de_openxr_estan_en_vigor() -> void:
	# Además de estar en el fichero, Godot los tiene que haber leído (un error de
	# escritura en project.godot los dejaría con el valor por defecto).
	assert_eq(ProjectSettings.get_setting("xr/openxr/foveation_eye_tracked", true), false)
	assert_eq(ProjectSettings.get_setting("xr/openxr/foveation_with_subsampled_images", true), false)
	assert_eq(ProjectSettings.get_setting("xr/openxr/target_api_version", ""), "1.0.0")


func test_registro_de_errores_por_plataforma() -> void:
	var pico := _preset(SCRIPT_CALIDAD.PRESET_PICO)
	assert_true(pico.silenciar_errores_repetidos, "Pico: un error repetido no debe llenar logcat")
	assert_true(pico.diagnostico_multivista, "Pico: buscar solo el culpable del error multivista")
	assert_gt(pico.monitor_intervalo_consola_s, 0.0, "Pico: resumen de rendimiento en logcat")
	var pc := _preset(SCRIPT_CALIDAD.PRESET_PC)
	assert_false(pc.silenciar_errores_repetidos, "PC: se ven todos los errores")
	var preset := pc.duplicate()
	preset.intervalo_muestreo_errores_s = 0.5
	assert_false(preset.validar().is_empty(), "el muestreo de errores debe ser de 1 s o más")


func test_el_msaa_de_arranque_coincide_con_los_presets() -> void:
	assert_eq(_proyecto.get_value("rendering", "anti_aliasing/quality/msaa_3d", -1),
		_preset(SCRIPT_CALIDAD.PRESET_PC).msaa_3d, "project.godot (PC) frente a pc_alta")
	assert_eq(_proyecto.get_value("rendering", "anti_aliasing/quality/msaa_3d.mobile", -1),
		_preset(SCRIPT_CALIDAD.PRESET_PICO).msaa_3d, "project.godot (Android) frente a pico_standalone")


func test_eleccion_de_preset_por_plataforma() -> void:
	var sin_argumentos := PackedStringArray()
	assert_eq(SCRIPT_CALIDAD.id_preset_para_plataforma(true, sin_argumentos), "pico_standalone")
	assert_eq(SCRIPT_CALIDAD.id_preset_para_plataforma(false, sin_argumentos), "pc_alta")
	var forzado := PackedStringArray(["--otra-cosa", "--calidad=pico_standalone"])
	assert_eq(SCRIPT_CALIDAD.id_preset_para_plataforma(false, forzado), "pico_standalone",
		"--calidad=<id> fuerza un preset (para probar el de las Pico en el Mac)")
	var vacio := PackedStringArray(["--calidad="])
	assert_eq(SCRIPT_CALIDAD.id_preset_para_plataforma(true, vacio), "pico_standalone",
		"un --calidad= vacío se ignora")


func test_eleccion_de_frecuencia_de_refresco() -> void:
	assert_almost_eq(SCRIPT_CALIDAD.elegir_frecuencia([72.0, 90.0], 72.0), 72.0, 0.001)
	assert_almost_eq(SCRIPT_CALIDAD.elegir_frecuencia([71.99, 90.0], 72.0), 71.99, 0.001,
		"se acepta una frecuencia casi igual")
	assert_eq(SCRIPT_CALIDAD.elegir_frecuencia([90.0, 120.0], 72.0), 0.0, "sin 72 Hz no se cambia")
	assert_eq(SCRIPT_CALIDAD.elegir_frecuencia([], 72.0), 0.0)


func test_resolucion_del_mapa_de_pintura() -> void:
	var preset := PresetCalidad.new()
	preset.resolucion_mapa_pintura_max = 1024
	var pieza := FichaPieza.new()
	pieza.resolucion_mapa_espesor = 2048
	assert_eq(preset.resolucion_mapa_para(pieza), 1024, "no pasa del máximo del preset")
	pieza.resolucion_mapa_espesor = 512
	assert_eq(preset.resolucion_mapa_para(pieza), 512, "si la pieza pide menos, se le da lo suyo")
	assert_eq(preset.resolucion_mapa_para(null), 1024)


func test_validar_detecta_errores() -> void:
	var preset := PresetCalidad.new()
	assert_false(preset.validar().is_empty(), "un preset vacío no debe validar")
	preset = _preset(SCRIPT_CALIDAD.PRESET_PC).duplicate()
	preset.resolucion_mapa_pintura_max = 1000
	assert_false(preset.validar().is_empty(), "la resolución debe ser potencia de 2")
	preset = _preset(SCRIPT_CALIDAD.PRESET_PICO).duplicate()
	preset.escala_resolucion = 0.2
	assert_false(preset.validar().is_empty(), "escala de resolución demasiado baja")


func test_el_autoload_aplica_el_preset_de_la_plataforma() -> void:
	assert_eq(ProjectSettings.get_setting("autoload/Calidad", ""), "*res://core/calidad/calidad.gd")
	assert_not_null(Calidad.preset_actual)
	# Los tests no corren en Android: debe estar el del PC.
	assert_eq(Calidad.preset_actual.id, "pc_alta")


func test_aplicar_cambia_el_motor_y_avisa() -> void:
	var pico := _preset(SCRIPT_CALIDAD.PRESET_PICO)
	watch_signals(Calidad)
	Calidad.aplicar(pico)
	assert_signal_emitted_with_parameters(Calidad, "preset_aplicado", [pico])
	assert_eq(Calidad.preset_actual, pico)
	var ventana := get_tree().root
	assert_eq(int(ventana.msaa_3d), pico.msaa_3d)
	assert_almost_eq(ventana.mesh_lod_threshold, pico.umbral_detalle_px, 0.0001)
	assert_eq(ventana.positional_shadow_atlas_size, pico.tamano_atlas_sombras)
	assert_almost_eq(ventana.scaling_3d_scale, pico.escala_resolucion, 0.0001,
		"sin gafas, la escala de resolución va en la ventana")
	assert_eq(Engine.physics_ticks_per_second, pico.frecuencia_fisica_hz)
	assert_eq(Calidad.monitor_visible(), pico.monitor_visible)


func test_un_preset_invalido_no_se_aplica() -> void:
	var antes: PresetCalidad = Calidad.preset_actual
	Calidad.aplicar(PresetCalidad.new())
	assert_push_error("no es válido")
	assert_eq(Calidad.preset_actual, antes)


func test_monitor_se_muestra_y_oculta() -> void:
	Calidad.mostrar_monitor(true)
	assert_true(Calidad.monitor_visible())
	Calidad.mostrar_monitor(false)
	assert_false(Calidad.monitor_visible())


func test_monitor_se_alterna_con_f3() -> void:
	var monitor := MonitorRendimiento.new()
	add_child_autofree(monitor)
	monitor.mostrar(false)
	var tecla := InputEventKey.new()
	tecla.keycode = MonitorRendimiento.TECLA_ALTERNAR
	tecla.pressed = true
	monitor._unhandled_key_input(tecla)
	assert_true(monitor.visible, "F3 lo muestra")
	monitor._unhandled_key_input(tecla)
	assert_false(monitor.visible, "F3 otra vez lo oculta")


func test_estadisticas_de_frame() -> void:
	var estadisticas := EstadisticasFrame.new(0.5)
	for i: int in 4:
		assert_false(estadisticas.anadir(0.1), "la ventana de 0,5 s aún no se ha cerrado")
	assert_true(estadisticas.anadir(0.1))
	assert_almost_eq(estadisticas.fps, 10.0, 0.001)
	assert_almost_eq(estadisticas.media_ms, 100.0, 0.001)
	assert_almost_eq(estadisticas.max_ms, 100.0, 0.001)
	assert_true(estadisticas.cumple_objetivo(10.0))
	assert_false(estadisticas.cumple_objetivo(72.0))
	assert_true(estadisticas.cumple_objetivo(0.0), "sin objetivo siempre cumple")


func test_estadisticas_recogen_el_peor_frame() -> void:
	var estadisticas := EstadisticasFrame.new(0.05)
	assert_false(estadisticas.anadir(0.0), "un frame de duración 0 se ignora")
	estadisticas.anadir(0.01)
	estadisticas.anadir(0.03)
	assert_true(estadisticas.anadir(0.01))
	assert_almost_eq(estadisticas.max_ms, 30.0, 0.001)
	assert_almost_eq(estadisticas.media_ms, 50.0 / 3.0, 0.001)


func test_el_monitor_escribe_fase_y_errores_en_consola() -> void:
	# En las Pico se lee por "adb logcat": la línea dice en qué fase se ha medido
	# (también "pintando") y cómo va el registro de errores.
	var monitor := MonitorRendimiento.new()
	add_child_autofree(monitor)
	monitor.configurar(_preset(SCRIPT_CALIDAD.PRESET_PICO))
	assert_false(monitor.visible, "en las Pico no sale en pantalla")
	assert_true(monitor.is_processing(), "pero sigue midiendo para escribir en la consola")
	var linea := monitor.linea_consola()
	assert_string_starts_with(linea, "[rendimiento] ")
	assert_string_contains(linea, "fase: %s" % String(GestorSesion.estado))
	assert_string_contains(linea, "errores:")
	assert_false(linea.contains("\n"), "una sola línea")
