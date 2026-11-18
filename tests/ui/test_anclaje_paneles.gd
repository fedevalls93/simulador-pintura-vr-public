extends GutTest
## Todos los paneles de menú anclados a una pared de la cabina, con el mismo comportamiento
## (ui/anclaje/, data/anclaje_paneles/): nacen acoplados, se sueltan con el grip, se acoplan al soltarlos
## cerca de su zona (imán y aviso), «Volver a la pared», qué pasa al cambiar de pantalla, la pausa, el
## menú de mano fuera del registro, y que cabe en la pared y no queda detrás de la pieza, el caballete ni
## la mesa. En la escena principal de verdad (core/principal.tscn), en modo escritorio. El rayo a cada
## botón, acoplados y sueltos, está en tests/ui/test_puntero_paneles.gd.

const ESCENA := preload("res://core/principal.tscn")
const Geometria := preload("res://tests/ui/anclaje_cabina.gd")
const Legibilidad := preload("res://tests/ui/legibilidad_menus.gd")
const RUTA_HISTORIAL := "user://tests/historial_anclaje.json"
const CARPETA_RECUPERACION := "user://tests/recuperacion_anclaje"
## Los paneles que se ven por la pared a 2,5 m son grandes: una pieza ancha (el alerón) puede tapar un
## rincón bajo. Se pide que se vea el centro y al menos esta fracción de la superficie.
const FRACCION_MIN_VISIBLE := 0.8

var _vista: SubViewport
var _principal: Node3D
var _ajustes_pintura: AjustesPintura
var _resolucion_cpu := 0
var _duracion_original := 0.0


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
	AjustesJugador.establecer_compartidos(null)
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	AjustesJugador.establecer_compartidos(AjustesJugador.new(ConfiguracionJugador.por_defecto(), ""))
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(2)
	_duracion_original = _config().duracion_movimiento_s
	# Sin animación: las medidas se toman donde queda el panel.
	_config().duracion_movimiento_s = 0.0


func after_each() -> void:
	_config().duracion_movimiento_s = _duracion_original
	if GestorSesion.practica_en_marcha():
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)


func _interfaz() -> InterfazSesion:
	return _principal.get("interfaz")


func _rig() -> RigAlumno:
	return _principal.get("rig")


func _config() -> ConfiguracionAnclajes:
	return _interfaz().configuracion_anclajes


func _contexto() -> ContextoAnclaje:
	return _interfaz().contexto_anclaje()


func _empezar(modo: StringName = GestorSesion.MODO_APRENDIZAJE) -> void:
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.establecer_modo(modo)
	assert_true(GestorSesion.iniciar_sesion())
	await wait_physics_frames(2)


## Una mano (mando o ratón) que apunta desde `origen` al punto `objetivo`. El Callable devuelve su pose:
## se puede mover cambiando el diccionario.
func _mano(origen: Vector3, objetivo: Vector3) -> Dictionary:
	var estado := {"pose": Transform3D(Basis.looking_at((objetivo - origen).normalized(), Vector3.UP), origen)}
	estado["fuente"] = func() -> Transform3D: return estado["pose"]
	return estado


func _apuntar(estado: Dictionary, origen: Vector3, objetivo: Vector3) -> void:
	estado["pose"] = Transform3D(Basis.looking_at((objetivo - origen).normalized(), Vector3.UP), origen)


## Coge el panel con una mano que lo apunta desde los ojos, y la mueve hasta que se suelta de la pared. `mover_punto` es lo que se
## desplaza el punto apuntado desde el panel (por defecto hacia el alumno y a un lado: el panel llevado queda a más de radio_iman_m de su
## zona; con los menús 0,8 m más atrás, la pared queda más cerca de la mano y el imán llegaría antes).
func _coger_y_despegar(panel: PanelMenu3D, mover_punto := Vector3(-1.0, 0.0, -1.5)) -> Dictionary:
	var ojos := _contexto().ojos()
	var estado := _mano(ojos + Vector3(0.0, -0.3, 0.0), panel.global_position)
	assert_true(panel.anclaje.coger(estado["fuente"]))
	var origen: Vector3 = estado["pose"].origin
	_apuntar(estado, origen, panel.global_position + mover_punto)
	panel.anclaje._process(0.1)
	for k in 8:
		panel.anclaje._process(0.1)
	return estado


