class_name PeliculaHumeda
extends RefCounted
## Física de la película húmeda de un texel (referencia en CPU).
##
## Es la definición "oficial": shaders/deposito.glsl y shaders/pelicula.glsl hacen
## exactamente las mismas cuentas y los tests comparan ambos motores.
##
## Cada texel guarda, además del espesor húmedo (la fuente de verdad):
##   F     película FLUIDA (µm): la que aún puede descolgar. Sube con cada depósito
##         según la humedad con que llega la pintura y baja al orear:
##             F(t) = F(t0) · exp(-(t - t0) / τ)
##         τ = espera entre manos / ln(1 / fracción fluida tras la espera).
##   tF    instante (s) al que corresponde F.
##   L     lo que ya ha caído el descuelgue (m). Donde F pasa del umbral U, el
##         sobrante cae a v = k · pendiente · (F - U)² (más deprisa cuanto más
##         sobra) hasta que la película orea por debajo de U. U es el de una superficie
##         vertical dividido entre pendiente^exponente_pendiente_descuelgue: en una
##         superficie inclinada hace falta más película para descolgar. L se integra de forma
##         exacta entre dos instantes, así que no depende de cada cuánto se calcule.
##         Tope: min(longitud máxima, Emax · metros por µm de exceso).
##   Emax  mayor exceso (F - U) alcanzado (µm): limita lo largo que puede llegar a ser.
##   manos número de manos que ha recibido (una mano nueva si vuelve a recibir
##         pintura tras más de "separación entre manos" sin recibirla).
##   previo mayor película fluida que quedaba de manos anteriores al empezar una
##         mano nueva (µm): segunda mano antes de tiempo = más riesgo de descuelgue.


## 1 − e^(−x) sin perder precisión con x pequeño (igual en los shaders).
static func uno_menos_exp(x: float) -> float:
	if x < 1e-3:
		return x * (1.0 - x * 0.5 * (1.0 - x / 3.0))
	return 1.0 - exp(-x)


## ∫ (F·e^(−s/τ) − U)² ds entre s = 0 y min(dt, s*), con s* el instante en que la
## película fluida baja a U (µm²·s). 0 si no sobra nada o U ≤ 0 (sin descuelgues).
static func integral_exceso2(f: float, u: float, tau: float, dt: float) -> float:
	if u <= 0.0 or f <= u or dt <= 0.0:
		return 0.0
	var b := minf(dt, tau * log(f / u))
	var integral := f * f * tau * 0.5 * uno_menos_exp(2.0 * b / tau) \
			- 2.0 * u * f * tau * uno_menos_exp(b / tau) + u * u * b
	return maxf(integral, 0.0)


## Pendiente (seno del ángulo con la horizontal) con la que cae la pintura en una
## superficie de normal n; 0 si no llega a pendiente_minima (no descuelga).
static func pendiente(normal: Vector3, gravedad: Vector3, pendiente_minima: float) -> float:
	var tangente := gravedad - normal * normal.dot(gravedad)
	var p := tangente.length()
	return p if p > pendiente_minima else 0.0


## Película fluida (µm) con la que descuelga una superficie de esa pendiente (0–1): el
## umbral de la vertical ÷ pendiente^exponente. Sin pendiente no descuelga (INF).
static func umbral_en_pendiente(umbral_vertical_um: float, pendiente_: float, exponente: float) -> float:
	if pendiente_ <= 0.0:
		return INF
	return umbral_vertical_um / pow(pendiente_, exponente)


## Lo que ha caído el descuelgue (m) dt segundos después, partiendo de F (µm) y L (m).
static func longitud_tras(f: float, l: float, emax: float, dt: float, pendiente_: float,
		c: ConfiguracionMotor) -> float:
	if c.umbral_descuelgue_um <= 0.0 or pendiente_ <= 0.0:
		return l
	var tope := minf(c.longitud_maxima_descuelgue_m, emax * c.metros_por_micra_exceso)
	var caido := c.coeficiente_descuelgue * pendiente_ \
			* integral_exceso2(f, umbral_en_pendiente(c.umbral_descuelgue_um, pendiente_, c.exponente_pendiente_descuelgue),
			c.constante_fluidez_s, dt)
	return maxf(l, minf(l + caido, tope))


## Película fluida (µm) dt segundos después.
static func fluido_tras(f: float, dt: float, tau: float) -> float:
	return f * exp(-maxf(dt, 0.0) / tau)
