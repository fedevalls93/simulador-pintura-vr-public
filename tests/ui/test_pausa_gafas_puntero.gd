extends GutTest
## La pausa que se abre al quitarse las gafas (OpenXR simulado, como en
## tests/ui/test_menus_flotantes.gd): al volver, y tras recentrar el espacio de referencia,
## la pausa está en su sitio de la pared (o delante de los ojos de ahora, si el alumno no la tiene a la
## vista) y el rayo acierta en cada botón, con los paneles flotantes a la resolución reducida de las
## Pico. Antes el rayo caía al 75 % del sitio y la pausa se quedaba donde estaba la cabeza al perder el
## foco.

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

## Dónde tiene que estar la pausa abierta: en su sitio de la pared si el alumno la tiene a la vista y, si
## no, delante de él (AnclajePanel.abrir()). Y que el rayo acierta en cada botón desde los ojos y desde un
## mando.
func _comprobar_pausa_en_su_sitio(camara: Camera3D, esperada_acoplada: bool, descripcion: String) -> void:
	var pausa := _interfaz().panel_pausa
	assert_eq(pausa.anclaje.acoplado, esperada_acoplada, "%s: %s" % [descripcion, "acoplada a la pared" if esperada_acoplada else "delante del alumno"])
	if esperada_acoplada:
		assert_true(pausa.global_position.is_equal_approx(pausa.anclaje.transformacion_acoplada().origin), "%s: en su sitio de la pared" % descripcion)
	else:
		var al_panel := pausa.global_position - camara.global_position
		assert_almost_eq(al_panel.length(), Vector2(_interfaz().configuracion_anclajes.distancia_delante_escritorio_m,
				_interfaz().configuracion_anclajes.bajada_delante_m).length(), 0.05, "%s: a la distancia de delante" % descripcion)
		assert_gt(al_panel.normalized().dot(-camara.global_transform.basis.z), 0.9, "%s: justo delante de la mirada" % descripcion)
		assert_gt(pausa.global_transform.basis.z.dot(-al_panel.normalized()), 0.95, "%s: mirando al alumno" % descripcion)
	# El rayo sale de los ojos, como al mirar un botón y apuntarlo.
	var aciertos: int = await _comprobar_rayos(camara.global_position)
	assert_eq(aciertos, _botones_de_la_pausa().size(), "%s: cada botón de la pausa se acierta con el rayo" % descripcion)
	assert_gte(aciertos, 5)
	# Y con el rayo oblicuo de un mando.
	assert_eq(await _comprobar_rayos(null), aciertos, "%s: y con el rayo oblicuo de un mando" % descripcion)


## Quitarse las gafas abre la pausa con la pose de ese momento (gafas en la mesa); al volver, el sistema
## recentra y la persona queda en otro sitio respecto al mundo. La pausa sale acoplada a su pared si el
## alumno la tiene a la vista y el rayo acierta en cada botón.
func test_pausa_tras_perder_y_recuperar_el_foco_sale_acoplada_y_acierta() -> void:
	var xr := await _con_gafas_y_practica()
	var camara := _interfaz().get_viewport().get_camera_3d()
	var rig_antes := _rig().global_transform
	_rig().global_transform = Transform3D(Basis(Vector3.UP, 2.0), rig_antes.origin + Vector3(1.5, -0.8, 2.0))
	xr.quitarse_gafas()
	_rig()._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(_interfaz().pausa_abierta(), "la pausa se abre al perder el foco")
	# Al volver, la persona está donde estaba antes de quitarse las gafas.
	_rig()._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_rig().global_transform = rig_antes
	xr.ponerse_gafas()
	await wait_physics_frames(2)
	assert_true(_rig().gafas_en_uso())
	assert_true(_interfaz().pausa_abierta(), "la pausa espera a Continuar")
	assert_true(_interfaz().panel_pausa.anclaje.pared_a_la_vista(), "mirando a la pieza, la pared de la pausa se ve")
	await _comprobar_pausa_en_su_sitio(camara, true, "tras recuperar el foco")
	_interfaz().menu_pausa.elegir(MenuPausa.OPCION_CONTINUAR)
	assert_false(GestorSesion.en_pausa(), "Continuar no deja ninguna pausa colgada (%s)" % GestorSesion.motivo_pausa())


## Si al volver a ponerse las gafas el alumno mira hacia otro lado (su pared no está a la vista), la
## pausa aparece delante de él, y el rayo acierta igual.
func test_pausa_tras_recuperar_el_foco_mirando_a_otro_lado_aparece_delante_y_acierta() -> void:
	var xr := await _con_gafas_y_practica()
	var camara := _interfaz().get_viewport().get_camera_3d()
	var rig_antes := _rig().global_transform
	xr.quitarse_gafas()
	_rig()._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_rig()._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	# La persona vuelve mirando hacia el otro lado (de espaldas a la pieza).
	_rig().global_transform = Transform3D(rig_antes.basis * Basis(Vector3.UP, PI), rig_antes.origin)
	xr.ponerse_gafas()
	await wait_physics_frames(2)
	assert_false(_interfaz().panel_pausa.anclaje.pared_a_la_vista(), "de espaldas, su pared no se ve")
	await _comprobar_pausa_en_su_sitio(camara, false, "tras recuperar el foco de espaldas")
	# «Volver a la pared» la acopla; el rayo sigue acertando.
	_interfaz().panel_pausa.anclaje.boton_volver.pressed.emit()
	assert_true(_interfaz().panel_pausa.anclaje.acoplado)
	assert_gte(await _comprobar_rayos(camara.global_position), 5)


func test_pausa_se_recoloca_si_se_recentra_el_espacio() -> void:
	await _con_gafas_y_practica()
	var camara := _interfaz().get_viewport().get_camera_3d()
	_interfaz().abrir_pausa("prueba")
	var rig_antes := _rig().global_transform
	# El sistema recentra: la persona queda de espaldas a lo que veía y la pared ya no está a la vista.
	_rig().global_transform = Transform3D(rig_antes.basis * Basis(Vector3.UP, PI), rig_antes.origin)
	await wait_physics_frames(1)
	_rig().pose_recentrada.emit()
	await wait_process_frames(3)
	assert_false(_interfaz().panel_pausa.anclaje.pared_a_la_vista())
	await _comprobar_pausa_en_su_sitio(camara, false, "tras recentrar (de espaldas)")
	# Recentra otra vez, ahora mirando a la pieza: vuelve a su sitio de la pared.
	_rig().global_transform = rig_antes
	await wait_physics_frames(1)
	_rig().pose_recentrada.emit()
	await wait_process_frames(3)
	assert_true(_interfaz().panel_pausa.anclaje.pared_a_la_vista())
	await _comprobar_pausa_en_su_sitio(camara, true, "tras recentrar mirando a la pieza")
