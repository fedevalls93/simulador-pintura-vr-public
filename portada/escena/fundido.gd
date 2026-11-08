class_name Fundido
extends Node3D
## Fundido a negro que funciona igual con gafas y sin ellas: una esfera negra
## semitransparente alrededor de la cámara activa, dibujada encima de todo.
## (Con gafas no sirve un rectángulo 2D en pantalla: las gafas no lo ven.)
##
## Uso: await fundido.fundir(1.0, 0.6)  # a negro en 0,6 s
##      await fundido.fundir(0.0, 0.6)  # vuelta a la imagen

signal terminado

const RADIO_M := 0.2

## 0 = transparente, 1 = negro.
var opacidad: float = 0.0:
	set(valor):
		opacidad = clampf(valor, 0.0, 1.0)
		if _material != null:
			_material.albedo_color = Color(0.0, 0.0, 0.0, opacidad)
		if _esfera != null:
			_esfera.visible = opacidad > 0.001

var _esfera: MeshInstance3D = null
var _material: StandardMaterial3D = null
var _animacion: Tween = null


func _ready() -> void:
	top_level = true
	process_priority = 1000
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.no_depth_test = true
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.disable_fog = true
	_material.render_priority = Material.RENDER_PRIORITY_MAX
	var malla := SphereMesh.new()
	malla.radius = RADIO_M
	malla.height = RADIO_M * 2.0
	malla.radial_segments = 16
	malla.rings = 8
	_esfera = MeshInstance3D.new()
	_esfera.name = "Esfera"
	_esfera.mesh = malla
	_esfera.material_override = _material
	_esfera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_esfera.extra_cull_margin = 16384.0
	add_child(_esfera)
	opacidad = opacidad


func _process(_delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	if camara != null:
		global_position = camara.global_position


## Va hasta "objetivo" (0–1) en "duracion" segundos. Con duración 0, de golpe.
func fundir(objetivo: float, duracion: float) -> void:
	if _animacion != null:
		_animacion.kill()
		_animacion = null
	if duracion <= 0.0 or not is_inside_tree():
		opacidad = objetivo
		terminado.emit()
		return
	_animacion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_animacion.tween_property(self, ^"opacidad", objetivo, duracion)
	await _animacion.finished
	_animacion = null
	terminado.emit()
