extends GutTest
## Recorre el flujo completo con los menús reales (MenuSesion + GestorSesion):
## nombre → pieza → trabajo (y modo) → cuenta atrás → pintar → resultados → repetir.
## Usa el autoload GestorSesion con un historial de prueba.

const RUTA_HISTORIAL := "user://tests/historial_menus.json"

var _menu: MenuSesion


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_max_espera_evaluacion = 1000.0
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


func _pantalla() -> Control:
	return _menu.pantalla_actual


func _llegar_a_producto(nombre: String, pieza_id: String) -> void:
	var alumno := _pantalla() as PantallaAlumno
	alumno.campo.text = nombre
	alumno.campo.text_changed.emit(nombre)
	alumno.boton_siguiente.pressed.emit()
	var pieza := _pantalla() as PantallaPieza
	(pieza.botones_pieza[pieza_id] as Button).pressed.emit()
	pieza.boton_siguiente.pressed.emit()


func test_empieza_pidiendo_el_alumno() -> void:
	assert_is(_pantalla(), PantallaAlumno)
	var alumno := _pantalla() as PantallaAlumno
	assert_true(alumno.boton_siguiente.disabled, "sin nombre no se puede seguir")


func test_teclado_virtual_escribe_con_mayuscula_inicial() -> void:
	var alumno := _pantalla() as PantallaAlumno
	var teclado := TecladoVirtual.new(alumno.campo)
	alumno.campo.text = ""
	for letra in ["J", "U", "A", "N", " ", "Ñ", "U"]:
		teclado._pulsar(letra)
	assert_eq(alumno.campo.text, "Juan Ñu")
	teclado._borrar()
	assert_eq(alumno.campo.text, "Juan Ñ")
	teclado.free()


func test_flujo_completo() -> void:
	_llegar_a_producto("Lucía Martí", "panel_remachado")
	assert_eq(GestorSesion.alumno, "Lucía Martí")
	assert_eq(GestorSesion.pieza.id, "panel_remachado")
	assert_is(_pantalla(), PantallaTrabajo)
	var trabajo := _pantalla() as PantallaTrabajo
	assert_true(trabajo.botones_trabajo.has("acabado_monocapa"))
	(trabajo.botones_trabajo["acabado_monocapa"] as Button).pressed.emit()
	(trabajo.botones_modo[GestorSesion.MODO_APRENDIZAJE] as Button).pressed.emit()
	assert_eq(GestorSesion.producto.id, "acabado_poliuretano")
	assert_false(trabajo.boton_siguiente.disabled)
	trabajo.boton_siguiente.pressed.emit()
	assert_is(_pantalla(), PantallaEquipo, "después del producto, el equipo")
	(_pantalla() as PantallaEquipo).boton_empezar.pressed.emit()

	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_CUENTA_ATRAS)
	assert_is(_pantalla(), PantallaCuentaAtras)
	GestorSesion.avanzar(10.0)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	var pintando := _pantalla() as PantallaPintando
	assert_not_null(pintando)
	assert_not_null(pintando.monitor, "aprendizaje: ayudas en directo")
	GestorSesion.terminar_sesion()
	assert_is(_pantalla(), PantallaEvaluando)

	var resultado := ResultadoEvaluacion.new()
	resultado.id_sesion = GestorSesion.id_sesion
	resultado.nota = 7.46
	resultado.nota_maxima = 10.0
	resultado.espesor_medio_um = 40.0
	resultado.distancia_media_m = 0.09
	resultado.mapa_calor = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	EventBus.evaluacion_lista.emit(resultado)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_RESULTADOS)
	var pantalla_resultados := _pantalla() as PantallaResultados
	assert_not_null(pantalla_resultados)
	# Se construye en trozos (uno por frame) para no parar las gafas: aquí, entera.
	pantalla_resultados.completar_construccion()
	assert_eq(pantalla_resultados.nota.text, "7,5")
	assert_false(pantalla_resultados.recomendaciones.is_empty())
	assert_false(pantalla_resultados.boton_espesor.disabled)
	pantalla_resultados.boton_espesor.pressed.emit()
	assert_eq(GestorSesion.vista_pieza, GestorSesion.VISTA_ESPESOR)

	pantalla_resultados.boton_repetir.pressed.emit()
	# Con la rutina de preparación (fase 3d), otro intento pide pintura nueva: se vuelve a «Antes de pintar», con la mesa.
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU)
	assert_is(_pantalla(), PantallaEquipo, "repetir vuelve a «Antes de pintar»")
	assert_true(GestorSesion.mesa_visible(), "con la mesa para mezclar de nuevo")
	assert_eq(GestorSesion.vista_pieza, GestorSesion.VISTA_ACABADO, "al repetir se vuelve a ver el acabado")
	(_pantalla() as PantallaEquipo).boton_empezar.pressed.emit()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_CUENTA_ATRAS)
	assert_false(GestorSesion.mesa_visible(), "al empezar la cuenta atrás, la mesa se oculta")


func test_examen_sin_ayudas_y_cambiar_pieza() -> void:
	_llegar_a_producto("Pau Gil", "panel_plano")
	var trabajo := _pantalla() as PantallaTrabajo
	(trabajo.botones_modo[GestorSesion.MODO_EXAMEN] as Button).pressed.emit()
	trabajo.boton_siguiente.pressed.emit()
	(_pantalla() as PantallaEquipo).boton_empezar.pressed.emit()
	GestorSesion.avanzar(10.0)
	assert_null((_pantalla() as PantallaPintando).monitor, "examen: sin ayudas")
	GestorSesion.terminar_sesion()
	var resultado := ResultadoEvaluacion.new()
	resultado.id_sesion = GestorSesion.id_sesion
	resultado.nota_maxima = 10.0
	EventBus.evaluacion_lista.emit(resultado)
	var resultados := _pantalla() as PantallaResultados
	assert_true(resultados.boton_espesor.disabled, "sin mapa de calor no hay vista de espesor")
	resultados._cambiar_pieza()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU)
	assert_is(_pantalla(), PantallaPieza, "vuelve al paso de elegir pieza")


func test_sin_respuesta_de_evaluacion() -> void:
	_llegar_a_producto("Ona Puig", "panel_carenado")
	(_pantalla() as PantallaTrabajo).boton_siguiente.pressed.emit()
	(_pantalla() as PantallaEquipo).boton_empezar.pressed.emit()
	GestorSesion.avanzar(10.0)
	GestorSesion.terminar_sesion()
	GestorSesion.avanzar(2000.0)
	assert_push_warning("no ha respondido")
	var resultados := _pantalla() as PantallaResultados
	assert_not_null(resultados)
	assert_null(resultados.nota, "pantalla de resultados sin nota")