# --- Registro ---------------------------------------------------------------------------------

func test_la_configuracion_de_anclajes_es_valida_y_cubre_el_registro() -> void:
	assert_eq(_config().validar(), PackedStringArray())
	for id: StringName in RegistroPaneles.IDS:
		assert_not_null(_config().ficha(id), String(id))


## El registro único: todo PanelMenu3D de la partida lleva el componente o es el menú de mano. Si
## alguien añade un panel nuevo sin el componente, este test falla y dice cuál.
func test_todos_los_paneles_de_la_partida_llevan_el_componente_menos_el_menu_de_mano() -> void:
	var paneles := get_tree().get_nodes_in_group(PanelMenu3D.GRUPO)
	assert_gte(paneles.size(), 3, "principal, pausa y mano")
	var con_componente := 0
	var asas := 0
	for nodo in paneles:
		var panel := nodo as PanelMenu3D
		if RegistroPaneles.es_asa(panel):
			# El panelito de «Volver a la pared» es del componente de su panel, no un panel de menú.
			assert_not_null((panel.get_parent() as PanelMenu3D).anclaje, "un asa cuelga de un panel con componente")
			asas += 1
		elif RegistroPaneles.es_excepcion(panel):
			assert_eq(panel, _interfaz().panel_mano, "el único panel sin anclaje es el menú de mano (%s)" % panel.name)
			assert_null(panel.anclaje, "el menú de mano no lleva componente")
		else:
			assert_not_null(panel.anclaje, "el panel «%s» no lleva el componente de anclaje (RegistroPaneles)" % panel.name)
			con_componente += 1
	assert_eq(con_componente, 2, "el principal y la pausa")
	assert_eq(asas, 2, "y un asa por cada uno")
	assert_eq(RegistroPaneles.sin_componente(get_tree()), [], "ningún panel sin componente")


func test_un_panel_nuevo_sin_componente_se_detecta() -> void:
	var intruso := PanelMenu3D.new()
	intruso.name = "PanelIntruso"
	_principal.add_child(intruso)
	var faltan := RegistroPaneles.sin_componente(get_tree())
	assert_eq(faltan, [intruso], "el registro dice cuál falta")
	var sin_agarre := PanelMenu3D.new()
	sin_agarre.agarrable = false
	_principal.add_child(sin_agarre)
	assert_eq(RegistroPaneles.sin_componente(get_tree()), [intruso], "uno no agarrable cuenta como el menú de mano")


func test_el_menu_de_mano_queda_fuera_y_sigue_en_la_muneca() -> void:
	var mano := _interfaz().panel_mano
	assert_false(mano.agarrable, "no se coge")
	assert_null(mano.anclaje)
	assert_false(_interfaz().coger_panel(null), "sin rayo sobre un panel agarrable no coge nada")
	_interfaz().abrir_menu_mano()
	await wait_process_frames(2)
	var camara := _rig().obtener_camara()
	assert_almost_eq(mano.global_position.distance_to(camara.global_position), 0.47, 0.1, "sigue en su anclaje de la muñeca (cámara sin gafas)")
	assert_eq(mano.global_transform.basis.get_scale(), Vector3.ONE, "y con su tamaño de siempre")


# --- Nacen acoplados -----------------------------------------------------------------------------

func test_el_panel_principal_nace_acoplado_en_la_pared_grande_y_de_frente() -> void:
	var panel := _interfaz().panel
	assert_true(panel.anclaje.acoplado)
	assert_eq(panel.anclaje.id, RegistroPaneles.MENU)
	var t := panel.global_transform
	var esperado := panel.anclaje.transformacion_acoplada()
	assert_true(t.origin.is_equal_approx(esperado.origin))
	var hacia := CalculoAnclaje.direccion_pared(_contexto().pie, _config().pared_de(RegistroPaneles.MENU))
	assert_gt(t.basis.z.normalized().dot(-hacia), 0.999, "la cara visible mira al interior de la cabina")
	assert_gt(t.basis.get_scale().x, 1.5, "grande: más que el panel suelto")
	var ojos := _contexto().ojos()
	assert_lt(absf(t.origin.y - ojos.y), 0.6, "a la altura de los ojos")
	assert_lt(panel.global_position.distance_to(_contexto().interior.get_center()), 5.0)


