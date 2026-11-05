extends GutTest
## Flujo de una práctica en GestorSesion: preparación, cuenta atrás, pintar,
## evaluar, resultados, repetir, cancelar e historial.
## Usa una instancia propia (no el autoload) con una configuración de prueba.

const RUTA_HISTORIAL := "user://tests/historial_prueba.json"

var _gestor: Node
var _config: ConfiguracionSesion


func _nueva_configuracion() -> ConfiguracionSesion:
	var c := ConfiguracionSesion.new()
	c.id = "prueba"
	c.pistola_id = "hvlp_gravedad_1_3"
	c.segundos_cuenta_atras = 3.0
	c.duracion_maxima_s = 0.0
	c.segundos_max_espera_evaluacion = 2.0
	c.segundos_alternar_vista = 4.0
	c.altura_soporte_min_m = 0.8
	c.altura_soporte_max_m = 1.7
	c.altura_soporte_defecto_m = 1.2
	c.paso_altura_m = 0.05
	c.ruta_historial = RUTA_HISTORIAL
	c.max_intentos_historial = 50
	return c


func _nuevo_gestor() -> Node:
	var gestor: Node = autofree(load("res://core/gestor_sesion.gd").new())
	gestor.inicializar(_config)
	return gestor


func before_each() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	_config = _nueva_configuracion()
	_gestor = _nuevo_gestor()


func after_each() -> void:
	# El historial se guarda en segundo plano: que no quede ninguna escritura
	# pendiente que lo vuelva a crear después de borrarlo.
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)


func after_all() -> void:
	GestorSesion.restablecer()


## Deja el gestor listo para empezar.
func _preparar(pieza_id: String = "panel_plano") -> void:
	_gestor.establecer_alumno("María López")
	EventBus.pieza_seleccionada.emit(Fichas.pieza(pieza_id))


## Recorre cuenta atrás y pintura y termina el intento.
func _pintar_y_terminar(segundos: float = 5.0) -> void:
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(_config.segundos_cuenta_atras + 0.01)
	_gestor.avanzar(segundos)
	assert_true(_gestor.terminar_sesion())


func _resultado(id: String, nota: float = 7.5) -> ResultadoEvaluacion:
	var r := ResultadoEvaluacion.new()
	r.id_sesion = id
	r.nota = nota
	r.nota_maxima = 10.0
	r.mapa_calor = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	return r


func test_la_configuracion_de_data_es_valida() -> void:
	var config := load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion
	assert_not_null(config)
	assert_true(config.validar().is_empty(), " ".join(config.validar()))
	assert_true(Fichas.listar(Fichas.CARPETA_PISTOLAS).has(config.pistola_id))


func test_no_empieza_sin_alumno_ni_pieza() -> void:
	assert_false(_gestor.requisitos_pendientes().is_empty())
	assert_false(_gestor.iniciar_sesion())
	assert_false(_gestor.establecer_alumno("   "), "nombre vacío")
	assert_true(_gestor.establecer_alumno("  Ana  "))
	assert_eq(_gestor.alumno, "Ana")
	assert_false(_gestor.iniciar_sesion(), "aún falta la pieza")


func test_elegir_pieza_pone_producto_recomendado_y_altura() -> void:
	_preparar("panel_carenado")
	var ficha := Fichas.pieza("panel_carenado")
	assert_eq(_gestor.pieza.id, "panel_carenado")
	assert_eq(_gestor.producto.id, ficha.producto_id)
	assert_almost_eq(_gestor.altura_soporte_m, ficha.altura_trabajo_m, 0.0001)
	assert_true(_gestor.requisitos_pendientes().is_empty(), " ".join(_gestor.requisitos_pendientes()))


func test_producto_debe_estar_permitido() -> void:
	_preparar()
	assert_false(_gestor.seleccionar_producto("no_existe"), "no está entre los permitidos")
	assert_true(_gestor.seleccionar_producto("acabado_poliuretano"))
	assert_eq(_gestor.producto.id, "acabado_poliuretano")


