extends GutTest
## La rutina previa (core/rutina_previa.gd), los pasos de «hecho» y la ayuda de oreo
## (core/ayuda_oreo.gd, GestorSesion.aviso_oreo()). Lógica pura y GestorSesion, sin escena.


func before_each() -> void:
	GestorSesion.restablecer()
	# La lista de «hecho» a mano es la de sin rutina física: con ella (fase 3d-2) «limpiar la pistola» lo ve el simulador.
	GestorSesion.configuracion.rutina_fisica_activa = false


func after_each() -> void:
	GestorSesion.configuracion.rutina_fisica_activa = true
	GestorSesion.restablecer()


func _producto() -> FichaProducto:
	return Fichas.producto("imprimacion_epoxi")


# --- Marcas de la ficha ----------------------------------------------------------------------

func test_la_boquilla_de_la_ficha_esta_bien_y_otra_avisa() -> void:
	var p := _producto()
	assert_true(p.boquillas_adecuadas_mm.size() >= 2, "la ficha da varias boquillas")
	for d in p.boquillas_adecuadas_mm:
		assert_eq(RutinaPrevia.estado_boquilla(p, d), RutinaPrevia.Estado.BIEN, "%s mm es de la ficha" % d)
	assert_eq(RutinaPrevia.estado_boquilla(p, 2.0), RutinaPrevia.Estado.AVISO)
	assert_eq(RutinaPrevia.estado_boquilla(p, 0.0), RutinaPrevia.Estado.INFO, "sin boquilla, nada que comprobar")
	assert_eq(RutinaPrevia.estado_boquilla(null, 1.3), RutinaPrevia.Estado.INFO)


func test_la_presion_dentro_del_rango_esta_bien_y_fuera_avisa() -> void:
	var p := _producto()
	assert_eq(RutinaPrevia.estado_presion(p, p.presion_recomendada_bar), RutinaPrevia.Estado.BIEN)
	assert_eq(RutinaPrevia.estado_presion(p, p.presion_minima_bar), RutinaPrevia.Estado.BIEN, "el límite vale")
	assert_eq(RutinaPrevia.estado_presion(p, p.presion_maxima_bar + 0.5), RutinaPrevia.Estado.AVISO)
	assert_eq(RutinaPrevia.estado_presion(p, p.presion_minima_bar - 0.5), RutinaPrevia.Estado.AVISO)


func test_la_viscosidad_es_la_de_la_ficha() -> void:
	assert_eq(RutinaPrevia.estado_viscosidad(_producto()), RutinaPrevia.Estado.BIEN)
	var sin_dato := _producto().duplicate() as FichaProducto
	sin_dato.viscosidad_ford4_s = 0.0
	assert_eq(RutinaPrevia.estado_viscosidad(sin_dato), RutinaPrevia.Estado.INFO)


func test_leer_la_ficha_el_abanico_y_la_mano_no_se_comprueban() -> void:
	var p := _producto()
	for paso in [RutinaPrevia.PASO_FICHA, RutinaPrevia.PASO_MEZCLA, RutinaPrevia.PASO_ABANICO, RutinaPrevia.PASO_MANO_COLOR]:
		assert_eq(RutinaPrevia.estado(paso, p, 2.0, 9.0), RutinaPrevia.Estado.INFO, String(paso))


func test_los_pasos_van_en_el_orden_de_la_rutina() -> void:
	# Fase 3d: la mezcla (con la mesa de preparación) va antes que la viscosidad que se mide con la copa.
	assert_eq(RutinaPrevia.PASOS, [&"ficha", &"boquilla", &"mezcla", &"viscosidad", &"presion", &"abanico", &"mano_color"] as Array[StringName])
	assert_eq(RutinaPrevia.HECHOS, [&"limpiar_pistola", &"drenar_filtro", &"antiestatico"] as Array[StringName],
			"el trapo antiestático, el último antes de pintar")


func test_los_avisos_dicen_lo_que_no_cumple() -> void:
	var p := _producto()
	assert_eq(RutinaPrevia.avisos(p, p.boquillas_adecuadas_mm[0], p.presion_recomendada_bar), PackedStringArray())
	assert_eq(RutinaPrevia.avisos(p, 2.0, p.presion_recomendada_bar), PackedStringArray([RutinaPrevia.AVISO_BOQUILLA]))
	assert_eq(RutinaPrevia.avisos(p, 2.0, p.presion_maxima_bar + 1.0),
			PackedStringArray([RutinaPrevia.AVISO_BOQUILLA, RutinaPrevia.AVISO_PRESION]))


