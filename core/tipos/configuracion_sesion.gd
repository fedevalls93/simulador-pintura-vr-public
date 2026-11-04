class_name ConfiguracionSesion
extends Resource
## Ajustes del flujo de una práctica (cuenta atrás, caballete, historial…).
##
## Valores reales en res://data/sesion/por_defecto.tres. Los usa GestorSesion.

## Identificador; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Pistola que se usa en las prácticas (id de data/pistolas/).
@export var pistola_id: String = ""

@export_group("Tiempos (s)")
## Cuenta atrás antes de empezar a pintar. 0 = sin cuenta atrás.
@export var segundos_cuenta_atras: float = 0.0
## Tiempo máximo pintando. 0 = sin límite (el alumno pulsa "Terminar").
@export var duracion_maxima_s: float = 0.0
## Cuánto se espera al resultado de evaluation/ antes de mostrar la pantalla sin nota.
@export var segundos_max_espera_evaluacion: float = 0.0
## En resultados, cada cuántos segundos se alterna acabado / mapa de espesor. 0 = no alternar.
@export var segundos_alternar_vista: float = 0.0

@export_group("Caballete (m)")
## Rango de altura del centro de la pieza que el alumno puede elegir.
@export var altura_soporte_min_m: float = 0.0
@export var altura_soporte_max_m: float = 0.0
## Altura si la ficha de la pieza no indica la suya.
@export var altura_soporte_defecto_m: float = 0.0
## Cuánto sube o baja cada pulsación de los botones de altura.
@export var paso_altura_m: float = 0.0

@export_group("Historial")
## Fichero JSON con el historial de intentos (user:// = carpeta de datos del usuario).
@export var ruta_historial: String = ""
## Intentos que se guardan como máximo (se borran los más antiguos).
@export var max_intentos_historial: int = 0


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if pistola_id.is_empty():
		errores.append("Falta pistola_id.")
	if segundos_cuenta_atras < 0.0 or duracion_maxima_s < 0.0 or segundos_alternar_vista < 0.0:
		errores.append("Los tiempos no pueden ser negativos.")
	if segundos_max_espera_evaluacion <= 0.0:
		errores.append("La espera máxima de evaluación debe ser mayor que 0.")
	if not (0.0 < altura_soporte_min_m and altura_soporte_min_m <= altura_soporte_defecto_m
			and altura_soporte_defecto_m <= altura_soporte_max_m):
		errores.append("Caballete: debe cumplirse 0 < mínima ≤ por defecto ≤ máxima.")
	if paso_altura_m <= 0.0:
		errores.append("El paso de altura debe ser mayor que 0.")
	if ruta_historial.is_empty():
		errores.append("Falta ruta_historial.")
	if max_intentos_historial <= 0:
		errores.append("max_intentos_historial debe ser mayor que 0.")
	return errores
