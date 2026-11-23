extends GutTest
## Recorre el flujo completo con los menús reales (MenuSesion + GestorSesion):
## asistente de la práctica (nombre → … → resumen) → Antes de pintar → cuenta atrás → pintar → resultados → repetir.
## Usa el autoload GestorSesion con un historial de prueba.

const Conductor := preload("res://tests/ui/conductor_asistente.gd")
const RUTA_HISTORIAL := "user://tests/historial_menus.json"
const RUTA_JUGADORES := "user://tests/jugadores_menus.json"

var _menu: MenuSesion


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.ruta_jugadores = RUTA_JUGADORES
	config.segundos_max_espera_evaluacion = 1000.0
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_JUGADORES)
	GestorSesion.inicializar(config)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_JUGADORES)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_menu = MenuSesion.new()
	_menu.size = Vector2(1280, 800)
	add_child_autofree(_menu)


func _pantalla() -> Control:
	return _menu.pantalla_actual


func test_empieza_pidiendo_el_nombre() -> void:
	assert_is(_pantalla(), AsistentePasos)
	assert_eq(Conductor.asistente(_menu).id_actual(), MenuSesion.PASO_ALUMNO)
	assert_true(Conductor.asistente(_menu).boton_aceptar.disabled, "sin nombre no se puede seguir")


func test_teclado_virtual_escribe_con_mayuscula_inicial() -> void:
	var nombre := Conductor.paso(_menu)
	nombre.mostrar(&"teclado")
	var campo: LineEdit = nombre.campo
	var teclado := TecladoVirtual.new(campo)
	campo.text = ""
	for letra in ["J", "U", "A", "N", " ", "Ñ", "U"]:
		teclado._pulsar(letra)
	assert_eq(campo.text, "Juan Ñu")
	teclado._borrar()
	assert_eq(campo.text, "Juan Ñ")
	teclado.free()


func test_flujo_completo() -> void:
	assert_true(Conductor.elegir_todo(_menu, "Lucía Martí", "panel_remachado", "capa_unica", PackedStringArray(["acabado_poliuretano"])))
	Conductor.empezar(_menu)
	assert_eq(GestorSesion.alumno, "Lucía Martí")
	assert_eq(GestorSesion.pieza.id, "panel_remachado")
	assert_eq(GestorSesion.producto.id, "acabado_poliuretano")
	assert_is(_pantalla(), PantallaEquipo, "después del resumen, «Antes de pintar» (con la rutina)")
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
	assert_true(Conductor.llegar_a_empezar(_menu, "Pau Gil", "panel_plano", "capa_unica", PackedStringArray(), &"examen"))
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
	assert_is(_pantalla(), AsistentePasos)
	assert_eq(Conductor.asistente(_menu).id_actual(), MenuSesion.PASO_PIEZA, "vuelve al paso de elegir pieza")


func test_sin_respuesta_de_evaluacion() -> void:
	assert_true(Conductor.llegar_a_empezar(_menu, "Ona Puig", "panel_carenado"))
	(_pantalla() as PantallaEquipo).boton_empezar.pressed.emit()
	GestorSesion.avanzar(10.0)
	GestorSesion.terminar_sesion()
	GestorSesion.avanzar(2000.0)
	assert_push_warning("no ha respondido")
	var resultados := _pantalla() as PantallaResultados
	assert_not_null(resultados)
	assert_null(resultados.nota, "pantalla de resultados sin nota")