func test_cada_panel_del_registro_cabe_en_su_pared() -> void:
	var contexto := _contexto()
	var acoplados := Geometria.acoplados(_interfaz())
	for id: StringName in RegistroPaneles.IDS:
		var problemas := Geometria.problemas_de_encaje(id, acoplados[id], Geometria.tamano_m(id, _interfaz()), contexto, _config())
		assert_eq(problemas, PackedStringArray(), String(id))


## Ni la pieza, ni el caballete, ni la mesa de preparación (con la pistola en cualquiera de las dos manos)
## tapan los paneles: se ve el centro y casi toda la superficie, para todas las piezas.
func test_ningun_panel_queda_detras_de_la_pieza_el_caballete_ni_la_mesa() -> void:
	var puesto: PuestoPieza = _principal.get("puesto")
	var rutina: Node3D = _principal.get("rutina")
	var contexto := _contexto()
	var acoplados := Geometria.acoplados(_interfaz())
	for derecha in [true, false]:
		rutina.call("colocar", Geometria.marco_del_puesto(_principal), derecha)
		for pieza_id in Fichas.listar(Fichas.CARPETA_PIEZAS):
			puesto.montar_pieza(Fichas.pieza(pieza_id))
			await wait_physics_frames(1)
			var cajas := Geometria.cajas_que_tapan(puesto, rutina)
			assert_gt(cajas.size(), 5, "hay piezas y mesa que mirar")
			for id: StringName in RegistroPaneles.IDS:
				var vis := Geometria.visibilidad(acoplados[id], Geometria.tamano_m(id, _interfaz()), contexto.ojos(), cajas)
				var donde := "%s con la pistola a la %s y la pieza «%s»" % [id, "derecha" if derecha else "izquierda", pieza_id]
				assert_true(vis["centro"], "%s: el centro del panel se ve" % donde)
				assert_gte(float(vis["fraccion"]), FRACCION_MIN_VISIBLE, "%s: se ve casi todo (%.2f)" % [donde, vis["fraccion"]])


func test_la_pausa_se_abre_acoplada_en_su_pared() -> void:
	_interfaz().abrir_pausa()
	var pausa := _interfaz().panel_pausa
	assert_true(pausa.anclaje.acoplado, "con la pared a la vista sale acoplada")
	assert_true(pausa.global_position.is_equal_approx(pausa.anclaje.transformacion_acoplada().origin))
	assert_false(_interfaz().panel.visible, "el principal se aparta mientras la pausa está abierta")
	_interfaz().cerrar_pausa()
	assert_true(_interfaz().panel.visible, "y vuelve al cerrarla")


# --- Perfiles y reglas de cambio de pantalla --------------------------------------------------------

func test_acoplado_el_panel_cambia_de_sitio_al_pintar_y_al_volver_al_menu() -> void:
	var panel := _interfaz().panel
	var menu := panel.global_transform
	await _empezar()
	assert_eq(panel.anclaje.id, RegistroPaneles.PRACTICA)
	assert_true(panel.anclaje.acoplado, "sigue acoplado")
	assert_ne(panel.global_transform, menu, "el panel de la práctica tiene su sitio y su tamaño")
	assert_true(panel.global_transform.is_equal_approx(panel.anclaje.transformacion_acoplada()))
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	await wait_physics_frames(2)
	GestorSesion.forzar_menu()
	await wait_physics_frames(2)
	assert_eq(panel.anclaje.id, RegistroPaneles.MENU)
	assert_true(panel.global_transform.is_equal_approx(menu))


