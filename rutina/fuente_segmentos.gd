class_name FuenteSegmentos
extends RefCounted
## Una fuente de segmentos (como un display de calculadora) para rotular las escalas del vaso con muy pocos triángulos: cada trazo es un
## rectángulo de 2 triángulos (un dígito, entre 4 y 14; las letras del sistema, ~20–30 cada una). Solo dígitos y los signos «%», «:» y «.».
## Sin nodos: devuelve rectángulos {"x", "y", "ancho", "alto", "giro"} (m, con el origen en el borde izquierdo del texto y el centro vertical
## de las letras en y = 0; giro en radianes) y ModelosMesa los coloca sobre la pared del vaso.

## Ancho de un dígito y separación entre letras, en fracción del alto de la letra; grosor del trazo.
const ANCHO_DIGITO := 0.5
const SEPARACION := 0.22
const GROSOR := 0.18
## El signo «%» es más bajo (fracción del alto) para que quepa en la columna.
const ALTO_PORCENTAJE := 0.62
const ANCHO_PORCENTAJE := 0.62

## Qué segmentos lleva cada dígito: a (arriba), b (arriba derecha), c (abajo derecha), d (abajo), e (abajo izquierda), f (arriba izquierda), g (medio).
const SEGMENTOS_DIGITO := {
	"0": "abcdef", "1": "bc", "2": "abdeg", "3": "abcdg", "4": "bcfg",
	"5": "acdfg", "6": "acdefg", "7": "abc", "8": "abcdefg", "9": "abcdfg",
}


## Los rectángulos de un texto de ese alto (m). Devuelve {"rectangulos": Array[Dictionary], "ancho": m}.
static func componer(cadena: String, alto: float) -> Dictionary:
	var rects: Array[Dictionary] = []
	var x := 0.0
	var primera := true
	for c in cadena:
		if not primera:
			x += SEPARACION * alto
		primera = false
		x += _glifo(c, alto, x, rects)
	return {"rectangulos": rects, "ancho": x}


## Ancho (m) de un texto sin componerlo.
static func ancho(cadena: String, alto: float) -> float:
	return float(componer(cadena, alto)["ancho"])


## Añade los rectángulos de una letra en x (m) y devuelve su ancho (m).
static func _glifo(c: String, alto: float, x0: float, rects: Array[Dictionary]) -> float:
	var g := GROSOR * alto
	if SEGMENTOS_DIGITO.has(c):
		var w := ANCHO_DIGITO * alto
		for s in String(SEGMENTOS_DIGITO[c]):
			rects.append(_segmento(s, x0, w, alto, g))
		return w
	match c:
		":":
			var lado := g * 1.15
			rects.append(_rect(x0 + lado * 0.5, alto * 0.22, lado, lado))
			rects.append(_rect(x0 + lado * 0.5, -alto * 0.22, lado, lado))
			return lado
		".":
			var lado := g * 1.15
			rects.append(_rect(x0 + lado * 0.5, -alto * 0.5 + lado * 0.5, lado, lado))
			return lado
		"%":
			var h := alto * ALTO_PORCENTAJE
			var w := alto * ANCHO_PORCENTAJE
			var punto := h * 0.34
			# Dos puntos (arriba a la izquierda y abajo a la derecha) y la barra inclinada.
			rects.append(_rect(x0 + punto * 0.5, h * 0.5 - punto * 0.5, punto, punto))
			rects.append(_rect(x0 + w - punto * 0.5, -h * 0.5 + punto * 0.5, punto, punto))
			var largo := sqrt(w * w + h * h) * 0.95
			rects.append({"x": x0 + w * 0.5, "y": 0.0, "ancho": largo, "alto": g * 0.9, "giro": atan2(h, w)})
			return w
	# Letra desconocida: un hueco del ancho de un dígito.
	return ANCHO_DIGITO * alto


static func _segmento(s: String, x0: float, w: float, h: float, g: float) -> Dictionary:
	var medio := h * 0.5
	match s:
		"a":
			return _rect(x0 + w * 0.5, medio - g * 0.5, w, g)
		"d":
			return _rect(x0 + w * 0.5, -medio + g * 0.5, w, g)
		"g":
			return _rect(x0 + w * 0.5, 0.0, w, g)
		"b":
			return _rect(x0 + w - g * 0.5, medio * 0.5, g, medio)
		"c":
			return _rect(x0 + w - g * 0.5, -medio * 0.5, g, medio)
		"f":
			return _rect(x0 + g * 0.5, medio * 0.5, g, medio)
	# "e"
	return _rect(x0 + g * 0.5, -medio * 0.5, g, medio)


static func _rect(x: float, y: float, ancho_: float, alto_: float) -> Dictionary:
	return {"x": x, "y": y, "ancho": ancho_, "alto": alto_, "giro": 0.0}
