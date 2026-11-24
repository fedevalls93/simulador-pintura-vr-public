extends GutTest
## Recorrido completo en modo escritorio con TODAS las piezas de data/piezas/, en la
## escena principal y con los módulos de verdad: para cada pieza, elegirla en el
## menú, pintarla con el ratón, terminar, comprobar la nota y el informe, y abrir y
## cerrar su repetición. Al final, desde los resultados, «Siguiente alumno» y entrar
## en el tutorial desde la pantalla de práctica rápida.
##
## Como tests/test_escena_principal.gd: motor de pintura de CPU con un mapa pequeño
## (headless), la escena en un SubViewport propio y carpetas de prueba para
## informes, historial y recuperación (no se toca nada de las carpetas reales).

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_todas_las_piezas.json"
const CARPETA_INFORMES := "user://tests/informes_todas_las_piezas"
const CARPETA_RECUPERACION := "user://tests/recuperacion_todas_las_piezas"
const RUTA_PROGRESO := "user://tests/progreso_tutorial_todas_las_piezas.json"
const HZ := 90.0
const ALUMNO := "Prueba Piezas"

var _vista: SubViewport
var _principal: Node3D
var _fisica_hz := 0
## Recursos de data/ que se cambian: se retienen para que Godot no los descargue
## (al recargarlos volverían los valores de data/).
var _ajustes_pintura: AjustesPintura
var _criterios: CriteriosEvaluacion
var _ficha_tutorial: FichaTutorial
var _resolucion_cpu := 0
var _carpeta_informes := ""
var _ruta_progreso := ""


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	# Este test pinta y evalúa de punta a punta: sin la mesa de preparación (con ella, el depósito de la pistola empezaría vacío si no se mezcla).
	config.rutina_fisica_activa = false
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	config.practica_rapida = true
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	_ajustes_pintura = AjustesPintura.por_defecto()
	_resolucion_cpu = _ajustes_pintura.resolucion_maxima_cpu
	_ajustes_pintura.resolucion_maxima_cpu = 64
	_criterios = Fichas.criterios("por_defecto")
	_carpeta_informes = _criterios.carpeta_informes
	_criterios.carpeta_informes = CARPETA_INFORMES
	_ficha_tutorial = load(ControladorTutorial.RUTA_FICHA) as FichaTutorial
	_ruta_progreso = _ficha_tutorial.ruta_progreso
	_ficha_tutorial.ruta_progreso = RUTA_PROGRESO
	_fisica_hz = Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = int(HZ)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	_criterios.carpeta_informes = _carpeta_informes
	_ficha_tutorial.ruta_progreso = _ruta_progreso
	_ajustes_pintura = null
	_criterios = null
	_ficha_tutorial = null
	Engine.physics_ticks_per_second = _fisica_hz
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_PROGRESO)
	_borrar(ProjectSettings.globalize_path(CARPETA_INFORMES))
	_borrar(ProjectSettings.globalize_path(CARPETA_RECUPERACION))
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(2)


func _rig() -> RigAlumno:
	return _principal.get("rig")


func _pistola() -> Pistola:
	return _principal.get("pistola")


func _puesto() -> PuestoPieza:
	return _principal.get("puesto")


func _pantalla() -> Control:
	return (_principal.get("interfaz") as InterfazSesion).menu.pantalla_actual


func _repeticion() -> Repeticion:
	return _principal.get_node("Repeticion") as Repeticion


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


## Cursor para que la pintura caiga en (x, y) del plano z = 0 del puesto (la cara
## de todas las piezas, ver pieces/README.md). Igual que en test_escena_principal.gd.
func _cursor_para(x_m: float, y_m: float) -> Vector2:
	var camara := _rig().obtener_camara_escritorio()
	var escritorio := _rig().get_node("Escritorio") as ControlEscritorio
	var objetivo := camara.global_transform.affine_inverse() * (_puesto().global_transform * Vector3(x_m, y_m, 0.0))
	var desfase := escritorio.desplazamiento_herramienta + _pistola().posicion_boquilla_local()
	var en_plano := Vector3(objetivo.x - desfase.x, objetivo.y - desfase.y, -escritorio.distancia_herramienta_m)
	return camara.unproject_position(camara.global_transform * en_plano)


## Centro y media anchura de la cara de la pieza montada, en coordenadas del puesto.
func _cara_de_la_pieza(pieza: PiezaMontada) -> Rect2:
	var malla := pieza.obtener_malla()
	var caja := _puesto().global_transform.affine_inverse() * (malla.global_transform * malla.get_aabb())
	return Rect2(caja.position.x, caja.position.y, caja.size.x, caja.size.y)


func _pintar(cara: Rect2) -> void:
	var centro := cara.get_center()
	var media_anchura := minf(0.25, cara.size.x / 2.0 - 0.05)
	var separacion := minf(0.08, cara.size.y / 4.0)
	var paso := 0.45 / HZ
	for k in 3:
		var y := centro.y + separacion * (1 - k)
		var x0 := centro.x - media_anchura - 0.1 if k % 2 == 0 else centro.x + media_anchura + 0.1
		var x1 := 2.0 * centro.x - x0
		var inicio := _cursor_para(x0, y)
		_mover_raton(inicio)
		await wait_physics_frames(1)
		_clic(inicio, true)
		var pasos := ceili(absf(x1 - x0) / paso)
		for i in pasos + 1:
			_mover_raton(_cursor_para(lerpf(x0, x1, float(i) / pasos), y))
			await wait_physics_frames(1)
		_clic(_cursor_para(x1, y), false)
		await wait_physics_frames(10)


