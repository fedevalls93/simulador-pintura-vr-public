class_name RampaGatillo
extends RefCounted
## Convierte un botón (todo o nada, como el clic del ratón) en un gatillo
## analógico 0–1 que sube y baja a velocidad limitada, como el dedo al
## apretar un gatillo real.

## Tiempo en pasar de 0 a 1 (s). 0 = instantáneo.
var tiempo_subida_s: float = 0.25
## Tiempo en pasar de 1 a 0 (s). 0 = instantáneo.
var tiempo_bajada_s: float = 0.1
## Valor al que se dirige el gatillo (0–1).
var objetivo: float = 0.0:
	set(v):
		objetivo = clampf(v, 0.0, 1.0)

var _valor: float = 0.0


func _init(p_tiempo_subida_s: float = 0.25, p_tiempo_bajada_s: float = 0.1) -> void:
	tiempo_subida_s = p_tiempo_subida_s
	tiempo_bajada_s = p_tiempo_bajada_s


## Avanza delta segundos y devuelve el valor actual del gatillo (0–1).
func actualizar(delta: float) -> float:
	if delta <= 0.0:
		return _valor
	if _valor < objetivo:
		_valor = objetivo if tiempo_subida_s <= 0.0 else minf(objetivo, _valor + delta / tiempo_subida_s)
	elif _valor > objetivo:
		_valor = objetivo if tiempo_bajada_s <= 0.0 else maxf(objetivo, _valor - delta / tiempo_bajada_s)
	return _valor


## Valor actual del gatillo (0–1).
func valor() -> float:
	return _valor


## Gatillo suelto y en reposo.
func reiniciar() -> void:
	objetivo = 0.0
	_valor = 0.0
