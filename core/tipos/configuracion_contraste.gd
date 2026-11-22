class_name ConfiguracionContraste
extends Resource
## Regla de contraste de colores (Fede): siempre tiene que verse la diferencia entre el color de la superficie
## sobre la que se pinta una capa (la pieza para la primera; la capa de debajo para las demás) y el color que
## se elige para esa capa. Un color sin contraste suficiente sale apagado en el menú, con una nota.
## Hay contraste si se cumple CUALQUIERA de las dos condiciones (ContrasteColores):
##   - diferencia de color ΔE (CIE76, en el espacio CIELAB) de al menos delta_e_minimo;
##   - relación de luminancias (la de WCAG: (L clara + 0,05) / (L oscura + 0,05)) de al menos luminancia_minima.
## Además dice qué capas llevan color: las de un producto que tapa (opacidad_maxima de su ficha de al menos
## opacidad_minima_color); un barniz transparente no lo lleva.
##
## Valores en res://data/contraste_colores/por_defecto.tres (PENDIENTE VALIDAR (Fede)).

const RUTA_POR_DEFECTO := "res://data/contraste_colores/por_defecto.tres"

@export var delta_e_minimo: float = 40.0
@export var luminancia_minima: float = 3.0
@export_range(0.0, 1.0, 0.01) var opacidad_minima_color: float = 0.5


static func por_defecto() -> ConfiguracionContraste:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		return ConfiguracionContraste.new()
	return load(RUTA_POR_DEFECTO) as ConfiguracionContraste


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if delta_e_minimo <= 0.0:
		errores.append("delta_e_minimo debe ser mayor que 0.")
	if luminancia_minima < 1.0:
		errores.append("luminancia_minima debe ser 1 o más (1 = sin diferencia).")
	return errores
