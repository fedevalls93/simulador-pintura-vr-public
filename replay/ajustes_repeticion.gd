class_name AjustesRepeticion
extends Resource
## Ajustes de la repetición de prácticas (replay/).
##
## No son valores de pintura (esos salen de las fichas de la práctica grabada):
## son de manejo, aspecto y rendimiento de la repetición.
## Valores reales en res://data/repeticion/por_defecto.tres.

const RUTA_POR_DEFECTO := "res://data/repeticion/por_defecto.tres"

@export_group("Reproducción")
## Velocidades que se ofrecen (1 = tiempo real), de menor a mayor.
@export var velocidades: PackedFloat32Array = PackedFloat32Array()
## Velocidad al abrir una repetición (debe estar en `velocidades`).
@export var velocidad_inicial: float = 0.0
## Lo que avanzan o retroceden los botones de salto (s).
@export var salto_s: float = 0.0
## Al ir a un defecto, cuántos segundos antes del momento en que se produjo empieza,
## para ver cómo se llegó a él.
@export var antelacion_defecto_s: float = 0.0
## Al ir a un defecto, pararse justo en el momento en que se produjo.
@export var pausar_en_defecto: bool = false

@export_group("Pintura de la repetición")
## Lado máximo (texels) del mapa de espesor que se repinta en la repetición. También
## lo limitan la ficha de la pieza y el preset de calidad de la plataforma. Más bajo =
## saltos atrás más rápidos y menos memoria; el aspecto es casi el mismo.
@export var resolucion_maxima_mapa: int = 0
## Tiempo máximo por frame (ms) para repintar la pieza después de un salto atrás.
## Con gafas no conviene pasar de ~4 ms: el resto del frame es para el render.
@export var presupuesto_reconstruccion_ms: float = 0.0

@export_group("Aspecto")
## Color de la pistola de la repetición (con transparencia), distinto de la real
## para no confundirla con la que el alumno tiene en la mano.
@export var color_pistola: Color = Color.WHITE
## Dibujar el cono de pulverización de la pistola de la repetición.
@export var mostrar_cono: bool = true
## Color del anillo que señala sobre la pieza el defecto elegido.
@export var color_marca_defecto: Color = Color.WHITE
## Radio exterior de ese anillo (m).
@export var radio_marca_defecto_m: float = 0.0


static func por_defecto() -> AjustesRepeticion:
	return load(RUTA_POR_DEFECTO) as AjustesRepeticion


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if velocidades.is_empty():
		errores.append("Falta la lista de velocidades.")
	for k in velocidades.size():
		if velocidades[k] <= 0.0:
			errores.append("Las velocidades deben ser mayores que 0.")
			break
		if k > 0 and velocidades[k] <= velocidades[k - 1]:
			errores.append("Las velocidades deben ir de menor a mayor.")
			break
	if not velocidades.has(velocidad_inicial):
		errores.append("La velocidad inicial debe ser una de las de la lista.")
	if salto_s <= 0.0:
		errores.append("El salto debe ser mayor que 0 s.")
	if antelacion_defecto_s < 0.0:
		errores.append("La antelación al ir a un defecto no puede ser negativa.")
	if resolucion_maxima_mapa <= 0:
		errores.append("La resolución máxima del mapa debe ser mayor que 0.")
	if presupuesto_reconstruccion_ms <= 0.0:
		errores.append("El tiempo por frame para repintar debe ser mayor que 0 ms.")
	if radio_marca_defecto_m <= 0.0:
		errores.append("El radio de la marca de defecto debe ser mayor que 0 m.")
	return errores
