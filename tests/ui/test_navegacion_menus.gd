extends GutTest
## Navegación común de los menús (ui/comun/marco_menu.gd), en la escena principal de
## verdad y con el tamaño de panel de las Pico (tests/ui/recorrido_menus.gd):
##   - cada menú (menos la portada, la raíz) tiene Atrás;
##   - ningún control queda fuera de su panel (o de una lista que se desplaza);
##   - cada lista desplazable responde al joystick izquierdo y al derecho;
##   - Atrás y Aceptar funcionan por mando (A/B) y por teclado (Esc/Intro);
##   - el mapeo se espeja con la mano izquierda.

const Recorrido := preload("res://tests/ui/recorrido_menus.gd")
const Encaje := preload("res://tests/ui/encaje_menus.gd")
const PruebaXR := preload("res://tests/xr/test_ciclo_sesion_xr.gd")
const M := preload("res://xr/controles/mapa_controles.gd")

var _recorrido: Node = null


func before_all() -> void:
	_recorrido = Recorrido.new()
	add_child(_recorrido)
	await _recorrido.montar()


func after_all() -> void:
	_recorrido.desmontar()
	remove_child(_recorrido)
	_recorrido.queue_free()
	_recorrido = null


func _interfaz() -> InterfazSesion:
	return _recorrido.interfaz


func _rig() -> RigAlumno:
	return _recorrido.principal.get("rig")


func _tecla(codigo: Key) -> void:
	for pulsada in [true, false]:
		var evento := InputEventKey.new()
		evento.keycode = codigo
		evento.physical_keycode = codigo
		evento.pressed = pulsada
		_recorrido.vista.push_input(evento)


# --- Todos los menús ------------------------------------------------------------------------

func test_cada_menu_menos_la_portada_tiene_atras() -> void:
	for id in Recorrido.ids():
		var m: Dictionary = await _recorrido.mostrar(id)
		var marco: MarcoMenu = m["marco"]
		if id in Recorrido.PANTALLAS_PRACTICA:
			continue  # el panel de la práctica no es un menú (A/B y el joystick siguen siendo de la pistola)
		assert_not_null(marco, "%s usa el marco común (MarcoMenu)" % m["nombre"])
		if marco == null:
			continue
		if id == Recorrido.RAIZ:
			assert_false(marco.boton_atras.visible, "la portada es la raíz: sin Atrás")
			continue
		if id in Recorrido.SIN_ATRAS:
			assert_false(marco.boton_atras.visible, "%s: el primer paso del asistente no tiene Atrás" % m["nombre"])
			assert_false(marco.tiene_atras(), "%s: ni B ni Esc vuelven atrás" % m["nombre"])
			continue
		assert_true(marco.boton_atras.visible, "%s tiene Atrás" % m["nombre"])
		assert_true(marco.boton_atras.get_global_rect().size.y >= 56.0, "%s: Atrás se puede apuntar con el rayo" % m["nombre"])


func test_ningun_control_queda_fuera_de_su_panel() -> void:
	for id in Recorrido.ids():
		var m: Dictionary = await _recorrido.mostrar(id)
		var panel: PanelMenu3D = m["panel"]
		var problemas := Encaje.problemas(m["raiz"], Vector2(panel.tamano_maqueta()))
		assert_eq(problemas, PackedStringArray(), "%s cabe en su panel" % m["nombre"])
		assert_gt(Encaje.contar(m["raiz"]), 5, "%s: se han comprobado sus controles" % m["nombre"])


