extends GutTest
## Panel de la práctica (reloj, ayudas y mapa de calor en directo): dónde va (data/panel_practica/),
## el mapa de calor grande con su leyenda, y lo que cuesta (docs/rendimiento.md).

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")

const OJOS := Vector3(0.0, 1.6, 1.4)
const PIEZA := Vector3(0.0, 0.0, 0.0)


func after_each() -> void:
	GestorSesion.restablecer()


func _config() -> ConfiguracionPanelPractica:
	return ConfiguracionPanelPractica.por_defecto()


# --- Dónde va el panel ---------------------------------------------------------------------

func test_la_ficha_del_panel_de_la_practica_es_valida() -> void:
	assert_eq(_config().validar(), PackedStringArray())


func test_con_la_pistola_a_la_derecha_el_panel_va_a_la_izquierda_y_por_debajo() -> void:
	var c := _config()
	var t := c.transformacion(OJOS, PIEZA, true, true, 1.1)
	var hacia_pieza := (PIEZA - OJOS)
	hacia_pieza.y = 0.0
	hacia_pieza = hacia_pieza.normalized()
	var izquierda := Vector3.UP.cross(hacia_pieza)
	var relativo := t.origin - OJOS
	assert_gt(relativo.dot(izquierda), 0.1, "a la izquierda del alumno (la mano libre)")
	assert_lt(relativo.y, -c.bajada_vr_m + 0.01, "por debajo de la vista")
	assert_gt(relativo.dot(hacia_pieza), 0.1, "y por delante, no a su lado del todo")
	var horizontal := Vector3(relativo.x, 0.0, relativo.z).length()
	assert_almost_eq(horizontal, c.distancia_vr_m, 0.001, "a la distancia de la ficha")


func test_con_la_pistola_a_la_izquierda_el_panel_se_espeja() -> void:
	var c := _config()
	var a := c.transformacion(OJOS, PIEZA, true, true, 1.1).origin - OJOS
	var b := c.transformacion(OJOS, PIEZA, true, false, 1.1).origin - OJOS
	assert_almost_eq(a.x, -b.x, 0.001, "espejo respecto al eje alumno → pieza")
	assert_almost_eq(a.y, b.y, 0.001)


func test_el_panel_mira_al_alumno_y_tiene_el_ancho_de_la_ficha() -> void:
	var c := _config()
	var t := c.transformacion(OJOS, PIEZA, true, true, 1.1)
	var hacia_ojos := (OJOS - t.origin).normalized()
	assert_gt(t.basis.z.normalized().dot(hacia_ojos), 0.9, "la cara visible (+Z) mira a los ojos")
	assert_almost_eq(t.basis.x.length() * 1.1, c.ancho_vr_m, 0.001, "ancho en metros")


func test_el_panel_va_donde_dice_la_ficha_en_la_interfaz() -> void:
	var interfaz := load("res://ui/interfaz_sesion.tscn").instantiate() as InterfazSesion
	interfaz.mostrar_panel_profesor = false
	add_child_autofree(interfaz)
	await wait_process_frames(2)
	var t := interfaz.transformacion_panel_practica(OJOS, true)
	var esperado := interfaz.configuracion_panel_practica.transformacion(OJOS, interfaz.global_position, true, true, interfaz.panel.tamano_m.x)
	assert_almost_eq(t.origin.distance_to(esperado.origin), 0.0, 0.001)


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
