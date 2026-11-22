extends GutTest
## El tutorial con los menús reales (MenuSesion), el autoload GestorSesion y un
## ControladorTutorial: entrar desde el menú principal, hacer un paso con
## telemetría por EventBus, superarlo en directo, resultados, siguiente paso,
## pieza entera con la nota, salir, y que las guías nunca salen en examen.
## Sin escena 3D (eso es test_tutorial_escena.gd).

const F := preload("res://tests/tutorial/fabrica_tutorial.gd")
const RUTA_HISTORIAL := "user://tests/historial_tutorial_flujo.json"
const RUTA_PROGRESO := "user://tests/progreso_tutorial_flujo.json"
const ALUMNO := "Laia Prueba"

var _menu: MenuSesion
var _tutorial: ControladorTutorial


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 3.0
	config.segundos_max_espera_evaluacion = 1000.0
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)


func after_all() -> void:
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_PROGRESO)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	DirAccess.remove_absolute(RUTA_PROGRESO)
	GestorSesion.restablecer()
	_tutorial = ControladorTutorial.new()
	_tutorial.inicializar(F.ficha(RUTA_PROGRESO))
	add_child_autofree(_tutorial)
	_menu = _nuevo_menu()


func after_each() -> void:
	GestorSesion.restablecer()


func _nuevo_menu() -> MenuSesion:
	var menu := MenuSesion.new()
	menu.size = Vector2(1280, 800)
	add_child_autofree(menu)
	return menu


func _pantalla() -> Control:
	return _menu.pantalla_actual


## Como la opción Tutorial de la portada: pide el nombre y entra.
func _entrar(nombre: String = ALUMNO) -> PantallaTutorialPasos:
	assert_true(_menu.preparar_tutorial())
	var alumno := _pantalla() as PantallaAlumno
	assert_not_null(alumno, "se entra con el nombre")
	alumno.campo.text = nombre
	alumno.campo.text_changed.emit(nombre)
	alumno.boton_siguiente.pressed.emit()
	return _pantalla() as PantallaTutorialPasos


func _emitir(muestras: Array[TelemetriaPistola]) -> void:
	for m in muestras:
		EventBus.telemetria_pistola_actualizada.emit(m)


func _resultado(nota: float, en_tolerancia: float = 90.0, sin_cubrir: float = 0.0) -> ResultadoEvaluacion:
	var r := ResultadoEvaluacion.new()
	r.id_sesion = GestorSesion.id_sesion
	r.nota = nota
	r.nota_maxima = 10.0
	r.porcentaje_en_tolerancia = en_tolerancia
	r.porcentaje_sin_cubrir = sin_cubrir
	return r


func _superar_anteriores(hasta: int) -> void:
	for k in hasta:
		_tutorial.progreso.registrar_intento(ALUMNO, _tutorial.paso(k).id, true, {})


# --- Tests ---------------------------------------------------------------------------

func test_entrar_desde_el_menu_principal() -> void:
	assert_true(_menu.preparar_tutorial())
	var alumno := _pantalla() as PantallaAlumno
	assert_eq(alumno.boton_siguiente.text, "EMPEZAR TUTORIAL")
	assert_true(alumno.boton_siguiente.disabled, "sin nombre no se puede entrar")
	var pasos := _entrar()
	assert_not_null(pasos, "enseña la lista de pasos")
	assert_eq(GestorSesion.modo, GestorSesion.MODO_TUTORIAL)
	assert_eq(GestorSesion.alumno, ALUMNO)
	assert_true(GestorSesion.ayudas_visuales_activas(), "el tutorial lleva ayudas")
	assert_eq(GestorSesion.pieza.id, "panel_plano", "monta la pieza del primer paso")
	assert_eq(GestorSesion.producto.id, GestorSesion.pieza.producto_id, "con su producto recomendado")
	assert_eq(pasos.botones_paso.size(), 4, "los de la ficha de prueba")
	assert_false(pasos.boton_empezar.disabled)
	# El objetivo usa los criterios de evaluación con el nivel del tutorial: Fácil (8–17 cm).
	assert_string_contains(pasos.objetivo.text, "8–17 cm", "el objetivo usa los criterios de evaluación del nivel Fácil")
	pasos.botones_paso[1].pressed.emit()
	assert_eq(_tutorial.indice_paso, 1)
	assert_true(pasos.boton_empezar.disabled, "el paso 2 está bloqueado hasta superar el 1")
	assert_false(_tutorial.empezar_paso(1))