## Cada lista desplazable de cada menú, con el rayo del mando izquierdo y luego con el del
## derecho encima, baja con su joystick (InterfazSesion.desplazar, como core/principal).
## El menú de mano usa el joystick para elegir fila: ahí se comprueba que la fila elegida
## se pone a la vista (la lista se mueve con los dos joysticks).
func test_cada_desplazable_responde_al_joystick_izquierdo_y_al_derecho() -> void:
	var mandos := _mandos_falsos()
	var comprobadas := 0
	for id in Recorrido.ids():
		if String(id).begins_with("portada_") or id in Recorrido.PANTALLAS_PRACTICA:
			continue
		var m: Dictionary = await _recorrido.mostrar(id)
		var marco: MarcoMenu = m["marco"]
		var panel: PanelMenu3D = m["panel"]
		var es_mano := String(id).begins_with("mano_")
		for lista in marco.desplazables():
			await _hacer_que_no_quepa(lista)
			# Las listas que piden el alto de su contenido (ListaCompleta) no se desplazan por dentro:
			# la que se desplaza es la del marco.
			if not es_mano and lista.get_v_scroll_bar().max_value - lista.get_v_scroll_bar().page < 1.0:
				continue
			for lado: String in ["izquierdo", "derecho"]:
				var mando: Node3D = mandos[lado]
				var otro: Node3D = mandos["derecho" if lado == "izquierdo" else "izquierdo"]
				if es_mano:
					lista.scroll_vertical = 100000
					await get_tree().process_frame
					var abajo := lista.scroll_vertical
					_apuntar(mando, panel, lista)
					for k in 8:
						_interfaz().desplazar(0, 1, mando, otro)
					assert_lt(lista.scroll_vertical, abajo, "%s: con el joystick %s la fila elegida se pone a la vista" % [m["nombre"], lado])
					continue
				lista.scroll_vertical = 0
				_apuntar(mando, panel, lista)
				_apuntar(otro, null, null)
				assert_true(_interfaz().desplazar(0, -1, mando, otro),
						"%s: el joystick %s mueve %s" % [m["nombre"], lado, lista.name])
				assert_gt(lista.scroll_vertical, 0, "%s: la lista %s baja (joystick %s)" % [m["nombre"], lista.name, lado])
				# Con el rayo del otro mando sobre la lista, el joystick de este también la mueve.
				lista.scroll_vertical = 0
				_apuntar(mando, null, null)
				_apuntar(otro, panel, lista)
				_interfaz().desplazar(0, -1, mando, otro)
				assert_gt(lista.scroll_vertical, 0, "%s: el joystick %s mueve la lista %s que apunta el otro rayo" % [m["nombre"], lado, lista.name])
			comprobadas += 1
		_apuntar(mandos["izquierdo"], null, null)
		_apuntar(mandos["derecho"], null, null)
	assert_gt(comprobadas, 15, "se han probado las listas de todos los menús")
	for mando: Node3D in mandos.values():
		mando.queue_free()


func test_sin_rayo_encima_el_joystick_desplaza_el_menu_que_manda() -> void:
	var m: Dictionary = await _recorrido.mostrar(&"repeticiones")
	var marco: MarcoMenu = m["marco"]
	var lista: ScrollContainer = marco.desplazables()[-1]  # la del marco: las de dentro piden su alto
	await _hacer_que_no_quepa(lista)
	lista.scroll_vertical = 0
	assert_true(_interfaz().desplazar(0, -1), "sin rayo ni ratón sobre el panel")
	assert_gt(lista.scroll_vertical, 0)


# --- Atrás y Aceptar --------------------------------------------------------------------------

func test_atras_y_aceptar_con_el_teclado() -> void:
	await _recorrido.mostrar(&"asistente_pieza")
	assert_true(_interfaz().hay_menu_abierto())
	_tecla(KEY_ENTER)
	assert_eq(_interfaz().menu.paso, MenuSesion.PASO_PINTURA, "Intro = Aceptar (Siguiente)")
	_tecla(KEY_ESCAPE)
	assert_eq(_interfaz().menu.paso, MenuSesion.PASO_PIEZA, "Esc = Atrás")
	assert_false(_interfaz().pausa_abierta(), "con un menú abierto Esc no abre la pausa")
	assert_eq(_interfaz().menu.eleccion.pieza_id, "panel_plano", "Atrás no pierde lo elegido")
	# Pintando no hay menú: Esc vuelve a ser la pausa, y en la pausa Esc es Atrás (Continuar).
	await _recorrido.mostrar(&"mano_aprendizaje")
	_interfaz().cerrar_menu_mano()
	assert_false(_interfaz().hay_menu_abierto(), "pintando no hay menú abierto")
	_tecla(KEY_ESCAPE)
	assert_true(_interfaz().pausa_abierta())
	_tecla(KEY_ESCAPE)
	assert_false(_interfaz().pausa_abierta(), "Esc en la pausa: Atrás = Continuar")


