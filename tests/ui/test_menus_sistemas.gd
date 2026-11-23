extends GutTest
## Menús de los sistemas de pintado con los menús reales (MenuSesion + GestorSesion): elegir
## un sistema en el paso «Pintura» del asistente, la pantalla entre capas (capa elegida y «Dejar secar»),
## pintando (capa, mano y «Dejar secar»), el menú de mano con la capa, la mano y «Dejar secar»
## (con el joystick), la ayuda de cada nivel (Fácil: ventana; Medio: hoja técnica; Difícil y
## examen: nada) y los resultados del sistema (capas, conjunto, errores con su causa y el mapa de
## calor de cada capa). Y el botón «Fichas» (editor), que no sale en examen.

const Conductor := preload("res://tests/ui/conductor_asistente.gd")
const RUTA_HISTORIAL := "user://tests/historial_menus_sistemas.json"
const RUTA_JUGADORES := "user://tests/jugadores_menus_sistemas.json"

var _menu: MenuSesion
var _mapas: Array = []


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.ruta_jugadores = RUTA_JUGADORES
	config.segundos_max_espera_evaluacion = 1000.0
	config.segundos_cuenta_atras = 0.0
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
	_mapas.clear()
	EventBus.mapa_calor_elegido.connect(_al_elegir_mapa)


func after_each() -> void:
	EventBus.mapa_calor_elegido.disconnect(_al_elegir_mapa)


func _al_elegir_mapa(imagen: Image) -> void:
	_mapas.append(imagen)


func _pantalla() -> Control:
	return _menu.pantalla_actual


## Elige en el asistente (con el alerón, que admite Bicapa y Tricapa) y lo pasa a GestorSesion, sin empezar.
func _elegir(nombre: String, sistema_id: String, modo: StringName = GestorSesion.MODO_APRENDIZAJE, dificultad: String = "") -> void:
	assert_true(Conductor.elegir_todo(_menu, nombre, "aleron", sistema_id, PackedStringArray(), modo, dificultad))
	assert_true(_menu.eleccion.aplicar(GestorSesion))


static func _muestra_pintando() -> TelemetriaPistola:
	var t := TelemetriaPistola.new()
	t.gatillo_pulsado = true
	t.apunta_a_pieza = true
	t.caudal_ml_min = 150.0
	return t


## Termina la capa en curso y le entrega una evaluación fabricada (con mapa de calor).
func _terminar_capa_con_nota(nota: float) -> void:
	assert_true(GestorSesion.terminar_sesion())
	var r := ResultadoEvaluacionCompleto.new()
	r.id_sesion = GestorSesion.id_sesion
	r.nota = nota
	r.nota_maxima = 10.0
	r.espesor_medio_um = 17.0
	r.mapa = MapaEspesor.crear(8, 4, Vector2(1.0, 0.5), 1.0)
	r.espesor_seco_um.resize(32)
	r.espesor_seco_um.fill(17.0)
	r.mapa_calor = Image.create(8, 4, false, Image.FORMAT_RGBA8)
	EventBus.evaluacion_lista.emit(r)


func test_elegir_un_sistema_en_el_paso_pintura() -> void:
	_menu.eleccion.preparar_para("Eva Ruiz", {})
	_menu.eleccion.elegir_pieza("aleron")
	Conductor.asistente(_menu).ir_a(_menu.ficha_asistente.indice(MenuSesion.PASO_PINTURA))
	var paso := Conductor.paso(_menu)
	assert_true(paso.botones_sistema.has("bicapa"), "el alerón admite Bicapa")
	assert_true(paso.botones_sistema.has("tricapa"), "y Tricapa")
	assert_true(paso.botones_sistema.has("capa_unica"), "y una sola capa")
	assert_false(paso.botones_sistema.has("aeronautico"), "pero no el sistema completo (le faltan el anclaje y el aparejo)")
	(paso.botones_sistema["bicapa"] as Button).pressed.emit()
	assert_eq(_menu.eleccion.sistema_id, "bicapa")
	assert_true(Conductor.asistente(_menu).boton_aceptar.disabled, "falta el color de la base")
	assert_true(Conductor.elegir_capa(_menu.eleccion, 0))
	assert_true(Conductor.elegir_capa(_menu.eleccion, 1))
	Conductor.empezar(_menu)
	assert_eq(GestorSesion.sistema.id, "bicapa", "al empezar, el sistema elegido")
	# Volver a una sola capa quita el sistema.
	_menu.salir_de_equipo()
	assert_true(Conductor.elegir_todo(_menu, "Eva Ruiz", "aleron", "capa_unica", PackedStringArray(["acabado_poliuretano"])))
	Conductor.empezar(_menu)
	assert_null(GestorSesion.sistema)
	assert_eq(GestorSesion.producto.id, "acabado_poliuretano")


