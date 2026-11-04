class_name TelemetriaPistolaAmpliada
extends TelemetriaPistola
## TelemetriaPistola + los parámetros activos de la pistola.
##
## Es la muestra que publica gun/ por EventBus. Como hereda de
## TelemetriaPistola, quien solo conozca el tipo de core/ la usa sin cambios.
## Los campos de aquí deberían pasar a TelemetriaPistola (core/): ver la
## propuesta en gun/README.md. Mientras tanto, se leen con
## telemetria.get(&"anchura_abanico_m") (null si la muestra no los trae).

## Eje mayor del abanico (vector unitario, perpendicular a direccion).
## Sin él no se sabe si el abanico está en horizontal o en vertical.
@export var eje_abanico: Vector3 = Vector3.RIGHT
## Anchura del abanico a la distancia de referencia de la ficha, con el regulador aplicado (m).
@export var anchura_abanico_m: float = 0.0
## Alto del abanico (eje menor) a la distancia de referencia de la ficha (m).
@export var alto_abanico_m: float = 0.0
## Posición del regulador de caudal (fracción del caudal máximo de la ficha, 0–1).
@export var regulacion_caudal: float = 0.0
## Posición del regulador de abanico (fracción de la anchura de la ficha, 0–1).
@export var regulacion_abanico: float = 0.0


func a_diccionario() -> Dictionary:
	var datos := super.a_diccionario()
	datos["eje_abanico"] = TelemetriaPistola._vector(eje_abanico)
	datos["anchura_abanico_m"] = anchura_abanico_m
	datos["alto_abanico_m"] = alto_abanico_m
	datos["regulacion_caudal"] = regulacion_caudal
	datos["regulacion_abanico"] = regulacion_abanico
	return datos
