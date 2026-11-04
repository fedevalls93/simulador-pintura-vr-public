class_name CalculadorVelocidad
extends RefCounted
## Velocidad de la boquilla a partir de sus posiciones sucesivas.
##
## El seguimiento de las gafas tiembla un poco en cada frame, así que la
## velocidad no se saca de los dos últimos frames sino del desplazamiento en
## una ventana de tiempo corta (ventana_s). Con ventana_s = 0 es la diferencia
## entre las dos últimas muestras.

## Duración mínima de la ventana sobre la que se mide la velocidad (s).
var ventana_s: float = 0.05
## Si pasa más tiempo que esto entre dos muestras (pausa, salto), se empieza de cero.
var hueco_maximo_s: float = 0.25

var _tiempos := PackedFloat64Array()
var _posiciones := PackedVector3Array()
var _velocidad := Vector3.ZERO


func _init(p_ventana_s: float = 0.05, p_hueco_maximo_s: float = 0.25) -> void:
	ventana_s = maxf(p_ventana_s, 0.0)
	hueco_maximo_s = p_hueco_maximo_s


## Añade la posición en el instante tiempo_s y devuelve la velocidad (m/s).
func anadir(tiempo_s: float, posicion: Vector3) -> Vector3:
	if not _tiempos.is_empty():
		var dt := tiempo_s - _tiempos[_tiempos.size() - 1]
		if dt <= 0.0:
			# El tiempo no avanza: se conserva la última velocidad.
			return _velocidad
		if dt > hueco_maximo_s:
			reiniciar()
	_tiempos.append(tiempo_s)
	_posiciones.append(posicion)
	# Se descartan las muestras viejas mientras la ventana siga cubierta sin ellas.
	while _tiempos.size() > 2 and tiempo_s - _tiempos[1] >= ventana_s:
		_tiempos.remove_at(0)
		_posiciones.remove_at(0)
	var ultima := _tiempos.size() - 1
	if ultima < 1:
		_velocidad = Vector3.ZERO
	else:
		_velocidad = (_posiciones[ultima] - _posiciones[0]) / (_tiempos[ultima] - _tiempos[0])
	return _velocidad


## Última velocidad calculada (m/s).
func velocidad() -> Vector3:
	return _velocidad


## Olvida las muestras (p. ej. al cambiar la pistola de mano, que la posición salta).
func reiniciar() -> void:
	_tiempos.clear()
	_posiciones.clear()
	_velocidad = Vector3.ZERO
