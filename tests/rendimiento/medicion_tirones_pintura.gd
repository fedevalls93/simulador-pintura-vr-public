extends GutTest
## Medición (no es un test: no lo ejecuta tools/check.sh) de los tirones de paint/ en
## el recorrido real, con la escena principal y el contador de tirones del autoload
## Rendimiento: elegir la pieza en el menú, pulsar Empezar casi enseguida (el peor
## caso), cuenta atrás de verdad, una pasada con el ratón, terminar y esperar la nota.
## Escribe en el registro de GUT cada tirón con su fase y los sistemas que trabajaron.
## Las cifras de docs/rendimiento.md salen de aquí.
##
## Sin pantalla (motor de pintura de CPU, mapa de 256):
##     tools/bin/godot --headless --path . --xr-mode off -s res://addons/gut/gut_cmdln.gd \
##         -gtest=res://tests/rendimiento/medicion_tirones_pintura.gd -gexit
## Con la tarjeta gráfica (motor de GPU, mapas de 1024 o 2048 como en el PC); en Linux
## sin tarjeta, con Vulkan por software (docs/dependencias.md):
##     VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a tools/bin/godot \
##         --path . --xr-mode off --rendering-driver vulkan -s res://addons/gut/gut_cmdln.gd \
##         -gtest=res://tests/rendimiento/medicion_tirones_pintura.gd -gexit
## Las piezas que se miden se cambian con la variable de entorno MEDIR_PIEZAS
## (ids separados por comas; por defecto panel_plano). Con el motor de CPU no se
## pinta (pintar en CPU es lento a propósito y taparía lo que se quiere medir).

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_medicion_tirones.json"
const CARPETA_INFORMES := "user://tests/informes_medicion_tirones"
const CARPETA_RECUPERACION := "user://tests/recuperacion_medicion_tirones"
const HZ := 90.0
## Tamaño de la vista de la escena: pequeño, para que el render por software no
## haga largos todos los frames.
const LADO_VISTA := Vector2i(320, 180)

var _vista: SubViewport
var _principal: Node3D
var _fisica_hz := 0
var _criterios: CriteriosEvaluacion
var _carpeta_informes := ""


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	# Esta práctica es de pintura: sin la mesa de preparación (con ella, el depósito de la pistola empezaría vacío si no se mezcla).
	config.rutina_fisica_activa = false
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	_criterios = Fichas.criterios("por_defecto")
	_carpeta_informes = _criterios.carpeta_informes
	_criterios.carpeta_informes = CARPETA_INFORMES
	_fisica_hz = Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = int(HZ)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	_criterios.carpeta_informes = _carpeta_informes
	_criterios = null
	Engine.physics_ticks_per_second = _fisica_hz
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	_borrar(ProjectSettings.globalize_path(CARPETA_INFORMES))
	_borrar(ProjectSettings.globalize_path(CARPETA_RECUPERACION))
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func test_medir_tirones_de_la_pintura() -> void:
	GestorSesion.restablecer()
	_vista = SubViewport.new()
	_vista.size = LADO_VISTA
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(30)
	assert_true(GestorSesion.establecer_alumno("Medición Tirones"))
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	var piezas := OS.get_environment("MEDIR_PIEZAS")
	if piezas.is_empty():
		piezas = "panel_plano"
	for id in piezas.split(",", false):
		await _medir_pieza(id.strip_edges())
		# La misma pieza otra vez (otro alumno): la geometría ya está horneada.
		await _medir_pieza(id.strip_edges(), true)


## Lo que tarda hornear la geometría de cada pieza a la resolución del PC (en el
## hilo que lo haga). Es el trabajo que antes paraba las gafas al empezar a pintar.
func test_medir_horneado_a_resolucion_de_pc() -> void:
	var piezas := OS.get_environment("MEDIR_PIEZAS")
	if piezas.is_empty():
		piezas = "panel_plano"
	for id in piezas.split(",", false):
		var ficha := Fichas.pieza(id.strip_edges())
		var pieza := CatalogoPiezas.crear(ficha)
		var lado := mini(ficha.resolucion_mapa_espesor, 2048)
		var inicio := Time.get_ticks_usec()
		var geometria := MapaGeometria.new()
		assert_true(geometria.hornear(pieza.obtener_malla().mesh, Transform3D.IDENTITY, lado, lado, 0, 2))
		gut.p("Horneado de %s a %d × %d: %.0f ms" % [id, lado, lado, (Time.get_ticks_usec() - inicio) / 1000.0])
		pieza.free()


