extends GutTest
## Menú de pausa, menú de mano, ayudas visuales y paneles que se cogen, en la escena
## principal de verdad (core/principal.tscn). En modo escritorio con las teclas de
## data/controles/ y, para quitarse y ponerse las gafas, con una interfaz OpenXR
## simulada (la de tests/xr/test_ciclo_sesion_xr.gd).

const ESCENA := preload("res://core/principal.tscn")
const PruebaXR := preload("res://tests/xr/test_ciclo_sesion_xr.gd")
const RUTA_HISTORIAL := "user://tests/historial_menus_flotantes.json"
const CARPETA_RECUPERACION := "user://tests/recuperacion_menus_flotantes"

var _vista: SubViewport
var _principal: Node3D
var _ajustes_pintura: AjustesPintura
var _resolucion_cpu := 0


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	_ajustes_pintura = AjustesPintura.por_defecto()
	_resolucion_cpu = _ajustes_pintura.resolucion_maxima_cpu
	_ajustes_pintura.resolucion_maxima_cpu = 32


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	_ajustes_pintura = null
	AjustesJugador.establecer_compartidos(null)
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	# Ajustes del jugador sin fichero: los tests no tocan los del equipo.
	AjustesJugador.establecer_compartidos(AjustesJugador.new(ConfiguracionJugador.por_defecto(), ""))
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(2)


func after_each() -> void:
	if GestorSesion.practica_en_marcha():
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)


func _rig() -> RigAlumno:
	return _principal.get("rig")


func _pistola() -> Pistola:
	return _principal.get("pistola")


func _interfaz() -> InterfazSesion:
	return _principal.get("interfaz")


func _pausa() -> MenuPausa:
	return _interfaz().menu_pausa


func _mano() -> MenuMano:
	return _interfaz().menu_mano


func _tecla(codigo: Key, pulsada: bool = true) -> void:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.physical_keycode = codigo
	evento.pressed = pulsada
	_vista.push_input(evento)


func _empezar(modo: StringName = GestorSesion.MODO_APRENDIZAJE, pieza: String = "panel_plano") -> void:
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza(pieza))
	GestorSesion.establecer_modo(modo)
	assert_true(GestorSesion.iniciar_sesion())
	await wait_physics_frames(2)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)


# --- Menú de pausa ---------------------------------------------------------------------

func test_esc_abre_y_cierra_la_pausa_y_el_reloj_se_para() -> void:
	await _empezar()
	_tecla(KEY_ESCAPE)
	assert_true(_interfaz().pausa_abierta())
	assert_true(_interfaz().panel_pausa.visible)
	assert_true(GestorSesion.en_pausa())
	assert_true(_pistola().esta_bloqueada(), "en pausa la pistola no pinta")
	var tiempo := GestorSesion.tiempo_pintando_s
	await wait_physics_frames(20)
	assert_eq(GestorSesion.tiempo_pintando_s, tiempo, "el reloj de la práctica no corre")
	assert_true(_interfaz().panel_pausa.anclaje.acoplado, "el menú aparece acoplado a su pared, a la vista del alumno")
	assert_true(_interfaz().panel_pausa.anclaje.pared_a_la_vista())
	_tecla(KEY_ESCAPE)
	assert_false(_interfaz().pausa_abierta())
	assert_false(GestorSesion.en_pausa())


func test_continuar_no_pinta_hasta_soltar_el_gatillo() -> void:
	await _empezar()
	var escritorio := _rig().get_node("Escritorio") as ControlEscritorio
	_interfaz().abrir_pausa()
	# Se pulsa Continuar con el gatillo apretado (el clic del menú).
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	escritorio._unhandled_input(clic)
	escritorio._physics_process(1.0)
	_pausa().elegir(MenuPausa.OPCION_CONTINUAR)
	assert_false(GestorSesion.en_pausa())
	assert_eq(_pistola().procesar_muestra(0.01).apertura_gatillo, 0.0, "con el gatillo aún apretado no pinta")
	clic.pressed = false
	escritorio._unhandled_input(clic)
	escritorio._physics_process(1.0)
	_pistola().procesar_muestra(0.01)
	clic.pressed = true
	escritorio._unhandled_input(clic)
	escritorio._physics_process(1.0)
	assert_gt(_pistola().procesar_muestra(0.01).apertura_gatillo, 0.9, "tras soltarlo, pinta")