func test_modo_y_ayudas() -> void:
	assert_true(_gestor.ayudas_visuales_activas(), "por defecto, aprendizaje")
	assert_true(_gestor.establecer_modo(&"examen"))
	assert_false(_gestor.ayudas_visuales_activas())
	assert_false(_gestor.establecer_modo(&"otro"))


func test_el_modo_no_cambia_con_la_practica_en_marcha() -> void:
	assert_true(_gestor.establecer_modo(GestorSesion.MODO_EXAMEN))
	for estado: StringName in [GestorSesion.ESTADO_CUENTA_ATRAS, GestorSesion.ESTADO_PINTANDO,
			GestorSesion.ESTADO_EVALUANDO, GestorSesion.ESTADO_RECUPERANDO]:
		_gestor.estado = estado
		assert_false(_gestor.establecer_modo(GestorSesion.MODO_APRENDIZAJE), "en %s no se cambia el modo" % estado)
		assert_eq(_gestor.modo, GestorSesion.MODO_EXAMEN)
	_gestor.estado = GestorSesion.ESTADO_RESULTADOS
	assert_true(_gestor.establecer_modo(GestorSesion.MODO_APRENDIZAJE), "en resultados sí")


func test_altura_limitada_por_la_configuracion() -> void:
	watch_signals(_gestor)
	assert_eq(_gestor.establecer_altura_soporte(3.0), _config.altura_soporte_max_m)
	assert_eq(_gestor.establecer_altura_soporte(0.1), _config.altura_soporte_min_m)
	_gestor.establecer_altura_soporte(1.2)
	assert_almost_eq(_gestor.ajustar_altura_soporte(2), 1.3, 0.0001)
	assert_signal_emitted_with_parameters(_gestor, "altura_soporte_cambiada", [1.3])


func test_cuenta_atras_y_sesion_iniciada() -> void:
	_preparar()
	watch_signals(_gestor)
	watch_signals(EventBus)
	assert_true(_gestor.iniciar_sesion())
	assert_eq(_gestor.estado, &"cuenta_atras")
	assert_signal_emitted_with_parameters(_gestor, "cuenta_atras_actualizada", [3])
	assert_eq(_gestor.establecer_altura_soporte(1.5), 1.2, "no se cambia la altura durante la cuenta atrás")
	_gestor.avanzar(1.0)
	assert_signal_emitted_with_parameters(_gestor, "cuenta_atras_actualizada", [2])
	assert_signal_not_emitted(EventBus, "sesion_iniciada")
	_gestor.avanzar(2.01)
	assert_eq(_gestor.estado, &"pintando")
	assert_signal_emitted(EventBus, "sesion_iniciada")
	var parametros: Array = get_signal_parameters(EventBus, "sesion_iniciada")
	assert_eq(parametros[0], _gestor.id_sesion)
	assert_eq((parametros[1] as FichaPieza).id, "panel_plano")
	assert_eq((parametros[2] as FichaProducto).id, "imprimacion_epoxi")
	assert_not_null(parametros[3], "pasa la ficha de la pistola")
	assert_string_contains(_gestor.id_sesion, "maria-lopez")


func test_la_cuenta_atras_espera_a_que_la_pieza_este_preparada() -> void:
	_preparar()
	EventBus.preparacion_pintura.emit(101, true)
	EventBus.preparacion_pintura.emit(102, true)
	watch_signals(_gestor)
	watch_signals(EventBus)
	assert_true(_gestor.iniciar_sesion())
	assert_false(_gestor.esperando_preparacion(), "la cuenta atrás va normal mientras tanto")
	_gestor.avanzar(3.01)
	assert_eq(_gestor.estado, &"cuenta_atras", "en 0 espera a paint/")
	assert_true(_gestor.esperando_preparacion())
	assert_signal_emitted_with_parameters(_gestor, "cuenta_atras_actualizada", [0])
	assert_eq(_gestor.segundos_restantes_cuenta_atras(), 0.0)
	EventBus.preparacion_pintura.emit(101, false)
	_gestor.avanzar(0.5)
	assert_eq(_gestor.estado, &"cuenta_atras", "aún queda otra pieza preparándose")
	assert_signal_not_emitted(EventBus, "sesion_iniciada")
	EventBus.preparacion_pintura.emit(102, false)
	_gestor.avanzar(0.01)
	assert_eq(_gestor.estado, &"pintando", "en cuanto acaba, a pintar")
	assert_signal_emitted(EventBus, "sesion_iniciada")
	assert_almost_eq(_gestor.tiempo_pintando_s, 0.0, 1e-6, "la espera no cuenta como tiempo pintando")


