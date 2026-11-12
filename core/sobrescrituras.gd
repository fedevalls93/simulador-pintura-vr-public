class_name Sobrescrituras
extends RefCounted
## Cambios del profesor a las fichas de data/ (productos, pistolas, sistemas y el secado), hechos con el
## editor de fichas (ui/editor/). NO se escriben en data/: se guardan en un JSON en user://
## (ConfiguracionEditorFichas.ruta_sobrescrituras) y Fichas los aplica al cargar cada ficha
## (una copia: el recurso de data/ no se toca). Se pueden exportar e importar como JSON y
## restaurar a los valores de data/.
##
## Formato del JSON:
##   {"version": 1,
##    "productos": {"base_bicapa": {"tiempo_oreo_s": 240.0}},
##    "pistolas":  {"hvlp_gravedad_1_3": {"caudal_maximo_ml_min": 210.0}},
##    "sistemas":  {"bicapa": {"espesor_total_max_um": 85.0, "capas": {"1": {"manos": 3}}}},
##    "secado":    {"por_defecto": {"tiempos_s": [300, 900, 3600], "ayuda_por_dificultad": {"facil": "ventana"}}}}
## (las capas de un sistema, por su posición: "0" es la primera).
##
## Todo cambio se valida antes de guardarse (rango razonable del campo y la validación de la
## propia ficha). Se puede usar desde otros hilos (cerrojo).

const VERSION_FORMATO := 1
const CARPETAS: PackedStringArray = ["productos", "pistolas", "sistemas", "secado"]
const CLAVE_CAPAS := "capas"

## Cambia cada vez que cambian las sobrescrituras (para rehacer copias guardadas).
static var version: int = 0
## Si Fichas aplica los cambios. En los tests (GUT) empieza apagado: los tests prueban los
## valores de data/, no los que el profesor haya cambiado en su equipo. Los tests del editor
## lo encienden con un fichero propio (usar_ruta).
static var activas: bool = not _en_tests()
static var _ruta: String = ""
static var _datos: Dictionary = {}
static var _cargado: bool = false
static var _cache: Dictionary = {}
static var _config: ConfiguracionEditorFichas = null
static var _cerrojo := Mutex.new()


## Configuración del editor (campos editables y rangos).
static func configuracion() -> ConfiguracionEditorFichas:
	if _config == null:
		_config = ConfiguracionEditorFichas.por_defecto()
	return _config


## Fichero donde se guardan los cambios.
static func ruta() -> String:
	if _ruta.is_empty():
		_ruta = configuracion().ruta_sobrescrituras
	return _ruta


## Usa otro fichero (los tests, para no tocar el del profesor) y lo carga.
static func usar_ruta(nueva: String) -> void:
	_cerrojo.lock()
	_ruta = nueva
	_cargado = false
	_cerrojo.unlock()
	_cambiado()


## Vuelve a leer el fichero.
static func recargar() -> void:
	_cerrojo.lock()
	_cargado = false
	_cerrojo.unlock()
	_cambiado()


## Copia de todos los cambios guardados.
static func datos() -> Dictionary:
	_cerrojo.lock()
	_cargar_si_hace_falta()
	var copia := _datos.duplicate(true)
	_cerrojo.unlock()
	return copia


## Cambios guardados de una ficha (vacío si no tiene).
static func cambios(carpeta: String, id: String) -> Dictionary:
	_cerrojo.lock()
	_cargar_si_hace_falta()
	var resultado: Dictionary = (_datos.get(carpeta, {}) as Dictionary).get(id, {}).duplicate(true)
	_cerrojo.unlock()
	return resultado


static func tiene(carpeta: String, id: String) -> bool:
	return not cambios(carpeta, id).is_empty()


## La ficha "base" (de data/) con sus cambios: una copia (la misma mientras no cambien las
## sobrescrituras). Sin cambios devuelve "base" tal cual. La llama Fichas al cargar.
static func aplicar(carpeta: String, id: String, base: Resource) -> Resource:
	if base == null or not activas or not CARPETAS.has(carpeta):
		return base
	var propios := cambios(carpeta, id)
	if propios.is_empty():
		return base
	var clave := "%s/%s" % [carpeta, id]
	_cerrojo.lock()
	var guardado: Array = _cache.get(clave, [])
	if not guardado.is_empty() and guardado[0] == version and guardado[1] == base:
		var recurso: Resource = guardado[2]
		_cerrojo.unlock()
		return recurso
	_cerrojo.unlock()
	var copia := con_cambios(base, propios)
	_cerrojo.lock()
	_cache[clave] = [version, base, copia]
	_cerrojo.unlock()
	return copia


