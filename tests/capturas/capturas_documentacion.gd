extends Node
## Hace las capturas de docs/capturas/ con la escena principal de verdad, en modo
## escritorio: la cabina, una pieza a medio pintar, la pantalla de resultados con
## el mapa de espesor sobre la pieza, la ventana del profesor y cada pantalla del
## menú (menu-1-alumno … menu-5-resultados).
##
## No es un test (GUT solo ejecuta los ficheros que empiezan por "test_"). Se lanza
## con tools/capturas.sh (a través de arranque_capturas.gd), que necesita una
## pantalla (en Linux sin pantalla usa Xvfb y Vulkan por software). Pinta moviendo
## el ratón como lo haría una persona.
## El historial y los informes de esta práctica de ejemplo van a una carpeta
## temporal: no se mezclan con los de los alumnos.

const Conductor := preload("res://tests/ui/conductor_asistente.gd")
const ESCENA := "res://core/principal.tscn"
const CARPETA := "res://docs/capturas"
const RUTA_HISTORIAL := "user://capturas/historial.json"
const CARPETA_INFORMES := "user://capturas/informes"
const CARPETA_RECUPERACION := "user://capturas/recuperacion"
const PIEZA := "panel_remachado"
const ALUMNO := "Alumno de ejemplo"
## Velocidad de las pasadas (m/s) y separación entre ellas (m).
const VELOCIDAD := 0.45
const SEPARACION := 0.085

var _principal: Node3D
var _gestor: Node
## Se retienen los criterios cambiados: si nadie los guarda, Godot los descarga y al
## volver a cargarlos traen la carpeta real de informes.
var _criterios: CriteriosEvaluacion
var root: Window


func _ready() -> void:
	root = get_tree().root
	_hacer.call_deferred()


