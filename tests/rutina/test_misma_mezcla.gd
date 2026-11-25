extends GutTest
## «Repetir con la misma mezcla» y «Rehacer la mezcla» (pantalla de resultados, solo con la preparación en la mesa): la misma mezcla (proporciones,
## viscosidad, temperatura y errores de mezcla) con la pieza limpia y la pistola llena, limpia y purgada. Si en la preparación no se purgó o no se
## limpió, se avisa, se da la pistola limpia como ayuda (anotado en el nuevo intento) y NO se impide repetir. Solo la vida útil de la mezcla (si la
## ficha la da) lo impide. En «Ya preparada», «Repetir» reinicia con todo perfecto; en el modo feria, nada cambia. El estado de la mezcla vive en
## EstadoRutina y va en el informe de cada intento.

const RUTA_HISTORIAL := "user://tests/historial_misma_mezcla.json"

var _gestor: Node
var _config: ConfiguracionSesion
var _cfg: ConfiguracionRutina
var _aplicadas: Array[EstadoRutina] = []


func before_each() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	_config = ConfiguracionSesion.new()
	_config.id = "prueba"
	_config.pistola_id = "hvlp_gravedad_1_3"
	_config.segundos_cuenta_atras = 0.0
	_config.segundos_max_espera_evaluacion = 2.0
	_config.segundos_alternar_vista = 4.0
	_config.altura_soporte_min_m = 0.8
	_config.altura_soporte_max_m = 1.7
	_config.altura_soporte_defecto_m = 1.2
	_config.paso_altura_m = 0.05
	_config.ruta_historial = RUTA_HISTORIAL
	_config.max_intentos_historial = 50
	_config.rutina_fisica_activa = true
	_gestor = autofree(load("res://core/gestor_sesion.gd").new())
	_gestor.inicializar(_config)
	_gestor.azar_rutina.seed = 99
	_cfg = _gestor.configuracion_rutina
	_aplicadas = []
	EventBus.rutina_aplicada.connect(_guardar)
	_gestor.establecer_alumno("Prueba Misma Mezcla")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	_gestor.seleccionar_producto("aparejo_2k")
	# Fácil: la boquilla nunca sale sucia al azar (lo que se compara no depende del azar).
	_gestor.establecer_dificultad("facil")


func after_each() -> void:
	if EventBus.rutina_aplicada.is_connected(_guardar):
		EventBus.rutina_aplicada.disconnect(_guardar)
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)


func after_all() -> void:
	GestorSesion.restablecer()


func _guardar(estado: EstadoRutina) -> void:
	_aplicadas.append(estado)


## Una mezcla a mano en la mesa (aparejo 3:1, tanda 2, con algo de más de diluyente), con o sin purgar la pistola, vertida en el depósito.
func _mezclar_en_la_mesa(purgar: bool) -> void:
	_gestor.pedir_mesa(true)
	assert_true(_gestor.mesa_visible())
	_gestor.registrar_mezcla(200.0, 66.7, 40.0, 3.0)
	_gestor.registrar_recipientes({"vaso": {ModeloMezcla.BASE: 50.0, ModeloMezcla.ENDURECEDOR: 16.7, ModeloMezcla.DILUYENTE: 10.0},
			"deposito": {ModeloMezcla.BASE: 150.0, ModeloMezcla.ENDURECEDOR: 50.0, ModeloMezcla.DILUYENTE: 30.0}, "deposito_previo_ml": 0.0})
	var v: float = _gestor.estado_mesa().viscosidad_s
	_gestor.registrar_medida(v, v, true, "")
	if purgar:
		_gestor.registrar_purga(_cfg.ml_purga * 40.0, 60.0, 0.0)
	_gestor.registrar_probeta(1, 0.14, 0.0, false)
	_gestor.registrar_antiestatico(1.0)


func _pintar_y_ver_resultados() -> EstadoRutina:
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(0.01)
	assert_eq(_gestor.estado, _gestor.ESTADO_PINTANDO)
	var aplicada: EstadoRutina = _aplicadas[-1]
	_gestor.terminar_sesion()
	_gestor._cambiar_estado(_gestor.ESTADO_RESULTADOS)
	return aplicada


