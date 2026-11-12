extends GutTest
## La pausa que se abre al quitarse las gafas (OpenXR simulado, como en
## tests/ui/test_menus_flotantes.gd): al volver, y tras recentrar el espacio de referencia,
## el menú está delante de los ojos de ahora y el rayo acierta en cada botón, con los paneles
## flotantes a la resolución reducida de las Pico. Antes el rayo caía al 75 % del sitio y la
## pausa se quedaba donde estaba la cabeza al perder el foco.

const ESCENA := preload("res://core/principal.tscn")
const PruebaXR := preload("res://tests/xr/test_ciclo_sesion_xr.gd")
const RUTA_HISTORIAL := "user://tests/historial_pausa_gafas.json"
const CARPETA_RECUPERACION := "user://tests/recuperacion_pausa_gafas"
const ESCALA_PICO := 0.75
const DESDE_M := Vector3(0.12, 0.08, 0.9)

var _vista: SubViewport
var _principal: Node3D
var _ajustes_pintura: AjustesPintura
var _resolucion_cpu := 0
var _apretados: Array[BaseButton] = []
var _escuchados: Dictionary = {}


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
	AjustesJugador.establecer_compartidos(AjustesJugador.new(ConfiguracionJugador.por_defecto(), ""))
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(2)
	var pausa := _interfaz().panel_pausa
	var maqueta := pausa.tamano_maqueta()
	pausa.establecer_resolucion(Vector2i(roundi(maqueta.x * ESCALA_PICO), roundi(maqueta.y * ESCALA_PICO)))


func after_each() -> void:
	if GestorSesion.practica_en_marcha():
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)


func _rig() -> RigAlumno:
	return _principal.get("rig")


func _interfaz() -> InterfazSesion:
	return _principal.get("interfaz")


## Práctica en marcha con unas gafas simuladas puestas.
func _con_gafas_y_practica() -> PruebaXR.OpenXRFalso:
	var xr := PruebaXR.OpenXRFalso.new()
	xr.estado = CicloSesionXR.FOCUSED
	_rig().es_android = true
	_rig().usar_interfaz_xr(xr)
	await wait_physics_frames(1)
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	assert_true(GestorSesion.iniciar_sesion())
	await wait_physics_frames(2)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	return xr


func _botones_de_la_pausa() -> Array[Button]:
	var salida: Array[Button] = []
	for nodo in _interfaz().menu_pausa.find_children("*", "Button", true, false):
		var boton := nodo as Button
		if boton.is_visible_in_tree() and not boton.disabled and boton.size.x > 1.0:
			salida.append(boton)
	return salida


## Apunta con un rayo desde `origen` al centro de cada botón de la pausa, aprieta (y suelta
## fuera, sin activar nada) y comprueba que solo ese botón recibe el «apretado».
func _comprobar_rayos(origen_fijo: Variant) -> int:
	var pausa := _interfaz().panel_pausa
	var botones := _botones_de_la_pausa()
	_apretados.clear()
	for boton in botones:
		if not _escuchados.has(boton.get_instance_id()):
			_escuchados[boton.get_instance_id()] = true
			boton.button_down.connect(func() -> void: _apretados.append(boton))
	var maqueta := Vector2(pausa.tamano_maqueta())
	var aciertos := 0
	for boton in botones:
		_apretados.clear()
		var c := boton.get_global_rect().get_center()
		var local := Vector3((c.x / maqueta.x - 0.5) * pausa.tamano_m.x, (0.5 - c.y / maqueta.y) * pausa.tamano_m.y, 0.0)
		var objetivo := pausa.global_transform * local
		var origen: Vector3 = origen_fijo if origen_fijo is Vector3 else pausa.global_transform * (local + DESDE_M)
		var puntero := PunteroMenu.new()
		var impacto := puntero.actualizar(get_tree(), origen, (objetivo - origen).normalized())
		assert_false(impacto.is_empty(), "el rayo a «%s» corta la pausa" % boton.text)
		if impacto.is_empty():
			continue
		await get_tree().process_frame
		puntero.pulsar(true)
		pausa.enviar_movimiento(Vector2(-1000.0, -1000.0), true)
		pausa.enviar_boton(Vector2(-1000.0, -1000.0), false)
		puntero.pulsado = false
		pausa.enviar_salida()
		assert_eq(_apretados.size(), 1, "el rayo al centro de «%s» aprieta un solo botón (apretados: %s)" % [
				boton.text, _apretados.map(func(b: BaseButton) -> String: return b.text)])
		if _apretados.size() == 1:
			assert_eq(_apretados[0], boton, "se aprieta «%s» y no «%s»" % [boton.text, _apretados[0].text])
			aciertos += 1
	return aciertos


