extends GutTest
## Robustez: ficheros a prueba de cortes, telemetría compacta, guardado
## automático del intento y su recuperación, pausa y mandos sin señal.
## Usa un GestorSesion propio (no el autoload) y una carpeta de prueba.

const CARPETA := "user://tests/recuperacion_robustez"
const RUTA_HISTORIAL := "user://tests/historial_robustez.json"

var _config: ConfiguracionSesion


func _nueva_configuracion() -> ConfiguracionSesion:
	var c := ConfiguracionSesion.new()
	c.id = "prueba"
	c.pistola_id = "hvlp_gravedad_1_3"
	c.segundos_cuenta_atras = 0.0
	c.segundos_max_espera_evaluacion = 2.0
	c.altura_soporte_min_m = 0.8
	c.altura_soporte_max_m = 1.7
	c.altura_soporte_defecto_m = 1.2
	c.paso_altura_m = 0.05
	c.ruta_historial = RUTA_HISTORIAL
	c.max_intentos_historial = 50
	c.carpeta_recuperacion = CARPETA
	c.muestras_por_frame_recuperacion = 20
	return c


func _gestor() -> Node:
	var gestor: Node = autofree(load("res://core/gestor_sesion.gd").new())
	gestor.inicializar(_config)
	return gestor


func _guardado(gestor: Node) -> GuardadoIntento:
	var guardado := GuardadoIntento.new()
	guardado.gestor = gestor
	add_child_autofree(guardado)
	return guardado


func _muestra(t: float, gatillo: bool) -> TelemetriaPistola:
	var m := TelemetriaPistola.new()
	m.tiempo_s = t
	m.posicion_boquilla_m = Vector3(t, 1.0, 0.25)
	m.gatillo_pulsado = gatillo
	m.caudal_ml_min = 150.0 if gatillo else 0.0
	m.apunta_a_pieza = true
	m.distancia_superficie_m = 0.25
	return m


func _limpiar() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	for nombre in [GuardadoIntento.NOMBRE_META, GuardadoIntento.NOMBRE_TELEMETRIA]:
		EscrituraSegura.borrar(CARPETA.path_join(nombre))


func before_each() -> void:
	_limpiar()
	_config = _nueva_configuracion()


func after_each() -> void:
	_limpiar()


func after_all() -> void:
	GestorSesion.restablecer()


func test_escritura_segura() -> void:
	var ruta := CARPETA.path_join("prueba.json")
	assert_eq(EscrituraSegura.escribir_json(ruta, {"a": 1}), OK)
	assert_false(FileAccess.file_exists(ruta + EscrituraSegura.SUFIJO_TEMPORAL), "no deja el .tmp")
	assert_eq(EscrituraSegura.escribir_json(ruta, {"a": 2}), OK, "sustituye el anterior")
	assert_eq(JSON.parse_string(EscrituraSegura.leer_texto(ruta))["a"], 2.0)
	# Corte justo al cambiar el nombre: queda solo el .tmp.
	DirAccess.rename_absolute(ruta, ruta + EscrituraSegura.SUFIJO_TEMPORAL)
	assert_eq(JSON.parse_string(EscrituraSegura.leer_texto(ruta))["a"], 2.0, "lee el .tmp")
	EscrituraSegura.borrar(ruta)
	assert_false(EscrituraSegura.existe(ruta))


func test_codec_de_telemetria() -> void:
	var datos := PackedFloat32Array()
	var original := _muestra(1.25, true)
	original.eje_abanico = Vector3(0.0, 1.0, 0.0)
	original.regulacion_abanico = 0.75  # exacto en float32 (se guarda en 32 bits)
	CodecTelemetria.anadir(datos, original)
	CodecTelemetria.anadir(datos, _muestra(1.5, false))
	assert_eq(CodecTelemetria.cuantas(datos), 2)
	var copia := CodecTelemetria.muestra(datos, 0)
	assert_eq(copia.a_diccionario(), original.a_diccionario(), "vuelve igual")
	assert_null(CodecTelemetria.muestra(datos, 2))


