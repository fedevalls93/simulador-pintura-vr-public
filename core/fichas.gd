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


static func producto(id: String) -> FichaProducto:
	return _cargar(CARPETA_PRODUCTOS, id) as FichaProducto


static func pistola(id: String) -> FichaPistola:
	return _cargar(CARPETA_PISTOLAS, id) as FichaPistola


static func pieza(id: String) -> FichaPieza:
	return _cargar(CARPETA_PIEZAS, id) as FichaPieza


static func criterios(id: String) -> CriteriosEvaluacion:
	return _cargar(CARPETA_EVALUACION, id) as CriteriosEvaluacion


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
