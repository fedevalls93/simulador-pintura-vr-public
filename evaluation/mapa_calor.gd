class_name MapaCalor
extends RefCounted
## Mapa de calor del espesor seco: en UV para pintarlo sobre la pieza
## (generar_uv) y con su leyenda en µm para el informe PNG (generar).
##
## Escala divergente: azules = falta pintura, gris claro = en tolerancia,
## rojos = sobra pintura. La barra de la leyenda tiene un tramo de la misma
## altura por banda (sin cubrir, bajo, en tolerancia, alto, descuelgue) para que
## las etiquetas no se pisen aunque los umbrales estén muy juntos. Los defectos
## se marcan con un círculo y su número de la lista del informe.
##
## Se dibuja directamente en una Image (con una fuente de píxeles propia) para
## que funcione en headless, sin ventana ni GPU.

const LADO_MAXIMO_MAPA := 512
const MARGEN := 16
const ESCALA_TEXTO := 2
const ALTO_TRAMO := 64
const ANCHO_BARRA := 24
const FONDO := Color("#ffffff")
const TINTA := Color("#0b0b0b")
const TINTA_SECUNDARIA := Color("#52514e")
const MARCO := Color("#898781")
## Colores de los extremos de cada banda (de menos a más espesor).
const BANDAS := [
	["SIN CUBRIR", Color("#0b2e5c"), Color("#1f5fa8")],
	["BAJO", Color("#2a78d6"), Color("#a9c9f0")],
	["EN TOLERANCIA", Color("#d9e3ef"), Color("#f0dcd6")],
	["ALTO", Color("#f2a7a0"), Color("#e34948")],
	["DESCUELGUE", Color("#b32626"), Color("#5c0f0f")],
]
## Color del espesor objetivo, en el centro de la banda de tolerancia.
const NEUTRO := Color("#e9e8e3")
## Hasta dónde llega la última banda, en múltiplos del umbral de descuelgue.
const FACTOR_MAXIMO_ESCALA := 1.5

## Fuente de 5 × 7 píxeles ('#' = píxel encendido).
const FUENTE := {
	"0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
	"1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
	"3": ["#####", "...#.", "..#..", "...#.", "....#", "#...#", ".###."],
	"4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
	"5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
	"6": ["..##.", ".#...", "#....", "####.", "#...#", "#...#", ".###."],
	"7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
	"8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
	"9": [".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.."],
	"A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
	"C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
	"D": ["###..", "#..#.", "#...#", "#...#", "#...#", "#..#.", "###.."],
	"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
	"G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
	"I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"J": ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
	"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
	"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
	"N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
	"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
	"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
	"S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
	"µ": [".....", ".....", "#..#.", "#..#.", "#..#.", "###.#", "#...."],
	"m": [".....", ".....", "##.#.", "#.#.#", "#.#.#", "#...#", "#...#"],
	"(": ["...#.", "..#..", ".#...", ".#...", ".#...", "..#..", "...#."],
	")": [".#...", "..#..", "...#.", "...#.", "...#.", "..#..", ".#..."],
	",": [".....", ".....", ".....", ".....", ".....", "..#..", ".#..."],
	"-": [".....", ".....", ".....", ".###.", ".....", ".....", "....."],
	" ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
}


## Imagen RGBA8 del mapa en el espacio UV de la pieza, a la resolución del mapa
## (un píxel por texel) y transparente fuera de la pieza. Es la que pieces/ pinta
## encima de la pieza en la vista "espesor" (ResultadoEvaluacion.mapa_calor).
static func generar_uv(mapa: MapaEspesor, seco: PackedFloat32Array, umbrales: Dictionary) -> Image:
	var limites := _limites(umbrales)
	var objetivo := float(umbrales["objetivo"])
	var imagen := Image.create(mapa.ancho, mapa.alto, false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0, 0, 0, 0))
	for y in mapa.alto:
		for x in mapa.ancho:
			var i := y * mapa.ancho + x
			if mapa.pertenece_a_pieza(i):
				imagen.set_pixel(x, y, _color(seco[i], limites, objetivo))
	return imagen


