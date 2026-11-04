class_name EstadisticasFrame
extends RefCounted
## Acumula la duración de los frames durante una ventana de tiempo y, al cerrarla,
## da los FPS, el tiempo medio y el peor tiempo de frame de esa ventana.
##
## No toca nodos ni el motor: se puede probar en headless.

## Duración (s) de cada ventana de medida.
var ventana_s: float = 0.5

## Resultados de la última ventana cerrada (0 hasta que se cierra la primera).
var fps: float = 0.0
var media_ms: float = 0.0
var max_ms: float = 0.0

var _suma_s: float = 0.0
var _max_s: float = 0.0
var _frames: int = 0


func _init(p_ventana_s: float = 0.5) -> void:
	ventana_s = maxf(p_ventana_s, 0.001)


## Añade la duración de un frame. Devuelve true si con él se ha cerrado una
## ventana y hay resultados nuevos en fps, media_ms y max_ms.
func anadir(delta_s: float) -> bool:
	if delta_s <= 0.0:
		return false
	_suma_s += delta_s
	_frames += 1
	_max_s = maxf(_max_s, delta_s)
	if _suma_s < ventana_s:
		return false
	fps = _frames / _suma_s
	media_ms = _suma_s / _frames * 1000.0
	max_ms = _max_s * 1000.0
	_suma_s = 0.0
	_max_s = 0.0
	_frames = 0
	return true


## true si los FPS de la última ventana llegan a la frecuencia objetivo
## (con un margen: 0,95 = se admite un 5 % por debajo). Sin objetivo, siempre true.
func cumple_objetivo(frecuencia_hz: float, margen: float = 0.95) -> bool:
	if frecuencia_hz <= 0.0:
		return true
	return fps >= frecuencia_hz * margen
