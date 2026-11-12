class_name PasoFeria
extends Resource
## Un paso del mini tutorial del modo feria (data/feria/por_defecto.tres).
##
## El paso se da por hecho cuando se cumple su condición durante `segundos_condicion`
## seguidos, o cuando pasan `segundos_max` (para que nadie se quede atascado).

const CONDICION_APUNTAR := &"apuntar"
const CONDICION_DISTANCIA := &"distancia"
const CONDICION_GATILLO := &"gatillo"
const CONDICION_VELOCIDAD := &"velocidad"
const CONDICIONES: Array[StringName] = [CONDICION_APUNTAR, CONDICION_DISTANCIA, CONDICION_GATILLO, CONDICION_VELOCIDAD]

@export var id: String = ""
## Título corto (2-4 palabras) y frase de ayuda, para el visitante.
@export var titulo: String = ""
@export var texto: String = ""
## Qué hay que hacer: apuntar a la pieza, distancia en verde (semáforo), apretar el gatillo
## apuntando a la pieza o velocidad en verde con el gatillo apretado.
@export var condicion: StringName = CONDICION_APUNTAR
@export var segundos_condicion: float = 0.0
@export var segundos_max: float = 0.0


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Un paso del tutorial no tiene id.")
	if titulo.is_empty() or texto.is_empty():
		errores.append("Paso «%s»: faltan el título o el texto." % id)
	if not CONDICIONES.has(condicion):
		errores.append("Paso «%s»: condición «%s» desconocida." % [id, condicion])
	if segundos_condicion < 0.0 or segundos_max <= 0.0:
		errores.append("Paso «%s»: los segundos de la condición no pueden ser negativos y el máximo debe ser mayor que 0." % id)
	return errores