func _hacer() -> void:
	_gestor = root.get_node("GestorSesion")
	var config := (load(_gestor.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	# Esta práctica es de pintura: sin la mesa de preparación (con ella, el depósito de la pistola empezaría vacío si no se mezcla).
	config.rutina_fisica_activa = false
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.segundos_alternar_vista = 0.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	_gestor.inicializar(config)
	_criterios = Fichas.criterios("por_defecto")
	_criterios.carpeta_informes = CARPETA_INFORMES

	_principal = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(_principal)
	# El monitor de rendimiento mediría el ordenador que hace las capturas (a menudo sin
	# tarjeta gráfica, con Vulkan por software): no se enseña para no confundir.
	root.get_node("Calidad").call(&"mostrar_monitor", false)
	await _esperar(30)

	# 1. Menú: el asistente de la práctica (nombre, pieza, pintura… lo que pide la pieza, en aprendizaje); empezar.
	#    Con la pieza ya en el caballete, la cabina vista desde la puerta.
	var interfaz := _principal.get("interfaz") as InterfazSesion
	var asistente := interfaz.menu.pantalla_actual as AsistentePasos
	asistente.paso_actual.call(&"mostrar", &"teclado")
	(asistente.paso_actual.get(&"campo") as LineEdit).text = ALUMNO
	(asistente.paso_actual.get(&"campo") as LineEdit).text_changed.emit(ALUMNO)
	await _capturar_menu(interfaz, "menu-1-alumno.png")
	asistente.boton_aceptar.pressed.emit()
	asistente.boton_aceptar.pressed.emit()
	(asistente.paso_actual.get(&"botones_pieza")[PIEZA] as Button).pressed.emit()
	await _capturar_menu(interfaz, "menu-2-pieza.png")
	await _capturar_desde(Vector3(-3.1, 2.15, 1.65), Vector3(0.9, 1.05, -0.1), "escena-cabina.png")
	Conductor.elegir_todo(interfaz.menu, ALUMNO, PIEZA, "capa_unica", PackedStringArray([Fichas.pieza(PIEZA).producto_id]))
	asistente.ir_a(interfaz.menu.ficha_asistente.indice(MenuSesion.PASO_PINTURA))
	await _capturar_menu(interfaz, "menu-3-pintura.png")
	Conductor.empezar(interfaz.menu)
	(interfaz.menu.pantalla_actual as PantallaEquipo).boton_empezar.pressed.emit()
	await _esperar(10)

	# 2. Pintar la mitad de las pasadas y capturar la pieza a medio pintar (húmeda).
	var puesto := _principal.get("puesto") as PuestoPieza
	var ficha: FichaPieza = _gestor.get("pieza")
	var media_anchura := ficha.dimensiones_m.x * 0.5
	var medio_alto := ficha.dimensiones_m.y * 0.5
	var pasadas := ceili(ficha.dimensiones_m.y / SEPARACION) + 1
	for k in pasadas:
		var y := puesto.altura_m + medio_alto - SEPARACION * k + 0.02
		var x0 := -media_anchura - 0.1 if k % 2 == 0 else media_anchura + 0.1
		# A media práctica, la captura se hace con la pistola pintando en mitad de la pasada.
		await _pasada(x0, -x0, y, "pieza-a-medio-pintar.png" if k == floori(pasadas / 2.0) else "")
		if k == floori(pasadas / 2.0):
			await _capturar_menu(interfaz, "menu-4-pintando.png")

	# 3. Terminar, esperar a la evaluación y capturar los resultados.
	_gestor.terminar_sesion(&"completada")
	for i in 600:
		if _gestor.get("estado") == &"resultados":
			break
		await get_tree().process_frame
	await _esperar(10)
	_gestor.establecer_vista_pieza(&"espesor", true)
	await _esperar(10)
	await _capturar("resultados-mapa-espesor.png")
	await _capturar_menu(interfaz, "menu-5-resultados.png")
	var profesor := interfaz.panel_profesor
	if profesor != null:
		await _esperar(10)
		_guardar(profesor.get_texture().get_image(), "panel-profesor.png")
	var resultado: ResultadoEvaluacion = _gestor.get("ultimo_resultado")
	if resultado != null:
		print("[capturas] Nota de la práctica de ejemplo: %.2f / %.0f" % [resultado.nota, resultado.nota_maxima])
	get_tree().quit()


## Pasada horizontal de x0 a x1 (m, en coordenadas del puesto) a la altura y, con
## el clic apretado desde fuera de la pieza hasta salir por el otro lado. Si se da
## "captura", se hace a mitad de la pasada.
func _pasada(x0: float, x1: float, y: float, captura: String = "") -> void:
	var rig := _principal.get("rig") as RigAlumno
	var inicio := _cursor_para(x0, y)
	_raton(inicio)
	await get_tree().physics_frame
	_clic(inicio, true)
	var paso := VELOCIDAD / Engine.physics_ticks_per_second
	var pasos := ceili(absf(x1 - x0) / paso)
	for i in pasos + 1:
		# Una posición del ratón por paso de física: la pistola la toma en ese paso.
		await get_tree().physics_frame
		_raton(_cursor_para(lerpf(x0, x1, float(i) / pasos), y))
		if not captura.is_empty() and i == floori(pasos * 0.55):
			await _capturar(captura)
	_clic(_cursor_para(x1, y), false)
	for i in 12:
		await get_tree().physics_frame
	assert(not rig.gatillo_bloqueado(), "el cursor no debe pasar por encima del menú")


## Píxel donde poner el ratón para que la pintura caiga en (x, y) de la cara de la
## pieza (ver tests/test_escena_principal.gd).
func _cursor_para(x_m: float, y_m: float) -> Vector2:
	var rig := _principal.get("rig") as RigAlumno
	var camara := rig.obtener_camara_escritorio()
	var escritorio := rig.get_node("Escritorio") as ControlEscritorio
	var puesto := _principal.get("puesto") as PuestoPieza
	var pistola := _principal.get("pistola") as Pistola
	var objetivo := camara.global_transform.affine_inverse() * (puesto.global_transform * Vector3(x_m, y_m, 0.0))
	var desfase := escritorio.desplazamiento_herramienta + pistola.posicion_boquilla_local()
	var en_plano := Vector3(objetivo.x - desfase.x, objetivo.y - desfase.y, -escritorio.distancia_herramienta_m)
	return camara.unproject_position(camara.global_transform * en_plano)


func _raton(posicion: Vector2) -> void:
	var evento := InputEventMouseMotion.new()
	evento.position = posicion
	evento.global_position = posicion
	root.push_input(evento)


func _clic(posicion: Vector2, pulsado: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = pulsado
	evento.position = posicion
	evento.global_position = posicion
	root.push_input(evento)


## Captura con una cámara puesta a propósito y vuelve a la del alumno.
func _capturar_desde(posicion: Vector3, objetivo: Vector3, nombre: String) -> void:
	var anterior := root.get_camera_3d()
	var camara := Camera3D.new()
	camara.fov = 62.0
	_principal.add_child(camara)
	camara.look_at_from_position(posicion, objetivo, Vector3.UP)
	camara.make_current()
	await _esperar(8)
	await _capturar(nombre)
	camara.queue_free()
	if anterior != null:
		anterior.make_current()
	await _esperar(2)


## Captura la interfaz 2D del panel de menú tal como se dibuja en él.
func _capturar_menu(interfaz: InterfazSesion, nombre: String) -> void:
	await _esperar(3)
	await RenderingServer.frame_post_draw
	_guardar(interfaz.panel.viewport.get_texture().get_image(), nombre)


func _capturar(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	_guardar(root.get_texture().get_image(), nombre)


func _guardar(imagen: Image, nombre: String) -> void:
	var ruta := ProjectSettings.globalize_path(CARPETA.path_join(nombre))
	var error := imagen.save_png(ruta)
	if error == OK:
		print("[capturas] Guardada %s (%d × %d)." % [ruta, imagen.get_width(), imagen.get_height()])
	else:
		push_error("[capturas] No se pudo guardar %s (%s)." % [ruta, error_string(error)])


func _esperar(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
