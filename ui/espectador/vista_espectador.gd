class_name VistaEspectador
extends Window
## Vista de espectador (solo PC): una ventana aparte del monitor, para proyectar en clase
## lo que ve el alumno (CAMARA_ALUMNO: la cámara de las gafas, suavizada) o la cabina
## desde fuera (CAMARA_EXTERIOR: el alumno, la pistola y la pieza).
##
## - F4 (en cualquier ventana del PC) la abre y la cierra; en ella, C cambia de cámara y
##   F11 la pone a pantalla completa. También desde el panel del profesor («Proyectar»).
## - No afecta a las gafas más de lo necesario: cerrada no dibuja nada; abierta dibuja a
##   frecuencia_vista_espectador_hz (30 imágenes/s) y a resolucion_vista_espectador del
##   preset de calidad (data/calidad/), con su propio SubViewport (sin MSAA).
## - No existe en Android (preset de las Pico con frecuencia 0) ni sin pantalla.
## Lee GestorSesion y el grupo de PuestoPieza; la cámara del alumno se la da quien monta
## la escena (core/principal) con establecer_camara_alumno().

## Se abre o se cierra la ventana.
signal visibilidad_cambiada(abierta: bool)
## Cambia la cámara (CAMARA_ALUMNO o CAMARA_EXTERIOR).
signal camara_cambiada(camara: StringName)

const CAMARA_ALUMNO := &"alumno"
const CAMARA_EXTERIOR := &"exterior"
const TECLA_ABRIR := KEY_F4
const TECLA_CAMARA := KEY_C
const TECLA_PANTALLA_COMPLETA := KEY_F11
## Campo de visión de la cámara del alumno (grados): algo más abierto que el del ojo
## para que en el proyector se vea la pieza entera y la pistola.
const FOV_ALUMNO := 80.0
const FOV_EXTERIOR := 55.0

var camara_activa: StringName = CAMARA_ALUMNO
var vista: SubViewport = null
var camara: Camera3D = null
var frecuencia_hz: float = 30.0
var suavizado_s: float = 0.15

var _camara_alumno: Node3D = null
var _rotulo: Label = null
var _desde_s: float = 0.0
var _inicializada_suavizado: bool = false


func _init() -> void:
	title = "Vista de espectador — Simulador de pintura"
	size = Vector2i(1280, 720)
	min_size = Vector2i(480, 270)
	visible = false
	force_native = true
	transient = false
	initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_OTHER_SCREEN
	close_requested.connect(cerrar)


func _ready() -> void:
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fondo)
	# La imagen (de tamaño fijo, el del preset) se escala a la ventana sin deformarse.
	var imagen := TextureRect.new()
	imagen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	raiz.add_child(imagen)
	vista = SubViewport.new()
	vista.name = "Vista"
	vista.handle_input_locally = false
	vista.msaa_3d = Viewport.MSAA_DISABLED
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	camara = Camera3D.new()
	camara.name = "CamaraEspectador"
	camara.current = true
	vista.add_child(camara)
	add_child(vista)
	imagen.texture = vista.get_texture()
	_rotulo = Label.new()
	_rotulo.theme = TemaIndustrial.tema_escritorio()
	_rotulo.theme_type_variation = "Rotulo"
	_rotulo.position = Vector2(16, 12)
	_rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	_rotulo.add_theme_constant_override("outline_size", 6)
	raiz.add_child(_rotulo)
	var calidad := get_node_or_null(^"/root/Calidad")
	if calidad != null:
		calidad.preset_aplicado.connect(configurar)
		if calidad.get(&"preset_actual") != null:
			configurar(calidad.preset_actual)
	_actualizar_rotulo()


## Toma la frecuencia, la resolución y el suavizado del preset de calidad.
func configurar(preset: PresetCalidad) -> void:
	frecuencia_hz = preset.frecuencia_vista_espectador_hz
	suavizado_s = preset.suavizado_vista_espectador_s
	if vista != null:
		vista.size = preset.resolucion_vista_espectador
	if frecuencia_hz <= 0.0 and visible:
		cerrar()