## Imagen RGB8 del mapa con leyenda, para el informe PNG. "defectos": la lista
## del resultado (se numeran en el mismo orden).
@warning_ignore("integer_division")
static func generar(mapa: MapaEspesor, seco: PackedFloat32Array, umbrales: Dictionary,
		defectos: Array[Dictionary] = []) -> Image:
	var limites := _limites(umbrales)
	# Tamaño del mapa en la imagen, respetando las proporciones reales de la pieza.
	var proporcion := mapa.tamano_m.x / mapa.tamano_m.y if mapa.tamano_m.y > 0.0 else float(mapa.ancho) / mapa.alto
	var ancho_mapa := LADO_MAXIMO_MAPA
	var alto_mapa := roundi(LADO_MAXIMO_MAPA / proporcion)
	if proporcion < 1.0:
		alto_mapa = LADO_MAXIMO_MAPA
		ancho_mapa = roundi(LADO_MAXIMO_MAPA * proporcion)
	ancho_mapa = maxi(ancho_mapa, 1)
	alto_mapa = maxi(alto_mapa, 1)

	var alto_titulo := 7 * ESCALA_TEXTO + MARGEN
	var alto_barra := ALTO_TRAMO * BANDAS.size()
	var x_leyenda := MARGEN + ancho_mapa + 2 * MARGEN
	var ancho_numeros := 4 * 6 * ESCALA_TEXTO
	var ancho_nombres := 13 * 6 * ESCALA_TEXTO
	var ancho := x_leyenda + ancho_numeros + 8 + ANCHO_BARRA + 8 + ancho_nombres + MARGEN
	var alto := MARGEN + alto_titulo + maxi(alto_mapa, alto_barra + 7 * ESCALA_TEXTO) + MARGEN
	var imagen := Image.create(ancho, alto, false, Image.FORMAT_RGB8)
	imagen.fill(FONDO)

	_texto(imagen, "ESPESOR SECO (µm)", Vector2i(MARGEN, MARGEN), TINTA)
	var origen_mapa := Vector2i(MARGEN, MARGEN + alto_titulo)
	_dibujar_mapa(imagen, mapa, seco, limites, float(umbrales["objetivo"]), origen_mapa, Vector2i(ancho_mapa, alto_mapa))
	_dibujar_defectos(imagen, defectos, origen_mapa, Vector2i(ancho_mapa, alto_mapa))
	_dibujar_leyenda(imagen, limites, umbrales, Vector2i(x_leyenda, MARGEN + alto_titulo + 7 * ESCALA_TEXTO / 2),
			ancho_numeros)
	return imagen


## Color del espesor seco "s" (µm).
static func color_de(s: float, umbrales: Dictionary) -> Color:
	return _color(s, _limites(umbrales), float(umbrales["objetivo"]))


## Límites de las bandas: [0, sin_cubrir, mínimo, máximo, descuelgue, tope de escala].
static func _limites(u: Dictionary) -> PackedFloat32Array:
	var descuelgue := float(u["descuelgue"])
	return PackedFloat32Array([0.0, float(u["sin_cubrir"]), float(u["minimo"]), float(u["maximo"]),
			descuelgue, descuelgue * FACTOR_MAXIMO_ESCALA])


static func _color(s: float, limites: PackedFloat32Array, objetivo: float) -> Color:
	for b in BANDAS.size():
		var desde := limites[b]
		var hasta := limites[b + 1]
		if s < hasta or b == BANDAS.size() - 1:
			var t := clampf((s - desde) / (hasta - desde), 0.0, 1.0) if hasta > desde else 0.0
			if b == 2:
				# Tolerancia: frío → neutro en el objetivo → cálido.
				if s <= objetivo:
					var t1 := clampf((s - desde) / (objetivo - desde), 0.0, 1.0) if objetivo > desde else 1.0
					return (BANDAS[b][1] as Color).lerp(NEUTRO, t1)
				var t2 := clampf((s - objetivo) / (hasta - objetivo), 0.0, 1.0) if hasta > objetivo else 1.0
				return NEUTRO.lerp(BANDAS[b][2] as Color, t2)
			return (BANDAS[b][1] as Color).lerp(BANDAS[b][2] as Color, t)
	return BANDAS[BANDAS.size() - 1][2]


@warning_ignore("integer_division")
static func _dibujar_mapa(imagen: Image, mapa: MapaEspesor, seco: PackedFloat32Array,
		limites: PackedFloat32Array, objetivo: float, origen: Vector2i, tamano: Vector2i) -> void:
	for py in tamano.y:
		var y := mini(py * mapa.alto / tamano.y, mapa.alto - 1)
		for px in tamano.x:
			var x := mini(px * mapa.ancho / tamano.x, mapa.ancho - 1)
			var i := y * mapa.ancho + x
			if not mapa.pertenece_a_pieza(i):
				continue
			imagen.set_pixel(origen.x + px, origen.y + py, _color(seco[i], limites, objetivo))
	_rectangulo(imagen, origen - Vector2i.ONE, tamano + Vector2i(2, 2), MARCO)


static func _dibujar_defectos(imagen: Image, defectos: Array[Dictionary], origen: Vector2i, tamano: Vector2i) -> void:
	for k in defectos.size():
		var uv: Vector2 = defectos[k]["posicion_uv"]
		var centro := origen + Vector2i(roundi(uv.x * tamano.x), roundi(uv.y * tamano.y))
		_circulo(imagen, centro, 9, FONDO)
		_circulo(imagen, centro, 8, TINTA)
		_circulo(imagen, centro, 7, TINTA)
		_texto(imagen, str(k + 1), centro + Vector2i(11, -7), TINTA, FONDO)