func test_examen_el_tiempo_en_pausa_no_cuenta() -> void:
	await _empezar(GestorSesion.MODO_EXAMEN)
	await wait_physics_frames(10)
	var tiempo := GestorSesion.tiempo_pintando_s
	var reloj_pistola := _pistola().obtener_ultima_telemetria().tiempo_s
	_interfaz().abrir_pausa()
	assert_string_contains(_pausa().etiqueta_reloj.text, "examen")
	await wait_physics_frames(45)
	assert_eq(GestorSesion.tiempo_pintando_s, tiempo)
	_interfaz().cerrar_pausa()
	await wait_physics_frames(2)
	assert_lt(_pistola().obtener_ultima_telemetria().tiempo_s - reloj_pistola, 0.2,
			"la telemetría (y la evaluación) no ven el medio segundo de pausa")


func test_opciones_segun_la_fase() -> void:
	_interfaz().abrir_pausa()
	assert_true((_pausa().botones[MenuPausa.OPCION_REINICIAR] as Button).disabled, "en el menú no hay intento")
	assert_true((_pausa().botones[MenuPausa.OPCION_TERMINAR] as Button).disabled)
	assert_false((_pausa().botones[MenuPausa.OPCION_PORTADA] as Button).visible, "sin portada no sale")
	_interfaz().cerrar_pausa()
	await _empezar()
	_interfaz().abrir_pausa()
	for opcion in [MenuPausa.OPCION_CONTINUAR, MenuPausa.OPCION_REINICIAR, MenuPausa.OPCION_CAMBIAR_PIEZA,
			MenuPausa.OPCION_AJUSTES, MenuPausa.OPCION_TERMINAR]:
		assert_false((_pausa().botones[opcion] as Button).disabled, str(opcion))


func test_reiniciar_pieza_pide_confirmacion_y_empieza_otro_intento() -> void:
	await _empezar()
	var id_anterior := GestorSesion.id_sesion
	var intentos := GestorSesion.historial.size()
	_interfaz().abrir_pausa()
	_pausa().elegir(MenuPausa.OPCION_REINICIAR)
	assert_eq(_pausa().pantalla, MenuPausa.PANTALLA_CONFIRMAR)
	assert_eq(GestorSesion.id_sesion, id_anterior, "sin confirmar no pasa nada")
	_pausa().confirmar()
	assert_false(_interfaz().pausa_abierta())
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	assert_ne(GestorSesion.id_sesion, id_anterior, "otro intento")
	assert_eq(GestorSesion.historial.size(), intentos + 1)
	assert_eq(str(GestorSesion.historial[-1]["estado"]), "cancelado")


func test_cambiar_de_pieza_vuelve_al_paso_de_la_pieza() -> void:
	await _empezar()
	_interfaz().abrir_pausa()
	_pausa().elegir(MenuPausa.OPCION_CAMBIAR_PIEZA)
	_pausa().confirmar()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU)
	var asistente := _interfaz().menu.pantalla_actual as AsistentePasos
	assert_not_null(asistente)
	assert_eq(asistente.id_actual(), MenuSesion.PASO_PIEZA)
	assert_false(GestorSesion.en_pausa())


func test_terminar_practica_evalua() -> void:
	await _empezar()
	_interfaz().abrir_pausa()
	_pausa().elegir(MenuPausa.OPCION_TERMINAR)
	_pausa().cancelar_confirmacion()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO, "cancelar no termina")
	_pausa().elegir(MenuPausa.OPCION_TERMINAR)
	_pausa().confirmar()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_EVALUANDO)
	assert_false(_interfaz().pausa_abierta())


