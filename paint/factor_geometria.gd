class_name FactorGeometria
extends RefCounted
## Bordes y cantos: cuánto más o menos espesor queda en cada texel por la forma de
## la pieza (referencia en CPU; igual en shaders/bordes.glsl).
##
## La tensión superficial de la película húmeda la aparta de las aristas vivas y
## la acumula en los rincones y junto al borde libre de la chapa. En lugar de
## simular cómo nivela la película, cada texel tiene un factor fijo (calculado una
## vez al empezar) que multiplica la pintura que le llega:
##
##   factor = f_curvatura × f_borde   (entre FACTOR_MINIMO y FACTOR_MAXIMO)
##
## - Curvatura κ (1/m) de la superficie, de cómo cambia la normal entre texels
##   vecinos (κ = κu + κv; positiva en lo convexo, negativa en lo cóncavo):
##     convexa:  1 − (1 − espesor_arista_viva) · (1 − e^(−κ·R))
##     cóncava:  1 + (acumulacion_rincon − 1) · (1 − e^(−|κ|·R))
##   con R = radio_referencia_arista_m. Plano: exactamente 1.
##   κ se limita a ±1 / radio_minimo_arista_m: en el mapa se mide sobre un texel, así
##   que una arista dibujada sin radio (el canto de la chapa) daría una κ que crece con
##   la resolución y un canto cada vez más vacío. Ninguna arista real es más viva.
## - Borde libre (donde se acaba la chapa: texels con un vecino fuera de la pieza),
##   según la distancia s al canto:
##     perfil(s) = 1 − adelgazamiento · (1 − smoothstep(0, anchura_adelgazamiento, s))
##                 + acumulacion_borde · sin²(π · s / anchura_labio)   (si s < anchura_labio)
##   promediado sobre el ancho del texel (8 puntos), para que en mapas de poca
##   resolución el texel del borde tenga la media de lo que cubre.
## Limitación: una costura entre dos islas UV que no estén soldadas en la malla se
## toma como borde libre (las piezas actuales tienen una sola isla).

const FACTOR_MINIMO := 0.05
const FACTOR_MAXIMO := 3.0
## Radio máximo (texels) en el que se busca el borde libre.
const RADIO_MAXIMO_TEXELS := 16
## Puntos con los que se promedia el perfil del borde sobre el ancho de un texel.
const PUNTOS_PERFIL := 8


## Factor de cada texel (ancho × alto; 1 en los texels sin geometría o si los
## efectos están desactivados).
static func calcular(geometria: MapaGeometria, c: ConfiguracionMotor) -> PackedFloat32Array:
	var ancho := geometria.ancho
	var alto := geometria.alto
	var n := ancho * alto
	var factor := PackedFloat32Array()
	factor.resize(n)
	factor.fill(1.0)
	if not c.efectos_bordes:
		return factor
	var lado := geometria.lado_medio_m()
	var radio := radio_busqueda_texels(c, lado)
	# Distancia² (m²) de cada texel al texel de borde libre más cercano de su ventana.
	var d2 := PackedFloat32Array()
	d2.resize(n)
	d2.fill(INF)
	for y in alto:
		for x in ancho:
			var j := y * ancho + x
			if not es_borde_libre(geometria, x, y):
				continue
			var pj := geometria.posicion(j)
			for dy in range(-radio, radio + 1):
				var yi := y + dy
				if yi < 0 or yi >= alto:
					continue
				for dx in range(-radio, radio + 1):
					var xi := x + dx
					if xi < 0 or xi >= ancho:
						continue
					var i := yi * ancho + xi
					if not geometria.tiene_geometria(i):
						continue
					var distancia2 := pj.distance_squared_to(geometria.posicion(i))
					if distancia2 < d2[i]:
						d2[i] = distancia2
	for y in alto:
		for x in ancho:
			var i := y * ancho + x
			if not geometria.tiene_geometria(i):
				continue
			var f := factor_curvatura(curvatura(geometria, x, y), c)
			if d2[i] != INF:
				f *= perfil_medio(sqrt(d2[i]) + lado * 0.5, lado, c)
			factor[i] = clampf(f, FACTOR_MINIMO, FACTOR_MAXIMO)
	return factor


