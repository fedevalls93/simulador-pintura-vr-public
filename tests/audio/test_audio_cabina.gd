extends GutTest
## AudioCabina (audio/audio_cabina.gd) con el EventBus de verdad: buses y
## volúmenes de data/, sonido 3D en la boquilla, capas de aire y pintura según el
## gatillo, golpe de la aguja, caudal de la ficha de la práctica, ambiente de fondo
## y clics de los botones.
##
## En headless el audio va al controlador "Dummy": no se oye, pero los
## reproductores, los buses y los volúmenes funcionan igual.

const HZ := 90.0
const BOQUILLA := Vector3(0.3, 1.2, -0.4)

var _ajustes: AjustesAudio
var _audio: AudioCabina


func before_each() -> void:
	_ajustes = AjustesAudio.por_defecto().duplicate() as AjustesAudio
	# Lo que comprueban estos tests no depende de los valores que elija Fede.
	_ajustes.volumen_general = 1.0
	_ajustes.volumen_pistola = 1.0
	_ajustes.volumen_ambiente = 1.0
	_ajustes.volumen_menus = 1.0
	_ajustes.volumen_aire = 1.0
	_ajustes.volumen_pintura = 1.0
	_ajustes.volumen_clic = 1.0
	_ajustes.apertura_aire_pleno = 0.1
	_ajustes.caudal_referencia_ml_min = 200.0
	_ajustes.compresor_ciclico = true
	_ajustes.calderin_inicial = 0.0
	_ajustes.segundos_llenado = 25.0
	_ajustes.segundos_arranque_motor = 1.2
	_ajustes.segundos_arranque_extraccion = 4.0
	_ajustes.exponente_volumen_pintura = 0.5
	_ajustes.tono_pintura_poco_caudal = 1.1
	_ajustes.tono_pintura_caudal_maximo = 0.95
	_ajustes.tiempo_subida_s = 0.03
	_ajustes.tiempo_bajada_s = 0.08
	_ajustes.volumen_golpe_aguja = 0.5
	_ajustes.duracion_golpe_aguja_s = 0.12
	_audio = _nuevo_audio()


func after_each() -> void:
	# El bus Master es de todo el programa: se deja como estaba.
	AudioServer.set_bus_volume_db(0, 0.0)
	AudioServer.set_bus_mute(0, false)


func _nuevo_audio() -> AudioCabina:
	var audio := AudioCabina.new()
	audio.ajustes = _ajustes
	audio.generar_en_segundo_plano = false
	add_child_autofree(audio)
	return audio


func _telemetria(apertura: float, pulsado: bool, caudal: float, posicion: Vector3 = BOQUILLA) -> TelemetriaPistola:
	var t := TelemetriaPistola.new()
	t.apertura_gatillo = apertura
	t.gatillo_pulsado = pulsado
	t.caudal_ml_min = caudal
	t.posicion_boquilla_m = posicion
	return t


## La pistola publica esta telemetría durante `segundos` (frames de 1/90 s).
func _durante(t: TelemetriaPistola, segundos: float) -> void:
	for i in ceili(segundos * HZ):
		EventBus.telemetria_pistola_actualizada.emit(t)
		_audio.avanzar(1.0 / HZ)


func _reproductor_3d(nombre: StringName) -> AudioStreamPlayer3D:
	return _audio.obtener_reproductor(nombre) as AudioStreamPlayer3D


# --- Tests -----------------------------------------------------------------------

func test_sonidos_listos_al_entrar() -> void:
	assert_true(_audio.sonidos_listos())
	for nombre: StringName in GeneradorSonidos.NOMBRES:
		assert_not_null(_audio.obtener_reproductor(nombre).get(&"stream"), "%s tiene sonido" % nombre)