func test_ajustes_de_la_pausa_son_los_compartidos_y_se_aplican() -> void:
	_interfaz().abrir_pausa()
	_pausa().elegir(MenuPausa.OPCION_AJUSTES)
	assert_eq(_pausa().pantalla, MenuPausa.PANTALLA_AJUSTES)
	var panel := _pausa().panel_ajustes
	assert_eq(panel.ajustes, AjustesJugador.compartidos(), "un solo sitio para los ajustes")
	panel.boton_mano_izquierda.pressed.emit()
	assert_eq(AjustesJugador.compartidos().mano_dominante, AjustesJugador.MANO_IZQUIERDA)
	assert_eq(_rig().obtener_mano_pistola(), "izquierda", "la pistola cambia de mano")
	var volumen := AjustesJugador.compartidos().volumen
	panel.boton_volumen_menos.pressed.emit()
	assert_almost_eq(AjustesJugador.compartidos().volumen, volumen - 0.1, 0.001)
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	var altura := GestorSesion.altura_soporte_m
	panel.boton_estatura_mas.pressed.emit()
	assert_gt(GestorSesion.altura_soporte_m, altura, "más estatura, pieza más alta")


func test_si_la_escena_se_va_en_pausa_no_deja_la_pausa_puesta() -> void:
	await _empezar()
	_interfaz().abrir_pausa()
	_principal.get_parent().remove_child(_principal)
	_principal.free()
	_principal = null
	assert_false(GestorSesion.en_pausa(), "el siguiente intento no empezaría en pausa")


# --- Quitarse y ponerse las gafas (OpenXR simulado) --------------------------------------

func test_al_quitarse_las_gafas_se_abre_la_pausa_y_al_volver_sigue_con_continuar() -> void:
	var xr := PruebaXR.OpenXRFalso.new()
	xr.estado = CicloSesionXR.FOCUSED
	_rig().es_android = true
	_rig().usar_interfaz_xr(xr)
	await wait_physics_frames(1)
	assert_true(_rig().es_vr())
	await _empezar()
	xr.quitarse_gafas()
	_rig()._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(_interfaz().pausa_abierta(), "el menú de pausa se abre solo")
	assert_string_contains(_pausa().etiqueta_motivo.text, "gafas")
	assert_true(GestorSesion.en_pausa())
	# Al volver: primero Android y después la sesión, como en la Pico.
	_rig()._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	xr.ponerse_gafas()
	await wait_physics_frames(2)
	assert_true(_rig().gafas_en_uso())
	assert_true(_interfaz().pausa_abierta(), "el menú espera a Continuar")
	assert_true(GestorSesion.en_pausa())
	_pausa().elegir(MenuPausa.OPCION_CONTINUAR)
	assert_false(GestorSesion.en_pausa(), "y sigue: no queda ninguna pausa colgada")


func test_mando_sin_senal_mientras_se_quitan_las_gafas_no_cuelga() -> void:
	var xr := PruebaXR.OpenXRFalso.new()
	xr.estado = CicloSesionXR.FOCUSED
	_rig().es_android = true
	_rig().usar_interfaz_xr(xr)
	await _empezar()
	# El mando se da por perdido justo antes de perder el foco (lo que colgaba antes).
	(_rig()._vigilantes_mando[RigAlumno.MANO_DERECHA] as VigilanteDispositivo).actualizar(false, 10.0)
	_rig().mando_disponible_cambiado.emit("derecha", false)
	xr.quitarse_gafas()
	xr.ponerse_gafas()
	_pausa().elegir(MenuPausa.OPCION_CONTINUAR)
	assert_false(GestorSesion.en_pausa(), "motivos: %s" % GestorSesion.motivo_pausa())


# --- Menú de mano --------------------------------------------------------------------------

func test_tab_abre_el_menu_de_mano_en_la_vista() -> void:
	var asistente := _interfaz().menu.pantalla_actual as AsistentePasos
	assert_not_null(asistente, "en el asistente de la práctica")
	# Con el teclado del nombre a la vista (el campo de texto se queda el foco).
	asistente.paso_actual.call(&"mostrar", &"teclado")
	_tecla(KEY_TAB)
	assert_true(_interfaz().menu_mano_abierto())
	var camara := _rig().obtener_camara()
	assert_almost_eq(_interfaz().panel_mano.global_position.distance_to(camara.global_position), 0.47, 0.1)
	_tecla(KEY_TAB)
	assert_false(_interfaz().menu_mano_abierto())