## Texels alrededor de cada borde en los que se nota el efecto del borde libre.
static func radio_busqueda_texels(c: ConfiguracionMotor, lado: float) -> int:
	if lado <= 0.0:
		return 0
	var alcance := maxf(c.anchura_labio_borde_m, c.anchura_adelgazamiento_canto_m) + lado
	return mini(ceili(alcance / lado), RADIO_MAXIMO_TEXELS)


## Un texel con área es de borde libre si algún vecino (4-vecindad) cae fuera del
## mapa o fuera de la pieza (sin área).
static func es_borde_libre(geometria: MapaGeometria, x: int, y: int) -> bool:
	if geometria.area_m2(y * geometria.ancho + x) <= 0.0:
		return false
	for vecino: Vector2i in [Vector2i(x + 1, y), Vector2i(x - 1, y), Vector2i(x, y + 1), Vector2i(x, y - 1)]:
		if vecino.x < 0 or vecino.y < 0 or vecino.x >= geometria.ancho or vecino.y >= geometria.alto:
			return true
		if geometria.area_m2(vecino.y * geometria.ancho + vecino.x) <= 0.0:
			return true
	return false


## Curvatura (1/m) en el texel: κu + κv, positiva si es convexa.
static func curvatura(geometria: MapaGeometria, x: int, y: int) -> float:
	return _curvatura_en(geometria, x, y, 1, 0) + _curvatura_en(geometria, x, y, 0, 1)


static func _curvatura_en(geometria: MapaGeometria, x: int, y: int, dx: int, dy: int) -> float:
	var mas := _valido(geometria, x + dx, y + dy)
	var menos := _valido(geometria, x - dx, y - dy)
	var a := geometria.indice(x, y)
	var b := a
	if mas:
		b = geometria.indice(x + dx, y + dy)
	if menos:
		a = geometria.indice(x - dx, y - dy)
	if not mas and not menos:
		return 0.0
	var dp := geometria.posicion(b) - geometria.posicion(a)
	var dn := geometria.normal(b) - geometria.normal(a)
	var dd := dp.dot(dp)
	return dn.dot(dp) / dd if dd > 1e-20 else 0.0


static func _valido(geometria: MapaGeometria, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < geometria.ancho and y < geometria.alto \
			and geometria.tiene_geometria(geometria.indice(x, y))


static func factor_curvatura(kappa_medida: float, c: ConfiguracionMotor) -> float:
	var kappa_maxima := 1.0 / c.radio_minimo_arista_m
	var kappa := clampf(kappa_medida, -kappa_maxima, kappa_maxima)
	if kappa >= 0.0:
		return 1.0 - (1.0 - c.espesor_arista_viva) * PeliculaHumeda.uno_menos_exp(kappa * c.radio_referencia_arista_m)
	return 1.0 + (c.acumulacion_rincon_maxima - 1.0) * PeliculaHumeda.uno_menos_exp(-kappa * c.radio_referencia_arista_m)


## Perfil del borde libre a s metros del canto.
static func perfil_borde(s: float, c: ConfiguracionMotor) -> float:
	var f := 1.0 - c.adelgazamiento_canto * (1.0 - smoothstep(0.0, c.anchura_adelgazamiento_canto_m, s))
	if s < c.anchura_labio_borde_m:
		var seno := sin(PI * s / c.anchura_labio_borde_m)
		f += c.acumulacion_borde_libre * seno * seno
	return f


## Media del perfil sobre un texel de lado `lado` cuyo centro está a `s_centro` del canto.
static func perfil_medio(s_centro: float, lado: float, c: ConfiguracionMotor) -> float:
	var suma := 0.0
	for k in PUNTOS_PERFIL:
		suma += perfil_borde(maxf(s_centro - lado * 0.5 + (k + 0.5) * lado / PUNTOS_PERFIL, 0.0), c)
	return suma / PUNTOS_PERFIL