func test_atras_y_aceptar_con_los_mandos_y_el_caudal_solo_sin_menu() -> void:
	var xr := PruebaXR.OpenXRFalso.new()
	xr.estado = CicloSesionXR.FOCUSED
	_rig().usar_interfaz_xr(xr)
	await wait_physics_frames(1)
	assert_true(_rig().es_vr())
	for mano: String in ["derecha", "izquierda"]:
		AjustesJugador.compartidos().establecer_mano(StringName(mano))
		await wait_process_frames(1)
		var pistola := _rig().obtener_mando(mano)
		await _recorrido.mostrar(&"asistente_pieza")
		_pulsar(pistola, "ax_button")
		assert_eq(_interfaz().menu.paso, MenuSesion.PASO_PINTURA, "A de la mano de la pistola (%s) = Aceptar" % mano)
		_pulsar(pistola, "by_button")
		assert_eq(_interfaz().menu.paso, MenuSesion.PASO_PIEZA, "B de la mano de la pistola (%s) = Atrás" % mano)
		# Pintando (sin menú), A/B vuelven a ser el caudal.
		await _recorrido.mostrar(&"mano_aprendizaje")
		_interfaz().cerrar_menu_mano()
		var pistola_gun := _recorrido.principal.get("pistola") as Pistola
		var caudal := pistola_gun.obtener_regulacion_caudal()
		_pulsar(pistola, "ax_button")
		assert_lt(pistola_gun.obtener_regulacion_caudal(), caudal, "pintando, A = caudal − (%s)" % mano)
		# Con el menú de mano abierto, B lo cierra y el caudal no se toca.
		_interfaz().abrir_menu_mano()
		caudal = pistola_gun.obtener_regulacion_caudal()
		_pulsar(pistola, "by_button")
		assert_false(_interfaz().menu_mano_abierto(), "B cierra el menú de mano (%s)" % mano)
		assert_eq(pistola_gun.obtener_regulacion_caudal(), caudal, "con un menú abierto el caudal no se toca")
	AjustesJugador.compartidos().establecer_mano(AjustesJugador.MANO_DERECHA)


func test_atras_avisa_si_hay_cambios_sin_aceptar() -> void:
	var marco := MarcoMenu.new("Prueba")
	add_child_autofree(marco)
	var veces := [0]
	marco.poner_atras(func() -> void: veces[0] += 1)
	var pendiente := [true]
	marco.vigilar_cambios(func() -> bool: return pendiente[0])
	assert_true(marco.atras())
	assert_eq(veces[0], 0, "el primer Atrás solo avisa")
	assert_true(marco.aviso_cambios.visible)
	assert_true(marco.atras())
	assert_eq(veces[0], 1, "el segundo vuelve")
	pendiente[0] = false
	assert_true(marco.atras())
	assert_eq(veces[0], 2, "sin cambios, vuelve a la primera")


func test_el_nombre_escrito_sin_aceptar_se_avisa_al_volver_a_la_portada() -> void:
	var pedidos := [0]
	var oyente := func() -> void: pedidos[0] += 1
	EventBus.menu_principal_pedido.connect(oyente)
	var m: Dictionary = await _recorrido.mostrar(&"tutorial_nombre")
	var alumno := _interfaz().menu.pantalla_actual as PantallaAlumno
	alumno.campo.text = "Nombre nuevo"
	assert_true(_interfaz().atras())
	assert_eq(pedidos[0], 0, "avisa antes de salir")
	assert_true((m["marco"] as MarcoMenu).aviso_cambios.visible)
	assert_true(_interfaz().atras())
	assert_eq(pedidos[0], 1, "y a la segunda vuelve a la portada")
	EventBus.menu_principal_pedido.disconnect(oyente)


