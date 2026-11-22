extends GutTest
## El tutorial dentro de la escena principal (core/principal.tscn) en modo
## escritorio y con los módulos de verdad: se abre desde el menú, la línea guía
## se pega a la cara de la pieza, el anillo de distancia sigue a la pistola, la
## bola de ritmo avanza con el gatillo, dos pasadas rectas con el ratón superan el
## paso 2 y la práctica termina sola con la evaluación real. En examen no se ve
## ninguna guía.
##
## Como tests/test_escena_principal.gd: mapa pequeño en CPU (headless) y la escena
## en un SubViewport propio para que los eventos de ratón le lleguen como en el programa.

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_tutorial_escena.json"
const RUTA_PROGRESO := "user://tests/progreso_tutorial_escena.json"
const CARPETA_INFORMES := "user://tests/informes_tutorial_escena"
const CARPETA_RECUPERACION := "user://tests/recuperacion_tutorial_escena"
const HZ := 90.0
const ALUMNO := "Marc Prueba"

var _vista: SubViewport
var _principal: Node3D
var _resolucion_cpu := 0
var _carpeta_informes := ""
var _ruta_progreso := ""
## Se guarda la ficha del tutorial para que siga en la caché de recursos (con la
## ruta de progreso de prueba) mientras duran estos tests.
var _ficha_tutorial: FichaTutorial = null
var _fisica_hz := 0
## Recursos de data/ que se cambian: se retienen para que Godot no los descargue
## (si no, al recargarlos vuelven los valores de data/: resolución normal y carpeta
## real de informes).
var _ajustes_pintura: AjustesPintura
var _criterios: CriteriosEvaluacion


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
	_ajustes_pintura.resolucion_maxima_cpu = 64
	_criterios = Fichas.criterios("por_defecto")
	_carpeta_informes = _criterios.carpeta_informes
	_criterios.carpeta_informes = CARPETA_INFORMES
	# La escena carga la ficha del tutorial de data/ (recurso compartido): su
	# progreso va a un fichero de prueba mientras duran estos tests.
	_ficha_tutorial = load(ControladorTutorial.RUTA_FICHA) as FichaTutorial
	_ruta_progreso = _ficha_tutorial.ruta_progreso
	_ficha_tutorial.ruta_progreso = RUTA_PROGRESO
	_fisica_hz = Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = int(HZ)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	_criterios.carpeta_informes = _carpeta_informes
	_ajustes_pintura = null
	_criterios = null
	_ficha_tutorial.ruta_progreso = _ruta_progreso
	_ficha_tutorial = null
	Engine.physics_ticks_per_second = _fisica_hz
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_PROGRESO)
	_borrar(ProjectSettings.globalize_path(CARPETA_INFORMES))
	_borrar(ProjectSettings.globalize_path(CARPETA_RECUPERACION))
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	DirAccess.remove_absolute(RUTA_PROGRESO)
	GestorSesion.restablecer()
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(2)


func after_each() -> void:
	GestorSesion.restablecer()


func _tutorial() -> ControladorTutorial:
	return _principal.get_node("Tutorial") as ControladorTutorial


func _rig() -> RigAlumno:
	return _principal.get("rig")


func _pistola() -> Pistola:
	return _principal.get("pistola")


func _puesto() -> PuestoPieza:
	return _principal.get("puesto")


func _interfaz() -> InterfazSesion:
	return _principal.get("interfaz")


func _pantalla() -> Control:
	return _interfaz().menu.pantalla_actual


func _mover_raton(posicion: Vector2) -> void:
	var evento := InputEventMouseMotion.new()
	evento.position = posicion
	evento.global_position = posicion
	_vista.push_input(evento)