func test_repetir_con_la_misma_mezcla_conserva_la_mezcla_y_da_la_pistola_llena_limpia_y_purgada() -> void:
	_mezclar_en_la_mesa(true)
	var original := _pintar_y_ver_resultados()
	assert_true(_gestor.ofrece_misma_mezcla(), "con la mesa, resultados ofrece las dos formas de repetir")
	assert_true(_gestor.puede_repetir_misma_mezcla())
	assert_eq(_gestor.aviso_misma_mezcla(), _cfg.texto("misma_mezcla_lista"), "purgada: sin aviso de ayuda")
	assert_true(_gestor.repetir_misma_mezcla())
	assert_eq(_gestor.estado, _gestor.ESTADO_PINTANDO, "sin pasar por la mesa: la pieza limpia y a pintar")
	assert_false(_gestor.mesa_visible())
	var nueva: EstadoRutina = _aplicadas[-1]
	assert_ne(nueva, original)
	# La misma mezcla: proporciones, viscosidad, temperatura y sus errores.
	assert_eq(nueva.mezcla_id, original.mezcla_id, "la misma mezcla (el mismo identificador)")
	assert_false(nueva.mezcla_id.is_empty())
	assert_almost_eq(nueva.relacion_endurecedor(), original.relacion_endurecedor(), 0.0001)
	assert_almost_eq(nueva.diluyente_pct(), original.diluyente_pct(), 0.0001)
	assert_almost_eq(nueva.viscosidad_s, original.viscosidad_s, 0.0001, "la misma viscosidad")
	assert_eq(nueva.temperatura_c, original.temperatura_c)
	assert_eq(nueva.estado_viscosidad(), original.estado_viscosidad(), "los mismos errores de mezcla")
	assert_eq(nueva.lectura_vaso, original.lectura_vaso, "la misma lectura del vaso")
	# La pistola: llena (barra de nivel a tope), limpia y purgada.
	assert_almost_eq(nueva.deposito_ml, _cfg.capacidad_deposito_ml, 0.01, "depósito lleno")
	assert_almost_eq(nueva.deposito_ml, nueva.capacidad_deposito_ml, 0.01)
	assert_true(nueva.purga_buena())
	assert_eq(nueva.residuo_pistola(), 0.0, "purgada")
	assert_false(nueva.restos_pendientes())
	assert_eq(nueva.asimetria_abanico(), 0.0, "boquilla limpia")
	assert_true(nueva.misma_mezcla)
	assert_false(nueva.intento_origen.is_empty(), "se sabe qué intento repite")
	assert_false(nueva.ayuda_sin_purgar or nueva.ayuda_sin_limpiar, "no hubo que ayudar: se había purgado")
	# En el informe: con qué mezcla se pintó y que la pistola volvió llena, limpia y purgada.
	var informe := nueva.a_diccionario()
	assert_true(bool(informe["mezcla_usada"]["misma_mezcla"]))
	assert_eq(String(informe["mezcla_usada"]["id"]), original.mezcla_id)
	assert_true(bool(informe["mezcla_usada"]["pistola_dada_limpia"]))
	assert_string_contains("\n".join(nueva.lineas_informe()), "la misma del intento anterior")
	assert_false("\n".join(nueva.lineas_informe()).contains("no purgaste"), "la purga del original no se repite en el nuevo")


func test_sin_purgar_ni_limpiar_se_avisa_se_da_limpia_como_ayuda_y_no_se_impide_repetir() -> void:
	_mezclar_en_la_mesa(false)
	# Además, la boquilla venía sucia y no se limpió.
	_gestor.estado_mesa().boquilla_sucia = true
	_gestor.estado_mesa().boquilla_asimetria = 0.3
	var original := _pintar_y_ver_resultados()
	assert_false(original.purga_buena(), "el original no se purgó")
	assert_string_contains("\n".join(original.lineas_informe()), "no purgaste", "el fallo queda en el informe del intento original")
	assert_true(_gestor.puede_repetir_misma_mezcla(), "no purgar ni limpiar NO impide repetir con la misma mezcla")
	var aviso: String = _gestor.aviso_misma_mezcla()
	assert_eq(aviso, _cfg.texto("aviso_ayuda_pistola").replace("{falta}", _cfg.texto("falta_limpiar_y_purgar")))
	assert_string_contains(aviso, "No limpiaste ni purgaste la pistola: esta vez te la damos limpia para que pruebes tu mezcla")
	assert_string_contains(aviso, "En un trabajo real tendrías que haberlo hecho")
	assert_true(_gestor.repetir_misma_mezcla())
	var nueva: EstadoRutina = _aplicadas[-1]
	assert_true(nueva.ayuda_sin_purgar and nueva.ayuda_sin_limpiar, "en el nuevo intento queda que se dio limpia como ayuda")
	assert_true(nueva.purga_buena(), "el fallo no se arrastra")
	assert_eq(nueva.carga_suciedad(0.0), 0.0, "ni motas de la pistola ni polvo: no empeora el nuevo intento")
	assert_eq(nueva.asimetria_abanico(), 0.0)
	assert_string_contains("\n".join(nueva.lineas_informe()), "Ayuda: te dimos la pistola limpia y purgada porque en la preparación no la limpiaste ni purgaste")
	assert_true(bool(nueva.a_diccionario()["mezcla_usada"]["ayuda_sin_purgar"]))


func test_solo_sin_purgar_dice_purgaste() -> void:
	_mezclar_en_la_mesa(false)
	_pintar_y_ver_resultados()
	assert_string_contains(_gestor.aviso_misma_mezcla(), "No purgaste la pistola")