func test_pomos_del_menu_de_mano_con_efecto_en_la_pintura() -> void:
	await _empezar()
	_interfaz().abrir_menu_mano()
	var superficie := _principal.get("puesto").obtener_pieza().obtener_malla().get_node("SuperficiePintable") as SuperficiePintable
	var presion := _pistola().obtener_presion_bar()
	(_mano().botones_fila[MenuMano.FILA_PRESION][1] as Button).pressed.emit()
	assert_almost_eq(_pistola().obtener_presion_bar(), presion + 0.1, 0.001)
	assert_almost_eq(superficie.presion_aire_bar(), presion + 0.1, 0.001, "paint/ aplica la presión")
	assert_string_contains(_mano().etiqueta_presion.text, FormatoUI.decimal(presion + 0.1, 1))
	var caudal := _pistola().obtener_regulacion_caudal()
	(_mano().botones_fila[MenuMano.FILA_CAUDAL][0] as Button).pressed.emit()
	assert_lt(_pistola().obtener_regulacion_caudal(), caudal)
	var abanico := _pistola().obtener_regulacion_abanico()
	(_mano().botones_fila[MenuMano.FILA_ABANICO][0] as Button).pressed.emit()
	assert_lt(_pistola().obtener_regulacion_abanico(), abanico)


func test_joystick_recorre_y_ajusta_el_menu_de_mano() -> void:
	_interfaz().abrir_menu_mano()
	assert_eq(_mano().seleccion, MenuMano.FILA_PRESION)
	_interfaz().desplazar(0, -1)
	assert_eq(_mano().seleccion, MenuMano.FILA_CAUDAL, "abajo: siguiente fila")
	var caudal := _pistola().obtener_regulacion_caudal()
	_interfaz().desplazar(-1, 0)
	assert_lt(_pistola().obtener_regulacion_caudal(), caudal, "izquierda: menos caudal")
	_interfaz().desplazar(0, 1)
	assert_eq(_mano().seleccion, MenuMano.FILA_PRESION)


func test_en_examen_solo_presion_caudal_y_abanico() -> void:
	await _empezar(GestorSesion.MODO_EXAMEN)
	_interfaz().abrir_menu_mano()
	# Pintando, además, «Dejar secar» (es parte del trabajo, no una ayuda; sin ayuda del nivel en examen).
	var esperadas: Array[StringName] = [MenuMano.FILA_SECADO, MenuMano.FILA_SECAR]
	esperadas.append_array(MenuMano.FILAS_EXAMEN)
	assert_eq(_mano().filas_disponibles(), esperadas)
	assert_false(_mano().boton_hoja.visible, "en examen, sin hoja técnica")
	assert_false(_mano().columna_derecha.visible, "ni lectura, ni color, ni ayudas, ni pausa")
	for k in 10:
		_interfaz().desplazar(0, -1)
	assert_eq(_mano().seleccion, MenuMano.FILA_ABANICO, "no se puede bajar más allá de los pomos")
	_tecla(KEY_C)
	assert_false(_pistola().mostrar_cono, "ni con la tecla de ayudas")


func test_color_solo_entre_piezas() -> void:
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	_interfaz().abrir_menu_mano()
	var indices := GestorSesion.paleta.indices_para(GestorSesion.producto)
	assert_gt(indices.size(), 0)
	var k := indices[0]
	(_mano().botones_color[k] as Button).pressed.emit()
	assert_eq(GestorSesion.color_indice, k)
	var producto_sesion := [null]
	var al_iniciar := func(_i: String, _p: FichaPieza, producto: FichaProducto, _g: FichaPistola) -> void:
		producto_sesion[0] = producto
	EventBus.sesion_iniciada.connect(al_iniciar)
	await _empezar()
	EventBus.sesion_iniciada.disconnect(al_iniciar)
	assert_eq((producto_sesion[0] as FichaProducto).color, GestorSesion.paleta.colores[k], "se pinta con ese color")
	assert_eq(Fichas.producto(GestorSesion.producto.id).color, GestorSesion.producto.color, "la ficha de data/ no cambia")
	assert_false(GestorSesion.establecer_color(-1), "a mitad de capa no se cambia")
	assert_true((_mano().botones_color[k] as Button).disabled)


