extends Node3D
## Demostración de paint/ en modo escritorio, sin gafas ni pistola real.
##
## Hasta que existan gun/ y pieces/, esta escena permite ver y probar el sistema
## de pintura en el Mac: un panel de 1 × 0,5 m y una pistola virtual que sigue
## al ratón, siempre perpendicular al panel.
##
##   Ratón              mover la pistola
##   Botón izquierdo    gatillo
##   Rueda              acercar / alejar la pistola (5–40 cm)
##   Espacio            pasadas automáticas correctas (15 cm, 0,45 m/s, solape 50 %)
##   P                  cambiar de producto (imprimación / acabado)
##   R                  limpiar la pieza
##
## Envía la telemetría directamente a la SuperficiePintable (no por EventBus):
## no se hace pasar por gun/.

const DISTANCIA_MIN_M := 0.05
const DISTANCIA_MAX_M := 0.40
const PRODUCTOS := ["imprimacion_epoxi", "acabado_poliuretano"]

@export var pieza_id := "panel_plano"
@export var pistola_id := "hvlp_gravedad_1_3"

var distancia_m := 0.15
var _tiempo_s := 0.0
var _producto := 0
var _anterior_boquilla := Vector3.ZERO
## Pasadas automáticas pendientes: lista de [boquilla, gatillo] por muestra de física.
var _guion: Array = []

@onready var _camara: Camera3D = $Camara
@onready var _panel: MeshInstance3D = $Panel
@onready var _superficie: SuperficiePintable = $Panel/SuperficiePintable
@onready var _pistola: Node3D = $Pistola
@onready var _texto: Label = $Interfaz/Texto


func _ready() -> void:
	_inicializar()


func _inicializar() -> void:
	var pieza := Fichas.pieza(pieza_id)
	var producto := Fichas.producto(PRODUCTOS[_producto])
	var pistola := Fichas.pistola(pistola_id)
	_tiempo_s = 0.0
	_superficie.inicializar(pieza, producto, pistola)


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			distancia_m = maxf(distancia_m - 0.01, DISTANCIA_MIN_M)
		elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distancia_m = minf(distancia_m + 0.01, DISTANCIA_MAX_M)
	elif evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.keycode:
			KEY_R:
				_guion.clear()
				_superficie.reiniciar()
			KEY_P:
				_producto = (_producto + 1) % PRODUCTOS.size()
				_guion.clear()
				_inicializar()
			KEY_SPACE:
				preparar_pasadas_automaticas()


func _physics_process(delta: float) -> void:
	_tiempo_s += delta
	var boquilla: Vector3
	var gatillo: bool
	if not _guion.is_empty():
		var paso: Array = _guion.pop_front()
		boquilla = paso[0]
		gatillo = paso[1]
	else:
		boquilla = _boquilla_bajo_el_raton()
		gatillo = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	enviar_muestra(boquilla, gatillo, delta)


## Envía una muestra de telemetría con la pistola en `boquilla`, perpendicular al panel.
func enviar_muestra(boquilla: Vector3, gatillo: bool, delta: float) -> void:
	var normal := _panel.global_basis.z.normalized()
	var t := TelemetriaPistola.new()
	t.tiempo_s = _tiempo_s
	t.posicion_boquilla_m = boquilla
	t.direccion = -normal
	t.velocidad_m_s = (boquilla - _anterior_boquilla) / maxf(delta, 1e-6)
	t.gatillo_pulsado = gatillo
	t.apertura_gatillo = 1.0 if gatillo else 0.0
	t.caudal_ml_min = _superficie.pistola.caudal_maximo_ml_min if gatillo else 0.0
	t.apunta_a_pieza = true
	t.distancia_superficie_m = (boquilla - _panel.global_position).dot(normal)
	t.angulo_normal_grados = 0.0
	_anterior_boquilla = boquilla
	_superficie.depositar(t)
	_pistola.global_position = boquilla
	_actualizar_texto(t)


## Prepara pasadas horizontales que cubren todo el panel con la técnica por defecto.
func preparar_pasadas_automaticas(velocidad_m_s: float = 0.45, solape: float = 0.5) -> void:
	var paso_fisica := 1.0 / Engine.physics_ticks_per_second
	var alto := _superficie.ficha_pieza.dimensiones_m.y
	var ancho := _superficie.ficha_pieza.dimensiones_m.x
	var banda := _superficie.pistola.anchura_abanico_a(distancia_m)
	var separacion := banda * (1.0 - solape)
	var centro := _panel.global_position
	var normal := _panel.global_basis.z.normalized()
	var x_borde := ancho * 0.5 + 0.15  # se arranca y se para fuera de la pieza
	var y := alto * 0.5 - separacion * 0.5
	var sentido := 1.0
	_guion.clear()
	while y > -alto * 0.5:
		var desde := centro + normal * distancia_m + Vector3(-x_borde * sentido, y, 0)
		var hasta := centro + normal * distancia_m + Vector3(x_borde * sentido, y, 0)
		var muestras := ceili(desde.distance_to(hasta) / (velocidad_m_s * paso_fisica))
		for i in muestras + 1:
			_guion.append([desde.lerp(hasta, float(i) / muestras), true])
		_guion.append([hasta, false])
		y -= separacion
		sentido = -sentido


## Número de muestras de las pasadas automáticas que quedan por enviar.
func muestras_pendientes() -> int:
	return _guion.size()


func _boquilla_bajo_el_raton() -> Vector3:
	var raton := get_viewport().get_mouse_position()
	var origen := _camara.project_ray_origin(raton)
	var rayo := _camara.project_ray_normal(raton)
	var normal := _panel.global_basis.z.normalized()
	var plano := Plane(normal, _panel.global_position)
	var corte: Variant = plano.intersects_ray(origen, rayo)
	var punto: Vector3 = corte if corte != null else _panel.global_position
	return punto + normal * distancia_m


func _actualizar_texto(t: TelemetriaPistola) -> void:
	var cuentas := _superficie.contabilidad()
	_texto.text = "%s — %s\nDistancia: %d cm   Gatillo: %s\nEmitida: %.1f ml   Depositada: %.1f ml   Overspray: %.1f ml\nEficiencia de transferencia: %.0f %%\n\nRatón: mover · Clic: pintar · Rueda: distancia · Espacio: pasadas · P: producto · R: limpiar" % [
		_superficie.producto.nombre,
		"GPU" if _superficie.usa_gpu() else "CPU (lento)",
		roundi(distancia_m * 100.0),
		"sí" if t.gatillo_pulsado else "no",
		cuentas["pintura_emitida_ml"], cuentas["pintura_depositada_ml"], cuentas["overspray_ml"],
		cuentas["eficiencia_transferencia"] * 100.0,
	]
