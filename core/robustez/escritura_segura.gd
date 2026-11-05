class_name EscrituraSegura
extends RefCounted
## Ficheros que no se quedan a medias si se va la luz o el programa se cierra
## mientras se escriben: primero se escribe "<ruta>.tmp" entero y después se le
## cambia el nombre. Si el corte llega a mitad, queda el fichero anterior (o el
## .tmp completo), nunca uno roto.
##
## Todo es estático y no toca nodos: se puede usar desde una TareaSegundoPlano.

const SUFIJO_TEMPORAL := ".tmp"
const PREFIJO_CORRUPTO := ".corrupto-"


## Escribe un texto (UTF-8). Crea la carpeta si no existe.
static func escribir_texto(ruta: String, texto: String) -> Error:
	var error := DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	if error != OK and error != ERR_ALREADY_EXISTS:
		return error
	var temporal := ruta + SUFIJO_TEMPORAL
	var fichero := FileAccess.open(temporal, FileAccess.WRITE)
	if fichero == null:
		return FileAccess.get_open_error()
	fichero.store_string(texto)
	fichero.flush()
	error = fichero.get_error()
	fichero.close()
	if error != OK:
		return error
	return _sustituir(temporal, ruta)


## Escribe un dato (Dictionary, Array…) como JSON legible.
static func escribir_json(ruta: String, datos: Variant) -> Error:
	return escribir_texto(ruta, JSON.stringify(datos, "\t"))


## Texto del fichero. Si no está pero queda su .tmp (corte justo al cambiar el
## nombre), lee el .tmp. Devuelve "" si no hay ninguno.
static func leer_texto(ruta: String) -> String:
	if FileAccess.file_exists(ruta):
		return FileAccess.get_file_as_string(ruta)
	if FileAccess.file_exists(ruta + SUFIJO_TEMPORAL):
		return FileAccess.get_file_as_string(ruta + SUFIJO_TEMPORAL)
	return ""


## true si existe el fichero o su .tmp.
static func existe(ruta: String) -> bool:
	return FileAccess.file_exists(ruta) or FileAccess.file_exists(ruta + SUFIJO_TEMPORAL)


## Borra el fichero y su .tmp (si están).
static func borrar(ruta: String) -> void:
	for candidato: String in [ruta, ruta + SUFIJO_TEMPORAL]:
		if FileAccess.file_exists(candidato):
			DirAccess.remove_absolute(candidato)


## Aparta un fichero que no se puede leer, para no machacarlo al guardar uno
## nuevo y que se pueda revisar: "<ruta>.corrupto-AAAAMMDD-HHMMSS".
## Devuelve la ruta nueva ("" si no se pudo).
static func apartar_corrupto(ruta: String) -> String:
	if not FileAccess.file_exists(ruta):
		return ""
	var fecha := Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "-")
	var destino := ruta + PREFIJO_CORRUPTO + fecha
	if DirAccess.rename_absolute(ruta, destino) != OK:
		return ""
	return destino


## Cambia el nombre del temporal al definitivo. rename sustituye el destino de
## una vez en Linux, Mac y Android; si el sistema no deja (Windows con el destino
## existente), se borra antes el destino. Si el corte llega justo entre las dos
## cosas, leer_texto() recupera el .tmp.
static func _sustituir(temporal: String, ruta: String) -> Error:
	if DirAccess.rename_absolute(temporal, ruta) == OK:
		return OK
	if FileAccess.file_exists(ruta):
		var error := DirAccess.remove_absolute(ruta)
		if error != OK:
			return error
	return DirAccess.rename_absolute(temporal, ruta)