func test_si_la_pieza_ya_esta_preparada_no_se_espera() -> void:
	_preparar()
	EventBus.preparacion_pintura.emit(103, true)
	EventBus.preparacion_pintura.emit(103, false)
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(3.01)
	assert_eq(_gestor.estado, &"pintando")


func test_la_espera_a_la_pieza_tiene_limite() -> void:
	_config.segundos_max_espera_preparacion = 1.0
	_preparar()
	EventBus.preparacion_pintura.emit(104, true)
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(3.01)
	_gestor.avanzar(0.6)
	assert_eq(_gestor.estado, &"cuenta_atras")
	_gestor.avanzar(0.6)
	_gestor.avanzar(0.01)
	assert_eq(_gestor.estado, &"pintando", "pasado el límite se empieza igual")
	assert_push_warning("no ha terminado de prepararse")
	EventBus.preparacion_pintura.emit(104, false)


func test_cancelar_mientras_espera_a_la_pieza() -> void:
	_preparar()
	EventBus.preparacion_pintura.emit(105, true)
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(3.5)
	assert_true(_gestor.terminar_sesion(), "se puede cancelar en la espera")
	assert_eq(_gestor.estado, &"menu")
	EventBus.preparacion_pintura.emit(105, false)


func test_sin_cuenta_atras_empieza_directamente() -> void:
	_config.segundos_cuenta_atras = 0.0
	_preparar()
	assert_true(_gestor.iniciar_sesion())
	assert_eq(_gestor.estado, &"pintando")


func test_terminar_evaluar_y_resultados() -> void:
	_preparar()
	watch_signals(EventBus)
	watch_signals(_gestor)
	_pintar_y_terminar(5.0)
	assert_almost_eq(_gestor.tiempo_pintando_s, 5.0, 0.0001)
	assert_signal_emitted_with_parameters(EventBus, "sesion_terminada", [_gestor.id_sesion, &"completada"])
	assert_eq(_gestor.estado, &"evaluando")
	EventBus.evaluacion_lista.emit(_resultado("otra_sesion"))
	assert_eq(_gestor.estado, &"evaluando", "ignora resultados de otra sesión")
	var resultado := _resultado(_gestor.id_sesion)
	EventBus.evaluacion_lista.emit(resultado)
	assert_eq(_gestor.estado, &"resultados")
	assert_eq(_gestor.ultimo_resultado, resultado)
	assert_signal_emitted_with_parameters(_gestor, "resultado_recibido", [resultado])
	assert_eq(_gestor.historial.size(), 1)
	var intento: Dictionary = _gestor.historial[0]
	assert_eq(intento["alumno"], "María López")
	assert_eq(intento["pieza_id"], "panel_plano")
	assert_eq(intento["estado"], "evaluado")
	assert_almost_eq(float(intento["nota"]), 7.5, 0.0001)


func test_sin_respuesta_de_evaluacion_muestra_resultados_sin_nota() -> void:
	_preparar()
	_pintar_y_terminar()
	_gestor.avanzar(_config.segundos_max_espera_evaluacion + 0.1)
	assert_push_warning("no ha respondido", "avisa por consola de que evaluation/ no contestó")
	assert_eq(_gestor.estado, &"resultados")
	assert_null(_gestor.ultimo_resultado)
	assert_eq(_gestor.historial[0]["estado"], "sin_evaluacion")
	assert_false(_gestor.historial[0].has("nota"))


