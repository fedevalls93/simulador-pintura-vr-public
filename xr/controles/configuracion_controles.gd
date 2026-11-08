class_name ConfiguracionControles
extends Resource
## Qué hace cada botón de los mandos y cada tecla en modo escritorio.
## Valores en res://data/controles/por_defecto.tres (se edita con un editor de texto).
## No son valores de pintura: se pueden cambiar sin miedo a la evaluación.
## La lógica que lo usa es MapaControles (sin nodos, con tests).

const RUTA_POR_DEFECTO := "res://data/controles/por_defecto.tres"

@export var id: String = ""
@export var asignaciones: Array[AsignacionControl] = []

@export_group("Joysticks")
## Por debajo de esta inclinación (0–1) el joystick cuenta como suelto.
@export_range(0.0, 0.9) var zona_muerta_joystick: float = 0.0
## Inclinación a partir de la cual el joystick da un paso (listas, valores).
@export_range(0.1, 1.0) var umbral_paso_joystick: float = 0.0
## Con el joystick mantenido: espera antes de repetir y tiempo entre repeticiones (s).
@export var espera_repeticion_s: float = 0.0
@export var intervalo_repeticion_s: float = 0.0
## Velocidad de giro de la pieza en los soportes giratorios con el joystick a fondo (°/s).
@export var velocidad_giro_pieza_grados_s: float = 0.0


static func por_defecto() -> ConfiguracionControles:
	return load(RUTA_POR_DEFECTO) as ConfiguracionControles


## Lista de problemas (vacía si es correcta). La comprobación completa (botones
## repetidos con cualquier mano dominante) la hace MapaControles.validar().
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if asignaciones.is_empty():
		errores.append("No hay asignaciones.")
	if zona_muerta_joystick >= umbral_paso_joystick:
		errores.append("La zona muerta del joystick debe ser menor que el umbral de paso.")
	if espera_repeticion_s <= 0.0 or intervalo_repeticion_s <= 0.0:
		errores.append("Los tiempos de repetición del joystick deben ser mayores que 0.")
	if velocidad_giro_pieza_grados_s <= 0.0:
		errores.append("La velocidad de giro de la pieza debe ser mayor que 0.")
	return errores
