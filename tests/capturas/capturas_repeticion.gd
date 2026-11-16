extends Node
## Capturas de la repetición con la escena principal de verdad, en modo escritorio:
## se pinta con el ratón (tres pasadas y una parada larga que deja un descuelgue),
## se termina y, en resultados, se pulsa el descuelgue. Guarda en docs/capturas/:
##   repeticion-1-resultados.png   resultados con la lista de defectos
##   repeticion-2-cabina.png       la repetición parada en el momento del descuelgue
##   repeticion-3-controles.png    los controles en el panel de VR
##   repeticion-4-profesor.png     la ventana del profesor con la repetición abierta
##
## No es un test. Se lanza con arranque_capturas_repeticion.gd (ver su cabecera).
## El historial y los informes de esta práctica de ejemplo van a una carpeta temporal.

const ESCENA := "res://core/principal.tscn"
const CARPETA := "res://docs/capturas"
const RUTA_HISTORIAL := "user://capturas_repeticion/historial.json"
const CARPETA_INFORMES := "user://capturas_repeticion/informes"
const PIEZA := "panel_plano"
const ALUMNO := "Alumno de ejemplo"
const VELOCIDAD := 0.45

var _principal: Node3D
var _gestor: Node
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
	config.carpeta_recuperacion = "user://capturas/recuperacion"
	_gestor.inicializar(config)
	_criterios = Fichas.criterios("por_defecto")
	_criterios.carpeta_informes = CARPETA_INFORMES
	_principal = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(_principal)
	root.get_node("Calidad").call(&"mostrar_monitor", false)
	await _esperar(30)

	# 1. Práctica: alumno, pieza y empezar; tres pasadas y una parada larga.
	_gestor.establecer_alumno(ALUMNO)
	root.get_node("EventBus").emit_signal(&"pieza_seleccionada", Fichas.pieza(PIEZA))
	_gestor.iniciar_sesion()
	await _esperar(10)
	var puesto := _principal.get("puesto") as PuestoPieza
	var altura := puesto.altura_m
	for k in 3:
		var y := altura + 0.12 - 0.1 * k
		var x0 := -0.42 if k % 2 == 0 else 0.42
		await _pasada(x0, -x0, y)
	var parada := _cursor_para(0.12, altura - 0.05)
	_raton(parada)
	await _fisica(15)
	_clic(parada, true)
	await _fisica(int(1.6 * Engine.physics_ticks_per_second))
	_clic(parada, false)
	await _fisica(15)
	_raton(Vector2(root.size.x * 0.9, root.size.y * 0.9))

	# 2. Terminar y resultados con la lista de defectos.
	_gestor.terminar_sesion(&"completada")
	for i in 600:
		if _gestor.get("estado") == &"resultados":
			break
		await get_tree().process_frame
	await _esperar(10)
	var interfaz := _principal.get("interfaz") as InterfazSesion
	var pantalla := interfaz.menu.pantalla_actual as PantallaResultados
	if pantalla != null:
		pantalla.completar_construccion()
	await _capturar_menu(interfaz, "repeticion-1-resultados.png")

	# 3. Pulsar el descuelgue: la repetición va a su momento y se para ahí.
	var resultado: ResultadoEvaluacion = _gestor.get("ultimo_resultado")
	var k_defecto := -1
	for i in resultado.defectos.size():
		if resultado.defectos[i]["tipo"] == "descuelgue" and float(resultado.defectos[i].get("momento_s", -1.0)) >= 0.0:
			k_defecto = i
			break
	if k_defecto < 0:
		push_error("[capturas] La práctica de ejemplo no ha dejado ningún descuelgue con momento.")
		get_tree().quit(1)
		return
	pantalla.botones_defecto[k_defecto].pressed.emit()
	var repeticion := Repeticion.buscar(get_tree())
	for i in 1200:
		if not repeticion.reproductor.reproduciendo:
			break
		await get_tree().process_frame
	await _esperar(10)
	var origen := puesto.global_transform
	await _capturar_desde(origen * Vector3(0.75, altura + 0.3, 0.95), origen * Vector3(0.05, altura - 0.05, 0.0),
			"repeticion-2-cabina.png")
	await _capturar_menu(interfaz, "repeticion-3-controles.png")
	var profesor := interfaz.panel_profesor
	if profesor != null:
		profesor.size = Vector2i(1360, 860)
		await _esperar(15)
		await RenderingServer.frame_post_draw
		_guardar(profesor.get_texture().get_image(), "repeticion-4-profesor.png")
	print("[capturas] Defecto %d en t = %.2f s: %s" % [k_defecto + 1, float(resultado.defectos[k_defecto]["momento_s"]),
			resultado.defectos[k_defecto].get("descripcion", "")])
	get_tree().quit()


func _pasada(x0: float, x1: float, y: float) -> void:
	var inicio := _cursor_para(x0, y)
	_raton(inicio)
	await get_tree().physics_frame
	_clic(inicio, true)
	var paso := VELOCIDAD / Engine.physics_ticks_per_second
	var pasos := ceili(absf(x1 - x0) / paso)
	for i in pasos + 1:
		await get_tree().physics_frame
		_raton(_cursor_para(lerpf(x0, x1, float(i) / pasos), y))
	_clic(_cursor_para(x1, y), false)
	await _fisica(12)


## Píxel donde poner el ratón para que la pintura caiga en (x, y) de la cara de la pieza.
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


func _capturar_desde(posicion: Vector3, objetivo: Vector3, nombre: String) -> void:
	var anterior := root.get_camera_3d()
	var camara := Camera3D.new()
	camara.fov = 55.0
	_principal.add_child(camara)
	camara.look_at_from_position(posicion, objetivo, Vector3.UP)
	camara.make_current()
	await _esperar(8)
	await RenderingServer.frame_post_draw
	_guardar(root.get_texture().get_image(), nombre)
	camara.queue_free()
	if anterior != null:
		anterior.make_current()
	await _esperar(2)


func _capturar_menu(interfaz: InterfazSesion, nombre: String) -> void:
	await _esperar(3)
	await RenderingServer.frame_post_draw
	_guardar(interfaz.panel.viewport.get_texture().get_image(), nombre)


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


func _fisica(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
