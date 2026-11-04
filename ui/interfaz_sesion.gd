class_name InterfazSesion
extends Node3D
## Todo lo que ve y toca el alumno fuera de la pistola: el panel de menú en el
## mundo 3D (que se aparta mientras pinta) y, en el PC, la ventana del profesor.
##
## Uso: instanciar ui/interfaz_sesion.tscn en la escena principal, cerca del
## caballete. Las posiciones del panel se ajustan moviendo los Marker3D
## "PosicionMenu" y "PosicionPintando" en el editor.
## - Escritorio (sin gafas): crea un PunteroRaton (el ratón maneja el panel).
## - VR: quien monta el rig añade un PunteroMando a un mando con crear_puntero_mando().
## - Si las gafas se desconectan, quien monta el rig llama a usar_raton(true).
## - Los punteros avisan con apuntando_a_panel_cambiado: quien monta la escena lo
##   usa para que el clic sobre un panel no dispare la pistola.
## - F2 enseña u oculta la ventana del profesor.

## Crear la ventana del profesor (nunca en Android).
@export var mostrar_panel_profesor: bool = true
## Duración del movimiento del panel entre posiciones (s).
@export var duracion_movimiento_s: float = 0.35

var panel: PanelMenu3D = null
var menu: MenuSesion = null
var panel_profesor: PanelProfesor = null
var puntero_raton: PunteroRaton = null

var _movimiento: Tween = null


func _ready() -> void:
	panel = $PanelMenu as PanelMenu3D
	menu = MenuSesion.new()
	menu.name = "MenuSesion"
	panel.establecer_contenido(menu)
	usar_raton(not es_vr())
	if mostrar_panel_profesor and not OS.has_feature("android") and DisplayServer.get_name() != "headless":
		panel_profesor = PanelProfesor.new()
		panel_profesor.name = "PanelProfesor"
		add_child(panel_profesor)
	GestorSesion.estado_cambiado.connect(_al_cambiar_estado)
	_colocar_panel(GestorSesion.estado, false)


## true si OpenXR está funcionando con unas gafas.
static func es_vr() -> bool:
	var interfaz := XRServer.find_interface("OpenXR")
	return interfaz != null and interfaz.is_initialized()


## Activa (o quita) el manejo de los paneles con el ratón (modo escritorio).
## Devuelve el puntero (null si se quita).
func usar_raton(activo: bool) -> PunteroRaton:
	if activo and puntero_raton == null:
		puntero_raton = PunteroRaton.new()
		puntero_raton.name = "PunteroRaton"
		add_child(puntero_raton)
	elif not activo and puntero_raton != null:
		puntero_raton.queue_free()
		puntero_raton = null
	return puntero_raton


## Crea un rayo de menú y lo cuelga de un mando (XRController3D).
func crear_puntero_mando(mando: XRController3D) -> PunteroMando:
	var puntero := PunteroMando.new()
	puntero.name = "PunteroMenu"
	mando.add_child(puntero)
	return puntero


func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == KEY_F2 and panel_profesor != null:
		panel_profesor.visible = not panel_profesor.visible
		get_viewport().set_input_as_handled()


func _al_cambiar_estado(estado: StringName) -> void:
	_colocar_panel(estado, true)


## Mientras se pinta, el panel se aparta y se hace más pequeño.
func _colocar_panel(estado: StringName, animar: bool) -> void:
	var nombre := ^"PosicionPintando" if estado == GestorSesion.ESTADO_PINTANDO else ^"PosicionMenu"
	var destino := get_node_or_null(nombre) as Node3D
	if destino == null:
		return
	if _movimiento != null:
		_movimiento.kill()
	if not animar or duracion_movimiento_s <= 0.0:
		panel.transform = destino.transform
		return
	_movimiento = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_movimiento.tween_property(panel, ^"transform", destino.transform, duracion_movimiento_s)