func test_buses_con_los_volumenes_de_data() -> void:
	for bus: StringName in [AudioCabina.BUS_PISTOLA, AudioCabina.BUS_AMBIENTE, AudioCabina.BUS_MENUS]:
		var i := AudioServer.get_bus_index(bus)
		assert_ne(i, -1, "existe el bus %s" % bus)
		assert_eq(AudioServer.get_bus_send(i), &"Master")
	_ajustes.volumen_general = 0.5
	_ajustes.volumen_pistola = 2.0
	_ajustes.volumen_ambiente = 0.0
	_audio.aplicar_ajustes()
	assert_almost_eq(AudioServer.get_bus_volume_db(0), linear_to_db(0.5), 0.01, "volumen general en Master")
	var pistola := AudioServer.get_bus_index(AudioCabina.BUS_PISTOLA)
	assert_almost_eq(AudioServer.get_bus_volume_db(pistola), 6.02, 0.01, "2 = el doble (+6 dB)")
	assert_false(AudioServer.is_bus_mute(pistola))
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioCabina.BUS_AMBIENTE)), "0 = apagado")


func test_eco_de_la_cabina_en_el_bus_de_la_pistola() -> void:
	var i := AudioServer.get_bus_index(AudioCabina.BUS_PISTOLA)
	var ecos := 0
	var eco: AudioEffectReverb = null
	for k in AudioServer.get_bus_effect_count(i):
		if AudioServer.get_bus_effect(i, k) is AudioEffectReverb:
			ecos += 1
			eco = AudioServer.get_bus_effect(i, k)
	assert_eq(ecos, 1, "un solo eco aunque se monten varios AudioCabina")
	assert_almost_eq(eco.wet, _ajustes.eco_cabina, 0.001)
	_ajustes.eco_cabina = 0.0
	_audio.aplicar_ajustes()
	assert_false(AudioServer.is_bus_effect_enabled(i, AudioServer.get_bus_effect_count(i) - 1), "eco 0 = sin eco")
	_ajustes.eco_cabina = 0.12
	_audio.aplicar_ajustes()


func test_la_pistola_suena_en_3d_en_la_boquilla() -> void:
	for nombre: StringName in [GeneradorSonidos.AIRE, GeneradorSonidos.PINTURA]:
		var r := _reproductor_3d(nombre)
		assert_not_null(r, "%s es un sonido 3D" % nombre)
		assert_eq(r.bus, AudioCabina.BUS_PISTOLA)
		assert_eq(r.unit_size, _ajustes.distancia_referencia_m, "a esta distancia suena a su volumen")
		assert_eq(r.max_db, _ajustes.refuerzo_maximo_cerca_db)
	_durante(_telemetria(0.0, false, 0.0, Vector3(1, 2, 3)), 0.05)
	assert_eq(_reproductor_3d(GeneradorSonidos.AIRE).global_position, Vector3(1, 2, 3))
	assert_eq(_reproductor_3d(GeneradorSonidos.PINTURA).global_position, Vector3(1, 2, 3))
	_durante(_telemetria(0.0, false, 0.0, BOQUILLA), 0.05)
	assert_eq(_reproductor_3d(GeneradorSonidos.AIRE).global_position, BOQUILLA, "sigue a la boquilla")


func test_gatillo_suelto_silencio() -> void:
	_durante(_telemetria(0.0, false, 0.0), 0.5)
	assert_false(_audio.sonando(GeneradorSonidos.AIRE))
	assert_false(_audio.sonando(GeneradorSonidos.PINTURA))


func test_primer_tramo_del_gatillo_solo_aire() -> void:
	_durante(_telemetria(0.05, false, 0.0), 0.5)
	assert_true(_audio.sonando(GeneradorSonidos.AIRE), "sale aire")
	assert_false(_audio.sonando(GeneradorSonidos.PINTURA), "pero no pintura")
	assert_almost_eq(_reproductor_3d(GeneradorSonidos.AIRE).volume_db, linear_to_db(0.5), 0.1,
			"a mitad del tramo de aire, aire a medias")
	await wait_physics_frames(2)
	assert_true(_reproductor_3d(GeneradorSonidos.AIRE).playing, "el reproductor 3D está en marcha")