func test_ayudas_visuales_con_la_y_solo_en_aprendizaje() -> void:
	await _empezar()
	assert_true(_pistola().mostrar_cono)
	_rig().accion_pedida.emit(MapaControles.ACCION_AYUDAS)
	assert_false(_pistola().mostrar_cono, "se apagan")
	assert_false(_mano().ayudas_visibles)
	_mano().ayudas_pedidas.emit()
	assert_true(_pistola().mostrar_cono, "y se encienden desde el menú de mano")


func test_lectura_en_vivo() -> void:
	var pieza := Fichas.pieza("panel_plano")
	var producto := Fichas.producto(pieza.producto_id)
	var criterios := Fichas.criterios(pieza.criterios_evaluacion_id)
	var mapa := MapaEspesor.crear(2, 1, Vector2(1.0, 0.5), producto.solidos_volumen_pct / 100.0)
	var objetivo_seco := pieza.objetivo_seco_um(producto)
	mapa.area_m2[0] = 0.25
	mapa.area_m2[1] = 0.25
	mapa.humedo_um[0] = objetivo_seco / mapa.fraccion_solidos
	mapa.humedo_um[1] = 0.0
	var lectura := LecturaEnVivo.calcular(mapa, pieza, producto, criterios)
	assert_almost_eq(float(lectura["espesor_seco_medio_um"]), objetivo_seco * 0.5, 0.01)
	assert_almost_eq(float(lectura["cobertura_pct"]), 50.0, 0.01)


# --- Coger paneles --------------------------------------------------------------------------

## Con la rueda del ratón sobre el panel: el panel se coge y, si el ratón no se mueve, se queda en la pared
## (el comportamiento al soltar está en tests/ui/test_anclaje_paneles.gd, con el mismo código para mando y ratón).
func test_coger_el_panel_principal_con_la_rueda_no_lo_suelta_si_no_se_mueve() -> void:
	var camara := _rig().obtener_camara()
	var panel := _interfaz().panel
	var sobre_panel := camara.unproject_position(panel.global_position)
	var movimiento := InputEventMouseMotion.new()
	movimiento.position = sobre_panel
	movimiento.global_position = sobre_panel
	_vista.push_input(movimiento)
	Input.warp_mouse(sobre_panel)
	assert_true(_interfaz().coger_panel(null))
	assert_true(_interfaz().llevando_panel())
	var antes := panel.global_transform
	_interfaz().soltar_panel()
	assert_false(_interfaz().llevando_panel())
	assert_true(panel.anclaje.acoplado, "un clic de rueda sin mover el ratón lo deja en la pared")
	assert_eq(panel.global_transform, antes)


func test_agarre_mantiene_el_panel_respecto_a_la_mano() -> void:
	var panel := PanelMenu3D.new()
	add_child_autofree(panel)
	panel.global_transform = Transform3D(Basis(Vector3.UP, 0.3), Vector3(1.0, 1.5, -0.5))
	var agarre := AgarrePanel.new()
	var mano := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 0.0))
	assert_true(agarre.coger(panel, mano))
	var relativo := mano.affine_inverse() * panel.global_transform
	var mano_nueva := Transform3D(Basis(Vector3.UP, 1.0), Vector3(0.5, 1.0, 0.3))
	agarre.mover(mano_nueva)
	assert_true((mano_nueva.affine_inverse() * panel.global_transform).is_equal_approx(relativo))
	panel.agarrable = false
	agarre.soltar()
	assert_false(agarre.coger(panel, mano), "el menú de mano no se coge")