func test_todas_las_fichas_dan_algo_que_comprobar() -> void:
	# Cada producto de data/ permite marcar en verde su boquilla y su presión (y no se queda sin datos).
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		var p := Fichas.producto(id)
		assert_eq(RutinaPrevia.estado_boquilla(p, p.boquillas_adecuadas_mm[0]), RutinaPrevia.Estado.BIEN, id)
		assert_eq(RutinaPrevia.estado_presion(p, p.presion_recomendada_bar), RutinaPrevia.Estado.BIEN, id)
		assert_eq(RutinaPrevia.estado_viscosidad(p), RutinaPrevia.Estado.BIEN, id)


# --- «Hecho»: limpiar la pistola y drenar el filtro -------------------------------------------

func _hasta_pintar() -> void:
	assert_true(GestorSesion.establecer_alumno("Alumno"))
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	assert_true(GestorSesion.seleccionar_producto("imprimacion_epoxi"))


func test_los_pasos_de_hecho_se_marcan_y_se_desmarcan() -> void:
	_hasta_pintar()
	assert_eq(GestorSesion.hechos_pendientes(), RutinaPrevia.HECHOS)
	watch_signals(GestorSesion)
	assert_true(GestorSesion.marcar_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA))
	assert_true(GestorSesion.esta_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA))
	assert_signal_emitted(GestorSesion, "rutina_cambiada")
	assert_eq(GestorSesion.hechos_pendientes(), [RutinaPrevia.HECHO_DRENAR_FILTRO, RutinaPrevia.HECHO_ANTIESTATICO] as Array[StringName])
	assert_true(GestorSesion.marcar_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA, false))
	assert_false(GestorSesion.esta_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA))
	assert_false(GestorSesion.marcar_hecho(&"otra_cosa"), "solo los pasos de la rutina")


func test_marcar_dos_veces_no_repite_la_senal() -> void:
	_hasta_pintar()
	GestorSesion.marcar_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO)
	watch_signals(GestorSesion)
	assert_true(GestorSesion.marcar_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO))
	assert_signal_not_emitted(GestorSesion, "rutina_cambiada")


func test_la_rutina_no_cuenta_para_la_nota_ni_bloquea_empezar() -> void:
	_hasta_pintar()
	assert_eq(GestorSesion.requisitos_pendientes(), PackedStringArray(), "sin marcar nada se puede empezar")
	assert_true(GestorSesion.iniciar_sesion(), "con la rutina sin hacer se empieza igual")


func test_limpiar_la_pistola_se_vuelve_a_pedir_con_cada_intento_y_drenar_con_la_sesion() -> void:
	_hasta_pintar()
	GestorSesion.marcar_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA)
	GestorSesion.marcar_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO)
	assert_true(GestorSesion.iniciar_sesion())
	assert_false(GestorSesion.esta_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA), "empezar la capa lo consume")
	assert_true(GestorSesion.esta_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO), "el filtro vale para toda la sesión")
	assert_false(GestorSesion.marcar_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA), "pintando no se marca nada")
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	assert_false(GestorSesion.esta_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO), "al abandonar la sesión se vuelve a pedir")


func test_en_un_sistema_el_filtro_vale_para_todas_las_capas_y_la_pistola_se_limpia_en_cada_una() -> void:
	_hasta_pintar()
	assert_true(GestorSesion.seleccionar_sistema("tricapa"))
	GestorSesion.marcar_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA)
	GestorSesion.marcar_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO)
	assert_true(GestorSesion.iniciar_sesion())
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_ENTRE_CAPAS)
	assert_true(GestorSesion.esta_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA), "hasta empezar la capa sigue marcado")
	assert_true(GestorSesion.marcar_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO, true), "entre capas se puede marcar")
	assert_true(GestorSesion.empezar_capa(0))
	assert_false(GestorSesion.esta_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA))
	assert_true(GestorSesion.esta_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO))
	_pasar_cuenta_atras()
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)
	assert_false(GestorSesion.esta_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA), "la capa siguiente pide limpiar otra vez")
	assert_true(GestorSesion.esta_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO), "pero no drenar otra vez")


func test_restablecer_y_cambiar_de_alumno_lo_borran() -> void:
	_hasta_pintar()
	GestorSesion.marcar_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO)
	assert_true(GestorSesion.siguiente_alumno())
	assert_false(GestorSesion.esta_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO), "el alumno siguiente empieza de cero")


# --- Ayuda de oreo -----------------------------------------------------------------------------

func test_la_ayuda_solo_avisa_con_la_mano_anterior_terminada_y_humeda() -> void:
	var ayuda := AyudaOreo.new(600.0, 20.0)
	assert_false(ayuda.mano_anterior_humeda(), "sin pintura todavía no hay mano anterior")
	ayuda.registrar_pintura()
	assert_false(ayuda.mano_anterior_humeda(), "mientras se pinta no avisa")
	ayuda.avanzar(10.0)
	assert_false(ayuda.mano_anterior_humeda(), "menos de lo que separa una mano de otra: la misma mano")
	ayuda.avanzar(10.0)
	assert_true(ayuda.mano_anterior_humeda())
	assert_eq(ayuda.texto(), "Mano húmeda: espera 10 min antes de repasar.", "el oreo de la ficha, en minutos")
	ayuda.avanzar(579.0)
	assert_true(ayuda.mano_anterior_humeda(), "faltan segundos para el oreo")
	ayuda.avanzar(1.0)
	assert_false(ayuda.mano_anterior_humeda(), "ya ha oreado")
	assert_eq(ayuda.texto(), "")


