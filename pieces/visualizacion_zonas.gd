class_name VisualizacionZonas
extends RefCounted
## Dibuja las zonas críticas de una pieza en una imagen en espacio UV, para
## superponerla a la pieza en modo aprendizaje.

const MODO_RELLENO := &"relleno"
const MODO_CONTORNO := &"contorno"

## Color de cada tipo de zona (la zona "general" no se dibuja).
const COLORES := {
	"borde": Color(1.0, 0.72, 0.1),
	"remaches": Color(0.25, 0.8, 1.0),
	"pliegue": Color(0.92, 0.35, 0.9),
	"otra": Color(1.0, 1.0, 1.0),
}
const ALFA_RELLENO := 0.38
const ALFA_CONTORNO := 0.95
## Grosor del contorno en texels de la imagen de zonas (a cada lado del borde).
const GROSOR_CONTORNO := 2


static func color_de(tipo: String) -> Color:
	return COLORES.get(tipo, COLORES["otra"])


## Imagen RGBA (lado × lado) con las zonas críticas: rellenas o solo el contorno.
static func crear_imagen(ficha: FichaPieza, lado: int, modo: StringName) -> Image:
	var datos := PackedByteArray()
	datos.resize(lado * lado * 4)
	datos.fill(0)
	for zona: ZonaEvaluacion in ficha.zonas_criticas():
		if zona.tipo == "general":
			continue
		var color := color_de(zona.tipo)
		var alfa := ALFA_CONTORNO if modo == MODO_CONTORNO else ALFA_RELLENO
		var bytes_color := PackedByteArray([color.r8, color.g8, color.b8, int(alfa * 255.0)])
		var mascara := zona.rasterizar(lado).get_data()
		for area in _areas_a_recorrer(zona, lado):
			for y in range(area.position.y, area.end.y):
				var fila := y * lado
				for x in range(area.position.x, area.end.x):
					if mascara[fila + x] < 128:
						continue
					if modo == MODO_CONTORNO and not _es_borde(mascara, lado, x, y):
						continue
					var k := (fila + x) * 4
					datos[k] = bytes_color[0]
					datos[k + 1] = bytes_color[1]
					datos[k + 2] = bytes_color[2]
					datos[k + 3] = bytes_color[3]
	return Image.create_from_data(lado, lado, false, Image.FORMAT_RGBA8, datos)


## Trozos de la imagen donde puede haber píxeles de la zona: solo sus rectángulos
## (mucho más rápido en las gafas) o la imagen entera si la zona usa máscara.
static func _areas_a_recorrer(zona: ZonaEvaluacion, lado: int) -> Array[Rect2i]:
	var completa := Rect2i(0, 0, lado, lado)
	var areas: Array[Rect2i] = []
	if zona.mascara != null:
		areas.append(completa)
		return areas
	for region in zona.regiones_uv:
		var desde := Vector2i((region.position * lado).floor()) - Vector2i.ONE
		var hasta := Vector2i((region.end * lado).ceil()) + Vector2i.ONE
		var area := Rect2i(desde, hasta - desde).intersection(completa)
		if area.has_area():
			areas.append(area)
	return areas


## Un píxel de la zona es contorno si hay un píxel de fuera a GROSOR_CONTORNO o
## menos en horizontal o vertical (o si está junto al borde de la imagen).
static func _es_borde(mascara: PackedByteArray, lado: int, x: int, y: int) -> bool:
	for d in range(1, GROSOR_CONTORNO + 1):
		if x - d < 0 or y - d < 0 or x + d >= lado or y + d >= lado:
			return true
		if mascara[y * lado + x - d] < 128 or mascara[y * lado + x + d] < 128 \
				or mascara[(y - d) * lado + x] < 128 or mascara[(y + d) * lado + x] < 128:
			return true
	return false
