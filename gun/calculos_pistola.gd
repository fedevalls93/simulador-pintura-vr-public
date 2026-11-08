class_name CalculosPistola
extends RefCounted
## Cálculos puros de la pistola (sin nodos), para poder probarlos en headless.


## true si con esta apertura de gatillo sale pintura (no solo aire).
static func sale_pintura(ajustes: AjustesPistola, apertura: float) -> bool:
	return apertura > ajustes.umbral_apertura_pintura


## Caudal de pintura que sale (ml/min) según la apertura del gatillo (0–1) y
## la regulación de la aguja (0–1). Por debajo del umbral solo sale aire.
## Con boquilla_mm (> 0) distinta de la de serie, el caudal cambia con su sección
## (FichaPistola.factor_caudal_boquilla): boquilla más grande, más caudal.
static func caudal_ml_min(ficha: FichaPistola, ajustes: AjustesPistola, apertura: float, regulacion_caudal: float,
		boquilla_mm: float = 0.0) -> float:
	if ficha == null or not sale_pintura(ajustes, apertura):
		return 0.0
	var umbral := ajustes.umbral_apertura_pintura
	var fraccion := clampf((apertura - umbral) / (1.0 - umbral), 0.0, 1.0)
	fraccion = pow(fraccion, ajustes.exponente_curva_caudal)
	var factor_boquilla := ficha.factor_caudal_boquilla(boquilla_mm) if boquilla_mm > 0.0 else 1.0
	return ficha.caudal_maximo_ml_min * clampf(regulacion_caudal, 0.0, 1.0) * fraccion * factor_boquilla


## Anchura del abanico a la distancia de referencia con el regulador aplicado (m).
static func anchura_abanico_m(ficha: FichaPistola, regulacion_abanico: float) -> float:
	if ficha == null:
		return 0.0
	return ficha.anchura_abanico_m * clampf(regulacion_abanico, 0.0, 1.0)


## Alto del abanico (eje menor) a la distancia de referencia (m).
## Al cerrar el regulador el abanico se estrecha pero no baja de su alto: se
## vuelve redondo, como en una pistola real.
static func alto_abanico_m(ficha: FichaPistola, regulacion_abanico: float) -> float:
	if ficha == null:
		return 0.0
	var alto_abierto := ficha.anchura_abanico_m * ficha.relacion_aspecto_abanico
	return minf(alto_abierto, anchura_abanico_m(ficha, regulacion_abanico))


## Ángulo entre el eje de pulverización y la normal de la superficie (grados).
## 0 = perpendicular. Da igual hacia qué lado apunte la normal.
static func angulo_con_normal_grados(direccion: Vector3, normal: Vector3) -> float:
	if direccion.is_zero_approx() or normal.is_zero_approx():
		return 0.0
	var coseno := absf(direccion.normalized().dot(normal.normalized()))
	return rad_to_deg(acos(clampf(coseno, 0.0, 1.0)))


## Intensidad de vibración (0–1) proporcional al gatillo.
static func amplitud_vibracion(ajustes: AjustesPistola, apertura: float) -> float:
	return ajustes.amplitud_vibracion_maxima * clampf(apertura, 0.0, 1.0)


## Nuevo valor de un regulador tras pulsar "pasos" veces (+ abre, − cierra).
static func regular(valor: float, pasos: int, paso: float, minimo: float, maximo: float) -> float:
	# Se redondea al múltiplo de 0,001 para que 0,1 + 0,1 + 0,1 no dé 0,30000000004.
	return clampf(snappedf(valor + pasos * paso, 0.001), minimo, maximo)