## Copia de "base" con los cambios puestos (no guarda nada).
static func con_cambios(base: Resource, propios: Dictionary) -> Resource:
	var copia := base.duplicate(true)
	for campo: String in propios:
		if campo == CLAVE_CAPAS and copia is SistemaPintado:
			var sistema := copia as SistemaPintado
			var por_capa: Dictionary = propios[campo]
			for clave_capa: String in por_capa:
				var capa := sistema.capa(int(clave_capa))
				if capa == null:
					continue
				var de_capa: Dictionary = por_capa[clave_capa]
				for campo_capa: String in de_capa:
					_poner(capa, campo_capa, de_capa[campo_capa])
			continue
		_poner(copia, campo, propios[campo])
	return copia


## Problemas de unos cambios para una ficha (vacío = se pueden guardar): campos que no se
## pueden editar, valores fuera de rango y la validación de la ficha con los cambios puestos.
static func validar_cambios(carpeta: String, id: String, propios: Dictionary) -> PackedStringArray:
	var errores := PackedStringArray()
	if not CARPETAS.has(carpeta):
		errores.append("«%s» no se puede editar." % carpeta)
		return errores
	if not ResourceLoader.exists(Fichas.ruta(carpeta, id)):
		errores.append("No existe la ficha «%s» en data/%s/." % [id, carpeta])
		return errores
	var config := configuracion()
	var base: Resource = load(Fichas.ruta(carpeta, id))
	for campo: String in propios:
		if campo == CLAVE_CAPAS and carpeta == Fichas.CARPETA_SISTEMAS:
			if not propios[campo] is Dictionary:
				errores.append("Las capas deben ser una lista de cambios por capa.")
				continue
			var sistema := base as SistemaPintado
			var por_capa: Dictionary = propios[campo]
			for clave_capa: String in por_capa:
				var indice := int(clave_capa) if clave_capa.is_valid_int() else -1
				if sistema == null or sistema.capa(indice) == null:
					errores.append("El sistema «%s» no tiene capa %s." % [id, clave_capa])
					continue
				if not por_capa[clave_capa] is Dictionary:
					errores.append("Capa %d: cambios mal escritos." % (indice + 1))
					continue
				var de_capa: Dictionary = por_capa[clave_capa]
				for campo_capa: String in de_capa:
					var definicion_capa := config.definicion("capas", campo_capa)
					if definicion_capa.is_empty():
						errores.append("Capa %d: «%s» no se puede editar." % [indice + 1, campo_capa])
						continue
					var error_capa := ConfiguracionEditorFichas.error_valor(definicion_capa, de_capa[campo_capa])
					if not error_capa.is_empty():
						errores.append("Capa %d (%s): %s" % [indice + 1, sistema.capa(indice).nombre_mostrado(), error_capa])
			continue
		var definicion := config.definicion(carpeta, campo)
		if definicion.is_empty():
			errores.append("«%s» no se puede editar." % campo)
			continue
		var error := ConfiguracionEditorFichas.error_valor(definicion, propios[campo])
		if not error.is_empty():
			errores.append(error)
	if errores.is_empty():
		var candidata := con_cambios(base, propios)
		for error in candidata.call(&"validar"):
			errores.append(error)
	return errores


## Guarda los cambios de una ficha (sustituyen a los que tuviera). Vacío = vuelve a los
## valores de data/. Devuelve los problemas (vacío = guardado).
static func guardar_ficha(carpeta: String, id: String, propios: Dictionary) -> PackedStringArray:
	var errores := validar_cambios(carpeta, id, propios) if not propios.is_empty() else PackedStringArray()
	if not errores.is_empty():
		return errores
	_cerrojo.lock()
	_cargar_si_hace_falta()
	var de_carpeta: Dictionary = _datos.get(carpeta, {})
	if propios.is_empty():
		de_carpeta.erase(id)
	else:
		de_carpeta[id] = propios.duplicate(true)
	_datos[carpeta] = de_carpeta
	var error_guardar := _guardar()
	_cerrojo.unlock()
	_cambiado()
	if error_guardar != OK:
		errores.append("No se pudo guardar en «%s» (%s)." % [ProjectSettings.globalize_path(ruta()), error_string(error_guardar)])
	return errores


## Vuelve a los valores de data/ en una ficha.
static func restaurar_ficha(carpeta: String, id: String) -> void:
	guardar_ficha(carpeta, id, {})


