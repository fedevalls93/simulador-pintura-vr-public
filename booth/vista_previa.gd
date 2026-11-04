extends Node3D
## Vista previa de la cabina sin gafas, para revisar geometría, luces y reflejos.
## No forma parte del simulador: es una herramienta de desarrollo de booth/.
##
## Controles: botón derecho del ratón + mover = mirar; W A S D = andar;
## Q / E = bajar / subir; F3 = monitor de rendimiento.

## Altura de los ojos sobre el punto del alumno (m).
const ALTURA_OJOS_M := 1.65

@export var velocidad_m_s: float = 1.5
@export var sensibilidad_raton: float = 0.003

var _guinada: float = 0.0
var _cabeceo: float = 0.0

@onready var _cabina: Cabina = $Cabina
@onready var _camara: Camera3D = $Camara
@onready var _muestra: Node3D = $MuestraPieza


func _ready() -> void:
	var alumno := _cabina.obtener_punto_alumno()
	_camara.global_transform = alumno.translated(Vector3.UP * ALTURA_OJOS_M)
	_guinada = _camara.rotation.y
	_cabeceo = _camara.rotation.x
	_muestra.global_transform = _cabina.obtener_punto_pieza()


func _unhandled_input(evento: InputEvent) -> void:
	var movimiento := evento as InputEventMouseMotion
	if movimiento != null and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_guinada -= movimiento.relative.x * sensibilidad_raton
		_cabeceo = clampf(_cabeceo - movimiento.relative.y * sensibilidad_raton, -1.4, 1.4)
		_camara.rotation = Vector3(_cabeceo, _guinada, 0.0)


func _process(delta: float) -> void:
	var direccion := Vector3(
		_tecla(KEY_D) - _tecla(KEY_A),
		_tecla(KEY_E) - _tecla(KEY_Q),
		_tecla(KEY_S) - _tecla(KEY_W))
	if direccion != Vector3.ZERO:
		var horizontal := Basis(Vector3.UP, _guinada)
		_camara.position += horizontal * direccion.normalized() * velocidad_m_s * delta


func _tecla(tecla: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(tecla) else 0.0
