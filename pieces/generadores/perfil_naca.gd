class_name PerfilNaca
extends RefCounted
## Perfil alar NACA de 4 cifras. Ejemplo "2412": curvatura máxima del 2 % de la
## cuerda, situada al 40 % de la cuerda, y espesor máximo del 12 % de la cuerda.
## Es el perfil del ala de muchas avionetas de escuela.
##
## Ecuaciones estándar del NACA (Abbott y von Doenhoff, "Theory of Wing Sections",
## 1959), con el coeficiente original −0,1015 (borde de salida de 0,21 % de espesor),
## que es el de las tablas de coordenadas publicadas.
## Coordenadas relativas a la cuerda: x de 0 (borde de ataque) a 1 (borde de salida),
## y hacia el extradós (arriba).

## Curvatura máxima (fracción de la cuerda): primera cifra / 100.
var curvatura_maxima: float = 0.0
## Posición de la curvatura máxima (fracción de la cuerda): segunda cifra / 10.
var posicion_curvatura: float = 0.0
## Espesor máximo (fracción de la cuerda): dos últimas cifras / 100.
var espesor_relativo: float = 0.0


## Perfil a partir de su código de 4 cifras (null si el código no es válido).
static func desde_codigo(codigo: String) -> PerfilNaca:
	if codigo.length() != 4 or not codigo.is_valid_int():
		push_error("PerfilNaca: '%s' no es un código NACA de 4 cifras." % codigo)
		return null
	var perfil := PerfilNaca.new()
	perfil.curvatura_maxima = int(codigo[0]) / 100.0
	perfil.posicion_curvatura = int(codigo[1]) / 10.0
	perfil.espesor_relativo = int(codigo.substr(2, 2)) / 100.0
	if perfil.espesor_relativo <= 0.0 or (perfil.curvatura_maxima > 0.0 and perfil.posicion_curvatura <= 0.0):
		push_error("PerfilNaca: el código '%s' no describe un perfil." % codigo)
		return null
	return perfil


## Semiespesor a la fracción x de la cuerda (perpendicular a la línea media).
func semiespesor(x: float) -> float:
	var t := espesor_relativo
	return 5.0 * t * (0.2969 * sqrt(maxf(x, 0.0)) - 0.1260 * x - 0.3516 * x * x
		+ 0.2843 * x * x * x - 0.1015 * x * x * x * x)


## Altura de la línea media a la fracción x de la cuerda.
func linea_media(x: float) -> float:
	var m := curvatura_maxima
	var p := posicion_curvatura
	if m <= 0.0:
		return 0.0
	if x < p:
		return m / (p * p) * (2.0 * p * x - x * x)
	return m / ((1.0 - p) * (1.0 - p)) * ((1.0 - 2.0 * p) + 2.0 * p * x - x * x)


## Pendiente de la línea media a la fracción x de la cuerda.
func pendiente_linea_media(x: float) -> float:
	var m := curvatura_maxima
	var p := posicion_curvatura
	if m <= 0.0:
		return 0.0
	if x < p:
		return 2.0 * m / (p * p) * (p - x)
	return 2.0 * m / ((1.0 - p) * (1.0 - p)) * (p - x)


## Punto del extradós (extrados = true) o del intradós para el parámetro x
## (fracción de la cuerda medida sobre la línea media). Coordenadas relativas a la cuerda.
func punto(x: float, extrados: bool) -> Vector2:
	var yt := semiespesor(x)
	var theta := atan(pendiente_linea_media(x))
	var signo := 1.0 if extrados else -1.0
	return Vector2(x - signo * yt * sin(theta), linea_media(x) + signo * yt * cos(theta))


## Radio del borde de ataque (fracción de la cuerda): 1,1019 · t².
func radio_borde_ataque() -> float:
	return 1.1019 * espesor_relativo * espesor_relativo