func _clic(posicion: Vector2, pulsado: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = pulsado
	evento.position = posicion
	evento.global_position = posicion
	_vista.push_input(evento)


## Cursor para que la pistola apunte a (x, y) del puesto (ver test_escena_principal.gd).
func _cursor_para(x_m: float, y_m: float) -> Vector2:
	var camara := _rig().obtener_camara_escritorio()
	var escritorio := _rig().get_node("Escritorio") as ControlEscritorio
	var objetivo := camara.global_transform.affine_inverse() * (_puesto().global_transform * Vector3(x_m, y_m, 0.0))
	var desfase := escritorio.desplazamiento_herramienta + _pistola().posicion_boquilla_local()
	var en_plano := Vector3(objetivo.x - desfase.x, objetivo.y - desfase.y, -escritorio.distancia_herramienta_m)
	return camara.unproject_position(camara.global_transform * en_plano)


## Pasada horizontal con el ratón a 0,45 m/s: aprieta fuera de la pieza, espera a
## que la rampa del gatillo llegue arriba, cruza y suelta fuera.
func _pasada_con_raton(y: float, x0: float, x1: float, comprobar_ritmo: bool = false) -> void:
	var inicio := _cursor_para(x0, y)
	_mover_raton(inicio)
	await wait_physics_frames(2)
	_clic(inicio, true)
	await wait_physics_frames(30)
	# Un paso de ratón por cada paso de física (la pistola sigue al ratón en la física).
	var paso := 0.45 / HZ
	var pasos := ceili(absf(x1 - x0) / paso)
	for i in pasos + 1:
		await get_tree().physics_frame
		_mover_raton(_cursor_para(lerpf(x0, x1, float(i) / pasos), y))
		if comprobar_ritmo and i == pasos >> 1:
			var ritmo := _tutorial().guias.ritmo
			assert_true(ritmo.visible and ritmo.avanzando, "a mitad de pasada la bola de ritmo avanza")
	await wait_physics_frames(2)
	_clic(_cursor_para(x1, y), false)
	await wait_physics_frames(20)


## Como la opción Tutorial de la portada: pide el nombre y entra.
func _entrar_en_el_tutorial() -> PantallaTutorialPasos:
	assert_true(_interfaz().menu.preparar_tutorial(), "la escena principal tiene tutorial")
	var alumno := _pantalla() as PantallaAlumno
	assert_not_null(alumno)
	alumno.campo.text = ALUMNO
	alumno.campo.text_changed.emit(ALUMNO)
	alumno.boton_siguiente.pressed.emit()
	return _pantalla() as PantallaTutorialPasos


func _en_lista_desplazable(control: Control) -> bool:
	var padre := control.get_parent()
	while padre != null:
		if padre is ScrollContainer:
			return true
		padre = padre.get_parent()
	return false


func _cabe_en_el_panel(botones: Array) -> void:
	await wait_process_frames(3)
	var tamano := Vector2(_interfaz().panel.viewport.size)
	for boton: Button in botones:
		if boton == null or not boton.visible:
			continue
		var caja := boton.get_global_rect()
		var panel := Rect2(Vector2.ZERO, tamano)
		if _en_lista_desplazable(boton):
			# Dentro de una lista se llega desplazando: en vertical no hace falta que se vea ya,
			# en horizontal tiene que caber (los menús no se desplazan de lado).
			assert_true(caja.position.x >= panel.position.x and caja.end.x <= panel.end.x,
					"el botón '%s' cabe a lo ancho del panel (%s en %s)" % [boton.text, caja, tamano])
		else:
			assert_true(panel.encloses(caja), "el botón '%s' cabe en el panel (%s en %s)" % [boton.text, caja, tamano])


# --- Tests ---------------------------------------------------------------------

func test_se_abre_desde_el_menu_y_cabe_en_el_panel() -> void:
	assert_not_null(_tutorial(), "core/principal.tscn monta el tutorial")
	assert_eq(_tutorial().progreso.ruta, RUTA_PROGRESO, "el progreso de los tests no va al fichero de verdad")
	var pasos := _entrar_en_el_tutorial()
	assert_not_null(pasos)
	assert_eq(_puesto().obtener_pieza().ficha.id, "panel_plano", "monta en el caballete la pieza del paso")
	var botones: Array = [pasos.boton_empezar, pasos.boton_salir]
	botones.append_array(pasos.botones_paso)
	await _cabe_en_el_panel(botones)


func test_paso_de_pasada_recta_con_las_guias_sobre_la_pieza() -> void:
	var tutorial := _tutorial()
	_entrar_en_el_tutorial()
	tutorial.progreso.registrar_intento(ALUMNO, "distancia", true, {})
	tutorial.seleccionar_paso(1)
	assert_true(tutorial.empezar_paso(1))
	await wait_physics_frames(3)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	assert_is(_pantalla(), PantallaTutorialPintando)

	# Línea guía por el centro de la pieza, pegada a su cara y más larga que ella.
	var linea := tutorial.guias.linea
	assert_true(linea.visible, "se ve la línea guía")
	var centro := linea.puntos_locales.size() >> 1
	assert_eq(linea.sobre_pieza[centro], 1, "el rayo encuentra la pieza")
	assert_almost_eq(linea.puntos_locales[centro].y, 0.0, 0.001, "por el centro de la pieza")
	assert_almost_eq(linea.puntos_locales[centro].z, 0.001, 0.002, "sobre la cara (chapa de 2 mm)")
	assert_eq(linea.sobre_pieza[0], 0, "empieza fuera de la chapa")
	assert_eq(linea.sobre_pieza[linea.sobre_pieza.size() - 1], 0, "y acaba fuera")
	assert_almost_eq(linea.punto_global(0.0), _puesto().obtener_pieza().global_transform * Vector3(0.0, 0.0, 0.004), Vector3.ONE * 0.003)

	# Anillo de distancia donde apunta la pistola.
	var altura := _puesto().altura_m
	_mover_raton(_cursor_para(0.0, altura))
	await wait_physics_frames(4)
	var distancia := tutorial.guias.distancia
	var m := _pistola().obtener_ultima_telemetria()
	assert_true(m.apunta_a_pieza)
	assert_true(distancia.visible, "se ve el anillo de distancia")
	assert_eq(distancia.estado, MonitorEnVivo.OPTIMO, "verde: la pistola empieza a 17 cm")
	assert_almost_eq(distancia.global_position, m.punto_impacto_m, Vector3.ONE * 0.01)
	assert_string_contains(distancia.texto, "cm")
	assert_true(tutorial.guias.ritmo.visible, "la bola de ritmo espera en un extremo de la línea")
	assert_false(tutorial.guias.ritmo.avanzando)

	# Dos pasadas rectas con el ratón: ida y vuelta por la línea.
	var comprobador := tutorial.comprobador as ComprobadorTutorialPasada
	await _pasada_con_raton(altura, -0.45, 0.45, true)
	assert_eq(comprobador.pasadas_hechas, 1, "se detecta la pasada")
	gut.p("Primera pasada: %s" % comprobador.aviso)
	assert_eq(comprobador.buenas_seguidas, 1, "pasada recta, a 0,45 m/s, de fuera a fuera: buena")
	await _pasada_con_raton(altura, 0.45, -0.45)
	gut.p("Segunda pasada: %s" % comprobador.aviso)
	assert_true(comprobador.superado(), "dos pasadas buenas seguidas")

	# Termina sola y la evalúa evaluation/ de verdad.
	await wait_until(func() -> bool: return GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS, 30.0)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_RESULTADOS)
	assert_not_null(GestorSesion.ultimo_resultado, "evaluation/ ha contestado")
	assert_false(tutorial.guias.alguna_visible(), "en resultados no hay guías")
	var resultado := _pantalla() as PantallaTutorialResultado
	assert_not_null(resultado)
	if resultado != null:
		assert_true(resultado.superado)
		await _cabe_en_el_panel([resultado.boton_volver, resultado.boton_repetir, resultado.boton_siguiente])
	assert_true(ProgresoTutorial.new(RUTA_PROGRESO).superado(ALUMNO, "pasada_recta"))


