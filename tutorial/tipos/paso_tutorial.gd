class_name PasoTutorial
extends Resource
## Un paso del tutorial para principiantes: qué se practica, en qué pieza, qué
## guías visuales se ven y (en cada subclase) el umbral que hay que alcanzar.
##
## Valores reales en res://data/tutorial/por_defecto.tres. Los rangos de buena
## técnica (distancia, velocidad, ángulo, solape) NO se repiten aquí: salen de los
## criterios de evaluación de la pieza (data/evaluacion/), los mismos con los que se
## pone la nota. Aquí solo va cuánto hay que demostrarlos para superar el paso.
##
## Subclases (una por tipo de paso): PasoTutorialDistancia, PasoTutorialPasada,
## PasoTutorialSolape, PasoTutorialPieza y PasoTutorialBordes.

## Línea guía sobre la pieza: ninguna.
const LINEA_NINGUNA := "ninguna"
## Línea guía horizontal por el centro de la pieza (para la pasada recta).
const LINEA_CENTRO := "centro"
## Línea donde debe ir la siguiente pasada para tener el solape objetivo.
const LINEA_SIGUIENTE := "siguiente_pasada"
const LINEAS := [LINEA_NINGUNA, LINEA_CENTRO, LINEA_SIGUIENTE]

## Identificador único dentro del tutorial (se usa para guardar el progreso).
@export var id: String = ""
## Título corto para los menús.
@export var titulo: String = ""
## Qué tiene que hacer el alumno, en lenguaje llano.
@export_multiline var instrucciones: String = ""
## Pieza que se monta en el caballete para este paso (id de data/piezas/).
@export var pieza_id: String = ""
## Producto (id de data/productos/). Vacío = el recomendado de la pieza.
@export var producto_id: String = ""

@export_group("Guías visuales")
## Anillo de colores en la pieza que marca la distancia (verde, ámbar, rojo).
@export var guia_distancia: bool = true
## Bola que recorre la línea guía a la velocidad de pasada correcta.
@export var guia_ritmo: bool = false
## Línea guía sobre la pieza: LINEA_NINGUNA, LINEA_CENTRO o LINEA_SIGUIENTE.
@export_enum("ninguna", "centro", "siguiente_pasada") var linea_guia: String = LINEA_NINGUNA
## Con LINEA_SIGUIENTE: al llegar abajo, la línea vuelve arriba (para seguir practicando).
@export var reiniciar_linea_al_final: bool = false


## Tipo de paso (lo define cada subclase): &"distancia", &"pasada", &"solape", &"pieza" o &"bordes".
func tipo() -> StringName:
	return &""


## Lista de problemas de coherencia (vacía si el paso es correcto).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id del paso.")
	if titulo.is_empty():
		errores.append("Paso '%s': falta el título." % id)
	if pieza_id.is_empty():
		errores.append("Paso '%s': falta pieza_id." % id)
	if not LINEAS.has(linea_guia):
		errores.append("Paso '%s': linea_guia debe ser una de %s." % [id, ", ".join(LINEAS)])
	if guia_ritmo and linea_guia == LINEA_NINGUNA:
		errores.append("Paso '%s': la guía de ritmo necesita una línea guía." % id)
	if tipo() == &"":
		errores.append("Paso '%s': hay que usar un tipo de paso concreto (PasoTutorialDistancia, …)." % id)
	return errores
