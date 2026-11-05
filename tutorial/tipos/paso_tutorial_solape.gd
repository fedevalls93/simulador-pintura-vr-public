class_name PasoTutorialSolape
extends PasoTutorial
## Paso 3: solape entre pasadas.
##
## Cada pasada se compara con la anterior: el solape se calcula igual que en la
## evaluación (MetricasTecnica: 1 − separación / anchura de la franja del abanico)
## y es "bueno" si está en el objetivo ± la tolerancia de los criterios de
## evaluación. Se supera con pares_buenos_seguidos solapes buenos sin ninguno malo
## en medio.

## Solapes buenos seguidos que hay que conseguir (con 2 hacen falta 3 pasadas).
@export var pares_buenos_seguidos: int = 0
## Recorrido mínimo de cada pasada sobre la pieza, como fracción de su anchura (0–1).
@export var fraccion_minima_ancho_pieza: float = 0.0


func tipo() -> StringName:
	return &"solape"


func validar() -> PackedStringArray:
	var errores := super()
	if pares_buenos_seguidos < 1:
		errores.append("Paso '%s': pares_buenos_seguidos debe ser 1 o más." % id)
	if fraccion_minima_ancho_pieza <= 0.0 or fraccion_minima_ancho_pieza > 1.0:
		errores.append("Paso '%s': fraccion_minima_ancho_pieza debe estar entre 0 y 1." % id)
	return errores
