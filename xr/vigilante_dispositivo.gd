class_name VigilanteDispositivo
extends RefCounted
## Decide si un dispositivo (un mando) está disponible a partir de lo que dice
## OpenXR en cada frame, sin hacer caso a cortes de un instante: se da por
## perdido solo si lleva más de `gracia_s` sin señal; vuelve en cuanto hay señal.
##
## Sin nodos ni XR: se prueba en headless (tests/robustez/test_dispositivos.gd).

## Segundos sin señal antes de darlo por perdido.
var gracia_s: float = 0.5
## Estado estable (lo que se avisa hacia fuera).
var disponible: bool = true

var _sin_senal_s: float = 0.0


func _init(gracia: float = 0.5) -> void:
	gracia_s = maxf(gracia, 0.0)


## Nueva lectura (hay_senal en este frame). Devuelve true si cambia `disponible`.
func actualizar(hay_senal: bool, delta: float) -> bool:
	if hay_senal:
		_sin_senal_s = 0.0
		if not disponible:
			disponible = true
			return true
		return false
	_sin_senal_s += maxf(delta, 0.0)
	if disponible and _sin_senal_s > gracia_s:
		disponible = false
		return true
	return false


## Vuelve a dar el dispositivo por disponible (p. ej. al volver a modo VR o al
## recuperar el foco). Devuelve true si estaba perdido: quien lo use debe avisar de
## que ha vuelto (si no, la pausa por "mando sin señal" no se quitaría nunca).
func reiniciar() -> bool:
	_sin_senal_s = 0.0
	var estaba_perdido := not disponible
	disponible = true
	return estaba_perdido
