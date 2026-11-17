class_name Vertido
extends RefCounted
## Verter una lata inclinándola (fase 3d, paso «Mezclar»). Cuánto cae depende del ángulo y del tiempo, como con
## una lata de verdad: empieza a caer a partir de una inclinación que es mayor cuanto más vacía está la lata, y
## cuanto más se inclina, más cae.
##
##   caudal = caudal máximo × clamp((inclinación − umbral) ÷ rango, 0, 1)
##   umbral = de la inclinación con la lata llena a la de la lata vacía, según lo que queda
##
## Solo cuentas con la pose de la lata (sin física): las usa ControladorRutina y se prueban en headless. Los
## valores salen de data/rutina/.


## Ángulo (grados) entre el eje de la lata y la vertical (0 = derecha, 180 = boca abajo).
static func inclinacion_grados(eje: Vector3) -> float:
	if eje.length_squared() < 1e-9:
		return 0.0
	return rad_to_deg(acos(clampf(eje.normalized().dot(Vector3.UP), -1.0, 1.0)))


## Inclinación (grados) a la que empieza a caer. fraccion_llena: lo que queda de la lata (0–1).
static func umbral_grados(cfg: ConfiguracionRutina, fraccion_llena: float) -> float:
	return lerpf(cfg.inclinacion_lata_vacia_grados, cfg.inclinacion_lata_llena_grados, clampf(fraccion_llena, 0.0, 1.0))


## Caudal (ml/s) con esa inclinación y esa lata. 0 si la lata está vacía.
static func caudal_ml_s(cfg: ConfiguracionRutina, inclinacion: float, fraccion_llena: float) -> float:
	if fraccion_llena <= 0.0:
		return 0.0
	var exceso := inclinacion - umbral_grados(cfg, fraccion_llena)
	return cfg.caudal_vertido_max_ml_s * clampf(exceso / cfg.rango_inclinacion_grados, 0.0, 1.0)


## Punto por donde sale el líquido: el del borde de la boca de la lata que queda más bajo (global). El origen de la
## lata está en el centro de su base y su eje es +Y. Con la lata derecha no hay un punto más bajo: el centro de la boca.
static func punto_pico(pose: Transform3D, radio_m: float, alto_m: float) -> Vector3:
	var centro := pose * Vector3(0.0, alto_m, 0.0)
	var eje := pose.basis.y.normalized()
	var hacia_abajo := Vector3.DOWN - eje * eje.dot(Vector3.DOWN)
	if hacia_abajo.length_squared() < 1e-8:
		return centro
	return centro + hacia_abajo.normalized() * radio_m