func test_volver_a_pintar_quita_el_aviso() -> void:
	var ayuda := AyudaOreo.new(600.0, 20.0)
	ayuda.registrar_pintura()
	ayuda.avanzar(60.0)
	assert_true(ayuda.mano_anterior_humeda())
	ayuda.registrar_pintura()
	assert_false(ayuda.mano_anterior_humeda())


func test_sin_oreo_en_la_ficha_no_hay_ayuda() -> void:
	var ayuda := AyudaOreo.new(0.0, 20.0)
	ayuda.registrar_pintura()
	ayuda.avanzar(60.0)
	assert_false(ayuda.mano_anterior_humeda())


## Pasa la cuenta atrás: empieza a pintar.
func _pasar_cuenta_atras() -> void:
	GestorSesion.avanzar(GestorSesion.configuracion.segundos_cuenta_atras + 0.1)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)


func _pulverizar() -> void:
	var m := TelemetriaPistola.new()
	m.gatillo_pulsado = true
	m.apunta_a_pieza = true
	m.caudal_ml_min = 100.0
	GestorSesion._al_recibir_telemetria(m)


func _pintando(modo: StringName) -> void:
	_hasta_pintar()
	assert_true(GestorSesion.establecer_modo(modo))
	assert_true(GestorSesion.iniciar_sesion())
	_pasar_cuenta_atras()


func test_el_gestor_avisa_en_aprendizaje_con_el_oreo_de_su_ficha() -> void:
	_pintando(GestorSesion.MODO_APRENDIZAJE)
	assert_eq(GestorSesion.aviso_oreo(), "", "antes de pintar no hay nada")
	_pulverizar()
	assert_eq(GestorSesion.aviso_oreo(), "")
	GestorSesion.avanzar(AjustesPintura.por_defecto().separacion_manos_s + 1.0)
	var oreo := VentanaRepintado.texto_tiempo(Fichas.producto("imprimacion_epoxi").tiempo_oreo_s)
	assert_eq(GestorSesion.aviso_oreo(), "Mano húmeda: espera %s antes de repasar." % oreo)
	assert_string_contains(GestorSesion.aviso_oreo(), "10 min", "el oreo de la epoxi es el de data/productos/")


func test_dejar_secar_adelanta_el_oreo_y_quita_el_aviso() -> void:
	_pintando(GestorSesion.MODO_APRENDIZAJE)
	_pulverizar()
	GestorSesion.avanzar(AjustesPintura.por_defecto().separacion_manos_s + 1.0)
	assert_ne(GestorSesion.aviso_oreo(), "")
	assert_true(GestorSesion.dejar_secar(Fichas.producto("imprimacion_epoxi").tiempo_oreo_s))
	assert_eq(GestorSesion.aviso_oreo(), "", "con el oreo dado ya se puede repasar")


func test_en_examen_no_hay_ayuda_de_oreo() -> void:
	_pintando(GestorSesion.MODO_EXAMEN)
	_pulverizar()
	GestorSesion.avanzar(AjustesPintura.por_defecto().separacion_manos_s + 1.0)
	assert_eq(GestorSesion.aviso_oreo(), "")


func test_en_pausa_el_oreo_no_corre() -> void:
	_pintando(GestorSesion.MODO_APRENDIZAJE)
	_pulverizar()
	GestorSesion.pausar(&"prueba", "prueba")
	GestorSesion.avanzar(10000.0)
	GestorSesion.reanudar(&"prueba")
	assert_eq(GestorSesion.aviso_oreo(), "", "la pausa no cuenta: la mano acaba de terminar")


func test_cada_capa_usa_el_oreo_de_su_producto() -> void:
	_hasta_pintar()
	assert_true(GestorSesion.seleccionar_sistema("tricapa"))
	assert_true(GestorSesion.iniciar_sesion())
	assert_true(GestorSesion.empezar_capa(0))
	_pasar_cuenta_atras()
	_pulverizar()
	GestorSesion.avanzar(AjustesPintura.por_defecto().separacion_manos_s + 1.0)
	var oreo_capa := VentanaRepintado.texto_tiempo(GestorSesion.sistema.capa(0).producto_efectivo().tiempo_oreo_s)
	assert_string_contains(GestorSesion.aviso_oreo(), oreo_capa)
