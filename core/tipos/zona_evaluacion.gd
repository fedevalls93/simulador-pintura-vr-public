class_name ZonaEvaluacion
extends Resource
## Zona de una pieza que se evalúa por separado (bordes, remaches, pliegues…).
##
## Va dentro de la FichaPieza (lista `zonas`). La zona se define en espacio UV
## de la cara pintable de la pieza, que es el mismo espacio del mapa de espesor:
##   - con una lista de rectángulos UV (`regiones_uv`), o
##   - con una máscara en escala de grises (`mascara`: blanco = dentro), o
##   - con las dos cosas a la vez (cuenta como dentro si lo está en cualquiera).
## UV: (0, 0) es la esquina superior izquierda de la textura y (1, 1) la inferior
## derecha (convención de Godot).
##
## evaluation/ usa rasterizar() para obtener la máscara a la resolución del mapa
## de espesor y pondera cada zona con su `peso`.

## Identificador dentro de la pieza (p. ej. "bordes").
@export var id: String = ""
## Nombre legible para menús e informes.
@export var nombre: String = ""
## Tipo de zona; sirve para el color en pantalla y para los consejos.
@export_enum("general", "borde", "remaches", "pliegue", "otra") var tipo: String = "general"
## Importancia relativa de la zona en la nota de espesor (> 0).
@export var peso: float = 1.0
## Zona crítica: se resalta en modo aprendizaje y se comenta en los resultados.
@export var critica: bool = false
## Rectángulos en UV (posición = esquina superior izquierda, tamaño), dentro de [0, 1].
@export var regiones_uv: Array[Rect2] = []
## Máscara opcional en UV (blanco = dentro de la zona).
@export var mascara: Texture2D = null
## Consejo para el alumno cuando hay problemas en esta zona.
@export_multiline var consejo: String = ""


## true si el punto UV está dentro de la zona.
func contiene_uv(uv: Vector2) -> bool:
	for region: Rect2 in regiones_uv:
		if _rect_contiene(region, uv):
			return true
	if mascara != null:
		var imagen := _imagen_mascara()
		if imagen != null and not imagen.is_empty():
			var x := clampi(int(uv.x * imagen.get_width()), 0, imagen.get_width() - 1)
			var y := clampi(int(uv.y * imagen.get_height()), 0, imagen.get_height() - 1)
			return imagen.get_pixel(x, y).get_luminance() >= 0.5
	return false


## Máscara de la zona a una resolución dada (formato L8: 255 = dentro, 0 = fuera).
## Es la máscara que usa evaluation/ sobre el mapa de espesor (mismo lado en texels).
func rasterizar(lado: int) -> Image:
	var imagen := Image.create(lado, lado, false, Image.FORMAT_L8)
	imagen.fill(Color.BLACK)
	for region: Rect2 in regiones_uv:
		var desde := Vector2i((region.position * lado).round())
		var hasta := Vector2i((region.end * lado).round())
		var rect := Rect2i(desde, hasta - desde).intersection(Rect2i(0, 0, lado, lado))
		if rect.has_area():
			imagen.fill_rect(rect, Color.WHITE)
	if mascara != null:
		var fuente := _imagen_mascara()
		if fuente != null and not fuente.is_empty():
			var escalada := fuente.duplicate() as Image
			escalada.convert(Image.FORMAT_L8)
			escalada.resize(lado, lado, Image.INTERPOLATE_NEAREST)
			for y in lado:
				for x in lado:
					if escalada.get_pixel(x, y).r >= 0.5:
						imagen.set_pixel(x, y, Color.WHITE)
	return imagen


## Lista de problemas de coherencia (vacía si la zona es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Zona sin id.")
	if nombre.is_empty():
		errores.append("Zona '%s' sin nombre." % id)
	if peso <= 0.0:
		errores.append("Zona '%s': el peso debe ser mayor que 0." % id)
	if regiones_uv.is_empty() and mascara == null:
		errores.append("Zona '%s': necesita regiones_uv o una máscara." % id)
	var unidad := Rect2(0.0, 0.0, 1.0, 1.0)
	for region: Rect2 in regiones_uv:
		if region.size.x <= 0.0 or region.size.y <= 0.0:
			errores.append("Zona '%s': hay una región UV de tamaño cero o negativo." % id)
		elif not unidad.encloses(region):
			errores.append("Zona '%s': la región %s se sale del cuadrado UV [0, 1]." % [id, region])
	return errores


static func _rect_contiene(rect: Rect2, punto: Vector2) -> bool:
	return punto.x >= rect.position.x and punto.x <= rect.end.x \
		and punto.y >= rect.position.y and punto.y <= rect.end.y


func _imagen_mascara() -> Image:
	if mascara == null:
		return null
	return mascara.get_image()