func test_un_panel_soltado_se_queda_donde_se_dejo_al_cambiar_de_pantalla() -> void:
	var panel := _interfaz().panel
	await _coger_y_despegar(panel)
	assert_false(panel.anclaje.acoplado, "se ha soltado de la pared")
	var estado := _mano(_contexto().ojos(), panel.global_position)
	panel.anclaje.soltar()
	var dejado := panel.global_transform
	await _empezar()
	assert_eq(panel.anclaje.id, RegistroPaneles.PRACTICA)
	assert_false(panel.anclaje.acoplado)
	assert_true(panel.global_transform.is_equal_approx(dejado), "pintando sigue donde lo dejó el alumno")
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	await wait_physics_frames(2)
	assert_true(panel.global_transform.is_equal_approx(dejado), "y al volver al menú también")


func test_con_la_regla_acoplar_cada_pantalla_nueva_vuelve_a_la_pared() -> void:
	_config().regla_cambio_de_pantalla = ConfiguracionAnclajes.REGLA_ACOPLAR
	var panel := _interfaz().panel
	await _coger_y_despegar(panel)
	panel.anclaje.soltar()
	assert_false(panel.anclaje.acoplado)
	await _empezar()
	assert_true(panel.anclaje.acoplado, "con la regla «acoplar», el panel nuevo nace en la pared")
	assert_true(panel.global_transform.is_equal_approx(panel.anclaje.transformacion_acoplada()))
	_config().regla_cambio_de_pantalla = ConfiguracionAnclajes.REGLA_MANTENER_SUELTO


func test_con_un_alumno_nuevo_los_paneles_sueltos_vuelven_a_la_pared() -> void:
	GestorSesion.establecer_alumno("Lucía")
	var panel := _interfaz().panel
	await _coger_y_despegar(panel)
	panel.anclaje.soltar()
	assert_false(panel.anclaje.acoplado)
	GestorSesion.siguiente_alumno()
	assert_true(panel.anclaje.acoplado, "otro alumno: vuelve a la pared")
	assert_true(panel.global_transform.is_equal_approx(panel.anclaje.transformacion_acoplada()))


func test_el_modo_feria_usa_su_sitio_y_al_salir_vuelve_al_del_menu() -> void:
	var panel := _interfaz().panel
	_interfaz().establecer_modo_feria(true)
	assert_eq(panel.anclaje.id, RegistroPaneles.FERIA)
	assert_true(panel.global_transform.is_equal_approx(panel.anclaje.transformacion_acoplada()))
	_interfaz().establecer_modo_feria(false)
	assert_eq(panel.anclaje.id, RegistroPaneles.MENU)


# --- Desacoplar, imán y acoplar ---------------------------------------------------------------------

func test_un_toque_sin_mover_la_mano_no_suelta_el_panel_de_la_pared() -> void:
	var panel := _interfaz().panel
	var antes := panel.global_transform
	var estado := _mano(_contexto().ojos() + Vector3(0.0, -0.3, 0.0), panel.global_position)
	assert_true(panel.anclaje.coger(estado["fuente"]))
	assert_true(panel.anclaje.llevando())
	for k in 5:
		panel.anclaje._process(0.1)
	assert_true(panel.anclaje.acoplado, "sin mover la mano sigue acoplado")
	panel.anclaje.soltar()
	assert_false(panel.anclaje.llevando())
	assert_true(panel.anclaje.acoplado)
	assert_true(panel.global_transform.is_equal_approx(antes), "y no se ha movido")


func test_al_mover_la_mano_el_panel_se_suelta_y_viene_hacia_ella_con_su_tamano() -> void:
	var panel := _interfaz().panel
	var escala_pared := panel.global_transform.basis.get_scale().x
	var estado := await _coger_y_despegar(panel)
	assert_false(panel.anclaje.acoplado, "suelto de la pared")
	assert_true(panel.anclaje.boton_volver_visible(), "y el botón «Volver a la pared» se ve")
	var mano: Transform3D = estado["pose"]
	assert_almost_eq(panel.global_position.distance_to(mano.origin), _config().distancia_al_coger_m, 0.05, "a la distancia de la mano que dice data/")
	assert_almost_eq(panel.global_transform.basis.get_scale().x, panel.anclaje.ficha().escala_ref, 0.01, "con su tamaño de suelto")
	assert_lt(panel.global_transform.basis.get_scale().x, escala_pared)
	assert_true(panel.anclaje.llevando())


