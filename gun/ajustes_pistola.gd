class_name AjustesPistola
extends Resource
## Reglaje y comportamiento de la pistola que no está en FichaPistola:
## carrera del gatillo, rangos de los reguladores de caudal y abanico,
## vibración y alcance del rayo de medida.
##
## Valores en res://data/ajustes_pistola/por_defecto.tres (marcados
## "PENDIENTE VALIDAR (Fede)"). Ver gun/README.md para la propuesta de
## pasar los campos técnicos a FichaPistola (core/).

const RUTA_POR_DEFECTO := "res://data/ajustes_pistola/por_defecto.tres"

@export_group("Gatillo")
## Fracción del recorrido del gatillo en la que solo sale aire (0–1).
## Por debajo de este valor no sale pintura.
@export_range(0.0, 0.95) var umbral_apertura_pintura: float = 0.0
## Forma de la curva gatillo → caudal: 1 = lineal; > 1 = más fino al principio.
@export var exponente_curva_caudal: float = 1.0
## Giro (grados, alrededor del eje X del modelo) del nodo "Gatillo" del modelo con el gatillo
## a fondo. Solo se usa si el modelo tiene ese nodo (el modelo actual es fijo). El signo
## depende de hacia dónde mire el eje del nodo.
@export_range(-90.0, 90.0) var giro_gatillo_grados: float = 0.0

@export_group("Regulador de caudal (aguja)")
## Fracción del caudal máximo de la ficha con la que empieza la práctica (0–1].
@export var regulacion_caudal_inicial: float = 1.0
@export var regulacion_caudal_minima: float = 0.1
@export var regulacion_caudal_maxima: float = 1.0
## Cuánto cambia la regulación con cada pulsación de botón o tecla.
@export var paso_regulacion_caudal: float = 0.1

@export_group("Regulador de abanico")
## Fracción de la anchura de abanico de la ficha con la que empieza (0–1].
@export var regulacion_abanico_inicial: float = 1.0
@export var regulacion_abanico_minima: float = 0.1
@export var regulacion_abanico_maxima: float = 1.0
@export var paso_regulacion_abanico: float = 0.1

@export_group("Regulador de presión de aire")
## Cuánto cambia la presión (bar) con cada pulsación o paso del joystick. El rango y
## la presión inicial son los de paint/ (data/ajustes_pintura/), que es quien la aplica.
@export var paso_presion_bar: float = 0.1

@export_group("Vibración del mando")
## Intensidad de vibración (0–1) con el gatillo a fondo. 0 = sin vibración.
@export_range(0.0, 1.0) var amplitud_vibracion_maxima: float = 0.0

@export_group("Medida")
## Alcance del rayo por el eje de la boquilla para medir distancia y ángulo (m).
@export var alcance_rayo_m: float = 1.0


static func por_defecto() -> AjustesPistola:
	return load(RUTA_POR_DEFECTO) as AjustesPistola


## Lista de problemas de coherencia (vacía si los ajustes son correctos).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if umbral_apertura_pintura < 0.0 or umbral_apertura_pintura >= 1.0:
		errores.append("El umbral de apertura debe estar en [0, 1).")
	if exponente_curva_caudal <= 0.0:
		errores.append("El exponente de la curva de caudal debe ser mayor que 0.")
	if not (0.0 < regulacion_caudal_minima and regulacion_caudal_minima <= regulacion_caudal_inicial
			and regulacion_caudal_inicial <= regulacion_caudal_maxima and regulacion_caudal_maxima <= 1.0):
		errores.append("Caudal: debe cumplirse 0 < mínima ≤ inicial ≤ máxima ≤ 1.")
	if not (0.0 < regulacion_abanico_minima and regulacion_abanico_minima <= regulacion_abanico_inicial
			and regulacion_abanico_inicial <= regulacion_abanico_maxima and regulacion_abanico_maxima <= 1.0):
		errores.append("Abanico: debe cumplirse 0 < mínima ≤ inicial ≤ máxima ≤ 1.")
	if paso_regulacion_caudal <= 0.0 or paso_regulacion_abanico <= 0.0 or paso_presion_bar <= 0.0:
		errores.append("Los pasos de regulación deben ser mayores que 0.")
	if alcance_rayo_m <= 0.0:
		errores.append("El alcance del rayo debe ser mayor que 0.")
	return errores