# --- Pausa al quitarse y ponerse las gafas ------------------------------------------------------

func _distancia_esperada_m() -> float:
	return Vector2(_interfaz().distancia_pausa_escritorio_m, _interfaz().bajada_pausa_m).length()


## Quitarse las gafas abre la pausa con la pose de ese momento (gafas en la mesa); al volver,
## el sistema recentra y la persona queda en otro sitio respecto al mundo. La pausa tiene que
## estar delante de los ojos de ahora y el rayo acertar en cada botón.
func test_pausa_tras_perder_y_recuperar_el_foco_esta_delante_y_acierta() -> void:
	var xr := await _con_gafas_y_practica()
	var camara := _interfaz().get_viewport().get_camera_3d()
	var rig_antes := _rig().global_transform
	_rig().global_transform = Transform3D(Basis(Vector3.UP, 2.0), rig_antes.origin + Vector3(1.5, -0.8, 2.0))
	xr.quitarse_gafas()
	_rig()._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(_interfaz().pausa_abierta(), "la pausa se abre al perder el foco")
	var pausa := _interfaz().panel_pausa
	var distancia_en_la_mesa := camara.global_position.distance_to(pausa.global_position)
	# Al volver, la persona está donde estaba antes de quitarse las gafas.
	_rig()._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_rig().global_transform = rig_antes
	xr.ponerse_gafas()
	await wait_physics_frames(2)
	assert_true(_rig().gafas_en_uso())
	assert_true(_interfaz().pausa_abierta(), "la pausa espera a Continuar")
	assert_almost_eq(camara.global_position.distance_to(pausa.global_position), _distancia_esperada_m(), 0.05,
			"la pausa está delante de los ojos de ahora (a la espera estaba a %.2f m)" % distancia_en_la_mesa)
	var hacia_ojos := (camara.global_position - pausa.global_position).normalized()
	assert_gt(pausa.global_transform.basis.z.dot(hacia_ojos), 0.95, "la cara visible mira al alumno")
	# El rayo sale de los ojos, como al mirar un botón y apuntarlo.
	var aciertos: int = await _comprobar_rayos(camara.global_position)
	assert_eq(aciertos, _botones_de_la_pausa().size(), "cada botón de la pausa se acierta con el rayo")
	assert_gte(aciertos, 5)
	# Y con el rayo oblicuo de un mando.
	assert_eq(await _comprobar_rayos(null), aciertos)
	_interfaz().menu_pausa.elegir(MenuPausa.OPCION_CONTINUAR)
	assert_false(GestorSesion.en_pausa(), "Continuar no deja ninguna pausa colgada (%s)" % GestorSesion.motivo_pausa())


func test_pausa_se_recoloca_si_se_recentra_el_espacio() -> void:
	await _con_gafas_y_practica()
	var camara := _interfaz().get_viewport().get_camera_3d()
	_interfaz().abrir_pausa("prueba")
	var rig_antes := _rig().global_transform
	_rig().global_transform = Transform3D(Basis(Vector3.UP, 1.2), rig_antes.origin + Vector3(0.0, 0.0, 1.0))
	await wait_physics_frames(1)
	var lejos := camara.global_position.distance_to(_interfaz().panel_pausa.global_position)
	assert_gt(lejos, _distancia_esperada_m() + 0.3, "tras mover a la persona la pausa se queda atrás")
	_rig().pose_recentrada.emit()
	await wait_process_frames(3)
	assert_almost_eq(camara.global_position.distance_to(_interfaz().panel_pausa.global_position),
			_distancia_esperada_m(), 0.05, "tras recentrar, la pausa vuelve a estar delante")