func test_guarda_el_intento_y_lo_ofrece_al_reiniciar() -> void:
	var gestor := _gestor()
	var guardado := _guardado(gestor)
	gestor.establecer_alumno("Ana Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	assert_true(gestor.iniciar_sesion())
	assert_true(guardado.esta_guardando())
	for k in 50:
		EventBus.telemetria_pistola_actualizada.emit(_muestra(k / 90.0, true))
	gestor.avanzar(3.0)
	guardado.volcar_ya()
	assert_true(FileAccess.file_exists(guardado.ruta_meta()))
	# Final a medias (corte mientras se escribía): se ignora.
	var fichero := FileAccess.open(guardado.ruta_telemetria(), FileAccess.READ_WRITE)
	fichero.seek_end()
	fichero.store_32(4000)
	fichero.store_buffer(PackedByteArray([1, 2, 3]))
	fichero.close()
	assert_eq(CodecTelemetria.cuantas(GuardadoIntento.leer_telemetria(guardado.ruta_telemetria())), 50)

	# "Reinicio": otro gestor y otro guardado leen la carpeta.
	var gestor2 := _gestor()
	_guardado(gestor2)
	var intento: Dictionary = gestor2.intento_recuperable
	assert_false(intento.is_empty(), "ofrece recuperar el intento")
	assert_eq(intento.get("alumno"), "Ana Prueba")
	assert_eq(intento.get("pieza_id"), "panel_plano")
	assert_eq(int(intento.get("muestras", 0)), 50)
	assert_almost_eq(float(intento.get("tiempo_pintando_s", 0.0)), 3.0, 0.01)


func test_recuperar_repite_la_telemetria_y_sigue_pintando() -> void:
	var gestor := _gestor()
	var guardado := _guardado(gestor)
	gestor.establecer_alumno("Ana Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	gestor.iniciar_sesion()
	for k in 50:
		EventBus.telemetria_pistola_actualizada.emit(_muestra(k / 90.0, true))
	gestor.avanzar(2.0)
	guardado.volcar_ya()
	guardado.queue_free()

	var gestor2 := _gestor()
	var guardado2 := _guardado(gestor2)
	watch_signals(guardado2)
	var repetidas: Array[TelemetriaPistola] = []
	var contar := func(m: TelemetriaPistola) -> void: repetidas.append(m)
	EventBus.telemetria_pistola_actualizada.connect(contar)
	assert_true(gestor2.recuperar_intento(true))
	assert_eq(gestor2.estado, gestor2.ESTADO_RECUPERANDO)
	assert_eq(gestor2.alumno, "Ana Prueba")
	await wait_until(func() -> bool: return gestor2.estado == gestor2.ESTADO_PINTANDO, 5.0)
	EventBus.telemetria_pistola_actualizada.disconnect(contar)
	assert_eq(gestor2.estado, gestor2.ESTADO_PINTANDO, "acaba la repetición y se sigue pintando")
	assert_eq(repetidas.size(), 51, "las 50 muestras guardadas y una de cierre")
	if repetidas.size() == 51:
		assert_false(repetidas[50].gatillo_pulsado, "la de cierre suelta el gatillo")
		assert_false(repetidas[50].apunta_a_pieza, "y no cuenta como parada sobre la pieza")
	assert_almost_eq(gestor2.tiempo_pintando_s, 2.0, 0.01, "el reloj sigue donde estaba")
	assert_signal_emitted_with_parameters(guardado2, "repeticion_terminada", [repetidas[49].tiempo_s])
	assert_true(guardado2.esta_guardando(), "lo nuevo se sigue guardando")
	# Al terminar el intento, se borran los ficheros.
	gestor2.terminar_sesion(gestor2.MOTIVO_CANCELADA)
	guardado2.esperar()
	assert_false(EscrituraSegura.existe(guardado2.ruta_meta()))


func test_descartar_queda_en_el_historial() -> void:
	var gestor := _gestor()
	var guardado := _guardado(gestor)
	gestor.establecer_alumno("Ana Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	gestor.iniciar_sesion()
	EventBus.telemetria_pistola_actualizada.emit(_muestra(0.0, true))
	guardado.volcar_ya()
	guardado.queue_free()
	var gestor2 := _gestor()
	var guardado2 := _guardado(gestor2)
	gestor2.descartar_intento_recuperable()
	guardado2.esperar()
	assert_true(gestor2.intento_recuperable.is_empty())
	assert_eq(gestor2.historial[gestor2.historial.size() - 1]["estado"], "interrumpido")
	assert_false(EscrituraSegura.existe(guardado2.ruta_meta()))


func test_pausa_para_el_reloj_solo_al_pintar() -> void:
	var gestor := _gestor()
	gestor.pausar(&"mando", "Sin señal.")
	assert_false(gestor.en_pausa(), "en el menú no hay pausa")
	gestor.establecer_alumno("Ana Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	watch_signals(gestor)
	gestor.iniciar_sesion()
	assert_true(gestor.en_pausa(), "al empezar, si sigue sin señal, se para")
	assert_signal_emitted_with_parameters(gestor, "pausa_cambiada", [true, "Sin señal."])
	gestor.avanzar(5.0)
	assert_eq(gestor.tiempo_pintando_s, 0.0, "en pausa no corre el tiempo")
	gestor.reanudar(&"mando")
	gestor.avanzar(1.0)
	assert_almost_eq(gestor.tiempo_pintando_s, 1.0, 0.001)
	assert_true(gestor.terminar_sesion(gestor.MOTIVO_CANCELADA))


func test_forzar_menu_desde_cualquier_fase() -> void:
	var gestor := _gestor()
	gestor.establecer_alumno("Ana Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	gestor.iniciar_sesion()
	gestor.forzar_menu()
	assert_eq(gestor.estado, gestor.ESTADO_MENU)
	assert_eq(gestor.historial[gestor.historial.size() - 1]["estado"], "cancelado")
	gestor.iniciar_sesion()
	gestor.terminar_sesion()
	assert_eq(gestor.estado, gestor.ESTADO_EVALUANDO)
	gestor.forzar_menu()
	assert_eq(gestor.estado, gestor.ESTADO_MENU, "no espera a la evaluación")


func test_vigilante_de_mando_no_avisa_por_cortes_breves() -> void:
	var vigilante := VigilanteDispositivo.new(0.5)
	assert_false(vigilante.actualizar(false, 0.3), "0,3 s sin señal: todavía no")
	assert_false(vigilante.actualizar(true, 0.01))
	assert_false(vigilante.actualizar(false, 0.3))
	assert_true(vigilante.actualizar(false, 0.3), "más de 0,5 s seguidos: perdido")
	assert_false(vigilante.disponible)
	assert_true(vigilante.actualizar(true, 0.01), "vuelve en cuanto hay señal")
	assert_true(vigilante.disponible)


func test_pistola_bloqueada_y_soltar_gatillo() -> void:
	var pistola := (load("res://gun/pistola.tscn") as PackedScene).instantiate() as Pistola
	add_child_autofree(pistola)
	pistola.set_physics_process(false)
	var objeto := FuenteSimple.new()
	pistola.establecer_fuente_entrada(objeto)
	objeto.apertura = 1.0
	assert_gt(pistola.procesar_muestra(1.0 / 90.0).apertura_gatillo, 0.9)
	pistola.establecer_bloqueada(true)
	assert_eq(pistola.procesar_muestra(1.0 / 90.0).apertura_gatillo, 0.0, "en pausa no pinta")
	pistola.establecer_bloqueada(false)
	assert_eq(pistola.procesar_muestra(1.0 / 90.0).apertura_gatillo, 0.0, "al volver, no pinta con el gatillo apretado")
	objeto.apertura = 0.0
	pistola.procesar_muestra(1.0 / 90.0)
	objeto.apertura = 1.0
	assert_gt(pistola.procesar_muestra(1.0 / 90.0).apertura_gatillo, 0.9, "tras soltarlo, sí")
	pistola.continuar_desde(42.0)
	assert_almost_eq(pistola.procesar_muestra(0.5).tiempo_s, 42.5, 0.0001, "sigue el reloj recuperado")


class FuenteSimple:
	extends RefCounted
	var apertura: float = 0.0

	func obtener_apertura_gatillo() -> float:
		return apertura


func test_dejar_secar_se_guarda_y_se_repite_al_recuperar() -> void:
	var gestor := _gestor()
	var guardado := _guardado(gestor)
	gestor.establecer_alumno("Ana Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	gestor.iniciar_sesion()
	for k in 20:
		EventBus.telemetria_pistola_actualizada.emit(_muestra(k / 90.0, true))
	assert_true(gestor.dejar_secar(600.0), "«Dejar secar» tras la muestra 20")
	for k in range(20, 30):
		EventBus.telemetria_pistola_actualizada.emit(_muestra(k / 90.0, true))
	guardado.volcar_ya()
	guardado.queue_free()

	var gestor2 := _gestor()
	_guardado(gestor2)
	assert_eq(gestor2.intento_recuperable.get("secados"), [[20.0, 600.0]], "guardado con su momento")
	var orden: Array = []
	var anotar_muestra := func(_m: TelemetriaPistola) -> void: orden.append("m")
	var anotar_secado := func(s: float) -> void: orden.append(s)
	EventBus.telemetria_pistola_actualizada.connect(anotar_muestra)
	EventBus.secado_adelantado.connect(anotar_secado)
	assert_true(gestor2.recuperar_intento(true))
	await wait_until(func() -> bool: return gestor2.estado == gestor2.ESTADO_PINTANDO, 5.0)
	EventBus.telemetria_pistola_actualizada.disconnect(anotar_muestra)
	EventBus.secado_adelantado.disconnect(anotar_secado)
	assert_eq(orden.find(600.0), 20, "el salto de tiempo se repite justo después de la muestra 20")
	assert_almost_eq(gestor2.secado_total_s, 600.0, 1e-3)
	assert_true(gestor2.puede_dejar_secar(), "ya hay pintura: se puede seguir dejando secar")
	gestor2.terminar_sesion(gestor2.MOTIVO_CANCELADA)
