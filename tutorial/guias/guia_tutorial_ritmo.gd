class_name GuiaTutorialRitmo
extends Node3D
## Ritmo de pasada: una bola que recorre la línea guía a la velocidad correcta.
##
##   - Con el gatillo suelto, la bola espera (latiendo) en el extremo de la línea
##     más cercano a la pistola: ahí se empieza la pasada.
##   - Al apretar el gatillo sale desde donde apunta la pistola hacia el otro
##     extremo a velocidad_m_s. Si el alumno va con ella, su velocidad es la buena;
##     si se queda atrás va rápido, y si la bola se le adelanta, lento.
##   - Al llegar al final se para hasta que se suelte el gatillo.
## El avance usa el tiempo de la telemetría (el de la física), no el de la pantalla.

## Radio de la bola (m). Solo aspecto visual.
@export var radio_m: float = 0.012
@export var color: Color = TemaIndustrial.INFO

## Velocidad a la que avanza la bola (m/s).
var velocidad_m_s: float = 0.0
## Línea que recorre.
var linea: GuiaTutorialLinea = null
## Posición de la bola en la línea (x en coordenadas de la pieza).
var x_m: float = 0.0
## true mientras avanza (gatillo apretado).
var avanzando: bool = false
## Hacia dónde avanza: +1 (hacia x_hasta) o −1 (hacia x_desde).
var sentido: float = 1.0

var _malla: MeshInstance3D = null
var _tiempo_anterior: float = NAN
var _fase_latido: float = 0.0


func _ready() -> void:
	top_level = true
	visible = false
	var esfera := SphereMesh.new()
	esfera.radius = radio_m
	esfera.height = radio_m * 2.0
	esfera.radial_segments = 16
	esfera.rings = 8
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.render_priority = 2
	esfera.material = material
	_malla = MeshInstance3D.new()
	_malla.name = "Bola"
	_malla.mesh = esfera
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malla)


func reiniciar() -> void:
	avanzando = false
	_tiempo_anterior = NAN
	visible = false


## Avanza con cada muestra de telemetría.
func actualizar(muestra: TelemetriaPistola) -> void:
	if linea == null or not linea.visible or muestra == null or velocidad_m_s <= 0.0:
		visible = false
		_tiempo_anterior = NAN
		return
	var dt := 0.0
	if not is_nan(_tiempo_anterior):
		dt = clampf(muestra.tiempo_s - _tiempo_anterior, 0.0, 0.25)
	_tiempo_anterior = muestra.tiempo_s
	var x_pistola := linea.x_apuntada(muestra)
	var x0 := linea.x_desde_m
	var x1 := linea.x_hasta_m
	if muestra.gatillo_pulsado:
		if not avanzando:
			avanzando = true
			x_m = clampf(x_pistola, minf(x0, x1), maxf(x0, x1))
			sentido = 1.0 if absf(x1 - x_m) >= absf(x_m - x0) else -1.0
		var destino := x1 if sentido > 0.0 else x0
		x_m = move_toward(x_m, destino, velocidad_m_s * dt)
		_malla.scale = Vector3.ONE
	else:
		avanzando = false
		x_m = x0 if absf(x_pistola - x0) <= absf(x_pistola - x1) else x1
		_fase_latido = fmod(_fase_latido + dt * TAU, TAU)
		_malla.scale = Vector3.ONE * (1.0 + 0.35 * (0.5 + 0.5 * sin(_fase_latido * 1.5)))
	global_position = linea.punto_global(x_m)
	visible = true