func test_sistema_en_aprendizaje_de_principio_a_fin() -> void:
	_elegir("Eva Ruiz", "bicapa")
	assert_true(GestorSesion.iniciar_sesion())
	var entre := _pantalla() as PantallaEntreCapas
	assert_not_null(entre, "entre capas: elegir la primera")
	assert_eq(entre.botones_capa.size(), 2)
	assert_eq(entre.capa_elegida, 0, "en aprendizaje viene marcada la que toca")
	assert_true(entre.panel_secado.boton_secar.disabled, "pieza limpia: nada que secar")
	assert_string_contains(entre.panel_secado.etiqueta_estado.text, "no hay nada que secar")
	entre.boton_empezar.pressed.emit()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)

	var pintando := _pantalla() as PantallaPintando
	assert_not_null(pintando.etiqueta_capa)
	assert_string_contains(pintando.etiqueta_capa.text, "Capa 1 de 2 · Base bicapa (color) · mano 1 de 2")
	assert_eq(pintando.boton_terminar.text, "TERMINAR CAPA")
	assert_true(pintando.boton_secar.disabled, "sin pintura todavía no hay nada que secar")
	EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())
	assert_false(pintando.boton_secar.disabled)
	pintando.boton_secar.toggled.emit(true)
	assert_true(pintando.panel_secado.is_visible_in_tree(), "«Dejar secar» sale en el panel")
	var panel := pintando.panel_secado
	var tiempos := GestorSesion.tiempos_secado()
	assert_eq(panel.botones_tiempo.size(), tiempos.size(), "un botón por tiempo de data/secado/")
	assert_eq(panel.botones_tiempo[0].text, "5 MIN")
	assert_eq(panel.botones_tiempo[tiempos.size() - 1].text, "7 DÍAS")
	assert_string_contains(panel.etiqueta_ayuda.text, "Recomendado: deja secar al menos 5 min (entre manos", "Fácil: la ventana")
	assert_false(panel.boton_hoja.visible, "en Fácil no hace falta la hoja")
	assert_true(panel.boton_secar.disabled, "hay que elegir un tiempo")
	# Menú de mano: la capa, la mano y «Dejar secar» con el joystick.
	var mano := MenuMano.new()
	add_child_autofree(mano)
	mano.refrescar()
	assert_true(mano.filas_disponibles().has(MenuMano.FILA_SECADO))
	assert_true(mano.filas_disponibles().has(MenuMano.FILA_SECAR))
	assert_string_contains(mano.etiqueta_capa.text, "CAPA 1 DE 2")
	assert_eq(mano.etiqueta_tiempo_secado.text, "5 min")
	mano.seleccion = MenuMano.FILA_SECADO
	mano.ajustar_seleccion(1)
	assert_eq(mano.etiqueta_tiempo_secado.text, "10 min", "derecha: el tiempo siguiente de la lista")
	mano.ajustar_seleccion(-1)
	mano.seleccion = MenuMano.FILA_SECAR
	mano.ajustar_seleccion(1)
	assert_true(GestorSesion.practica_sistema.mano_terminada(), "dejado secar 5 min desde el menú de mano")
	# Segunda mano a los 5 min: el oreo de la base es 5 min: bien.
	EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())
	assert_string_contains(mano.etiqueta_capa.text, "MANO 2 DE 2")
	assert_eq(GestorSesion.practica_sistema.errores, [] as Array[Dictionary])
	_terminar_capa_con_nota(8.0)

	entre = _pantalla() as PantallaEntreCapas
	assert_not_null(entre, "capa evaluada: a elegir la siguiente")
	assert_eq(entre.botones_capa.size(), 1)
	assert_string_contains(entre.panel_secado.etiqueta_ayuda.text, "al menos 15 min (antes de pintar encima de «Base bicapa (color)»)")
	# Se deja secar 10 min: menos de lo que pide la base (15 min).
	entre.panel_secado.elegir(1)
	assert_eq(entre.panel_secado.boton_secar.text, "DEJAR SECAR 10 MIN")
	assert_true(entre.panel_secado.confirmar())
	assert_string_contains(entre.panel_secado.etiqueta_estado.text, "llevas 10 min")
	entre.boton_empezar.pressed.emit()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())
	_terminar_capa_con_nota(6.0)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_EVALUANDO, "se evalúa el sistema")
	var practica := GestorSesion.practica_sistema
	var r := EvaluadorSistema.evaluar(practica, GestorSesion._contexto_sistema())
	EventBus.evaluacion_sistema_lista.emit(r)

	var resultados := _pantalla() as PantallaResultadosSistema
	assert_not_null(resultados)
	assert_eq(resultados.nota.text, FormatoUI.decimal(r.nota, 1))
	assert_eq(resultados.botones_ver.size(), 3, "dos capas y el conjunto")
	assert_eq(resultados.lineas_errores.size(), 2, "la base secada de menos y el barniz con una sola mano")
	assert_string_contains(resultados.lineas_errores[0], "Aviso:", "en Fácil solo avisa")
	assert_string_contains(resultados.lineas_errores[0], "dejaste secar 10 min; la ficha de «Base bicapa (color)» pide al menos 15 min")
	assert_string_contains(resultados.lineas_errores[0], "disolvente atrapado")
	assert_string_contains(resultados.lineas_errores[1], "Terminaste «Barniz 2K» con 1 mano de 2")
	(resultados.botones_ver[0] as Button).pressed.emit()
	assert_eq(_mapas[_mapas.size() - 1], r.mapa_calor_de(0), "el mapa de calor de la capa 1 sobre la pieza")
	assert_eq(GestorSesion.vista_pieza, GestorSesion.VISTA_ESPESOR)
	resultados.boton_acabado.pressed.emit()
	assert_eq(GestorSesion.vista_pieza, GestorSesion.VISTA_ACABADO)
	resultados.boton_espesor.pressed.emit()
	assert_eq(_mapas[_mapas.size() - 1], r.mapa_calor, "el del conjunto")
	resultados.boton_repetir.pressed.emit()
	assert_is(_pantalla(), PantallaEntreCapas, "repetir el sistema")


