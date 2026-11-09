class_name FichaTutorial
extends Resource
## El tutorial para principiantes: sus pasos (en orden), cómo se ven las guías
## visuales y dónde se guarda el progreso de cada alumno.
##
## Valores reales en res://data/tutorial/por_defecto.tres (los marcados
## "PENDIENTE VALIDAR (Fede)"). Los rangos de buena técnica salen de los criterios
## de evaluación de cada pieza (data/evaluacion/) con las tolerancias del nivel Fácil
## (data/dificultad/; ConfiguracionSesion.dificultad_tutorial), no de aquí.

## Identificador; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre para los menús.
@export var nombre: String = ""
## Explicación corta para el alumno.
@export_multiline var descripcion: String = ""
## Pasos, en el orden en que se hacen.
@export var pasos: Array[PasoTutorial] = []
## true = un paso solo se puede hacer después de superar el anterior.
@export var exigir_orden: bool = true
## Fichero JSON con el progreso de cada alumno (user:// = carpeta de datos del usuario).
@export var ruta_progreso: String = ""

@export_group("Guías visuales")
## (La bola de ritmo va a la velocidad correcta con el equipo de la práctica, la misma que
## puntúa la nota: se calcula, no se escribe aquí. Ver core/velocidad_correcta.gd.)
## Cuánto sigue la línea guía fuera de la pieza por cada lado (m): marca dónde
## apretar y soltar el gatillo, fuera de la chapa.
@export var prolongacion_linea_m: float = 0.0
## Dónde va la primera pasada: el centro del abanico queda esta fracción de la
## anchura de la franja por debajo del borde superior (0 = apuntando al borde).
@export var fraccion_abanico_primera_pasada: float = 0.0

@export_group("Guías en el modo aprendizaje")
## Las mismas guías también en las prácticas normales en modo aprendizaje (nunca en examen).
@export var guias_aprendizaje_distancia: bool = true
@export var guias_aprendizaje_ritmo: bool = true
@export var guias_aprendizaje_linea: bool = true


## Posición de un paso por su id (−1 si no existe).
func indice_de(paso_id: String) -> int:
	for k in pasos.size():
		if pasos[k] != null and pasos[k].id == paso_id:
			return k
	return -1


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if nombre.is_empty():
		errores.append("Falta el nombre.")
	if pasos.is_empty():
		errores.append("El tutorial no tiene pasos.")
	var ids := PackedStringArray()
	for paso: PasoTutorial in pasos:
		if paso == null:
			errores.append("Hay un paso vacío en la lista.")
			continue
		if ids.has(paso.id):
			errores.append("El id de paso '%s' está repetido." % paso.id)
		ids.append(paso.id)
		errores.append_array(paso.validar())
	if ruta_progreso.is_empty():
		errores.append("Falta ruta_progreso.")
	if prolongacion_linea_m < 0.0:
		errores.append("prolongacion_linea_m no puede ser negativa.")
	if fraccion_abanico_primera_pasada < 0.0 or fraccion_abanico_primera_pasada > 1.0:
		errores.append("fraccion_abanico_primera_pasada debe estar entre 0 y 1.")
	return errores
