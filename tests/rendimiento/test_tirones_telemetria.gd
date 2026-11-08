extends GutTest
## Lo que quitaba tiempo al hilo principal mientras se pinta, al empezar y al salir la
## nota (docs/rendimiento.md, «Práctica larga»): cada receptor de la telemetría medido por
## separado, grabación por bloques, análisis de pasadas en otro hilo, zonas críticas en
## otro hilo, letras precalentadas y la pantalla de resultados por partes.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")

signal senal_prueba(valor: Variant)

var _r: Node
var _recibidos: Array = []


func before_each() -> void:
	_r = autofree(load("res://core/rendimiento/rendimiento.gd").new())
	_r.avisar_en_consola = false
	_r.frecuencia_objetivo_hz = 72.0
	_r.reiniciar_contadores()
	_recibidos.clear()


func _receptor_rapido(valor: Variant) -> void:
	_recibidos.append(valor)


func _receptor_lento(_valor: Variant) -> void:
	var inicio := Time.get_ticks_usec()
	while Time.get_ticks_usec() - inicio < 25000:
		pass


# --- Receptores medidos uno a uno -------------------------------------------------------

func test_emitir_midiendo_mide_cada_receptor_y_dice_cual_tarda() -> void:
	senal_prueba.connect(_receptor_rapido)
	senal_prueba.connect(_receptor_lento)
	var total: float = _r.emitir_midiendo(senal_prueba, 7, "telemetría")
	assert_eq(_recibidos, [7], "llega a los receptores como emit()")
	assert_gt(total, 20.0)
	var datos: Dictionary = _r.estadisticas()
	assert_true(datos.has("telemetría: receptores"))
	assert_true(datos.has("telemetría: test_tirones_telemetria._receptor_lento"))
	assert_gt(float(datos["telemetría: test_tirones_telemetria._receptor_lento"]["max_ms"]), 20.0)
	assert_lt(float(datos["telemetría: test_tirones_telemetria._receptor_rapido"]["max_ms"]), 5.0)
	assert_true(_r.registrar_frame(40.0), "40 ms a 72 Hz es un tirón")
	var contexto: String = _r.tirones[0]["contexto"]
	gut.p(contexto)
	assert_string_contains(contexto, "_receptor_lento", "la línea del tirón dice qué receptor tardó")
	assert_true(contexto.find("_receptor_lento") < contexto.find("_receptor_rapido") or not contexto.contains("_receptor_rapido"),
			"el que más tarda, primero")
	assert_string_contains(contexto, "medido en el hilo principal")
	senal_prueba.disconnect(_receptor_rapido)
	senal_prueba.disconnect(_receptor_lento)


func test_un_tiron_sin_nada_medido_es_render_o_sistema() -> void:
	assert_true(_r.registrar_frame(40.0))
	assert_string_contains(_r.tirones[0]["contexto"], "render, GPU o sistema")


func test_la_pistola_mide_a_sus_receptores() -> void:
	# La pistola de la escena publica con emitir_midiendo del autoload Rendimiento.
	var pistola := (load("res://gun/pistola.tscn") as PackedScene).instantiate() as Pistola
	add_child_autofree(pistola)
	pistola.set_physics_process(false)
	Rendimiento.reiniciar_contadores()
	var receptor := func(_t: TelemetriaPistola) -> void: pass
	EventBus.telemetria_pistola_actualizada.connect(receptor)
	pistola.procesar_muestra(1.0 / 72.0)
	EventBus.telemetria_pistola_actualizada.disconnect(receptor)
	var nombres: Array = Rendimiento.estadisticas().keys()
	assert_has(nombres, "telemetría: receptores")
	var por_receptor := nombres.filter(func(n: String) -> bool: return n.begins_with("telemetría: ") and n != "telemetría: receptores")
	assert_gt(por_receptor.size(), 0, "y a cada receptor por separado")


# --- Grabación por bloques ------------------------------------------------------------

func test_la_grabacion_crece_por_bloques_sin_copiar_lo_grabado() -> void:
	var g := GrabacionTelemetria.new()
	var n := GrabacionTelemetria.MUESTRAS_POR_BLOQUE * 3 + 17
	for i in n:
		g.anadir(Fabrica.muestra(i / 72.0, 0.5, 0.25, 0.17, Vector3.ZERO, i % 2 == 0))
	assert_eq(g.tamano(), n)
	assert_eq(g.tiempos_s.size(), 0, "mientras se graba no se junta nada (sin copias grandes)")
	assert_almost_eq(g.ultimo_tiempo_s(), (n - 1) / 72.0, 1e-6)
	# Juntar en otro hilo desde una instantánea da lo mismo que juntar aquí.
	var partes := g.instantanea()
	var tarea := TareaSegundoPlano.lanzar(func() -> GrabacionTelemetria: return GrabacionTelemetria.desde_instantanea(partes))
	var en_hilo: GrabacionTelemetria = tarea.esperar()
	g.consolidar()
	assert_eq(g.tiempos_s.size(), n)
	assert_eq(en_hilo.tiempos_s, g.tiempos_s)
	assert_eq(en_hilo.gatillos_pulsados, g.gatillos_pulsados)
	assert_eq(g.muestra(1025).tiempo_s, 1025 / 72.0)
	assert_eq(g.a_muestras().size(), n)