## true si en esta plataforma hay vista de espectador.
func disponible() -> bool:
	return frecuencia_hz > 0.0


## La cámara que lleva el alumno en la cabeza (la de las gafas o, sin gafas, la del ratón).
func establecer_camara_alumno(nodo: Node3D) -> void:
	_camara_alumno = nodo
	_inicializada_suavizado = false


func abrir() -> bool:
	if not disponible():
		return false
	_inicializada_suavizado = false
	_desde_s = 1.0 / frecuencia_hz
	show()
	visibilidad_cambiada.emit(true)
	return true


func cerrar() -> void:
	hide()
	if vista != null:
		vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	visibilidad_cambiada.emit(false)


func alternar() -> void:
	if visible:
		cerrar()
	else:
		abrir()


func abierta() -> bool:
	return visible


func establecer_camara(cual: StringName) -> void:
	if cual != CAMARA_ALUMNO and cual != CAMARA_EXTERIOR:
		return
	camara_activa = cual
	_inicializada_suavizado = false
	_actualizar_rotulo()
	camara_cambiada.emit(camara_activa)


func alternar_camara() -> void:
	establecer_camara(CAMARA_EXTERIOR if camara_activa == CAMARA_ALUMNO else CAMARA_ALUMNO)


func _process(delta: float) -> void:
	if not visible or vista == null or frecuencia_hz <= 0.0:
		return
	_desde_s += delta
	if _desde_s < 1.0 / frecuencia_hz:
		return
	var paso := _desde_s
	_desde_s = 0.0
	colocar_camara(paso)
	vista.render_target_update_mode = SubViewport.UPDATE_ONCE


## Coloca la cámara según la que esté elegida. paso_s: tiempo desde la anterior (suavizado).
func colocar_camara(paso_s: float) -> void:
	if camara == null:
		return
	if camara_activa == CAMARA_ALUMNO and _camara_alumno != null and is_instance_valid(_camara_alumno) \
			and _camara_alumno.is_inside_tree():
		camara.fov = FOV_ALUMNO
		var destino := _camara_alumno.global_transform
		if not _inicializada_suavizado or suavizado_s <= 0.0:
			camara.global_transform = destino
			_inicializada_suavizado = true
		else:
			var f := 1.0 - exp(-paso_s / suavizado_s)
			var actual := camara.global_transform
			camara.global_transform = Transform3D(
					actual.basis.get_rotation_quaternion().slerp(destino.basis.get_rotation_quaternion(), f),
					actual.origin.lerp(destino.origin, f))
		return
	camara.fov = FOV_EXTERIOR
	var puesto := get_tree().get_first_node_in_group(PuestoPieza.GRUPO) as Node3D if is_inside_tree() else null
	if puesto == null:
		return
	# Desde un lado y por detrás del alumno: se ven él, la pistola y la pieza.
	var altura := float(puesto.get("altura_m"))
	var objetivo := puesto.global_transform * Vector3(0.0, altura, 0.25)
	var posicion := puesto.global_transform * Vector3(-1.6, altura + 0.7, 2.6)
	camara.look_at_from_position(posicion, objetivo, Vector3.UP)


func _input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	match tecla.keycode:
		TECLA_CAMARA:
			alternar_camara()
			set_input_as_handled()
		TECLA_PANTALLA_COMPLETA:
			mode = Window.MODE_WINDOWED if mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			set_input_as_handled()
		TECLA_ABRIR:
			cerrar()
			set_input_as_handled()


func _actualizar_rotulo() -> void:
	if _rotulo == null:
		return
	_rotulo.text = ("LO QUE VE EL ALUMNO" if camara_activa == CAMARA_ALUMNO else "CABINA DESDE FUERA") \
			+ "  ·  C: cambiar cámara  ·  F11: pantalla completa  ·  F4: cerrar"
