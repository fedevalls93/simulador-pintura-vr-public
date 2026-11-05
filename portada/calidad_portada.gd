class_name CalidadPortada
extends Resource
## Cuánto efecto gráfico lleva la portada en una plataforma.
##
## Hay dos en data/portada/por_defecto.tres: "alta" (PC con RTX, 90 FPS en las gafas)
## y "reducida" (APK de las Pico, 72 FPS). Lo que más gasta en las gafas es pintar
## muchas capas transparentes una encima de otra (haces de luz y bruma), así que es lo
## primero que se quita en la versión reducida.

## Gotitas de pulverizado flotando en el aire (puntos pequeños que brillan en los haces).
@export_range(0, 4000) var particulas_neblina: int = 0
## Nubes de bruma grandes y muy suaves (dan volumen al aire). Caras: mucha transparencia.
@export_range(0, 200) var particulas_bruma: int = 0
## Haces de luz bajo los paneles del techo (conos transparentes).
@export var haces_luz: bool = false
## Gotitas del "pulverizado" que pinta el título al aparecer.
@export_range(0, 400) var particulas_titulo: int = 0
## Niebla suave de distancia (barata: no es niebla volumétrica).
@export var niebla: bool = false
## Desenfoque del fondo en la cámara de escritorio (nunca en las gafas).
@export var profundidad_campo: bool = false
## Divisiones de la malla de la pieza a lo largo de la cuerda (perfil) y de la envergadura.
@export_range(16, 256) var divisiones_perfil: int = 64
@export_range(4, 128) var divisiones_envergadura: int = 24
## Luz de recorte que perfila la pieza (luz en tiempo real, sin sombra).
@export var luz_recorte: bool = false


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if particulas_neblina < 0 or particulas_bruma < 0 or particulas_titulo < 0:
		errores.append("El número de partículas no puede ser negativo.")
	if divisiones_perfil < 16 or divisiones_envergadura < 4:
		errores.append("La pieza necesita al menos 16 divisiones de perfil y 4 de envergadura.")
	return errores
