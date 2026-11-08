class_name ConfiguracionJugador
extends Resource
## Límites y valores por defecto de los ajustes del jugador (volumen, mano dominante y
## estatura), que se cambian en la portada y en el menú de pausa (AjustesJugador).
## Valores en res://data/jugador/por_defecto.tres. No son valores de pintura.

const RUTA_POR_DEFECTO := "res://data/jugador/por_defecto.tres"

@export var id: String = ""
## Fichero donde se guardan (user:// = datos del usuario en cada equipo).
@export var ruta_ajustes: String = ""
@export_range(0.0, 1.0) var volumen_defecto: float = 1.0
@export var estatura_defecto_m: float = 0.0
@export var estatura_min_m: float = 0.0
@export var estatura_max_m: float = 0.0
@export var paso_estatura_m: float = 0.0
## Estatura para la que está pensada la altura de trabajo de las fichas de piezas.
@export var estatura_referencia_m: float = 0.0
## Cuánto sube la pieza por cada metro de estatura por encima de la referencia.
@export var factor_altura_pieza: float = 0.0
## Altura de los ojos / estatura (para medir la estatura con las gafas puestas).
@export var proporcion_ojos_estatura: float = 0.0


static func por_defecto() -> ConfiguracionJugador:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		push_error("ConfiguracionJugador: falta '%s'." % RUTA_POR_DEFECTO)
		return ConfiguracionJugador.new()
	return load(RUTA_POR_DEFECTO) as ConfiguracionJugador


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if ruta_ajustes.is_empty():
		errores.append("Falta ruta_ajustes.")
	if not (0.0 < estatura_min_m and estatura_min_m <= estatura_defecto_m and estatura_defecto_m <= estatura_max_m):
		errores.append("Estatura: debe cumplirse 0 < mínima ≤ por defecto ≤ máxima.")
	if paso_estatura_m <= 0.0:
		errores.append("El paso de estatura debe ser mayor que 0.")
	if estatura_referencia_m <= 0.0 or proporcion_ojos_estatura <= 0.0 or proporcion_ojos_estatura > 1.0:
		errores.append("Faltan la estatura de referencia o la proporción ojos/estatura (0–1).")
	return errores