func test_pintando_suenan_aire_y_pintura_y_mas_caudal_mas_fuerte() -> void:
	_durante(_telemetria(0.6, true, 100.0), 0.5)
	assert_true(_audio.sonando(GeneradorSonidos.AIRE))
	assert_true(_audio.sonando(GeneradorSonidos.PINTURA))
	var pintura := _reproductor_3d(GeneradorSonidos.PINTURA)
	var db_medio := pintura.volume_db
	var tono_medio := pintura.pitch_scale
	_durante(_telemetria(1.0, true, 200.0), 0.5)
	assert_gt(pintura.volume_db, db_medio + 1.0, "con el doble de caudal suena más")
	assert_lt(pintura.pitch_scale, tono_medio, "y más grave")
	assert_almost_eq(pintura.volume_db, 0.0, 0.1, "caudal máximo: volumen normal")


func test_al_soltar_el_gatillo_se_apaga() -> void:
	_durante(_telemetria(1.0, true, 200.0), 0.5)
	_durante(_telemetria(0.0, false, 0.0), 2.0)
	assert_false(_audio.sonando(GeneradorSonidos.AIRE))
	assert_false(_audio.sonando(GeneradorSonidos.PINTURA))


func test_golpe_de_la_aguja_con_gatillo_cambiado() -> void:
	_durante(_telemetria(0.1, false, 0.0), 0.5)
	var t := _telemetria(0.11, true, 0.5)
	EventBus.gatillo_cambiado.emit(true, t)
	_durante(t, 1.0 / HZ)
	assert_gt(_audio.obtener_modelo_pistola().volumen_golpe(), 0.0, "la aguja escupe al abrirse")
	assert_true(_audio.sonando(GeneradorSonidos.PINTURA))
	assert_gt(_reproductor_3d(GeneradorSonidos.PINTURA).volume_db, linear_to_db(0.3),
			"se oye aunque el caudal sea casi 0")


func test_el_caudal_maximo_lo_da_la_ficha_de_la_practica() -> void:
	var ficha := Fichas.pistola("hvlp_gravedad_1_3").duplicate() as FichaPistola
	ficha.caudal_maximo_ml_min = 350.0
	EventBus.sesion_iniciada.emit("prueba_audio", Fichas.pieza("panel_plano"), Fichas.producto("imprimacion_epoxi"), ficha)
	assert_eq(_audio.obtener_modelo_pistola().caudal_maximo_ml_min(), 350.0)


func test_ambiente_de_fondo() -> void:
	var extraccion := _audio.obtener_reproductor(GeneradorSonidos.EXTRACCION) as AudioStreamPlayer
	var compresor := _audio.obtener_reproductor(GeneradorSonidos.COMPRESOR) as AudioStreamPlayer
	assert_not_null(extraccion, "la extracción no es 3D: suena de fondo")
	assert_not_null(compresor, "el compresor tampoco")
	assert_eq(extraccion.bus, AudioCabina.BUS_AMBIENTE)
	_audio.avanzar(1.0)
	assert_true(_audio.sonando(GeneradorSonidos.EXTRACCION), "la extracción arranca al abrir")
	assert_lt(extraccion.pitch_scale, 1.0, "aún cogiendo velocidad")
	_audio.avanzar(5.0)
	assert_almost_eq(extraccion.pitch_scale, 1.0, 0.001, "a régimen")
	assert_almost_eq(extraccion.volume_db, linear_to_db(_ajustes.volumen_extraccion), 0.01)
	assert_true(_audio.sonando(GeneradorSonidos.COMPRESOR), "calderín vacío: el compresor arranca")
	assert_almost_eq(compresor.volume_db, linear_to_db(_ajustes.volumen_compresor), 0.01)


func test_el_aire_de_la_pistola_gasta_el_calderin() -> void:
	var compresor := _audio.obtener_compresor()
	compresor.calderin = 0.5
	_durante(_telemetria(0.0, false, 0.0), 1.0)
	var sin_aire := compresor.calderin
	compresor.calderin = 0.5
	_durante(_telemetria(1.0, false, 0.0), 1.0)
	assert_lt(compresor.calderin, sin_aire, "con aire saliendo, el calderín se llena más despacio")