func test_todas_las_piezas_se_pintan_evaluan_y_se_repiten() -> void:
	var ids := Fichas.listar("piezas")
	assert_gte(ids.size(), 9, "las tres piezas de prueba y las seis aeronáuticas")
	assert_true(GestorSesion.establecer_alumno(ALUMNO))
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	for id: String in ids:
		gut.p("Pieza: %s" % id)
		EventBus.pieza_seleccionada.emit(Fichas.pieza(id))
		await wait_physics_frames(2)
		assert_true(GestorSesion.iniciar_sesion(), "%s: empieza la práctica" % id)
		await wait_physics_frames(2)
		assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO, id)
		var pieza := _puesto().obtener_pieza()
		assert_not_null(pieza, "%s: montada en su soporte" % id)
		if pieza == null:
			continue
		var superficie := pieza.obtener_malla().get_node_or_null("SuperficiePintable") as SuperficiePintable
		assert_true(superficie != null and superficie.esta_lista(), "%s: paint/ preparado" % id)
		await _pintar(_cara_de_la_pieza(pieza))
		if superficie != null:
			assert_gt(float(superficie.contabilidad()["pintura_depositada_ml"]), 0.05, "%s: se ha pintado" % id)

		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)
		await wait_until(func() -> bool: return GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS, 30.0)
		var r := GestorSesion.ultimo_resultado as ResultadoEvaluacionCompleto
		assert_not_null(r, "%s: evaluation/ da nota" % id)
		if r == null:
			continue
		assert_eq(r.pieza_id, id)
		assert_eq(r.modo, "aprendizaje", "%s: el informe lleva el modo" % id)
		assert_between(r.nota, 0.0, r.nota_maxima, id)
		assert_gt(r.espesor_medio_um, 0.0, "%s: hay espesor" % id)
		for clave: String in ["json", "csv", "png"]:
			assert_true(r.rutas_informe.has(clave) and FileAccess.file_exists(r.rutas_informe[clave]),
					"%s: informe %s guardado" % [id, clave])
		assert_true(String(r.rutas_informe.get("json", "")).begins_with(CARPETA_INFORMES),
				"%s: en la carpeta de prueba, no en la real" % id)

		# La repetición de esa práctica se abre y se cierra dejando la pieza como estaba.
		var resultados := _pantalla() as PantallaResultados
		if resultados != null:
			resultados.completar_construccion()
		assert_not_null(resultados, "%s: pantalla de resultados" % id)
		await wait_until(func() -> bool: return _repeticion().hay_grabacion_de(r), 10.0)
		assert_true(_repeticion().abrir_resultado(r), "%s: se abre la repetición" % id)
		await wait_physics_frames(5)
		assert_true(_repeticion().esta_abierta())
		_repeticion().cerrar()
		await wait_physics_frames(2)
		assert_false(_repeticion().esta_abierta())
		assert_true(GestorSesion.volver_al_menu())
		await wait_physics_frames(1)

	# Siguiente alumno desde resultados (práctica rápida) y, desde ahí, el tutorial.
	assert_true(GestorSesion.iniciar_sesion())
	await wait_physics_frames(2)
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)
	await wait_until(func() -> bool: return GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS, 30.0)
	var final := _pantalla() as PantallaResultados
	if final != null:
		final.completar_construccion()
	assert_not_null(final)
	if final == null:
		return
	final.boton_siguiente_alumno.pressed.emit()
	await wait_physics_frames(1)
	var rapida := _pantalla() as AsistentePasos
	assert_true(rapida != null and rapida.ficha.id == MenuSesion.ASISTENTE_PRACTICA_RAPIDA, "con práctica rápida, su asistente corto")
	if rapida == null:
		return
	var menu := (_principal.get("interfaz") as InterfazSesion).menu
	menu.eleccion_rapida.elegir_nombre("Siguiente Prueba")
	rapida.ir_a(rapida.ficha.indice(MenuSesion.PASO_RESUMEN))
	var resumen := rapida.find_child("ResumenPracticaRapida", true, false) as ResumenPracticaRapida
	assert_not_null(resumen)
	assert_true(resumen.boton_tutorial.visible, "desde la práctica rápida se llega al tutorial")
	await wait_process_frames(3)
	var panel := (_principal.get("interfaz") as InterfazSesion).panel
	var tamano := Rect2(Vector2.ZERO, Vector2(panel.viewport.size))
	for boton: Button in [resumen.boton_tutorial, resumen.boton_cambiar, rapida.boton_aceptar]:
		assert_true(tamano.encloses(boton.get_global_rect()),
				"el botón '%s' cabe en el panel (%s en %s)" % [boton.text, boton.get_global_rect(), tamano.size])
		assert_gte(boton.size.y, 56.0, "'%s' se puede pulsar con el rayo" % boton.text)
	resumen.boton_tutorial.pressed.emit()
	await wait_physics_frames(1)
	assert_eq(GestorSesion.modo, GestorSesion.MODO_TUTORIAL)
	assert_is(_pantalla(), PantallaTutorialPasos, "el menú enseña los pasos del tutorial")


func _borrar(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for sub in dir.get_directories():
		_borrar(ruta.path_join(sub))
	for fichero in dir.get_files():
		dir.remove(fichero)
	DirAccess.remove_absolute(ruta)
