class_name PasoTutorialBordes
extends PasoTutorial
## Paso «Bordes primero»: el orden real de trabajo en una pieza. Primero se pintan los cantos,
## las esquinas y las zonas de difícil acceso (la franja del contorno) y después, las
## superficies planas.
##
## En directo se mide, con el punto al que apunta la pistola mientras sale pintura, qué parte
## del contorno se ha repasado (por tramos) y cuándo se empieza la superficie plana. El paso
## se supera al pulsar TERMINAR si: el contorno estaba repasado (fraccion_contorno_minima)
## ANTES de empezar la superficie plana, la nota (evaluación normal, nivel Fácil) llega a la
## mínima y no queda sin cubrir más de lo permitido, ni en la pieza ni en sus bordes.
##
## Guías: un contorno sobre la pieza que se pone verde por tramos al repasarlo, la línea de los
## bordes de arriba y abajo con la bola de ritmo (a la velocidad correcta calculada con la
## física, la misma de siempre) y, después, la línea de cada pasada de la superficie plana.

## Anchura de la franja del contorno (m) que cuenta como «borde» (cantos y esquinas).
@export var anchura_franja_bordes_m: float = 0.0
## Longitud de cada tramo del contorno (m): el contorno se divide en tramos para saber qué
## parte se ha repasado.
@export var longitud_tramo_m: float = 0.0
## Parte del contorno (0–1) que tiene que estar repasada antes de empezar la superficie plana.
@export var fraccion_contorno_minima: float = 0.0
## Segundos pintando dentro de la superficie plana (lejos de los bordes) que cuentan como
## «ha empezado la superficie plana» (menos se toma como un paso de pasada).
@export var segundos_plano_para_empezar: float = 0.0
## Nota mínima (evaluación normal, nivel Fácil). 0 = no se mira.
@export var nota_minima: float = 0.0
## Porcentaje máximo de la pieza sin cubrir. 100 = no se mira.
@export var porcentaje_sin_cubrir_maximo: float = 100.0
## Porcentaje máximo sin cubrir en las zonas de borde de la pieza (zonas de tipo «borde» de la
## ficha de la pieza). 100 = no se mira.
@export var porcentaje_sin_cubrir_bordes_maximo: float = 100.0


func tipo() -> StringName:
	return &"bordes"


func validar() -> PackedStringArray:
	var errores := super()
	if anchura_franja_bordes_m <= 0.0:
		errores.append("Paso '%s': anchura_franja_bordes_m debe ser mayor que 0." % id)
	if longitud_tramo_m <= 0.0:
		errores.append("Paso '%s': longitud_tramo_m debe ser mayor que 0." % id)
	if fraccion_contorno_minima <= 0.0 or fraccion_contorno_minima > 1.0:
		errores.append("Paso '%s': fraccion_contorno_minima debe estar entre 0 y 1." % id)
	if segundos_plano_para_empezar < 0.0:
		errores.append("Paso '%s': segundos_plano_para_empezar no puede ser negativo." % id)
	if nota_minima < 0.0:
		errores.append("Paso '%s': nota_minima no puede ser negativa." % id)
	for valor in [porcentaje_sin_cubrir_maximo, porcentaje_sin_cubrir_bordes_maximo]:
		if valor < 0.0 or valor > 100.0:
			errores.append("Paso '%s': los porcentajes sin cubrir deben estar entre 0 y 100." % id)
			break
	return errores
