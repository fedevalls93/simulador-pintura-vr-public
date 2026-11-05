class_name PasoTutorialPasada
extends PasoTutorial
## Paso 2: una pasada recta a velocidad constante.
##
## Una pasada es "buena" si cumple todo lo de abajo; la velocidad media debe caer
## en el rango óptimo de los criterios de evaluación. Se supera con
## pasadas_buenas_seguidas pasadas buenas sin ninguna mala en medio.
## Las pasadas se detectan igual que en la evaluación (MetricasTecnica).

## Pasadas buenas seguidas que hay que hacer.
@export var pasadas_buenas_seguidas: int = 0
## Recorrido mínimo sobre la pieza, como fracción de su anchura (0–1).
@export var fraccion_minima_ancho_pieza: float = 0.0
## Variación máxima de la velocidad dentro de la pasada: desviación típica / media (%).
@export var variacion_velocidad_maxima_pct: float = 0.0
## Lo máximo que la pasada se puede separar de la línea recta entre su principio y su fin (m).
@export var desviacion_lateral_maxima_m: float = 0.0
## Inclinación máxima de la pasada respecto a la horizontal (grados).
@export var inclinacion_maxima_grados: float = 0.0
## Exigir apretar el gatillo antes de entrar en la pieza y soltarlo después de salir.
@export var exigir_gatillo_fuera_de_pieza: bool = true
## Exigir que la distancia media de la pasada esté en el rango aceptable de los criterios.
@export var exigir_distancia_aceptable: bool = true


func tipo() -> StringName:
	return &"pasada"


func validar() -> PackedStringArray:
	var errores := super()
	if pasadas_buenas_seguidas < 1:
		errores.append("Paso '%s': pasadas_buenas_seguidas debe ser 1 o más." % id)
	if fraccion_minima_ancho_pieza <= 0.0 or fraccion_minima_ancho_pieza > 1.0:
		errores.append("Paso '%s': fraccion_minima_ancho_pieza debe estar entre 0 y 1." % id)
	if variacion_velocidad_maxima_pct <= 0.0:
		errores.append("Paso '%s': variacion_velocidad_maxima_pct debe ser mayor que 0." % id)
	if desviacion_lateral_maxima_m <= 0.0:
		errores.append("Paso '%s': desviacion_lateral_maxima_m debe ser mayor que 0." % id)
	if inclinacion_maxima_grados <= 0.0 or inclinacion_maxima_grados >= 90.0:
		errores.append("Paso '%s': inclinacion_maxima_grados debe estar entre 0 y 90." % id)
	return errores