func test_en_examen_no_hay_pistas_ni_ayuda_al_dejar_secar() -> void:
	_elegir("Eva Ruiz", "capa_unica", GestorSesion.MODO_EXAMEN, "facil")
	# El sistema de 2 capas (imprimación + esmalte) no sale en el asistente, pero el motor lo sigue admitiendo.
	assert_true(GestorSesion.seleccionar_sistema("monocapa"))
	assert_false(_menu.boton_editor.visible, "en examen no se ve el botón «Fichas»")
	assert_true(GestorSesion.iniciar_sesion())
	var entre := _pantalla() as PantallaEntreCapas
	assert_eq(entre.capa_elegida, -1, "en examen no se marca la que toca")
	assert_true(entre.boton_empezar.disabled)
	entre.elegir(0)
	entre.boton_empezar.pressed.emit()
	EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())
	_terminar_capa_con_nota(7.0)
	entre = _pantalla() as PantallaEntreCapas
	assert_true(GestorSesion.puede_dejar_secar(), "en examen también se deja secar (con la lista)")
	assert_false(entre.panel_secado.botones_tiempo[0].disabled)
	assert_false(entre.panel_secado.etiqueta_ayuda.visible, "examen (aunque sea Fácil): sin ventana recomendada")
	assert_false(entre.panel_secado.boton_hoja.visible, "ni hoja técnica")
	# Atrás pide confirmación y la segunda vez abandona.
	entre.atras()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_ENTRE_CAPAS)
	entre.atras()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU)
	assert_false(GestorSesion.sistema_en_marcha())


func test_en_medio_la_hoja_tecnica_sin_la_respuesta() -> void:
	_elegir("Eva Ruiz", "capa_unica", GestorSesion.MODO_APRENDIZAJE, "medio")
	# El sistema de 2 capas (imprimación + esmalte) no sale en el asistente, pero el motor lo sigue admitiendo.
	assert_true(GestorSesion.seleccionar_sistema("monocapa"))
	assert_true(GestorSesion.iniciar_sesion())
	var entre := _pantalla() as PantallaEntreCapas
	entre.boton_empezar.pressed.emit()
	EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())
	_terminar_capa_con_nota(7.0)
	entre = _pantalla() as PantallaEntreCapas
	var panel := entre.panel_secado
	assert_false(panel.etiqueta_ayuda.visible, "no se le dice qué elegir")
	assert_true(panel.boton_hoja.visible, "puede abrir la hoja técnica")
	assert_false(panel.etiqueta_hoja.visible)
	panel.boton_hoja.toggled.emit(true)
	assert_true(panel.etiqueta_hoja.visible)
	assert_string_contains(panel.etiqueta_hoja.text, "Repintado: 5 h mínimo, 48 h máximo")
	assert_string_contains(panel.etiqueta_hoja.text, "Espesor seco: 15–23 µm")
	# En Difícil, nada.
	GestorSesion.volver_al_menu()
	assert_true(GestorSesion.seleccionar_sistema("monocapa"))
	GestorSesion.establecer_dificultad("dificil")
	assert_true(GestorSesion.iniciar_sesion())
	entre = _pantalla() as PantallaEntreCapas
	entre.boton_empezar.pressed.emit()
	EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())
	_terminar_capa_con_nota(7.0)
	entre = _pantalla() as PantallaEntreCapas
	assert_false(entre.panel_secado.boton_hoja.visible)
	assert_false(entre.panel_secado.etiqueta_ayuda.visible)


func test_boton_fichas_abre_el_editor_fuera_de_examen() -> void:
	assert_true(Conductor.elegir_todo(_menu, "Eva Ruiz", "aleron"))
	assert_true(_menu.boton_editor.visible)
	_menu.boton_editor.pressed.emit()
	assert_is(_pantalla(), PantallaEditorFichas)
	assert_false((_pantalla() as PantallaEditorFichas).escritura_libre, "en las gafas, con − / +")
	(_pantalla() as PantallaEditorFichas).boton_atras.pressed.emit()
	assert_is(_pantalla(), AsistentePasos, "Atrás vuelve donde estaba")
	assert_eq(Conductor.asistente(_menu).id_actual(), MenuSesion.PASO_RESUMEN)
