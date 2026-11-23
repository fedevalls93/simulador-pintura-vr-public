class_name ListaJugadores
extends RefCounted
## La lista de nombres del asistente de la práctica (paso «Nombre») y lo último que eligió cada uno (para
## preseleccionarlo la próxima vez). Interfaz para ampliarla (por ejemplo, para cargar una clase entera desde
## el PC): anadir(), listar(), contiene(), borrar(), recordar() y recuerdo().
##
## Se guarda en un JSON (ConfiguracionSesion.ruta_jugadores, por defecto user://jugadores/jugadores.json):
##   { "version": 1, "jugadores": { "lucia perez": { "nombre": "Lucía Pérez", "eleccion": { …EleccionPractica… } } } }
## Un nombre se identifica sin mayúsculas ni espacios sobrantes (igual que el historial y el tutorial).
##
## Borrar de la lista NO borra sus datos (informes, repeticiones, historial, tutorial): eso lo hace
## BorradoJugador. Si el fichero no existe (primera vez), la lista empieza con los nombres que se le den (los
## del historial de intentos).

const VERSION := 1

var ruta: String = ""
## clave -> {"nombre": String, "eleccion": Dictionary}
var _jugadores: Dictionary = {}


func _init(ruta_fichero: String = "", nombres_iniciales: PackedStringArray = PackedStringArray()) -> void:
	ruta = ruta_fichero
	if not ruta.is_empty() and EscrituraSegura.existe(ruta):
		_cargar()
		return
	for nombre in nombres_iniciales:
		_poner(nombre)
	if not nombres_iniciales.is_empty():
		_guardar()


static func clave(nombre: String) -> String:
	return nombre.strip_edges().to_lower()


## Añade el nombre (si ya está, no hace nada). Devuelve false si está vacío.
func anadir(nombre: String) -> bool:
	var limpio := nombre.strip_edges()
	if limpio.is_empty():
		return false
	if _jugadores.has(clave(limpio)):
		return true
	_poner(limpio)
	_guardar()
	return true


## Los nombres, en orden alfabético (sin distinguir mayúsculas ni tildes).
func listar() -> PackedStringArray:
	var nombres: Array = []
	for datos: Dictionary in _jugadores.values():
		nombres.append(str(datos.get("nombre", "")))
	nombres.sort_custom(func(a: String, b: String) -> bool:
		var ka := _para_ordenar(a)
		var kb := _para_ordenar(b)
		return ka < kb if ka != kb else a < b)
	return PackedStringArray(nombres)


func contiene(nombre: String) -> bool:
	return _jugadores.has(clave(nombre))


func cantidad() -> int:
	return _jugadores.size()


## Quita el nombre de la lista (y lo que se recordaba de él). Sus datos guardados no se tocan.
func borrar(nombre: String) -> bool:
	if not _jugadores.erase(clave(nombre)):
		return false
	_guardar()
	return true


## Guarda lo último que ha elegido (EleccionPractica.a_diccionario()). Si no estaba en la lista, lo añade.
func recordar(nombre: String, eleccion: Dictionary) -> void:
	var limpio := nombre.strip_edges()
	if limpio.is_empty():
		return
	if not _jugadores.has(clave(limpio)):
		_poner(limpio)
	(_jugadores[clave(limpio)] as Dictionary)["eleccion"] = eleccion.duplicate(true)
	_guardar()


## Lo último que eligió (vacío si nada).
func recuerdo(nombre: String) -> Dictionary:
	var datos: Variant = _jugadores.get(clave(nombre), {})
	var eleccion: Variant = (datos as Dictionary).get("eleccion", {}) if datos is Dictionary else {}
	return (eleccion as Dictionary).duplicate(true) if eleccion is Dictionary else {}


func _poner(nombre: String) -> void:
	var limpio := nombre.strip_edges()
	if not limpio.is_empty() and not _jugadores.has(clave(limpio)):
		_jugadores[clave(limpio)] = {"nombre": limpio, "eleccion": {}}


func _cargar() -> void:
	_jugadores = {}
	var json := JSON.new()
	var datos: Variant = json.data if json.parse(EscrituraSegura.leer_texto(ruta)) == OK else null
	if not datos is Dictionary or not (datos as Dictionary).get("jugadores") is Dictionary:
		var apartado := EscrituraSegura.apartar_corrupto(ruta)
		push_warning("ListaJugadores: '%s' no se puede leer; se aparta como '%s' y se empieza una lista nueva." % [ruta, apartado])
		return
	for k: Variant in (datos["jugadores"] as Dictionary):
		var uno: Variant = datos["jugadores"][k]
		if uno is Dictionary and not str((uno as Dictionary).get("nombre", "")).strip_edges().is_empty():
			var nombre := str(uno["nombre"]).strip_edges()
			var eleccion: Variant = (uno as Dictionary).get("eleccion", {})
			_jugadores[clave(nombre)] = {"nombre": nombre, "eleccion": eleccion if eleccion is Dictionary else {}}


func _guardar() -> void:
	if ruta.is_empty():
		return
	var error := EscrituraSegura.escribir_json(ruta, {"version": VERSION, "jugadores": _jugadores})
	if error != OK:
		push_error("ListaJugadores: no se pudo guardar '%s' (%s)." % [ruta, error_string(error)])


## Minúsculas y sin tildes: «Álvaro» va con la A.
static func _para_ordenar(nombre: String) -> String:
	const TILDES := {"á": "a", "à": "a", "é": "e", "è": "e", "í": "i", "ï": "i", "ó": "o", "ò": "o", "ú": "u", "ü": "u", "ç": "c"}
	var salida := ""
	for letra in nombre.strip_edges().to_lower():
		salida += TILDES.get(letra, letra)
	# La ñ va después de la n.
	return salida.replace("ñ", "n~")
