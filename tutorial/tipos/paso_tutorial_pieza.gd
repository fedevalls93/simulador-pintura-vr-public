class_name PasoTutorialPieza
extends PasoTutorial
## Paso 4: pintar una pieza entera.
##
## El alumno pinta toda la pieza y pulsa TERMINAR. Se supera si la evaluación
## normal (evaluation/) llega a estos mínimos.

## Nota mínima (sobre la nota máxima de los criterios). 0 = no se mira.
@export var nota_minima: float = 0.0
## Porcentaje mínimo de la superficie con el espesor dentro de tolerancia. 0 = no se mira.
@export var porcentaje_en_tolerancia_minimo: float = 0.0
## Porcentaje máximo de superficie sin cubrir. 100 = no se mira.
@export var porcentaje_sin_cubrir_maximo: float = 100.0


func tipo() -> StringName:
	return &"pieza"


func validar() -> PackedStringArray:
	var errores := super()
	if nota_minima < 0.0:
		errores.append("Paso '%s': nota_minima no puede ser negativa." % id)
	if porcentaje_en_tolerancia_minimo < 0.0 or porcentaje_en_tolerancia_minimo > 100.0:
		errores.append("Paso '%s': porcentaje_en_tolerancia_minimo debe estar entre 0 y 100." % id)
	if porcentaje_sin_cubrir_maximo < 0.0 or porcentaje_sin_cubrir_maximo > 100.0:
		errores.append("Paso '%s': porcentaje_sin_cubrir_maximo debe estar entre 0 y 100." % id)
	return errores