func test_portada_aceptar_entra_en_la_opcion_resaltada_y_el_joystick_la_cambia() -> void:
	await _recorrido.mostrar(&"portada_inicio")
	var menu: MenuPrincipal = _recorrido.menu_portada
	var elegidas: Array[StringName] = []
	var oyente := func(id: StringName) -> void: elegidas.append(id)
	menu.opcion_elegida.connect(oyente)
	var antes := menu.opcion_resaltada
	assert_true(menu.desplazar(1), "joystick abajo: la opción siguiente")
	assert_ne(menu.opcion_resaltada, antes)
	menu.desplazar(-1)
	assert_eq(menu.opcion_resaltada, antes)
	assert_true(menu.aceptar())
	assert_eq(elegidas, [antes] as Array[StringName], "Aceptar entra en la resaltada")
	menu.opcion_elegida.disconnect(oyente)
	menu.atras()
	assert_eq(menu.pantalla, MenuPrincipal.PANTALLA_SALIR, "Atrás en la raíz pregunta si salir")
	menu.atras()
	assert_eq(menu.pantalla, MenuPrincipal.PANTALLA_INICIO, "y Atrás otra vez cancela")


# --- Mapeo de los mandos ----------------------------------------------------------------------

func test_mapeo_de_menu_espejado_con_la_mano_izquierda() -> void:
	var mapa := MapaControles.new()
	assert_eq(mapa.validar(), PackedStringArray())
	for par: Array in [[M.MANO_DERECHA, &"derecha", &"izquierda"], [M.MANO_IZQUIERDA, &"izquierda", &"derecha"]]:
		var mano_pistola: StringName = par[0]
		var pistola: StringName = par[1]
		var libre: StringName = par[2]
		assert_eq(mapa.accion_de_boton(pistola, &"ax_button", mano_pistola, true), M.ACCION_ACEPTAR, "A (%s) en un menú" % pistola)
		assert_eq(mapa.accion_de_boton(pistola, &"by_button", mano_pistola, true), M.ACCION_ATRAS, "B (%s) en un menú" % pistola)
		assert_eq(mapa.accion_de_boton(pistola, &"ax_button", mano_pistola, false), M.ACCION_CAUDAL_MENOS, "sin menú, caudal")
		assert_eq(mapa.accion_de_boton(pistola, &"by_button", mano_pistola, false), M.ACCION_CAUDAL_MAS)
		assert_eq(mapa.accion_de_boton(libre, &"ax_button", mano_pistola, true), M.ACCION_MENU_MANO, "la mano libre no cambia")
		assert_eq(mapa.accion_de_boton(libre, &"grip_click", mano_pistola, true), M.ACCION_COGER_PANEL)
		# Los dos joysticks recorren los menús; sin menú, el de la pistola gira la pieza.
		var manos := [mapa.entrada_de(M.ACCION_DESPLAZAR, mano_pistola)["mano"],
				mapa.entrada_de(M.ACCION_DESPLAZAR_PISTOLA, mano_pistola)["mano"]]
		assert_true(manos.has(&"izquierda") and manos.has(&"derecha"), "joysticks de las dos manos: %s" % str(manos))
		assert_true(mapa.accion_activa(M.ACCION_DESPLAZAR_PISTOLA, true))
		assert_false(mapa.accion_activa(M.ACCION_DESPLAZAR_PISTOLA, false))
		assert_true(mapa.accion_activa(M.ACCION_GIRAR_PIEZA, false))
		assert_false(mapa.accion_activa(M.ACCION_GIRAR_PIEZA, true))
		assert_true(mapa.accion_activa(M.ACCION_DESPLAZAR, false), "el del mando libre, siempre")
	assert_eq(mapa.accion_de_tecla(KEY_ESCAPE, true), M.ACCION_ATRAS)
	assert_eq(mapa.accion_de_tecla(KEY_ESCAPE, false), M.ACCION_PAUSA)
	assert_eq(mapa.accion_de_tecla(KEY_ENTER, true), M.ACCION_ACEPTAR)
	assert_eq(mapa.accion_de_tecla(KEY_KP_ENTER, true), M.ACCION_ACEPTAR)
	assert_eq(mapa.accion_de_tecla(KEY_ENTER, false), &"", "Intro sin menú no hace nada")
	assert_eq(mapa.accion_de_tecla(KEY_1, true), &"", "en un menú el caudal no se toca")