func _medir_pieza(id: String, repetida: bool = false) -> void:
	await wait_process_frames(5)
	Rendimiento.reiniciar_contadores()
	var inicio := Time.get_ticks_msec()
	if not repetida:
		EventBus.pieza_seleccionada.emit(Fichas.pieza(id))
	await wait_process_frames(2)
	assert_true(GestorSesion.iniciar_sesion(), "%s: empieza la práctica" % id)
	await wait_until(func() -> bool: return GestorSesion.estado == GestorSesion.ESTADO_PINTANDO, 60.0)
	var hasta_pintar_ms := Time.get_ticks_msec() - inicio
	var pieza := (_principal.get("puesto") as PuestoPieza).obtener_pieza()
	var superficie := pieza.obtener_malla().get_node_or_null("SuperficiePintable") as SuperficiePintable
	await wait_process_frames(5)
	if superficie.usa_gpu():
		await _pasada(pieza)
	await wait_process_frames(5)
	var fin := Time.get_ticks_msec()
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)
	await wait_until(func() -> bool: return GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS, 60.0)
	var evaluar_ms := Time.get_ticks_msec() - fin
	await wait_process_frames(5)
	gut.p("== %s%s: %s, mapa %s, umbral de tirón %.1f ms" % [id, " (repetida)" if repetida else "",
			"GPU" if superficie.usa_gpu() else "CPU", superficie.resolucion(), Rendimiento.umbral_tiron_ms()])
	gut.p("   De elegir la pieza a pintar: %d ms (cuenta atrás de %.0f s). De terminar a la nota: %d ms." % [
			hasta_pintar_ms, GestorSesion.configuracion.segundos_cuenta_atras, evaluar_ms])
	gut.p("   %s" % Rendimiento.resumen())
	for tiron: Dictionary in Rendimiento.tirones:
		gut.p("   Tirón de %.1f ms durante: %s" % [tiron["ms"], tiron["contexto"]])
	var estadisticas := Rendimiento.estadisticas()
	for nombre: String in estadisticas:
		var d: Dictionary = estadisticas[nombre]
		gut.p("   Sección «%s»: máx %.1f ms (%s)" % [nombre, d["max_ms"],
				"hilo principal" if d["hilo_principal"] else "otro hilo"])
	assert_true(GestorSesion.volver_al_menu())


## Una pasada horizontal con el ratón por el centro de la cara de la pieza.
func _pasada(pieza: PiezaMontada) -> void:
	var rig := _principal.get("rig") as RigAlumno
	var pistola := _principal.get("pistola") as Pistola
	var puesto := _principal.get("puesto") as PuestoPieza
	var camara := rig.obtener_camara_escritorio()
	var escritorio := rig.get_node("Escritorio") as ControlEscritorio
	var malla := pieza.obtener_malla()
	var caja := puesto.global_transform.affine_inverse() * (malla.global_transform * malla.get_aabb())
	var centro := Vector2(caja.position.x + caja.size.x / 2.0, caja.position.y + caja.size.y / 2.0)
	var cursor := func(x_m: float) -> Vector2:
		var objetivo := camara.global_transform.affine_inverse() * (puesto.global_transform * Vector3(x_m, centro.y, 0.0))
		var desfase := escritorio.desplazamiento_herramienta + pistola.posicion_boquilla_local()
		var en_plano := Vector3(objetivo.x - desfase.x, objetivo.y - desfase.y, -escritorio.distancia_herramienta_m)
		return camara.unproject_position(camara.global_transform * en_plano)
	var media := minf(0.25, caja.size.x / 2.0 - 0.05)
	var x0 := centro.x - media - 0.1
	var x1 := centro.x + media + 0.1
	var pasos := ceili((x1 - x0) / (0.45 / HZ))
	_raton(cursor.call(x0), false, true)
	await wait_physics_frames(1)
	_raton(cursor.call(x0), true, true)
	for i in pasos + 1:
		_raton(cursor.call(lerpf(x0, x1, float(i) / pasos)), false, false)
		await wait_physics_frames(1)
	_raton(cursor.call(x1), true, false)


func _raton(posicion: Vector2, boton: bool, pulsado: bool) -> void:
	var evento: InputEventMouse
	if boton:
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		clic.pressed = pulsado
		evento = clic
	else:
		evento = InputEventMouseMotion.new()
	evento.position = posicion
	evento.global_position = posicion
	_vista.push_input(evento)


func _borrar(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for sub in dir.get_directories():
		_borrar(ruta.path_join(sub))
	for fichero in dir.get_files():
		dir.remove(fichero)
	DirAccess.remove_absolute(ruta)
