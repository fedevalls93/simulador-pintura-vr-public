class_name FichaPasoAsistente
extends Resource
## Un paso de un asistente por pasos (FichaAsistente): qué pantalla es, cómo se llama en la línea del
## resumen y qué título lleva. La pantalla de cada id la pone ui/asistente/ (RegistroPasosAsistente).
## Valores en res://data/asistente/<modo>.tres (sub-recursos).

## Id de la pantalla: «nombre», «dificultad», «pieza», «pintura», «producto», «equipo», «preparacion» o «resumen».
@export var id: String = ""
## Nombre corto (la línea del resumen y el indicador de progreso), p. ej. «Pieza».
@export var nombre: String = ""
## Título de la pantalla, p. ej. «Elige la pieza».
@export var titulo: String = ""