func test_paso_de_distancia_de_principio_a_fin() -> void:
	var pasos := _entrar()
	pasos.boton_empezar.pressed.emit()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_CUENTA_ATRAS)
	assert_is(_pantalla(), PantallaCuentaAtras, "la cuenta atrás es la normal")
	GestorSesion.avanzar(10.0)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	var pintando := _pantalla() as PantallaTutorialPintando
	assert_not_null(pintando)
	assert_is(_tutorial.comprobador, ComprobadorTutorialDistancia)
	assert_false(pintando.boton_terminar.visible, "el paso 1 termina solo al superarlo")

	# Pistola quieta a 12,5 cm, perpendicular y sin gatillo durante 3,5 s.
	var muestras: Array[TelemetriaPistola] = []
	F.quieta(muestras, 0.0, 0.5, 0.25, 0.125, 3.5)
	_emitir(muestras)
	assert_true(_tutorial.comprobador.superado())
	await wait_process_frames(2)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_EVALUANDO, "al superarlo termina la práctica él solo")

	EventBus.evaluacion_lista.emit(_resultado(2.0))
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_RESULTADOS)
	var resultado := _pantalla() as PantallaTutorialResultado
	assert_not_null(resultado)
	assert_true(resultado.superado, "en los pasos 1–3 manda la comprobación en directo, no la nota")
	assert_eq(resultado.titulo.text, "¡Paso superado!")
	assert_false(resultado.lineas.is_empty())
	assert_true(_tutorial.esta_superado(0))
	assert_true(ProgresoTutorial.new(RUTA_PROGRESO).superado(ALUMNO, "distancia"), "el progreso queda guardado")
	var intento: Dictionary = GestorSesion.historial[GestorSesion.historial.size() - 1]
	assert_eq(intento["modo"], "tutorial", "el profesor ve en el historial que era el tutorial")

	assert_not_null(resultado.boton_siguiente)
	resultado.boton_siguiente.pressed.emit()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_CUENTA_ATRAS)
	assert_eq(_tutorial.indice_paso, 1, "empieza el paso 2")
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	assert_is(_pantalla(), PantallaTutorialPasos, "al cancelar vuelve a la lista de pasos")


func test_salir_de_un_paso_no_cuenta_como_intento() -> void:
	_entrar().boton_empezar.pressed.emit()
	GestorSesion.avanzar(10.0)
	(_pantalla() as PantallaTutorialPintando).boton_salir.pressed.emit()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU)
	assert_is(_pantalla(), PantallaTutorialPasos)
	assert_eq(_tutorial.intentos(0), 0)
	assert_null(_tutorial.comprobador)


func test_pieza_entera_se_decide_con_la_nota() -> void:
	_superar_anteriores(3)
	var pasos := _entrar()
	assert_eq(_tutorial.indice_paso, 3, "propone el primer paso sin superar")
	pasos.boton_empezar.pressed.emit()
	GestorSesion.avanzar(10.0)
	var pintando := _pantalla() as PantallaTutorialPintando
	assert_true(pintando.boton_terminar.visible, "en la pieza entera se pulsa TERMINAR")
	assert_gt((_tutorial.comprobador as ComprobadorTutorialPieza).pasadas_previstas, 1)
	pintando.boton_terminar.pressed.emit()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_EVALUANDO)
	EventBus.evaluacion_lista.emit(_resultado(3.0, 30.0, 20.0))
	var resultado := _pantalla() as PantallaTutorialResultado
	assert_false(resultado.superado)
	assert_eq(resultado.titulo.text, "Todavía no")
	assert_string_contains("\n".join(resultado.lineas), "No cumple: Nota: 3,0 (mínimo 5,0)")
	assert_string_contains("\n".join(resultado.lineas), "No cumple: Falta de cubrición: 20 % (máximo 5 %)")
	assert_null(resultado.boton_siguiente)
	assert_false(_tutorial.esta_superado(3))

	resultado.boton_repetir.pressed.emit()
	GestorSesion.avanzar(10.0)
	(_pantalla() as PantallaTutorialPintando).boton_terminar.pressed.emit()
	EventBus.evaluacion_lista.emit(_resultado(8.0))
	resultado = _pantalla() as PantallaTutorialResultado
	assert_true(resultado.superado)
	assert_eq(resultado.titulo.text, "¡Tutorial completado!")
	assert_true(_tutorial.todos_superados())
	assert_eq(_tutorial.intentos(3), 2)
	resultado.boton_siguiente.pressed.emit()
	assert_eq(GestorSesion.modo, GestorSesion.MODO_APRENDIZAJE, "sale del tutorial")
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU)
	assert_is(_pantalla(), AsistentePasos, "vuelve al menú de la práctica")


