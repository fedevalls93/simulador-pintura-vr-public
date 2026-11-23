extends GutTest
## Cambio rápido de alumno: «Siguiente alumno» desde resultados deja el puesto
## listo con la misma práctica y solo pide el nombre (en menos de 3 s, sin
## recargar nada), y al arrancar se recuerda la última práctica.
## Usa el autoload GestorSesion con un historial de prueba.

const RUTA_HISTORIAL := "user://tests/historial_cambio_alumno.json"

var _menu: MenuSesion


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = "user://tests/recuperacion_cambio_alumno"
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_menu = MenuSesion.new()
	_menu.size = Vector2(1280, 800)
	add_child_autofree(_menu)


## Primer alumno: práctica completa hasta resultados (resultado simulado).
func _primera_practica() -> void:
	GestorSesion.establecer_alumno("Primer Alumno")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_remachado"))
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	assert_true(GestorSesion.iniciar_sesion())
	GestorSesion.terminar_sesion()
	var r := ResultadoEvaluacion.new()
	r.id_sesion = GestorSesion.id_sesion
	r.nota = 6.0
	r.nota_maxima = 10.0
	EventBus.evaluacion_lista.emit(r)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_RESULTADOS)


func test_siguiente_alumno_solo_pide_el_nombre() -> void:
	_primera_practica()
	var resultados := _menu.pantalla_actual as PantallaResultados
	assert_not_null(resultados)
	var inicio := Time.get_ticks_msec()
	resultados.boton_siguiente_alumno.pressed.emit()
	var rapida := _menu.pantalla_actual as PantallaPracticaRapida
	var ms := Time.get_ticks_msec() - inicio
	gut.p("Resultados → pantalla del siguiente alumno: %d ms." % ms)
	assert_lt(ms, 3000, "en menos de 3 s")
	assert_not_null(rapida, "solo pide el nombre")
	assert_eq(GestorSesion.alumno, "", "sin el nombre del anterior")
	assert_eq(GestorSesion.pieza.id, "panel_remachado", "misma pieza")
	assert_eq(GestorSesion.modo, GestorSesion.MODO_EXAMEN, "mismo modo")
	if rapida == null:
		return
	assert_true(rapida.boton_empezar.disabled, "sin nombre no se empieza")
	rapida.campo.text = "Segundo Alumno"
	rapida.campo.text_changed.emit(rapida.campo.text)
	rapida.boton_empezar.pressed.emit()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	assert_eq(GestorSesion.alumno, "Segundo Alumno")
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)


func test_cambiar_pieza_desde_la_practica_rapida() -> void:
	_primera_practica()
	GestorSesion.siguiente_alumno()
	var rapida := _menu.pantalla_actual as PantallaPracticaRapida
	assert_not_null(rapida)
	if rapida == null:
		return
	rapida.campo.text = "Tercer Alumno"
	rapida.boton_cambiar.pressed.emit()
	var asistente := _menu.pantalla_actual as AsistentePasos
	assert_not_null(asistente)
	assert_eq(asistente.id_actual(), MenuSesion.PASO_PIEZA, "pasa a elegir pieza con el nombre puesto")
	assert_eq(_menu.eleccion.nombre, "Tercer Alumno")
	assert_false(GestorSesion.practica_rapida_activa)


func test_al_arrancar_recuerda_la_ultima_practica() -> void:
	_primera_practica()
	GestorSesion.esperar_guardados()
	var otro: Node = autofree(load("res://core/gestor_sesion.gd").new())
	otro.inicializar(GestorSesion.configuracion)
	assert_true(otro.practica_rapida_lista(), "práctica rápida lista al arrancar")
	assert_eq(otro.pieza.id, "panel_remachado")
	assert_eq(otro.modo, GestorSesion.MODO_EXAMEN)


func test_sin_practica_rapida_vuelve_a_los_pasos() -> void:
	GestorSesion.configuracion.practica_rapida = false
	_primera_practica()
	GestorSesion.siguiente_alumno()
	GestorSesion.configuracion.practica_rapida = true
	assert_not_null(_menu.pantalla_actual as AsistentePasos, "con práctica rápida apagada, el flujo completo")
	assert_eq((_menu.pantalla_actual as AsistentePasos).id_actual(), MenuSesion.PASO_ALUMNO, "desde el nombre")


func test_ofrece_recuperar_un_intento_interrumpido() -> void:
	GestorSesion.ofrecer_recuperacion({"alumno": "Ana", "pieza_id": "panel_plano", "producto_id": "imprimacion_epoxi",
		"modo": "aprendizaje", "tiempo_pintando_s": 12.0, "fase": "pintando", "muestras": 10})
	var pantalla := _menu.pantalla_actual as PantallaRecuperar
	assert_not_null(pantalla, "el menú enseña la recuperación")
	if pantalla != null:
		pantalla.boton_descartar.pressed.emit()
	assert_true(GestorSesion.intento_recuperable.is_empty())
	assert_not_null(_menu.pantalla_actual as AsistentePasos, "descartado, vuelve al menú normal")