@warning_ignore("integer_division")
static func _dibujar_leyenda(imagen: Image, limites: PackedFloat32Array, umbrales: Dictionary, origen: Vector2i,
		ancho_numeros: int) -> void:
	var x_barra := origen.x + ancho_numeros + 8
	var alto_barra := ALTO_TRAMO * BANDAS.size()
	var objetivo := float(umbrales["objetivo"])
	# Barra: el espesor crece hacia arriba; cada banda ocupa ALTO_TRAMO píxeles.
	for fila in alto_barra:
		var desde_abajo := alto_barra - 1 - fila
		var banda := desde_abajo / ALTO_TRAMO
		var t := (desde_abajo % ALTO_TRAMO + 0.5) / ALTO_TRAMO
		var valor := lerpf(limites[banda], limites[banda + 1], t)
		var color := _color(valor, limites, objetivo)
		for columna in ANCHO_BARRA:
			imagen.set_pixel(x_barra + columna, origen.y + fila, color)
	_rectangulo(imagen, Vector2i(x_barra - 1, origen.y - 1), Vector2i(ANCHO_BARRA + 2, alto_barra + 2), MARCO)
	# Números de los límites a la izquierda (el último tramo no tiene tope).
	for b in BANDAS.size():
		_etiqueta_numero(imagen, limites[b], origen.y + alto_barra - b * ALTO_TRAMO, x_barra)
	# Objetivo dentro de la banda de tolerancia.
	var rango := limites[3] - limites[2]
	if rango > 0.0 and objetivo > limites[2] and objetivo < limites[3]:
		var y_objetivo := origen.y + alto_barra - roundi((2.0 + (objetivo - limites[2]) / rango) * ALTO_TRAMO)
		_etiqueta_numero(imagen, objetivo, y_objetivo, x_barra)
	# Nombres de las bandas a la derecha, en el centro de cada tramo.
	for b in BANDAS.size():
		var y := origen.y + alto_barra - b * ALTO_TRAMO - ALTO_TRAMO / 2 - 7 * ESCALA_TEXTO / 2
		_texto(imagen, BANDAS[b][0], Vector2i(x_barra + ANCHO_BARRA + 8, y), TINTA_SECUNDARIA)


@warning_ignore("integer_division")
static func _etiqueta_numero(imagen: Image, valor: float, y: int, x_barra: int) -> void:
	var texto := FormatoEs.num(valor, 0) if absf(valor - roundf(valor)) < 0.05 else FormatoEs.num(valor, 1)
	var ancho_texto := texto.length() * 6 * ESCALA_TEXTO - ESCALA_TEXTO
	_texto(imagen, texto, Vector2i(x_barra - 8 - ancho_texto, y - 7 * ESCALA_TEXTO / 2), TINTA)
	for dx in 6:
		imagen.set_pixel(x_barra - 7 + dx, clampi(y, 0, imagen.get_height() - 1), TINTA)


## Escribe un texto con la fuente de píxeles. Los caracteres que no tiene se dejan en blanco.
## Si se da "contorno", cada letra lleva un borde de ese color (para leerse sobre el mapa).
static func _texto(imagen: Image, texto: String, posicion: Vector2i, color: Color, contorno: Variant = null) -> void:
	var x := posicion.x
	for caracter in texto:
		var glifo: Array = FUENTE.get(caracter, FUENTE[" "])
		for fila in glifo.size():
			var linea: String = glifo[fila]
			for columna in linea.length():
				if linea[columna] != "#":
					continue
				var p := Vector2i(x + columna * ESCALA_TEXTO, posicion.y + fila * ESCALA_TEXTO)
				if contorno != null:
					_bloque(imagen, p - Vector2i.ONE, ESCALA_TEXTO + 2, contorno)
		for fila in glifo.size():
			var linea: String = glifo[fila]
			for columna in linea.length():
				if linea[columna] == "#":
					_bloque(imagen, Vector2i(x + columna * ESCALA_TEXTO, posicion.y + fila * ESCALA_TEXTO), ESCALA_TEXTO, color)
		x += 6 * ESCALA_TEXTO


static func _bloque(imagen: Image, p: Vector2i, lado: int, color: Color) -> void:
	for dy in lado:
		for dx in lado:
			_punto(imagen, p.x + dx, p.y + dy, color)


static func _punto(imagen: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < imagen.get_width() and y < imagen.get_height():
		imagen.set_pixel(x, y, color)


static func _rectangulo(imagen: Image, p: Vector2i, tamano: Vector2i, color: Color) -> void:
	for dx in tamano.x:
		_punto(imagen, p.x + dx, p.y, color)
		_punto(imagen, p.x + dx, p.y + tamano.y - 1, color)
	for dy in tamano.y:
		_punto(imagen, p.x, p.y + dy, color)
		_punto(imagen, p.x + tamano.x - 1, p.y + dy, color)


static func _circulo(imagen: Image, centro: Vector2i, radio: int, color: Color) -> void:
	var pasos := maxi(16, radio * 8)
	for k in pasos:
		var angulo := TAU * k / pasos
		_punto(imagen, centro.x + roundi(cos(angulo) * radio), centro.y + roundi(sin(angulo) * radio), color)