func test_el_panel_llevado_sigue_a_la_mano() -> void:
	var panel := _interfaz().panel
	var estado := await _coger_y_despegar(panel)
	var antes := panel.global_position
	estado["pose"] = Transform3D(estado["pose"].basis, estado["pose"].origin + Vector3(0.0, 0.0, -0.4))
	panel.anclaje._process(0.016)
	assert_almost_eq(panel.global_position.distance_to(antes), 0.4, 0.05, "se mueve con ella")


func test_soltar_lejos_de_la_zona_lo_deja_y_cerca_lo_acopla() -> void:
	var panel := _interfaz().panel
	# Lejos: el panel llevado está a más de radio_acople_m de su zona.
	var estado := await _coger_y_despegar(panel)
	var destino := panel.anclaje.transformacion_acoplada().origin
	var lejos: Vector3 = destino + Vector3(-1.0, 0.0, -2.5)
	estado["pose"] = Transform3D(estado["pose"].basis, lejos - estado["pose"].basis * Vector3(0.0, 0.0, -_config().distancia_al_coger_m))
	panel.anclaje._process(0.016)
	assert_gt(panel.global_position.distance_to(destino), _config().radio_acople_m)
	panel.anclaje.soltar()
	assert_false(panel.anclaje.acoplado, "lejos: se queda donde está")
	# Cerca: se vuelve a coger y se suelta a menos de radio_acople_m.
	var estado2 := _mano(_contexto().ojos(), panel.global_position)
	assert_true(panel.anclaje.coger(estado2["fuente"]))
	var cerca: Vector3 = destino + Vector3(-0.3, 0.0, -0.4)
	var origen: Vector3 = estado2["pose"].origin
	estado2["pose"] = Transform3D(estado2["pose"].basis, origen + (cerca - panel.global_position))
	panel.anclaje._process(0.016)
	assert_lt(panel.global_position.distance_to(destino), _config().radio_acople_m)
	panel.anclaje.soltar()
	assert_true(panel.anclaje.acoplado, "cerca: se pega a la pared")
	assert_true(panel.global_transform.is_equal_approx(panel.anclaje.transformacion_acoplada()), "en su sitio y con su orientación")
	assert_false(panel.anclaje.boton_volver_visible())


func test_el_iman_atrae_el_panel_y_sale_el_aviso_dentro_de_la_zona() -> void:
	var panel := _interfaz().panel
	var estado := await _coger_y_despegar(panel)
	var destino := panel.anclaje.transformacion_acoplada()
	var fuera := destino.origin + Vector3(-1.0, 0.0, -2.5)
	estado["pose"] = Transform3D(estado["pose"].basis, fuera - estado["pose"].basis * Vector3(0.0, 0.0, -_config().distancia_al_coger_m))
	panel.anclaje._process(0.016)
	assert_true(panel.anclaje._aviso == null or not panel.anclaje._aviso.visible, "lejos no hay aviso")
	# Dentro del radio del imán pero fuera del de acople: lo atrae sin avisar.
	var d_iman := (_config().radio_iman_m + _config().radio_acople_m) * 0.5
	var punto_iman := destino.origin + Vector3(0.0, 0.0, -1.0).normalized() * d_iman
	var mano: Transform3D = estado["pose"]
	var pose_mano := Transform3D(mano.basis, punto_iman - mano.basis * Vector3(0.0, 0.0, -_config().distancia_al_coger_m))
	estado["pose"] = pose_mano
	panel.anclaje._process(0.016)
	assert_lt(panel.global_position.distance_to(destino.origin), d_iman - 0.001, "el imán lo acerca a su zona")
	# Dentro de la zona de acople: sale el aviso «se acoplará aquí», en la pared.
	var punto_zona := destino.origin + Vector3(0.0, 0.0, -0.5)
	estado["pose"] = Transform3D(mano.basis, punto_zona - mano.basis * Vector3(0.0, 0.0, -_config().distancia_al_coger_m))
	panel.anclaje._process(0.016)
	assert_not_null(panel.anclaje._aviso)
	assert_true(panel.anclaje._aviso.visible, "dentro de la zona, el aviso")
	assert_true(panel.anclaje._aviso.global_transform.origin.is_equal_approx(destino.origin), "marca dónde se acoplará")
	panel.anclaje.soltar()
	assert_false(panel.anclaje._aviso.visible, "al soltar desaparece")


