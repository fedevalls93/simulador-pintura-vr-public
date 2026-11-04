class_name PunteroMando
extends Node3D
## Rayo láser del mando para manejar los paneles de menú en VR.
##
## Se añade como hijo de un XRController3D (lo hace quien monta el rig, p. ej.
## core/principal con xr/). Apunta hacia -Z del mando. El rayo solo se ve cuando
## apunta a un panel, para no molestar mientras se pinta.
## Pulsar: cualquiera de las acciones de `acciones_pulsar` del mando, o
## establecer_pulsado() desde otro script.
## La señal apuntando_a_panel_cambiado avisa cuando el rayo entra o sale de un
## panel: si este mando es el de la pistola, core/principal bloquea el gatillo
## mientras tanto para que el clic del menú no pinte.

## El rayo empieza (true) o deja (false) de apuntar a un panel de menú.
signal apuntando_a_panel_cambiado(apuntando: bool)

## Acciones del mapa de OpenXR que cuentan como "clic".
@export var acciones_pulsar: PackedStringArray = PackedStringArray(["trigger_click", "select_button"])
## Alcance máximo del rayo (m).
@export var alcance_m: float = 4.0
@export var color_rayo: Color = Color(0.95, 0.72, 0.02, 0.8)

var puntero := PunteroMenu.new()

var _rayo: MeshInstance3D = null
var _punto: MeshInstance3D = null
var _apuntando := false


func _ready() -> void:
	var mando := get_parent() as XRController3D
	if mando != null:
		mando.button_pressed.connect(_al_pulsar_boton.bind(true))
		mando.button_released.connect(_al_pulsar_boton.bind(false))
	_crear_visual()


func _process(_delta: float) -> void:
	var origen := global_position
	var direccion := -global_transform.basis.z.normalized()
	var impacto := puntero.actualizar(get_tree(), origen, direccion, alcance_m)
	var visible_rayo := not impacto.is_empty()
	_rayo.visible = visible_rayo
	_punto.visible = visible_rayo
	if visible_rayo != _apuntando:
		_apuntando = visible_rayo
		apuntando_a_panel_cambiado.emit(_apuntando)
	if visible_rayo:
		var largo := float(impacto["distancia"])
		_rayo.scale = Vector3(1.0, 1.0, largo)
		_rayo.position = Vector3(0.0, 0.0, -largo * 0.5)
		_punto.global_position = impacto["punto"]


func establecer_pulsado(pulsado: bool) -> void:
	puntero.pulsar(pulsado)


func apunta_a_panel() -> bool:
	return _apuntando


func _al_pulsar_boton(nombre: String, pulsado: bool) -> void:
	if acciones_pulsar.has(nombre):
		establecer_pulsado(pulsado)


func _crear_visual() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color_rayo
	# Rayo: caja de 1 m a lo largo de Z que se escala con la distancia.
	var caja := BoxMesh.new()
	caja.size = Vector3(0.002, 0.002, 1.0)
	_rayo = MeshInstance3D.new()
	_rayo.name = "Rayo"
	_rayo.mesh = caja
	_rayo.material_override = material
	_rayo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# La caja está centrada: en _process se escala al largo y se adelanta medio largo.
	add_child(_rayo)
	var esfera := SphereMesh.new()
	esfera.radius = 0.006
	esfera.height = 0.012
	_punto = MeshInstance3D.new()
	_punto.name = "Punto"
	_punto.mesh = esfera
	_punto.material_override = material
	_punto.top_level = true
	add_child(_punto)
	_rayo.visible = false
	_punto.visible = false