func test_el_mapeo_detecta_un_boton_repetido_en_el_mismo_contexto() -> void:
	var config := ConfiguracionControles.por_defecto().duplicate(true) as ConfiguracionControles
	var mala := AsignacionControl.new()
	mala.accion = &"otra"
	mala.mano = &"pistola"
	mala.entrada_xr = &"ax_button"
	mala.contexto = &"menu"
	config.asignaciones.append(mala)
	var errores := MapaControles.new(config).validar()
	assert_true(Array(errores).any(func(e: String) -> bool: return e.contains("'aceptar' y 'otra'")), str(errores))
	mala.contexto = &"raro"
	errores = MapaControles.new(config).validar()
	assert_true(Array(errores).any(func(e: String) -> bool: return e.contains("contexto 'raro'")), str(errores))


# --- Ayudas -----------------------------------------------------------------------------------

func _pulsar(mando: XRController3D, boton: String) -> void:
	mando.button_pressed.emit(boton)
	mando.button_released.emit(boton)


## Dos "mandos" con su rayo de menú (PunteroMando) que no se mueven solos: el rayo se pone
## a mano con _apuntar().
func _mandos_falsos() -> Dictionary:
	var salida := {}
	for lado: String in ["izquierdo", "derecho"]:
		var mando := Node3D.new()
		mando.name = "MandoFalso_" + lado
		var rayo := PunteroMando.new()
		rayo.name = "PunteroMenu"
		mando.add_child(rayo)
		_recorrido.add_child(mando)
		rayo.set_process(false)
		salida[lado] = mando
	return salida


## Pone el rayo de ese mando sobre la lista, en un punto que no tape otra lista que lleve
## dentro (o fuera de todo con panel null).
func _apuntar(mando: Node3D, panel: PanelMenu3D, lista: ScrollContainer) -> void:
	var puntero := (mando.get_node("PunteroMenu") as PunteroMando).puntero
	if panel == null:
		puntero.panel = null
		puntero.impacto = {}
		return
	var pixel := _punto_libre(lista) * Vector2(panel.resolucion_px) / Vector2(panel.tamano_maqueta())
	puntero.panel = panel
	puntero.impacto = {"distancia": 1.0, "pixel": pixel, "punto": Vector3.ZERO}


func _punto_libre(lista: ScrollContainer) -> Vector2:
	var zona := lista.get_global_rect()
	var interiores := Encaje.desplazables(lista)
	for fy in [0.5, 0.3, 0.7, 0.1, 0.9]:
		for fx in [0.5, 0.25, 0.75, 0.05, 0.95]:
			var punto := zona.position + zona.size * Vector2(fx, fy)
			if not interiores.any(func(otra: ScrollContainer) -> bool: return otra.get_global_rect().has_point(punto)):
				return punto
	return zona.get_center()


## Añade un relleno alto a la lista para que tenga que desplazarse.
func _hacer_que_no_quepa(lista: ScrollContainer) -> void:
	if lista.get_child_count() == 0:
		return
	var hijo := lista.get_child(0)
	if not hijo.has_node("RellenoPrueba"):
		var relleno := Control.new()
		relleno.name = "RellenoPrueba"
		relleno.custom_minimum_size = Vector2(1.0, 3000.0)
		relleno.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if hijo is Container:
			hijo.add_child(relleno)
		else:
			# Un hijo que no es contenedor (raro): se alarga él.
			(hijo as Control).custom_minimum_size.y = 3000.0
	await get_tree().process_frame
	await get_tree().process_frame
