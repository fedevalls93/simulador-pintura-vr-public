class_name Fichas
extends RefCounted
## Carga las fichas de configuración de res://data/ por su identificador.
##
## Uso: var producto := Fichas.producto("imprimacion_epoxi")
## Devuelve null (y avisa por consola) si la ficha no existe o es de otro tipo.
##
## Productos, pistolas, sistemas y el secado llevan puestos los cambios del profesor hechos con el
## editor de fichas (Sobrescrituras, guardados en user://): una copia, data/ no se toca.

const RUTA_DATOS := "res://data"
const CARPETA_PRODUCTOS := "productos"
const CARPETA_PISTOLAS := "pistolas"
const CARPETA_PIEZAS := "piezas"
const CARPETA_EVALUACION := "evaluacion"
const CARPETA_DIFICULTAD := "dificultad"
const CARPETA_SISTEMAS := "sistemas"
const CARPETA_EVALUACION_SISTEMAS := "evaluacion_sistemas"
const CARPETA_SECADO := "secado"
const CARPETA_TRABAJOS := "trabajos"


static func producto(id: String) -> FichaProducto:
	return _cargar(CARPETA_PRODUCTOS, id) as FichaProducto


static func pistola(id: String) -> FichaPistola:
	return _cargar(CARPETA_PISTOLAS, id) as FichaPistola


static func pieza(id: String) -> FichaPieza:
	return _cargar(CARPETA_PIEZAS, id) as FichaPieza


static func criterios(id: String) -> CriteriosEvaluacion:
	return _cargar(CARPETA_EVALUACION, id) as CriteriosEvaluacion


## Sistema de pintado (capas en orden) de data/sistemas/.
static func sistema(id: String) -> SistemaPintado:
	return _cargar(CARPETA_SISTEMAS, id) as SistemaPintado


## Los sistemas de data/sistemas/, en el orden del menú (campo «orden»).
static func sistemas() -> Array[SistemaPintado]:
	var lista: Array[SistemaPintado] = []
	for id in listar(CARPETA_SISTEMAS):
		var ficha := sistema(id)
		if ficha != null:
			lista.append(ficha)
	lista.sort_custom(func(a: SistemaPintado, b: SistemaPintado) -> bool: return a.orden < b.orden)
	return lista


## Trabajo de taller (producto suelto o sistema) de data/trabajos/.
static func trabajo(id: String) -> FichaTrabajo:
	return _cargar(CARPETA_TRABAJOS, id) as FichaTrabajo


## Todos los trabajos de data/trabajos/: los fondos primero y los acabados después, cada grupo
## en su orden (campo «orden»).
static func trabajos() -> Array[FichaTrabajo]:
	var lista: Array[FichaTrabajo] = []
	for id in listar(CARPETA_TRABAJOS):
		var ficha := trabajo(id)
		if ficha != null:
			lista.append(ficha)
	lista.sort_custom(func(a: FichaTrabajo, b: FichaTrabajo) -> bool:
		var grupo_a := FichaTrabajo.GRUPOS.find(a.grupo)
		var grupo_b := FichaTrabajo.GRUPOS.find(b.grupo)
		if grupo_a != grupo_b:
			return grupo_a < grupo_b
		return a.orden < b.orden if a.orden != b.orden else a.id < b.id)
	return lista


## Los trabajos que admite la pieza, en el orden del menú: el que pide la pieza (su producto
## recomendado) va el primero y los demás, fondos y luego acabados, cada grupo en su orden.
static func trabajos_de_pieza(ficha_pieza: FichaPieza) -> Array[FichaTrabajo]:
	var lista: Array[FichaTrabajo] = []
	for ficha in trabajos():
		if ficha.admite(ficha_pieza):
			lista.append(ficha)
	for k in lista.size():
		if lista[k].es_el_que_pide(ficha_pieza):
			lista.push_front(lista.pop_at(k))
			break
	return lista


## Cómo se evalúa un sistema completo (data/evaluacion_sistemas/).
static func criterios_sistema(id: String = "por_defecto") -> CriteriosSistema:
	return _cargar(CARPETA_EVALUACION_SISTEMAS, id) as CriteriosSistema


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
## (vacío o inexistente = los criterios tal cual). Es una copia nueva cada vez: quien la
## use a menudo la guarda (GestorSesion.criterios_practica).
static func criterios_con_dificultad(criterios_id: String, dificultad_id: String) -> CriteriosEvaluacion:
	var base := criterios(criterios_id)
	if base == null or dificultad_id.is_empty() or not ResourceLoader.exists(ruta(CARPETA_DIFICULTAD, dificultad_id)):
		return base
	return dificultad(dificultad_id).aplicar(base)


## Cualquier ficha de data/ por carpeta e id (con los cambios del editor si es de productos,
## pistolas o sistemas). null si no existe.
static func ficha(carpeta: String, id: String) -> Resource:
	return _cargar(carpeta, id)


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
	return Sobrescrituras.aplicar(carpeta, id, load(ruta_ficha))
