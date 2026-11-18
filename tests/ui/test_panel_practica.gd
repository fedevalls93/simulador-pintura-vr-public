extends GutTest
## Panel de la práctica (reloj, ayudas y mapa de calor en directo): el mapa de calor grande con su
## leyenda (data/panel_practica/) y lo que cuesta (docs/rendimiento.md).

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")


func after_each() -> void:
	GestorSesion.restablecer()


func _config() -> ConfiguracionPanelPractica:
	return ConfiguracionPanelPractica.por_defecto()


# --- La ficha ------------------------------------------------------------------------------

## Dónde va el panel (pared, altura, tamaño) está en data/anclaje_paneles/ y lo prueba
## tests/ui/test_anclaje_paneles.gd.
func test_la_ficha_del_panel_de_la_practica_es_valida() -> void:
	assert_eq(_config().validar(), PackedStringArray())


# --- El mapa de calor en directo -----------------------------------------------------------

func test_el_mapa_es_mas_fino_en_pc_que_en_las_pico() -> void:
	var pc := load("res://data/calidad/pc_alta.tres") as PresetCalidad
	var pico := load("res://data/calidad/pico_standalone.tres") as PresetCalidad
	assert_eq(pc.validar(), PackedStringArray())
	assert_eq(pico.validar(), PackedStringArray())
	assert_gt(pc.lado_mapa_panel_cobertura, pico.lado_mapa_panel_cobertura, "PC más fino que Pico")
	assert_gt(pico.lado_mapa_panel_cobertura, 48, "y el de las Pico sube de los 48 × 48 de antes")


func test_el_preset_manda_sobre_data_sesion() -> void:
	var config := ConfiguracionSesion.new()
	config.lado_mapa_panel_cobertura = 64
	var preset := PresetCalidad.new()
	preset.lado_mapa_panel_cobertura = 160
	assert_eq(PanelCobertura.lado_mapa_para(config, preset), 160)
	preset.lado_mapa_panel_cobertura = 0
	assert_eq(PanelCobertura.lado_mapa_para(config, preset), 64, "0 = el de data/sesion/")
	assert_eq(PanelCobertura.lado_mapa_para(config, null), 64)


func test_el_mapa_se_dibuja_grande_y_con_leyenda() -> void:
	var panel := PanelCobertura.new()
	add_child_autofree(panel)
	await wait_process_frames(1)
	assert_gte(panel.mapa_calor.custom_minimum_size.x, _config().lado_mapa_px - 0.1)
	assert_gte(panel.mapa_calor.custom_minimum_size.x, 300.0, "grande: antes eran 150 px")
	var textos := PackedStringArray()
	for etiqueta in panel.find_children("*", "Label", true, false):
		textos.append((etiqueta as Label).text)
	for palabra in ["falta", "bien", "sobra"]:
		assert_true(textos.has(palabra), "leyenda: «%s»" % palabra)


## El coste de cada actualización (docs/rendimiento.md): lo que hace el hilo principal es poner
## textos y subir la textura; el cálculo va a otro hilo. Los límites son holgados (una Pico es unas
## 6 veces más lenta que este equipo): si se superan, el mapa es demasiado fino para ella.
func test_la_actualizacion_del_mapa_no_para_el_hilo_principal() -> void:
	assert_true(GestorSesion.establecer_alumno("Alumno Coste"))
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	var pico := load("res://data/calidad/pico_standalone.tres") as PresetCalidad
	var lado := pico.lado_mapa_panel_cobertura
	var mapa := MapaEspesor.crear(lado, lado, Vector2(1.0, 1.0), 0.5)
	mapa.configurar_plano(Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0))
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	for i in mapa.humedo_um.size():
		mapa.humedo_um[i] = azar.randf_range(0.0, 80.0)
	var inicio := Time.get_ticks_usec()
	var lectura := CoberturaEnVivo.calcular(mapa, Fabrica.pieza(), Fabrica.producto(), Fabrica.criterios())
	var calculo_ms := (Time.get_ticks_usec() - inicio) / 1000.0
	assert_lt(calculo_ms, 80.0, "calcular el mapa de %d × %d (en otro hilo) tarda %.1f ms" % [lado, lado, calculo_ms])
	var panel := PanelCobertura.new()
	add_child_autofree(panel)
	await wait_process_frames(1)
	panel.mostrar(lectura)
	inicio = Time.get_ticks_usec()
	for k in 20:
		panel.mostrar(lectura)
	var principal_ms := (Time.get_ticks_usec() - inicio) / 1000.0 / 20.0
	gut.p("Mapa de %d × %d: calcular %.1f ms (otro hilo) · actualizar el panel %.3f ms (hilo principal)" % [lado, lado, calculo_ms, principal_ms])
	assert_lt(principal_ms, 1.0, "actualizar el panel en el hilo principal: %.3f ms (máximo ~1 ms en las Pico)" % principal_ms)
	assert_eq(Vector2i(panel.mapa_calor.texture.get_size()), Vector2i(lado, lado), "se dibuja el mapa entero, sin reducirlo")