func test_el_registro_de_la_evaluacion_no_crea_un_objeto_por_muestra() -> void:
	var registro := RegistroSesion.new()
	registro.exportar_informe = false
	add_child_autofree(registro)
	EventBus.sesion_iniciada.emit("s_bloques", Fabrica.pieza(), Fabrica.producto(), Fabrica.pistola())
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas())
	var peor := 0.0
	for m in muestras:
		var inicio := Time.get_ticks_usec()
		EventBus.telemetria_pistola_actualizada.emit(m)
		peor = maxf(peor, (Time.get_ticks_usec() - inicio) / 1000.0)
	EventBus.sesion_terminada.emit("s_bloques", &"completada")
	var datos := registro.datos_sesion()
	assert_eq(datos.grabacion.tamano(), muestras.size())
	assert_true(datos.muestras.is_empty())
	gut.p("Peor muestra (todos los receptores del bus): %.3f ms" % peor)


# --- Análisis de pasadas en vivo, en otro hilo ------------------------------------------

func test_el_analisis_de_pasadas_va_en_otro_hilo() -> void:
	var analizador := AnalizadorPasadasTutorial.new(Fabrica.criterios(), Fabrica.pistola())
	analizador.en_segundo_plano = true
	var recibidas: Array[Dictionary] = []
	analizador.pasadas_terminadas.connect(func(nuevas: Array[Dictionary]) -> void: recibidas.append_array(nuevas))
	var peor := 0.0
	for m in Fabrica.zigzag(Fabrica.alturas_buenas()):
		var inicio := Time.get_ticks_usec()
		var directas := analizador.anadir_muestra(m)
		peor = maxf(peor, (Time.get_ticks_usec() - inicio) / 1000.0)
		assert_true(directas.is_empty(), "en segundo plano no se devuelven aquí")
		if m.tiempo_s > 0.0 and int(m.tiempo_s * 90.0) % 20 == 0:
			await wait_process_frames(1)
	analizador.esperar_analisis()
	await wait_process_frames(2)
	gut.p("Peor muestra con el análisis en otro hilo: %.3f ms" % peor)
	assert_gte(recibidas.size(), Fabrica.alturas_buenas().size() - 1, "las pasadas llegan por la señal")
	for p: Dictionary in recibidas:
		if p.has("solape_anterior_pct"):
			assert_almost_eq(float(p["solape_anterior_pct"]), 50.0, 6.0)


# --- Zonas críticas, letras y resultados -------------------------------------------------

func test_las_zonas_criticas_se_dibujan_al_montar_la_pieza() -> void:
	var puesto := PuestoPieza.new()
	add_child_autofree(puesto)
	puesto.montar_pieza(Fichas.pieza("panel_remachado"))
	await wait_until(func() -> bool: return puesto._cache_zonas.size() == 2, 10.0)
	assert_eq(puesto._cache_zonas.size(), 2, "relleno y contorno, preparadas en otro hilo")
	var inicio := Time.get_ticks_usec()
	puesto.mostrar_zonas(VisualizacionZonas.MODO_RELLENO)
	puesto.mostrar_zonas(VisualizacionZonas.MODO_CONTORNO)
	var ms := (Time.get_ticks_usec() - inicio) / 1000.0
	gut.p("Enseñar las zonas al cambiar de fase: %.2f ms" % ms)
	assert_lt(ms, 4.0, "al empezar la cuenta atrás y al pintar ya no se dibujan")


func test_precalentar_las_letras_del_tema() -> void:
	var pares := PrecalentadorTexto.combinaciones(TemaIndustrial.tema())
	assert_gt(pares.size(), 3, "varios tamaños de letra")
	var trabajo := PrecalentadorTexto.lanzar(TemaIndustrial.tema())
	if trabajo != null:
		trabajo.completar_ya()
	assert_same(PrecalentadorTexto.lanzar(TemaIndustrial.tema()), trabajo, "una sola vez por programa")


func test_la_pantalla_de_resultados_se_construye_por_partes() -> void:
	var menu := MenuSesion.new()
	var vista := SubViewport.new()
	vista.size = Vector2i(1280, 800)
	add_child_autofree(vista)
	vista.add_child(menu)
	GestorSesion.ultimo_resultado = Evaluador.evaluar(Fabrica.sesion(Fabrica.zigzag(Fabrica.alturas_buenas())),
			Fabrica.mapa_uniforme(20.0))
	var pantalla := PantallaResultados.new(menu)
	menu._poner(pantalla)
	assert_not_null(pantalla.nota, "la nota, ya")
	assert_true(pantalla.construyendo(), "el resto, en los frames siguientes")
	await wait_process_frames(4)
	assert_false(pantalla.construyendo())
	assert_false(pantalla.recomendaciones.is_empty())
	assert_not_null(pantalla.etiqueta_ahorro, "con el resumen de ahorro")
	GestorSesion.ultimo_resultado = null
