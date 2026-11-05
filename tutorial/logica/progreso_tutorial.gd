class_name ProgresoTutorial
extends RefCounted
## Qué pasos del tutorial ha superado cada alumno. Se guarda en un JSON
## (FichaTutorial.ruta_progreso, por defecto user://tutorial/progreso.json):
##
##   { "maria lopez": { "nombre": "María López",
##                      "pasos": { "distancia": { "superado": true, "intentos": 2,
##                                                "fecha_superado": "2026-11-05T10:20:30",
##                                                "ultimo": { …resumen del último intento… } } } } }
##
## El alumno se identifica por su nombre sin mayúsculas ni espacios sobrantes
## (igual que el historial de GestorSesion). Un paso superado sigue superado
## aunque un intento posterior salga mal.

var ruta: String = ""
var datos: Dictionary = {}


func _init(ruta_fichero: String = "") -> void:
	ruta = ruta_fichero
	cargar()


static func clave(alumno: String) -> String:
	return alumno.strip_edges().to_lower()


func superado(alumno: String, paso_id: String) -> bool:
	return bool(_paso(alumno, paso_id).get("superado", false))


func intentos(alumno: String, paso_id: String) -> int:
	return int(_paso(alumno, paso_id).get("intentos", 0))


## Resumen del último intento de un paso (vacío si no hay).
func ultimo_intento(alumno: String, paso_id: String) -> Dictionary:
	var ultimo: Variant = _paso(alumno, paso_id).get("ultimo", {})
	return ultimo if ultimo is Dictionary else {}


## Anota un intento y guarda el fichero.
func registrar_intento(alumno: String, paso_id: String, ha_superado: bool, resumen: Dictionary) -> void:
	var k := clave(alumno)
	if k.is_empty() or paso_id.is_empty():
		return
	if not datos.has(k) or not datos[k] is Dictionary:
		datos[k] = {"nombre": alumno.strip_edges(), "pasos": {}}
	var del_alumno: Dictionary = datos[k]
	if not del_alumno.get("pasos") is Dictionary:
		del_alumno["pasos"] = {}
	var pasos: Dictionary = del_alumno["pasos"]
	var paso: Dictionary = pasos.get(paso_id, {}) if pasos.get(paso_id) is Dictionary else {}
	paso["intentos"] = int(paso.get("intentos", 0)) + 1
	var fecha := Time.get_datetime_string_from_system()
	if ha_superado and not bool(paso.get("superado", false)):
		paso["fecha_superado"] = fecha
	paso["superado"] = bool(paso.get("superado", false)) or ha_superado
	var ultimo := resumen.duplicate()
	ultimo["fecha"] = fecha
	ultimo["superado"] = ha_superado
	paso["ultimo"] = ultimo
	pasos[paso_id] = paso
	guardar()


## Olvida el progreso de un alumno (para que empiece de cero).
func reiniciar_alumno(alumno: String) -> void:
	datos.erase(clave(alumno))
	guardar()


func cargar() -> void:
	datos = {}
	if ruta.is_empty() or not FileAccess.file_exists(ruta):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(ruta)) == OK and json.data is Dictionary:
		datos = json.data
	else:
		push_warning("ProgresoTutorial: el fichero '%s' no es válido; se empieza uno nuevo." % ruta)


func guardar() -> void:
	if ruta.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var fichero := FileAccess.open(ruta, FileAccess.WRITE)
	if fichero == null:
		push_error("ProgresoTutorial: no se pudo guardar en '%s' (error %d)." % [ruta, FileAccess.get_open_error()])
		return
	fichero.store_string(JSON.stringify(datos, "\t"))


func _paso(alumno: String, paso_id: String) -> Dictionary:
	var del_alumno: Variant = datos.get(clave(alumno), {})
	if not del_alumno is Dictionary:
		return {}
	var pasos: Variant = (del_alumno as Dictionary).get("pasos", {})
	if not pasos is Dictionary:
		return {}
	var paso: Variant = (pasos as Dictionary).get(paso_id, {})
	return paso if paso is Dictionary else {}
