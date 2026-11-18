class_name ConfiguracionPanelPractica
extends Resource
## El panel de la práctica (reloj, ayudas y mapa de calor en directo) mientras se pinta. Valores en
## res://data/panel_practica/por_defecto.tres. No son valores de pintura: es comodidad de lectura, y
## solo se valida con las gafas puestas (docs/pruebas-pendientes-gafas.md).
##
## DÓNDE va el panel (pared, altura, tamaño) ya no está aquí: como todos los paneles de menú, va
## anclado a la pared de la cabina (data/anclaje_paneles/, panel «practica»).

const RUTA_POR_DEFECTO := "res://data/panel_practica/por_defecto.tres"

@export var id: String = ""

@export_group("Mapa de calor en directo")
## Lado (px de la maqueta del panel) del cuadrado donde se dibuja el mapa de calor.
@export var lado_mapa_px: float = 0.0


static func por_defecto() -> ConfiguracionPanelPractica:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		push_error("ConfiguracionPanelPractica: falta '%s'." % RUTA_POR_DEFECTO)
		return ConfiguracionPanelPractica.new()
	return load(RUTA_POR_DEFECTO) as ConfiguracionPanelPractica


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if lado_mapa_px < 120.0:
		errores.append("El mapa de calor en directo debe medir al menos 120 px.")
	return errores
