class_name ContrasteColores
extends RefCounted
## Cálculos de contraste entre dos colores (Color de Godot en sRGB, como en data/colores/ y data/productos/):
## diferencia de color ΔE (CIE76, en CIELAB con blanco D65) y relación de luminancias (WCAG). La regla, con
## los umbrales de data/contraste_colores/: ConfiguracionContraste.


## true si los dos colores contrastan lo bastante con la configuración dada.
static func hay_contraste(a: Color, b: Color, config: ConfiguracionContraste) -> bool:
	return delta_e(a, b) >= config.delta_e_minimo or relacion_luminancia(a, b) >= config.luminancia_minima


## Diferencia de color ΔE CIE76: distancia entre los dos colores en el espacio CIELAB.
static func delta_e(a: Color, b: Color) -> float:
	return lab(a).distance_to(lab(b))


## Relación de luminancias (1 = iguales; 21 = negro y blanco).
static func relacion_luminancia(a: Color, b: Color) -> float:
	var la := luminancia(a)
	var lb := luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Luminancia relativa (0 negro – 1 blanco).
static func luminancia(c: Color) -> float:
	return 0.2126 * _lineal(c.r) + 0.7152 * _lineal(c.g) + 0.0722 * _lineal(c.b)


## Color en CIELAB (L, a, b), blanco de referencia D65.
static func lab(c: Color) -> Vector3:
	var r := _lineal(c.r)
	var g := _lineal(c.g)
	var b := _lineal(c.b)
	var x := (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
	var y := 0.2126 * r + 0.7152 * g + 0.0722 * b
	var z := (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
	var fx := _f(x)
	var fy := _f(y)
	var fz := _f(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


static func _lineal(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)


static func _f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
