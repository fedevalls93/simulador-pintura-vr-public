extends GutTest
## Portada y navegación (portada/): datos, opciones del menú, ajustes del jugador
## compartidos con el menú de pausa, la portada en marcha (entrada, título y menú) y la
## escena de arranque yendo a cada destino y volviendo, sin fundidos para ir rápido.

const ESCENA_ARRANQUE := preload("res://portada/arranque.tscn")
const ESCENA_PORTADA := preload("res://portada/portada.tscn")
const PruebaXR := preload("res://tests/xr/test_ciclo_sesion_xr.gd")
const RUTA_HISTORIAL := "user://tests/historial_portada.json"
const CARPETA_RECUPERACION := "user://tests/recuperacion_portada"
const RUTA_AJUSTES := "user://tests/ajustes_jugador_prueba.cfg"
const O := preload("res://portada/menu/opciones_menu.gd")

var _configuracion: ConfiguracionPortada


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	_configuracion = ConfiguracionPortada.por_defecto().duplicate() as ConfiguracionPortada
	_configuracion.duracion_fundido_s = 0.0
	_configuracion.duracion_transicion_menu_s = 0.0
	_configuracion.sonido_propio = false


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	AjustesJugador.establecer_compartidos(null)
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_AJUSTES)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	AjustesJugador.establecer_compartidos(AjustesJugador.new(ConfiguracionJugador.por_defecto(), ""))


func after_each() -> void:
	if GestorSesion.practica_en_marcha():
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)


# --- Datos y lógica ------------------------------------------------------------------------

func test_datos_correctos_y_escena_de_arranque() -> void:
	assert_eq(ConfiguracionPortada.por_defecto().validar(), PackedStringArray())
	assert_eq(ConfiguracionJugador.por_defecto().validar(), PackedStringArray())
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://portada/arranque.tscn",
			"la portada es la escena de arranque")


func test_tutorial_y_repetir_sesiones_ya_estan_disponibles() -> void:
	var opciones := O.lista(_configuracion, false)
	var estados := {}
	for opcion: Dictionary in opciones:
		estados[opcion["id"]] = opcion["estado"]
	assert_eq(estados[O.TUTORIAL], O.ESTADO_DISPONIBLE)
	assert_eq(estados[O.REPETICION], O.ESTADO_DISPONIBLE)
	assert_eq(estados[O.PRACTICA], O.ESTADO_DISPONIBLE)
	assert_eq(estados[O.PROFESOR], O.ESTADO_SOLO_PC, "sin ventanas (gafas o headless) no hay panel del profesor")


func test_ajustes_del_jugador_se_guardan_en_un_solo_fichero() -> void:
	DirAccess.remove_absolute(RUTA_AJUSTES)
	var config := ConfiguracionJugador.por_defecto()
	var ajustes := AjustesJugador.cargar(config, RUTA_AJUSTES)
	ajustes.establecer_mano(AjustesJugador.MANO_IZQUIERDA)
	ajustes.establecer_estatura(1.85)
	ajustes.establecer_volumen(0.3)
	var leidos := AjustesJugador.cargar(config, RUTA_AJUSTES)
	assert_eq(leidos.mano_dominante, AjustesJugador.MANO_IZQUIERDA)
	assert_almost_eq(leidos.estatura_m, 1.85, 0.001)
	assert_almost_eq(leidos.volumen, 0.3, 0.001)
	ajustes.establecer_estatura(5.0)
	assert_almost_eq(ajustes.estatura_m, config.estatura_max_m, 0.001, "dentro del rango")
	assert_false(ajustes.establecer_mano(&"pie"))
	ajustes.restablecer()
	AudioServer.set_bus_volume_db(0, 0.0)
	AudioServer.set_bus_mute(0, false)


func test_altura_de_la_pieza_segun_la_estatura() -> void:
	var config := ConfiguracionJugador.por_defecto()
	var ajustes := AjustesJugador.new(config, "")
	ajustes.establecer_estatura(config.estatura_referencia_m)
	assert_almost_eq(ajustes.altura_pieza_para(1.2), 1.2, 0.0001)
	ajustes.establecer_estatura(config.estatura_referencia_m + 0.2)
	assert_almost_eq(ajustes.altura_pieza_para(1.2), 1.2 + 0.2 * config.factor_altura_pieza, 0.0001)


func test_compartidos_es_siempre_la_misma_instancia() -> void:
	assert_eq(AjustesJugador.compartidos(), AjustesJugador.compartidos())


# --- La portada en marcha --------------------------------------------------------------------