func test_historial_se_guarda_y_se_vuelve_a_cargar() -> void:
	_preparar()
	_pintar_y_terminar()
	EventBus.evaluacion_lista.emit(_resultado(_gestor.id_sesion, 6.0))
	# Se guarda en segundo plano: se espera a que esté en el disco.
	_gestor.esperar_guardados()
	assert_true(FileAccess.file_exists(RUTA_HISTORIAL))
	var otro := _nuevo_gestor()
	assert_eq(otro.historial.size(), 1)
	assert_eq(otro.alumnos_recientes(5), PackedStringArray(["María López"]))
	assert_eq(otro.intentos_de("maría lópez").size(), 1, "sin distinguir mayúsculas")


func test_repetir_y_volver_al_menu() -> void:
	_preparar()
	_pintar_y_terminar()
	var primera: String = _gestor.id_sesion
	EventBus.evaluacion_lista.emit(_resultado(primera))
	assert_true(_gestor.repetir())
	assert_eq(_gestor.estado, &"cuenta_atras")
	assert_ne(_gestor.id_sesion, primera, "cada intento tiene su id")
	assert_true(_gestor.terminar_sesion(), "cancelar durante la cuenta atrás")
	assert_eq(_gestor.estado, &"menu")
	assert_eq(_gestor.historial.size(), 1, "anular la cuenta atrás no deja intento")


func test_cancelar_mientras_se_pinta() -> void:
	_preparar()
	watch_signals(EventBus)
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(3.1)
	assert_true(_gestor.terminar_sesion(&"cancelada"))
	assert_signal_emitted_with_parameters(EventBus, "sesion_terminada", [_gestor.id_sesion, &"cancelada"])
	assert_eq(_gestor.estado, &"menu")
	assert_eq(_gestor.historial[0]["estado"], "cancelado")


func test_duracion_maxima_termina_sola() -> void:
	_config.duracion_maxima_s = 10.0
	_preparar()
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(3.1)
	_gestor.avanzar(9.0)
	assert_eq(_gestor.estado, &"pintando")
	_gestor.avanzar(1.1)
	assert_eq(_gestor.estado, &"evaluando")


func test_vista_de_la_pieza_alterna_sola_hasta_que_se_elige() -> void:
	_preparar()
	_pintar_y_terminar()
	EventBus.evaluacion_lista.emit(_resultado(_gestor.id_sesion))
	assert_eq(_gestor.vista_pieza, &"acabado")
	_gestor.avanzar(_config.segundos_alternar_vista + 0.01)
	assert_eq(_gestor.vista_pieza, &"espesor")
	_gestor.establecer_vista_pieza(&"acabado", true)
	_gestor.avanzar(_config.segundos_alternar_vista * 3.0)
	assert_eq(_gestor.vista_pieza, &"acabado", "elegida a mano: ya no alterna")


func test_cambiar_alumno_vuelve_al_menu_sin_nombre() -> void:
	_preparar()
	_pintar_y_terminar()
	EventBus.evaluacion_lista.emit(_resultado(_gestor.id_sesion))
	assert_true(_gestor.cambiar_alumno())
	assert_eq(_gestor.estado, &"menu")
	assert_eq(_gestor.alumno, "")
	assert_not_null(_gestor.pieza, "la pieza se mantiene")


func test_no_se_puede_volver_al_menu_mientras_se_pinta() -> void:
	_preparar()
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(3.1)
	assert_false(_gestor.volver_al_menu())
	assert_false(_gestor.cambiar_alumno())
	assert_eq(_gestor.estado, &"pintando")


func test_historial_limitado() -> void:
	_config.max_intentos_historial = 2
	_preparar()
	for k in 3:
		_pintar_y_terminar(1.0)
		EventBus.evaluacion_lista.emit(_resultado(_gestor.id_sesion, float(k)))
		_gestor.volver_al_menu()
	assert_eq(_gestor.historial.size(), 2)
	assert_almost_eq(float(_gestor.historial[0]["nota"]), 1.0, 0.0001, "se borran los más antiguos")


func test_slug_del_nombre() -> void:
	var script: GDScript = load("res://core/gestor_sesion.gd")
	assert_eq(script._slug("María Ñúñez-Pérez"), "maria-nunez-perez")
	assert_eq(script._slug("  "), "alumno")