func test_en_examen_no_hay_guias_y_en_aprendizaje_si() -> void:
	var tutorial := _tutorial()
	GestorSesion.establecer_alumno(ALUMNO)
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	var altura := _puesto().altura_m
	for modo: StringName in [GestorSesion.MODO_EXAMEN, GestorSesion.MODO_APRENDIZAJE]:
		GestorSesion.establecer_modo(modo)
		assert_true(GestorSesion.iniciar_sesion())
		await wait_physics_frames(3)
		_mover_raton(_cursor_para(0.0, altura))
		await wait_physics_frames(4)
		assert_true(_pistola().obtener_ultima_telemetria().apunta_a_pieza)
		if modo == GestorSesion.MODO_EXAMEN:
			assert_false(tutorial.guias.alguna_visible(), "examen: ni anillo, ni línea, ni bola")
		else:
			assert_true(tutorial.guias.distancia.visible, "aprendizaje: anillo de distancia")
			assert_true(tutorial.guias.linea.visible, "aprendizaje: línea de la primera pasada")
			var franja := PlanificadorPasadasTutorial.anchura_franja_inicial(GestorSesion.pistola, Fichas.criterios("por_defecto"))
			assert_almost_eq(tutorial.guias.linea.y_m, PlanificadorPasadasTutorial.primera_altura(0.4, franja, 0.0), 0.001,
				"la primera pasada apunta al borde de arriba")
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
		await wait_physics_frames(1)
		assert_false(tutorial.guias.alguna_visible())


func _borrar(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for sub in dir.get_directories():
		_borrar(ruta.path_join(sub))
	for fichero in dir.get_files():
		dir.remove(fichero)
	DirAccess.remove_absolute(ruta)
