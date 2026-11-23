class_name FichaAsistente
extends Resource
## Un asistente por pasos: la lista ORDENADA de pantallas que recorre el alumno para preparar un modo
## (hoy, la práctica), una decisión por pantalla. Lo dibuja ui/asistente/ (AsistentePasos); el orden, los
## títulos y los textos salen de aquí, no del código. Para añadir un paso o un modo: docs/menus.md
## («Asistente de la práctica»).
##
## Valores en res://data/asistente/<id>.tres.

const RUTA := "res://data/asistente/%s.tres"

## Identificador; debe coincidir con el nombre del fichero .tres (p. ej. «practica»).
@export var id: String = ""
## Pasos en orden. El último suele ser el resumen (con «Empezar»).
@export var pasos: Array[FichaPasoAsistente] = []
## Sistemas de pintura (id de data/sistemas/) que se ofrecen en el paso «pintura», en orden.
@export var sistemas_pintura: PackedStringArray = PackedStringArray()
## Segundos que hay que mantener pulsado un nombre de la lista para que salga la pregunta de borrarlo.
@export var segundos_pulsacion_larga: float = 1.0
## Textos de las pantallas (clave -> texto). Ver el .tres para las claves.
@export var textos: Dictionary = {}


static func cargar(id_asistente: String) -> FichaAsistente:
	var ruta := RUTA % id_asistente
	if not ResourceLoader.exists(ruta):
		push_error("FichaAsistente: no existe '%s'." % ruta)
		return null
	return load(ruta) as FichaAsistente


func numero_pasos() -> int:
	return pasos.size()


## Posición (desde 0) del paso con ese id; -1 si no está.
func indice(id_paso: String) -> int:
	for k in pasos.size():
		if pasos[k] != null and pasos[k].id == id_paso:
			return k
	return -1


func paso(indice_paso: int) -> FichaPasoAsistente:
	return pasos[indice_paso] if indice_paso >= 0 and indice_paso < pasos.size() else null


## Texto de la clave (vacío y aviso si falta en el .tres).
func texto(clave: String) -> String:
	if not textos.has(clave):
		push_error("FichaAsistente '%s': falta el texto «%s»." % [id, clave])
		return ""
	return str(textos[clave])


## Lista de problemas de coherencia (vacía si es correcta). ids_conocidos: los pasos que sabe dibujar ui/.
func validar(ids_conocidos: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if pasos.is_empty():
		errores.append("No hay pasos.")
	var vistos := PackedStringArray()
	for k in pasos.size():
		var p := pasos[k]
		if p == null or p.id.is_empty():
			errores.append("El paso %d está vacío." % (k + 1))
			continue
		if vistos.has(p.id):
			errores.append("El paso «%s» está repetido." % p.id)
		vistos.append(p.id)
		if not ids_conocidos.is_empty() and not ids_conocidos.has(p.id):
			errores.append("El paso «%s» no existe en ui/asistente/." % p.id)
		if p.nombre.is_empty() or p.titulo.is_empty():
			errores.append("Al paso «%s» le falta el nombre o el título." % p.id)
	if segundos_pulsacion_larga <= 0.0:
		errores.append("segundos_pulsacion_larga debe ser mayor que 0.")
	for sistema_id in sistemas_pintura:
		if not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_SISTEMAS, sistema_id)):
			errores.append("El sistema «%s» no existe en data/sistemas/." % sistema_id)
	return errores
