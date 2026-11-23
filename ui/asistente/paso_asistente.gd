class_name PasoAsistente
extends VBoxContainer
## Una pantalla del asistente por pasos (AsistentePasos): lo que hay en el contenido del marco. Cada paso lee y
## cambia la elección (EleccionPractica) y avisa con `cambiado` para que el asistente encienda o apague
## «Siguiente». Los textos salen de la ficha del asistente (data/asistente/), con texto().
##
## Un paso nuevo hereda de aquí, se apunta en RegistroPasosAsistente y pone en construir() lo suyo.

## Ha cambiado lo elegido (el asistente vuelve a mirar listo() y pista()).
signal cambiado

var asistente: AsistentePasos = null
var eleccion: EleccionPractica = null
var ficha: FichaAsistente = null
## La ficha de este paso (id, nombre, título).
var ficha_paso: FichaPasoAsistente = null


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 14)


## Lo llama el asistente al crear el paso.
func preparar(asistente_: AsistentePasos, ficha_paso_: FichaPasoAsistente) -> void:
	asistente = asistente_
	eleccion = asistente_.eleccion
	ficha = asistente_.ficha
	ficha_paso = ficha_paso_
	name = "Paso_%s" % ficha_paso_.id
	construir()


## Pone los controles del paso. Para heredar.
func construir() -> void:
	pass


## true si ya se puede pasar al siguiente (hay algo elegido).
func listo() -> bool:
	return true


## Qué falta, para el pie (vacío si nada).
func pista() -> String:
	return ""


## Controles propios para el pie, entre Atrás y Siguiente (null = la pista).
func controles_pie() -> Control:
	return null


## Al pulsar Siguiente con el paso listo (antes de pasar al siguiente).
func confirmar() -> void:
	pass


func texto(clave: String) -> String:
	return ficha.texto(clave)


func avisar_cambio() -> void:
	cambiado.emit()
