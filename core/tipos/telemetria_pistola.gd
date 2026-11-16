class_name TelemetriaPistola
extends Resource
## Estado de la pistola en un instante (una muestra por frame de física).
##
## La crea gun/ y la consumen paint/ (para depositar pintura) y evaluation/
## (para medir la técnica). Todas las magnitudes en unidades SI salvo que el
## nombre diga otra cosa (_grados, _ml_min…). Coordenadas globales.

## Tiempo desde el inicio de la sesión (s).
@export var tiempo_s: float = 0.0
## Posición de la boquilla (m).
@export var posicion_boquilla_m: Vector3 = Vector3.ZERO
## Eje de pulverización, vector unitario.
@export var direccion: Vector3 = Vector3.FORWARD
## Velocidad lineal de la boquilla (m/s).
@export var velocidad_m_s: Vector3 = Vector3.ZERO
## Recorrido del gatillo: 0 = suelto, 1 = a fondo.
@export_range(0.0, 1.0) var apertura_gatillo: float = 0.0
## true si en este instante sale pintura (gun/ decide el umbral de apertura).
@export var gatillo_pulsado: bool = false
## Caudal de pintura que sale ahora mismo (ml/min).
@export var caudal_ml_min: float = 0.0
## true si se aprieta el gatillo pero el depósito de la pistola está vacío: sale solo aire (rutina de preparación, fase 3d).
## Con él, caudal_ml_min vale 0. La cuenta RegistroSesion para avisar «te quedaste sin pintura».
@export var sin_pintura: bool = false
## true si el eje de la pistola corta la pieza.
@export var apunta_a_pieza: bool = false
## Distancia boquilla–superficie a lo largo del eje (m). Solo válida si apunta_a_pieza.
@export var distancia_superficie_m: float = 0.0
## Ángulo entre el eje y la normal de la superficie (grados; 0 = perpendicular).
## Solo válido si apunta_a_pieza.
@export var angulo_normal_grados: float = 0.0
## Punto donde el eje corta la pieza (m). Solo válido si apunta_a_pieza.
@export var punto_impacto_m: Vector3 = Vector3.ZERO
## Normal de la superficie en el punto de impacto. Solo válida si apunta_a_pieza.
@export var normal_superficie: Vector3 = Vector3.ZERO

@export_group("Abanico y reguladores")
## Eje mayor del abanico (vector unitario, perpendicular a `direccion`). Dice si el
## abanico va en horizontal o en vertical: paint/ y evaluation/ lo usan tal cual.
@export var eje_abanico: Vector3 = Vector3.RIGHT
## Anchura del abanico (eje mayor) a la distancia de referencia de la ficha de la
## pistola, con el regulador de abanico aplicado (m).
@export var anchura_abanico_m: float = 0.0
## Alto del abanico (eje menor) a la distancia de referencia de la ficha (m).
@export var alto_abanico_m: float = 0.0
## Posición del regulador de caudal: fracción del caudal máximo de la ficha (0–1).
@export var regulacion_caudal: float = 0.0
## Posición del regulador de abanico: fracción de la anchura de la ficha (0–1).
@export var regulacion_abanico: float = 0.0


## Módulo de la velocidad (m/s).
func rapidez_m_s() -> float:
	return velocidad_m_s.length()


## Versión serializable a JSON (los vectores pasan a listas [x, y, z]).
func a_diccionario() -> Dictionary:
	return {
		"tiempo_s": tiempo_s,
		"posicion_boquilla_m": _vector(posicion_boquilla_m),
		"direccion": _vector(direccion),
		"velocidad_m_s": _vector(velocidad_m_s),
		"apertura_gatillo": apertura_gatillo,
		"gatillo_pulsado": gatillo_pulsado,
		"caudal_ml_min": caudal_ml_min,
		"apunta_a_pieza": apunta_a_pieza,
		"distancia_superficie_m": distancia_superficie_m,
		"angulo_normal_grados": angulo_normal_grados,
		"punto_impacto_m": _vector(punto_impacto_m),
		"normal_superficie": _vector(normal_superficie),
		"eje_abanico": _vector(eje_abanico),
		"anchura_abanico_m": anchura_abanico_m,
		"alto_abanico_m": alto_abanico_m,
		"regulacion_caudal": regulacion_caudal,
		"regulacion_abanico": regulacion_abanico,
	}


static func _vector(v: Vector3) -> Array:
	return [v.x, v.y, v.z]
