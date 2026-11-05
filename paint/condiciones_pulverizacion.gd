class_name CondicionesPulverizacion
extends RefCounted
## Cómo pulveriza la pistola en una muestra según la presión de aire: factores
## sobre la eficiencia, el abanico y la humedad con que llegan las gotas, y las
## distancias de pulverizado seco. Las calcula ModeloPulverizacion.condiciones()
## y las usan los dos motores (en GPU van en el buffer de parámetros).
##
## Con la presión recomendada todos los factores valen 1 y las distancias son las
## de AjustesPintura.

## Presión de aire de la muestra (bar).
var presion_bar: float = 0.0
## Multiplica la eficiencia de transferencia base (más aire, más rebote).
var factor_eficiencia: float = 1.0
## Multiplica la anchura del abanico (más aire, abanico más abierto).
var factor_abanico: float = 1.0
## Multiplica la humedad de llegada (poco aire, gotas gordas y húmedas).
var factor_humedad: float = 1.0
## Multiplica la piel de naranja (poco aire, mala atomización). Solo visual.
var factor_piel_naranja: float = 1.0
## Distancias (m): desde inicio_seco_m parte de la pintura llega seca y desde
## fin_seco_m llega toda seca; más cerca de distancia_humeda_m llega más húmeda,
## con el máximo (humedad_maxima_cerca) a distancia_muy_humeda_m o menos.
var inicio_seco_m: float = 0.0
var fin_seco_m: float = 0.0
var distancia_humeda_m: float = 0.0
var distancia_muy_humeda_m: float = 0.0
var humedad_maxima_cerca: float = 1.0


## Fracción (0–1) de la pintura que llega seca a una superficie a z metros de la boquilla.
func fraccion_seca(z: float) -> float:
	return smoothstep(inicio_seco_m, fin_seco_m, z)


## Humedad con que llega la pintura a z metros (1 = normal): cuánto cuenta lo depositado
## como película fluida (la que puede descolgar). 0 si llega toda seca.
func humedad_llegada(z: float) -> float:
	var cerca := 1.0 - smoothstep(distancia_muy_humeda_m, distancia_humeda_m, z)
	return (1.0 - fraccion_seca(z)) * (1.0 + (humedad_maxima_cerca - 1.0) * cerca) * factor_humedad