func test_la_portada_pasa_de_la_entrada_al_menu() -> void:
	var portada := ESCENA_PORTADA.instantiate() as Portada
	portada.configurar(_configuracion, AjustesJugador.compartidos())
	add_child_autofree(portada)
	await wait_physics_frames(2)
	assert_eq(portada.fase, Portada.FASE_INTRO)
	assert_false(portada.panel.visible, "el menú aún no se ve")
	var total := _configuracion.segundos_antes_del_titulo + _configuracion.duracion_titulo_s \
			+ _configuracion.segundos_titulo_antes_del_menu
	for k in ceili(total / 0.1) + 2:
		portada.avanzar(0.1)
	assert_eq(portada.fase, Portada.FASE_MENU)
	assert_true(portada.panel.visible)
	assert_almost_eq(portada.titulo.progreso, 1.0, 0.001, "el título se ha pintado entero")


## El panel del menú principal va anclado a una pared de la cabina, como todos los paneles de menú: lleva
## el componente de anclaje (RegistroPaneles), está acoplado en su sitio de la pared, y sin gafas la
## cámara se queda mirando el panel con el menú a la vista.
func test_el_panel_de_la_portada_esta_anclado_a_la_pared_y_la_camara_lo_ve() -> void:
	# En una ventana de 1280 × 720, como las del PC.
	var vista := SubViewport.new()
	vista.size = Vector2i(1280, 720)
	vista.own_world_3d = true
	add_child_autofree(vista)
	var portada := ESCENA_PORTADA.instantiate() as Portada
	portada.configurar(_configuracion, AjustesJugador.compartidos())
	vista.add_child(portada)
	await wait_physics_frames(2)
	assert_not_null(portada.panel.anclaje, "lleva el componente")
	assert_eq(portada.panel.anclaje.id, RegistroPaneles.PORTADA)
	assert_true(portada.panel.anclaje.acoplado, "nace acoplado")
	assert_eq(RegistroPaneles.sin_componente(get_tree()), [], "ningún panel de la portada sin componente")
	var esperado := portada.panel.anclaje.transformacion_acoplada()
	assert_true(portada.panel.global_transform.origin.is_equal_approx(esperado.origin), "en su sitio de la pared")
	assert_gt(portada.panel.global_transform.basis.get_scale().x, 1.5, "y grande")
	# Con el menú a la vista, la cámara de escritorio lo tiene dentro de la imagen.
	portada.saltar_intro()
	for k in 40:
		portada.avanzar(0.1)
	var camara := portada.rig.camara_escritorio
	camara.aplicar()
	var puntos := CalculoAnclaje.puntos_del_panel(portada.panel.global_transform, portada.panel.tamano_m)
	for punto in puntos:
		assert_true(camara.is_position_in_frustum(punto), "el panel entero se ve desde la cámara del menú (%s)" % punto)


func test_saltar_la_entrada_con_un_clic() -> void:
	var portada := ESCENA_PORTADA.instantiate() as Portada
	portada.configurar(_configuracion, AjustesJugador.compartidos())
	add_child_autofree(portada)
	await wait_physics_frames(1)
	portada.saltar_intro()
	assert_eq(portada.fase, Portada.FASE_MENU)


func test_rig_de_la_portada_en_android_no_pasa_a_escritorio() -> void:
	var portada := ESCENA_PORTADA.instantiate() as Portada
	portada.configurar(_configuracion, AjustesJugador.compartidos())
	add_child_autofree(portada)
	await wait_physics_frames(1)
	var xr := PruebaXR.OpenXRFalso.new()
	xr.estado = CicloSesionXR.FOCUSED
	portada.rig.es_android = true
	portada.rig.usar_interfaz_xr(xr)
	assert_true(portada.rig.modo_vr)
	xr.quitarse_gafas()
	assert_true(portada.rig.modo_vr, "sigue en VR esperando la sesión")
	xr.ponerse_gafas()
	assert_true(portada.rig.ciclo_sesion.en_uso)
	portada.rig.es_android = false
	xr.quitarse_gafas()
	assert_false(portada.rig.modo_vr, "en el PC pasa al ratón")
	xr.ponerse_gafas()
	assert_true(portada.rig.modo_vr, "y vuelve a VR")


# --- Navegación (escena de arranque) ---------------------------------------------------------

func _arranque() -> Arranque:
	var arranque := ESCENA_ARRANQUE.instantiate() as Arranque
	arranque.configuracion = _configuracion
	arranque.ajustes = AjustesJugador.compartidos()
	add_child_autofree(arranque)
	await wait_physics_frames(2)
	return arranque


func _menu_practica(arranque: Arranque) -> MenuSesion:
	return (arranque.escena_actual.get("interfaz") as InterfazSesion).menu


