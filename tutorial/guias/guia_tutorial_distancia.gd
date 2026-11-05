class_name GuiaTutorialDistancia
extends Node3D
## Indicador de distancia en colores: un anillo sobre la pieza, donde apunta la
## pistola, y la distancia en centímetros al lado.
##
##   verde = distancia óptima, ámbar = aceptable, rojo = fuera de rango
## (rangos de los criterios de evaluación, data/evaluacion/). Si además la
## pistola está inclinada más de lo permitido, el texto lo dice.
## Solo se ve mientras la pistola apunta a la pieza.

## Radio del anillo (m). Solo aspecto visual.
@export var radio_m: float = 0.03
## Grosor del anillo (m).
@export var grosor_m: float = 0.006
## Separación de la superficie (m).
@export var separacion_superficie_m: float = 0.003

var criterios: CriteriosEvaluacion = null
## Estado de la última lectura: MonitorEnVivo.OPTIMO, ACEPTABLE, FUERA o SIN_DATO.
var estado: StringName = MonitorEnVivo.SIN_DATO
## Texto que se ve junto al anillo.
var texto: String = ""

var _anillo: MeshInstance3D = null
var _material: StandardMaterial3D = null
var _etiqueta: Label3D = null


func _ready() -> void:
	top_level = true
	visible = false
	var toro := TorusMesh.new()
	toro.inner_radius = radio_m - grosor_m / 2.0
	toro.outer_radius = radio_m + grosor_m / 2.0
	toro.rings = 32
	toro.ring_segments = 6
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.render_priority = 2
	toro.material = _material
	_anillo = MeshInstance3D.new()
	_anillo.name = "Anillo"
	_anillo.mesh = toro
	_anillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_anillo)
	_etiqueta = Label3D.new()
	_etiqueta.name = "Texto"
	_etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiqueta.no_depth_test = true
	_etiqueta.fixed_size = false
	_etiqueta.pixel_size = 0.0005
	_etiqueta.font = TemaIndustrial.fuente_condensada()
	_etiqueta.font_size = 56
	_etiqueta.outline_size = 14
	_etiqueta.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	_etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_etiqueta.position = Vector3(radio_m + 0.012, 0.0, 0.0)
	add_child(_etiqueta)


func actualizar(muestra: TelemetriaPistola) -> void:
	if muestra == null or not muestra.apunta_a_pieza or criterios == null:
		estado = MonitorEnVivo.SIN_DATO
		visible = false
		return
	var d := muestra.distancia_superficie_m
	estado = MonitorEnVivo.clasificar(d, criterios.distancia_optima_min_m, criterios.distancia_optima_max_m,
		criterios.distancia_aceptable_min_m, criterios.distancia_aceptable_max_m)
	var color := TemaIndustrial.color_estado(estado)
	_material.albedo_color = color
	texto = FormatoUI.centimetros(d, 0)
	if d < criterios.distancia_optima_min_m:
		texto += " · ALÉJATE"
	elif d > criterios.distancia_optima_max_m:
		texto += " · ACÉRCATE"
	if absf(muestra.angulo_normal_grados) > criterios.angulo_maximo_grados:
		texto += "\nENDEREZA (%s)" % FormatoUI.grados(absf(muestra.angulo_normal_grados))
	_etiqueta.text = texto
	_etiqueta.modulate = color
	var normal := muestra.normal_superficie.normalized() if not muestra.normal_superficie.is_zero_approx() else -muestra.direccion.normalized()
	# El eje del anillo (Y de TorusMesh) a lo largo de la normal de la superficie.
	var auxiliar := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var x := auxiliar.cross(normal).normalized()
	var z := x.cross(normal).normalized()
	global_transform = Transform3D(Basis(x, normal, z), muestra.punto_impacto_m + normal * separacion_superficie_m)
	visible = true