func test_clic_al_pulsar_un_boton() -> void:
	watch_signals(_audio)
	EventBus.boton_pulsado.emit("SIGUIENTE", false)
	assert_signal_emit_count(_audio, "clic_reproducido", 1)


func test_los_botones_del_profesor_no_suenan() -> void:
	watch_signals(_audio)
	EventBus.boton_pulsado.emit("PREPARAR", true)
	assert_signal_not_emitted(_audio, "clic_reproducido")


func test_un_boton_de_ui_avisa_por_el_bus_y_suena() -> void:
	var boton := ComponentesUI.boton("Probar")
	add_child_autofree(boton)
	watch_signals(_audio)
	watch_signals(EventBus)
	boton.pressed.emit()
	assert_signal_emitted_with_parameters(EventBus, "boton_pulsado", ["PROBAR", false])
	assert_signal_emit_count(_audio, "clic_reproducido", 1)


func test_botones_que_no_suenan() -> void:
	var callado := ComponentesUI.boton("Callado")
	callado.set_meta(ComponentesUI.META_SIN_CLIC, true)
	add_child_autofree(callado)
	# Otra ventana (como la del profesor en el monitor del PC).
	var ventana := Window.new()
	ventana.visible = false
	add_child_autofree(ventana)
	var del_profesor := ComponentesUI.boton("Del profesor")
	ventana.add_child(del_profesor)
	watch_signals(_audio)
	watch_signals(EventBus)
	callado.pressed.emit()
	del_profesor.pressed.emit()
	assert_signal_emit_count(EventBus, "boton_pulsado", 1, "el botón silenciado no avisa")
	assert_signal_emitted_with_parameters(EventBus, "boton_pulsado", ["DEL PROFESOR", true])
	assert_signal_not_emitted(_audio, "clic_reproducido")


func test_clic_con_volumen_cero_no_suena() -> void:
	_ajustes.volumen_clic = 0.0
	watch_signals(_audio)
	_audio.reproducir_clic()
	assert_signal_not_emitted(_audio, "clic_reproducido")


func test_sonido_grabado_en_lugar_del_generado() -> void:
	var grabado := GeneradorSonidos.generar(GeneradorSonidos.CLIC, 42)
	_ajustes.sonido_clic = grabado
	_audio.aplicar_ajustes()
	assert_same(_audio.obtener_reproductor(GeneradorSonidos.CLIC).get(&"stream"), grabado)
	_ajustes.sonido_clic = null
	_audio.aplicar_ajustes()
	assert_same(_audio.obtener_reproductor(GeneradorSonidos.CLIC).get(&"stream"),
			GeneradorSonidos.obtener(GeneradorSonidos.CLIC))


func test_generacion_en_segundo_plano() -> void:
	GeneradorSonidos.vaciar_memoria()
	var audio := AudioCabina.new()
	audio.ajustes = _ajustes
	add_child_autofree(audio)
	assert_false(audio.sonidos_listos(), "mientras se generan, no suena nada")
	audio.avanzar(0.1)
	assert_false(audio.sonando(GeneradorSonidos.EXTRACCION))
	await wait_for_signal(audio.sonidos_preparados, 10.0)
	assert_true(audio.sonidos_listos())
	assert_true(GeneradorSonidos.todos_en_memoria(), "quedan guardados para la próxima vez")
	assert_not_null(audio.obtener_reproductor(GeneradorSonidos.AIRE).get(&"stream"))


func test_salir_de_la_escena_mientras_se_generan() -> void:
	GeneradorSonidos.vaciar_memoria()
	var audio := AudioCabina.new()
	audio.ajustes = _ajustes
	add_child(audio)
	assert_false(audio.sonidos_listos())
	remove_child(audio)
	assert_true(audio.sonidos_listos(), "al salir espera al hilo y no lo deja suelto")
	audio.free()