func test_volver_a_la_pared_con_el_boton_lo_devuelve_de_golpe() -> void:
	var panel := _interfaz().panel
	await _coger_y_despegar(panel)
	panel.anclaje.soltar()
	assert_false(panel.anclaje.acoplado)
	panel.anclaje.boton_volver.pressed.emit()
	assert_true(panel.anclaje.acoplado)
	assert_true(panel.global_transform.is_equal_approx(panel.anclaje.transformacion_acoplada()))
	assert_false(panel.anclaje.boton_volver_visible(), "y el botón se esconde")
	# También con el panel en la mano.
	await _coger_y_despegar(panel)
	assert_true(panel.anclaje.llevando())
	panel.anclaje.volver_a_la_pared()
	assert_false(panel.anclaje.llevando())
	assert_true(panel.anclaje.acoplado)


func test_todo_panel_del_registro_tiene_el_boton_volver_a_la_pared_y_se_lee() -> void:
	var criterios := ConfiguracionLegibilidad.por_defecto()
	for panel: PanelMenu3D in [_interfaz().panel, _interfaz().panel_pausa]:
		assert_not_null(panel.anclaje.boton_volver, panel.name)
		assert_string_contains(panel.anclaje.boton_volver.text.to_lower(), "volver a la pared")
		assert_false(panel.anclaje.boton_volver_visible(), "acoplado no se ve: no hace falta")
		# Suelto, a la distancia a la que se ve el panel (la de referencia de su ficha): se lee y se apunta.
		await _coger_y_despegar(panel)
		assert_true(panel.anclaje.boton_volver_visible())
		var asa := panel.anclaje.asa
		var raiz := asa.get_node("Interfaz").get_child(0) as Control
		await wait_process_frames(2)
		assert_eq(Legibilidad.problemas(raiz, asa, panel.anclaje.ficha().distancia_ref_m, criterios), PackedStringArray(),
				"%s: «Volver a la pared» cumple los mínimos de data/legibilidad/" % panel.name)
		panel.anclaje.volver_a_la_pared()


## Con mando y con ratón decide el mismo código: la misma mano da el mismo resultado.
func test_el_mando_y_el_raton_llevan_al_mismo_resultado() -> void:
	var panel := _interfaz().panel
	var resultados: Array[Transform3D] = []
	for k in 2:
		panel.anclaje.volver_a_la_pared()
		var estado := await _coger_y_despegar(panel)
		estado["pose"] = Transform3D(estado["pose"].basis, estado["pose"].origin + Vector3(0.0, 0.1, -0.5))
		panel.anclaje._process(0.016)
		panel.anclaje.soltar()
		resultados.append(panel.global_transform)
	assert_true(resultados[0].is_equal_approx(resultados[1]))


func test_coger_con_un_mando_de_verdad_por_la_interfaz() -> void:
	# Un mando con su rayo que apunta al panel principal.
	var mando := XRController3D.new()
	mando.name = "MandoPrueba"
	_principal.add_child(mando)
	var rayo := _interfaz().crear_puntero_mando(mando)
	var panel := _interfaz().panel
	var ojos := _contexto().ojos()
	mando.global_transform = Transform3D(Basis.looking_at((panel.global_position - ojos).normalized(), Vector3.UP), ojos)
	await wait_process_frames(2)
	assert_not_null(rayo.puntero.panel, "el rayo apunta al panel")
	assert_true(_interfaz().coger_panel(mando))
	assert_true(_interfaz().llevando_panel())
	mando.global_transform = Transform3D(Basis.looking_at((panel.global_position - ojos + Vector3(0.0, 0.0, -0.6)).normalized(), Vector3.UP), ojos)
	for k in 10:
		panel.anclaje._process(0.1)
	assert_false(panel.anclaje.acoplado, "el grip y mover el mando lo sueltan de la pared")
	_interfaz().soltar_panel()
	assert_false(_interfaz().llevando_panel())
	mando.queue_free()