## Vuelve a los valores de data/ en todas las fichas.
static func restaurar_todo() -> Error:
	_cerrojo.lock()
	_cargar_si_hace_falta()
	_datos = {}
	var error := _guardar()
	_cerrojo.unlock()
	_cambiado()
	return error


## Escribe todos los cambios en un JSON (para llevarlos a otro equipo).
static func exportar(ruta_destino: String) -> Error:
	var contenido := datos()
	contenido["version"] = VERSION_FORMATO
	DirAccess.make_dir_recursive_absolute(ruta_destino.get_base_dir())
	return EscrituraSegura.escribir_json(ruta_destino, contenido)


## Lee los cambios de un JSON exportado y, si TODOS son válidos, sustituyen a los actuales.
## Devuelve los problemas (vacío = importado). Si hay alguno, no se cambia nada.
static func importar(ruta_origen: String) -> PackedStringArray:
	var errores := PackedStringArray()
	if not FileAccess.file_exists(ruta_origen):
		errores.append("No existe el fichero «%s»." % ProjectSettings.globalize_path(ruta_origen))
		return errores
	var leido: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_origen))
	if not leido is Dictionary:
		errores.append("El fichero no es un JSON de fichas exportadas.")
		return errores
	var nuevos := {}
	for carpeta: String in leido:
		if carpeta == "version":
			continue
		if not CARPETAS.has(carpeta) or not leido[carpeta] is Dictionary:
			errores.append("Apartado desconocido en el fichero: «%s»." % carpeta)
			continue
		var de_carpeta: Dictionary = leido[carpeta]
		for id: String in de_carpeta:
			if not de_carpeta[id] is Dictionary:
				errores.append("%s/%s: cambios mal escritos." % [carpeta, id])
				continue
			for error in validar_cambios(carpeta, id, de_carpeta[id]):
				errores.append("%s/%s: %s" % [carpeta, id, error])
		nuevos[carpeta] = de_carpeta
	if not errores.is_empty():
		return errores
	_cerrojo.lock()
	_cargar_si_hace_falta()
	_datos = nuevos
	var error_guardar := _guardar()
	_cerrojo.unlock()
	_cambiado()
	if error_guardar != OK:
		errores.append("No se pudo guardar (%s)." % error_string(error_guardar))
	return errores


# --- Interno -------------------------------------------------------------------------------

static func _en_tests() -> bool:
	for argumento in OS.get_cmdline_args():
		if argumento.contains("gut_cmdln"):
			return true
	return false


## Pone un valor con el tipo de la propiedad (los números del JSON llegan como float).
static func _poner(recurso: Resource, campo: String, valor: Variant) -> void:
	var actual: Variant = recurso.get(campo)
	match typeof(actual):
		TYPE_INT:
			recurso.set(campo, int(roundf(float(valor))))
		TYPE_FLOAT:
			recurso.set(campo, float(valor))
		TYPE_STRING:
			recurso.set(campo, str(valor))
		TYPE_BOOL:
			recurso.set(campo, bool(valor))
		TYPE_PACKED_FLOAT32_ARRAY:
			recurso.set(campo, PackedFloat32Array(valor) if valor is Array or valor is PackedFloat32Array else actual)
		TYPE_DICTIONARY:
			recurso.set(campo, (valor as Dictionary).duplicate(true) if valor is Dictionary else actual)
		TYPE_NIL:
			pass
		_:
			recurso.set(campo, valor)


static func _cargar_si_hace_falta() -> void:
	if _cargado:
		return
	_cargado = true
	_datos = {}
	var r := ruta()
	if not EscrituraSegura.existe(r):
		return
	var leido: Variant = JSON.parse_string(EscrituraSegura.leer_texto(r))
	if not leido is Dictionary:
		var apartado := EscrituraSegura.apartar_corrupto(r)
		push_warning("Sobrescrituras: '%s' no se puede leer; se aparta como '%s' y se usan los valores de data/." % [r, apartado])
		return
	for carpeta in CARPETAS:
		if leido.get(carpeta) is Dictionary:
			_datos[carpeta] = leido[carpeta]


static func _guardar() -> Error:
	var r := ruta()
	DirAccess.make_dir_recursive_absolute(r.get_base_dir())
	var contenido := _datos.duplicate(true)
	contenido["version"] = VERSION_FORMATO
	return EscrituraSegura.escribir_json(r, contenido)


static func _cambiado() -> void:
	_cerrojo.lock()
	version += 1
	_cache.clear()
	_cerrojo.unlock()
