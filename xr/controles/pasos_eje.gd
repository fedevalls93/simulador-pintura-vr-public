class_name PasosEje
extends RefCounted
## Convierte un eje de joystick (−1…1) en pasos sueltos (−1, 0 o +1), como las
## flechas de un teclado: un paso al inclinarlo y, si se mantiene, repite tras una
## espera. Para recorrer listas y subir o bajar un valor con el joystick.
## Sin nodos: se prueba en headless.

var umbral: float = 0.6
var espera_s: float = 0.45
var intervalo_s: float = 0.15

var _sentido: int = 0
var _hasta_repetir_s: float = 0.0


func _init(umbral_paso: float = 0.6, espera: float = 0.45, intervalo: float = 0.15) -> void:
	umbral = umbral_paso
	espera_s = maxf(espera, 0.01)
	intervalo_s = maxf(intervalo, 0.01)


## Nuevo valor del eje en este frame. Devuelve el paso que toca dar (0 si ninguno).
func actualizar(valor: float, delta: float) -> int:
	var sentido := 0
	if valor >= umbral:
		sentido = 1
	elif valor <= -umbral:
		sentido = -1
	if sentido == 0:
		_sentido = 0
		return 0
	if sentido != _sentido:
		_sentido = sentido
		_hasta_repetir_s = espera_s
		return sentido
	_hasta_repetir_s -= delta
	if _hasta_repetir_s <= 0.0:
		_hasta_repetir_s += intervalo_s
		return sentido
	return 0


func reiniciar() -> void:
	_sentido = 0
	_hasta_repetir_s = 0.0