func test_practica_y_vuelta_a_la_portada() -> void:
	var arranque := await _arranque()
	assert_true(arranque.escena_actual is Portada)
	assert_true(await arranque.ir_a(O.PRACTICA))
	assert_eq(arranque.destino, O.PRACTICA)
	var menu := _menu_practica(arranque)
	assert_true(menu.pantalla_actual is AsistentePasos, "el asistente de la práctica")
	assert_true(MenuSesion.hay_portada())
	assert_true((menu.pantalla_actual as AsistentePasos).boton_salir.visible, "botón para volver a la portada (con confirmación)")
	var interfaz := arranque.escena_actual.get("interfaz") as InterfazSesion
	interfaz.abrir_pausa()
	interfaz.menu_pausa.refrescar()
	assert_true((interfaz.menu_pausa.botones[MenuPausa.OPCION_PORTADA] as Button).visible,
			"la pausa ofrece volver a la portada")
	interfaz.menu_pausa.elegir(MenuPausa.OPCION_PORTADA)
	interfaz.menu_pausa.confirmar()
	await wait_physics_frames(3)
	assert_true(arranque.escena_actual is Portada, "ha vuelto a la portada")
	assert_false(GestorSesion.en_pausa(), "sin pausas colgadas")


func test_tutorial_pide_el_nombre_y_entra() -> void:
	var arranque := await _arranque()
	assert_true(await arranque.ir_a(O.TUTORIAL))
	var menu := _menu_practica(arranque)
	assert_true(menu.destino_tutorial)
	var alumno := menu.pantalla_actual as PantallaAlumno
	assert_not_null(alumno)
	assert_eq(alumno.boton_siguiente.text, "EMPEZAR TUTORIAL")
	alumno.campo.text = "Nuria Prueba"
	alumno.campo.text_changed.emit(alumno.campo.text)
	alumno.boton_siguiente.pressed.emit()
	assert_eq(GestorSesion.modo, GestorSesion.MODO_TUTORIAL, "dentro del tutorial")
	assert_eq(GestorSesion.alumno, "Nuria Prueba")
	EventBus.menu_principal_pedido.emit()
	await wait_physics_frames(3)
	assert_true(arranque.escena_actual is Portada)
	assert_eq(GestorSesion.modo, GestorSesion.MODO_APRENDIZAJE, "al salir no se queda en modo tutorial")


func test_repetir_sesiones_ensena_la_lista() -> void:
	var arranque := await _arranque()
	assert_true(await arranque.ir_a(O.REPETICION))
	var menu := _menu_practica(arranque)
	var pantalla := menu.pantalla_actual as PantallaRepeticiones
	assert_not_null(pantalla, "lista de prácticas grabadas")
	assert_false(menu.pantalla_actual is AsistentePasos, "sin los pasos de la práctica")
	pantalla.boton_volver.pressed.emit()
	assert_true(menu.pantalla_actual is AsistentePasos, "Ir a la práctica")


func test_practica_rapida_empieza_sola() -> void:
	var arranque := await _arranque()
	assert_true(await arranque.ir_a(O.PRACTICA_RAPIDA))
	assert_eq(GestorSesion.alumno, _configuracion.alumno_practica_rapida)
	assert_true(GestorSesion.practica_en_marcha())
	assert_eq(GestorSesion.pieza.id, _configuracion.pieza_practica_rapida)


func test_la_mano_dominante_llega_a_la_practica() -> void:
	AjustesJugador.compartidos().establecer_mano(AjustesJugador.MANO_IZQUIERDA)
	var arranque := await _arranque()
	assert_true(await arranque.ir_a(O.PRACTICA))
	var rig := arranque.escena_actual.get("rig") as RigAlumno
	assert_eq(rig.obtener_mano_pistola(), "izquierda")


func test_lista_de_repeticiones_solo_con_grabacion() -> void:
	var carpeta := "user://tests/repeticiones_portada"
	DirAccess.make_dir_recursive_absolute(carpeta)
	var informe := carpeta.path_join("intento_001.json")
	var grabacion := GrabacionRepeticion.ruta_junto_a_informe(informe)
	var f := FileAccess.open(grabacion, FileAccess.WRITE)
	f.store_string("x")
	f.close()
	var historial: Array[Dictionary] = [
		{"alumno": "A", "informe": informe},
		{"alumno": "B", "informe": carpeta.path_join("sin_grabacion.json")},
		{"alumno": "C"},
	]
	var lista := PantallaRepeticiones.intentos_con_grabacion(historial)
	assert_eq(lista.size(), 1)
	assert_eq(str(lista[0]["intento"]["alumno"]), "A")
	DirAccess.remove_absolute(grabacion)