# --- Pausa: se ve donde está el alumno ---------------------------------------------------------------

func test_la_pausa_aparece_delante_si_su_pared_no_esta_a_la_vista_y_se_acopla_al_soltarla() -> void:
	var pausa := _interfaz().panel_pausa
	var camara := _rig().obtener_camara()
	# El alumno mira hacia la pared contraria a la de la pausa: no la ve.
	var hacia := CalculoAnclaje.direccion_pared(_contexto().pie, _config().pared_de(RegistroPaneles.PAUSA))
	camara.global_transform = Transform3D(Basis.looking_at(-hacia, Vector3.UP), camara.global_position)
	assert_false(pausa.anclaje.pared_a_la_vista())
	_interfaz().abrir_pausa()
	assert_false(pausa.anclaje.acoplado, "sale delante de él, suelta")
	var delante := -camara.global_transform.basis.z
	var al_panel := pausa.global_position - camara.global_position
	assert_gt(al_panel.normalized().dot(delante), 0.95, "justo delante de la mirada")
	assert_almost_eq(al_panel.length(), Vector2(_config().distancia_delante_escritorio_m, _config().bajada_delante_m).length(), 0.05)
	assert_gt(pausa.global_transform.basis.z.dot(-al_panel.normalized()), 0.95, "mirando al alumno")
	assert_true(pausa.anclaje.boton_volver_visible())
	# «Volver a la pared» la acopla.
	pausa.anclaje.boton_volver.pressed.emit()
	assert_true(pausa.anclaje.acoplado)
	assert_true(pausa.global_position.is_equal_approx(pausa.anclaje.transformacion_acoplada().origin))
	_interfaz().cerrar_pausa()


func test_la_pausa_vuelve_a_su_sitio_de_la_pared_aunque_el_alumno_la_hubiera_soltado() -> void:
	_interfaz().abrir_pausa()
	var pausa := _interfaz().panel_pausa
	await _coger_y_despegar(pausa)
	pausa.anclaje.soltar()
	assert_false(pausa.anclaje.acoplado)
	_interfaz().cerrar_pausa()
	_interfaz().abrir_pausa()
	assert_true(pausa.anclaje.acoplado, "la pausa vuelve a salir acoplada")
	assert_true(pausa.global_position.is_equal_approx(pausa.anclaje.transformacion_acoplada().origin))
	_interfaz().cerrar_pausa()


func test_el_boton_de_menu_y_atras_cierran_la_pausa_sin_apuntar_aunque_este_acoplada() -> void:
	for cerrar in ["menu", "atras"]:
		_interfaz().abrir_pausa()
		assert_true(_interfaz().panel_pausa.anclaje.acoplado)
		if cerrar == "menu":
			_interfaz().alternar_pausa()
		else:
			assert_true(_interfaz().atras())
		assert_false(_interfaz().pausa_abierta(), cerrar)


# --- Ratón: doble clic de la rueda ---------------------------------------------------------------------

func test_el_doble_clic_de_la_rueda_sobre_el_panel_lo_devuelve_a_la_pared() -> void:
	var panel := _interfaz().panel
	# El panel suelto queda delante de la cámara (a su derecha), a la vista del ratón.
	await _coger_y_despegar(panel, Vector3(0.3, 0.0, -1.6))
	panel.anclaje.soltar()
	assert_false(panel.anclaje.acoplado)
	var camara := _rig().obtener_camara()
	var sobre := camara.unproject_position(panel.global_position)
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_MIDDLE
	evento.pressed = true
	evento.double_click = true
	evento.position = sobre
	evento.global_position = sobre
	_interfaz().puntero_raton._input(evento)
	assert_true(panel.anclaje.acoplado, "doble clic: de vuelta a la pared")