func test_la_bola_de_ritmo_va_a_la_velocidad_correcta_y_la_sigue_al_cambiar_el_equipo() -> void:
	GestorSesion.establecer_dificultad("dificil")
	_entrar()
	var v := GestorSesion.velocidad_correcta_m_s()
	assert_gt(v, 0.0, "hay velocidad correcta con el producto y la pistola de la práctica")
	assert_almost_eq(_tutorial.velocidad_ritmo_m_s(), v, 1e-6, "la bola va a la velocidad correcta, no a una fija")
	var criterios := GestorSesion.criterios_practica(GestorSesion.pieza)
	assert_eq(criterios.dificultad_id, "facil", "el tutorial se evalúa siempre con el nivel Fácil")
	# El alumno cambia la boquilla (menú de mano): la bola cambia de velocidad al momento.
	EventBus.boquilla_cambiada.emit(1.5)
	assert_gt(GestorSesion.velocidad_correcta_m_s(), v)
	assert_almost_eq(_tutorial.guias.ritmo.velocidad_m_s, GestorSesion.velocidad_correcta_m_s(), 1e-6)
	assert_almost_eq(criterios.velocidad_correcta_m_s, GestorSesion.velocidad_correcta_m_s(), 1e-6, "y la ventana de la nota")
	EventBus.boquilla_cambiada.emit(1.3)
	assert_almost_eq(_tutorial.guias.ritmo.velocidad_m_s, v, 1e-6)


func test_salir_deja_el_modo_de_antes() -> void:
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	var pasos := _entrar()
	assert_eq(GestorSesion.modo, GestorSesion.MODO_TUTORIAL)
	pasos.boton_salir.pressed.emit()
	assert_eq(GestorSesion.modo, GestorSesion.MODO_EXAMEN)
	assert_is(_pantalla(), AsistentePasos)
	assert_eq(_tutorial.indice_paso, -1)
	# El menú normal sigue funcionando: el asistente de la práctica, con el nombre del tutorial ya elegido.
	assert_eq((_pantalla() as AsistentePasos).id_actual(), MenuSesion.PASO_ALUMNO)
	assert_eq(_menu.eleccion.nombre, ALUMNO)


func test_guias_segun_el_modo_y_nunca_en_examen() -> void:
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	assert_eq(_tutorial.guias_activas(), {}, "examen: ninguna guía")
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	var aprendizaje := _tutorial.guias_activas()
	assert_true(aprendizaje["distancia"])
	assert_eq(aprendizaje["linea"], PasoTutorial.LINEA_SIGUIENTE)
	_entrar()
	var paso1 := _tutorial.guias_activas()
	assert_true(paso1["distancia"])
	assert_false(paso1["ritmo"])
	assert_eq(paso1["linea"], PasoTutorial.LINEA_NINGUNA)
	_tutorial.progreso.registrar_intento(ALUMNO, "distancia", true, {})
	_tutorial.seleccionar_paso(1)
	assert_eq(_tutorial.guias_activas()["linea"], PasoTutorial.LINEA_CENTRO)
	assert_true(_tutorial.guias_activas()["ritmo"])


func test_las_guias_se_ven_en_aprendizaje_y_no_en_examen() -> void:
	var muestras: Array[TelemetriaPistola] = []
	F.quieta(muestras, 0.0, 0.5, 0.25, 0.125, 0.2)
	var aim := muestras[muestras.size() - 1]
	for modo: StringName in [GestorSesion.MODO_APRENDIZAJE, GestorSesion.MODO_EXAMEN]:
		GestorSesion.restablecer()
		GestorSesion.establecer_alumno(ALUMNO)
		EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
		GestorSesion.establecer_modo(modo)
		assert_true(GestorSesion.iniciar_sesion())
		GestorSesion.avanzar(10.0)
		assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
		EventBus.telemetria_pistola_actualizada.emit(aim)
		if modo == GestorSesion.MODO_EXAMEN:
			assert_false(_tutorial.guias.alguna_visible(), "examen: sin guías")
			assert_null(_tutorial.analizador, "ni siquiera se analizan las pasadas")
		else:
			assert_true(_tutorial.guias.distancia.visible, "aprendizaje: anillo de distancia")
			assert_eq(_tutorial.guias.distancia.estado, MonitorEnVivo.OPTIMO, "verde a 12,5 cm")
		assert_null(_tutorial.comprobador, "fuera del tutorial no se comprueba ningún paso")
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
		assert_false(_tutorial.guias.alguna_visible(), "al acabar se apagan")


func test_sin_tutorial_en_la_escena_no_hay_boton() -> void:
	_tutorial.remove_from_group(ControladorTutorial.GRUPO)
	var menu := _nuevo_menu()
	assert_false(menu.preparar_tutorial(), "sin tutorial en la escena no se puede entrar")
	assert_is(menu.pantalla_actual, AsistentePasos)
	assert_false(menu.abrir_tutorial(ALUMNO))
	assert_eq(GestorSesion.modo, GestorSesion.MODO_APRENDIZAJE)
