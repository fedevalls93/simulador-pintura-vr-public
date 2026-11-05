class_name PasoTutorialDistancia
extends PasoTutorial
## Paso 1: sujetar la pistola y mantener la distancia correcta.
##
## Se supera al mantener la boquilla dentro del rango ÓPTIMO de distancia de los
## criterios de evaluación (y, si se pide, perpendicular a la chapa) durante
## segundos_seguidos sin interrupción.

## Segundos seguidos que hay que mantener la distancia óptima.
@export var segundos_seguidos: float = 0.0
## Salidas del rango más cortas que esto no reinician la cuenta (s). Evita que un
## temblor de la mano o del seguimiento de las gafas haga empezar de cero.
@export var margen_salida_s: float = 0.0
## Exigir además el ángulo correcto (perpendicular ± el ángulo máximo de los criterios).
@export var exigir_angulo: bool = true
## Exigir el gatillo suelto: en este paso solo se apunta (sin pintar, para no
## hacer un descuelgue con la pistola parada).
@export var exigir_gatillo_suelto: bool = true


func tipo() -> StringName:
	return &"distancia"


func validar() -> PackedStringArray:
	var errores := super()
	if segundos_seguidos <= 0.0:
		errores.append("Paso '%s': segundos_seguidos debe ser mayor que 0." % id)
	if margen_salida_s < 0.0:
		errores.append("Paso '%s': margen_salida_s no puede ser negativo." % id)
	return errores