func test_la_vida_util_sigue_contando_entre_intentos_y_pasada_solo_queda_rehacer() -> void:
	var aparejo := Fichas.producto("aparejo_2k")
	assert_eq(aparejo.vida_util_mezcla_s, 0.0, "hoy las fichas no dan la vida útil (dato preparado en data/productos/, sin inventar)")
	_mezclar_en_la_mesa(true)
	# Una ficha con vida útil (10 min): se copia al empezar a mezclar y viaja con la mezcla.
	_gestor.estado_preparando().vida_util_s = 600.0
	_gestor.avanzar(200.0)
	var original := _pintar_y_ver_resultados()
	assert_eq(original.vida_util_s, 600.0)
	assert_almost_eq(original.edad_mezcla_s, 200.0, 1.0, "la edad de la mezcla al empezar a pintar")
	_gestor.avanzar(300.0)
	assert_false(_gestor.mezcla_caducada())
	assert_true(_gestor.repetir_misma_mezcla(), "a los 500 s de 600, aún se puede")
	assert_almost_eq(_aplicadas[-1].edad_mezcla_s, 500.0, 1.0, "el tiempo sigue contando entre intentos")
	_gestor.terminar_sesion()
	_gestor._cambiar_estado(_gestor.ESTADO_RESULTADOS)
	_gestor.avanzar(150.0)
	assert_true(_gestor.mezcla_caducada())
	assert_false(_gestor.puede_repetir_misma_mezcla(), "pasada la vida útil, no se puede reutilizar")
	assert_false(_gestor.repetir_misma_mezcla())
	assert_eq(_gestor.aviso_misma_mezcla(), _cfg.texto("mezcla_caducada").replace("{min}", "10"))
	assert_true(_gestor.ofrece_misma_mezcla(), "se sigue ofreciendo (desactivada) para que se vea por qué")
	assert_true(_gestor.repetir(), "«Rehacer la mezcla» sí")
	assert_eq(_gestor.estado, _gestor.ESTADO_MENU, "vuelve a la mesa desde el principio")
	assert_true(_gestor.repitiendo_con_rutina)
	assert_null(_gestor.estado_preparando(), "sin la mezcla de antes")


func test_rehacer_la_mezcla_vuelve_a_la_mesa_con_la_pieza_reiniciada() -> void:
	_mezclar_en_la_mesa(true)
	_pintar_y_ver_resultados()
	assert_true(_gestor.repetir())
	assert_eq(_gestor.estado, _gestor.ESTADO_MENU)
	assert_true(_gestor.repitiendo_con_rutina, "«Antes de pintar», con la mesa vacía")
	assert_null(_gestor.estado_preparando())


func test_sin_mezcla_no_se_puede_repetir_con_ella() -> void:
	_gestor.pedir_mesa(true)
	_pintar_y_ver_resultados()
	assert_true(_gestor.ofrece_misma_mezcla())
	assert_false(_gestor.puede_repetir_misma_mezcla())
	assert_eq(_gestor.aviso_misma_mezcla(), _cfg.texto("sin_mezcla_para_repetir"))


func test_ya_preparada_y_feria_repiten_como_siempre() -> void:
	_gestor.establecer_preparacion(_gestor.PREPARACION_YA_PREPARADA)
	_pintar_y_ver_resultados()
	assert_false(_gestor.ofrece_misma_mezcla(), "«Ya preparada»: un solo «Repetir»")
	assert_true(_gestor.repetir())
	assert_eq(_gestor.estado, _gestor.ESTADO_PINTANDO, "reinicia la pieza con todo perfecto")
	assert_eq(_aplicadas[-1].preparacion, EstadoRutina.PREPARACION_YA_PREPARADA)
	_gestor.terminar_sesion()
	_gestor._cambiar_estado(_gestor.ESTADO_RESULTADOS)
	_gestor.en_feria = true
	assert_false(_gestor.ofrece_misma_mezcla(), "en el modo feria no cambia nada")
	assert_false(_gestor.repetir_misma_mezcla())


func test_el_estado_de_la_mezcla_va_en_el_informe_de_cada_intento() -> void:
	_mezclar_en_la_mesa(true)
	var original := _pintar_y_ver_resultados()
	var informe := original.a_diccionario()
	assert_false(bool(informe["mezcla_usada"]["misma_mezcla"]))
	assert_eq(String(informe["mezcla_usada"]["id"]), original.mezcla_id)
	assert_eq(String(informe["vaso"]["id"]), "vaso_3_1", "el aparejo 3:1 se mide en el vaso 3:1")
	assert_eq(int(informe["vaso"]["lectura"]["tanda"]), 2)
	assert_string_contains("\n".join(original.lineas_informe()), "Vaso 3:1, tanda 2")
