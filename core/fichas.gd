class_name Fichas
extends RefCounted
## Carga las fichas de configuración de res://data/ por su identificador.
##
## Uso: var producto := Fichas.producto("imprimacion_epoxi")
## Devuelve null (y avisa por consola) si la ficha no existe o es de otro tipo.

const RUTA_DATOS := "res://data"
const CARPETA_PRODUCTOS := "productos"
const CARPETA_PISTOLAS := "pistolas"
const CARPETA_PIEZAS := "piezas"
const CARPETA_EVALUACION := "evaluacion"
const CARPETA_DIFICULTAD := "dificultad"

## Criterios ya ajustados a un nivel de dificultad: "criterios_id|dificultad_id" -> CriteriosEvaluacion.
static var _criterios_ajustados: Dictionary = {}


static func producto(id: String) -> FichaProducto:
	return _cargar(CARPETA_PRODUCTOS, id) as FichaProducto


static func pistola(id: String) -> FichaPistola:
	return _cargar(CARPETA_PISTOLAS, id) as FichaPistola


static func pieza(id: String) -> FichaPieza:
	return _cargar(CARPETA_PIEZAS, id) as FichaPieza


static func criterios(id: String) -> CriteriosEvaluacion:
	return _cargar(CARPETA_EVALUACION, id) as CriteriosEvaluacion


static func dificultad(id: String) -> PerfilDificultad:
	return _cargar(CARPETA_DIFICULTAD, id) as PerfilDificultad


## Los niveles de dificultad de data/dificultad/, de menos a más exigente.
static func dificultades() -> Array[PerfilDificultad]:
	var lista: Array[PerfilDificultad] = []
	for id in listar(CARPETA_DIFICULTAD):
		var perfil := dificultad(id)
		if perfil != null:
			lista.append(perfil)
	lista.sort_custom(func(a: PerfilDificultad, b: PerfilDificultad) -> bool: return a.orden < b.orden)
	return lista


## Criterios de evaluación "criterios_id" con las tolerancias del nivel "dificultad_id"
## (vacío o inexistente = los criterios tal cual). Se guardan para no copiarlos cada vez.
static func criterios_con_dificultad(criterios_id: String, dificultad_id: String) -> CriteriosEvaluacion:
	var base := criterios(criterios_id)
	if base == null or dificultad_id.is_empty() or not ResourceLoader.exists(ruta(CARPETA_DIFICULTAD, dificultad_id)):
		return base
	var clave := "%s|%s" % [criterios_id, dificultad_id]
	var guardados: CriteriosEvaluacion = _criterios_ajustados.get(clave)
	# Si alguien ha cambiado los criterios base (tests), se vuelven a ajustar.
	if guardados == null or guardados.get_meta(&"base", null) != base or guardados.get_meta(&"carpeta", "") != base.carpeta_informes:
		guardados = dificultad(dificultad_id).aplicar(base)
		guardados.set_meta(&"base", base)
		guardados.set_meta(&"carpeta", base.carpeta_informes)
		_criterios_ajustados[clave] = guardados
	return guardados


## Identificadores disponibles en una carpeta de data/ (ordenados).
## Funciona también en exportaciones, donde los .tres pasan a .remap.
static func listar(carpeta: String) -> PackedStringArray:
	var ids := PackedStringArray()
	var dir := DirAccess.open(RUTA_DATOS.path_join(carpeta))
	if dir == null:
		push_error("Fichas: no existe la carpeta de datos '%s'." % carpeta)
		return ids
	for fichero: String in dir.get_files():
		var nombre := fichero.trim_suffix(".remap")
		if nombre.get_extension() in ["tres", "res"]:
			var id := nombre.get_basename()
			if not ids.has(id):
				ids.append(id)
	ids.sort()
	return ids


static func ruta(carpeta: String, id: String) -> String:
	return "%s/%s/%s.tres" % [RUTA_DATOS, carpeta, id]


static func _cargar(carpeta: String, id: String) -> Resource:
	var ruta_ficha := ruta(carpeta, id)
	if not ResourceLoader.exists(ruta_ficha):
		push_error("Fichas: no existe la ficha '%s'." % ruta_ficha)
		return null
	return load(ruta_ficha)
