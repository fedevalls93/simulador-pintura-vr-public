class_name SistemaPintado
extends Resource
## Sistema de pintado: lista ORDENADA de capas (imprimación, aparejo, color, barniz…) que se
## aplican una encima de otra. El alumno lo elige antes de pintar, junto con la pieza y la
## dificultad, y lo pinta capa a capa (GestorSesion, PracticaSistema).
##
## Valores en res://data/sistemas/<id>.tres (marcados PENDIENTE VALIDAR (Fede)). Cada capa es
## un CapaSistema. El espesor total del sistema (el conjunto de todas las capas) se evalúa
## contra espesor_total_*: 0 = la suma de las capas.

## Identificador; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre para el menú y el informe.
@export var nombre: String = ""
## Frase corta para el menú.
@export_multiline var descripcion: String = ""
## Orden en el menú (de más sencillo a más completo).
@export var orden: int = 0
## Capas, de abajo (la primera que se aplica) arriba.
@export var capas: Array[CapaSistema] = []

@export_group("Espesor total del sistema (µm secas; 0 = la suma de las capas)")
@export var espesor_total_objetivo_um: float = 0.0
@export var espesor_total_min_um: float = 0.0
@export var espesor_total_max_um: float = 0.0


func numero_capas() -> int:
	return capas.size()


## Capa número "indice" (desde 0); null si no existe.
func capa(indice: int) -> CapaSistema:
	return capas[indice] if indice >= 0 and indice < capas.size() else null


func espesor_total_objetivo() -> float:
	return espesor_total_objetivo_um if espesor_total_objetivo_um > 0.0 else _suma("espesor_seco_objetivo_um")


func espesor_total_min() -> float:
	return espesor_total_min_um if espesor_total_min_um > 0.0 else _suma("espesor_seco_min_um")


func espesor_total_max() -> float:
	return espesor_total_max_um if espesor_total_max_um > 0.0 else _suma("espesor_seco_max_um")


## Una copia del sistema con el producto que ha elegido el alumno para cada capa (asistente de la práctica, paso
## «Producto»): productos[k] es el de la capa k (vacío = el de partida). Si alguna capa cambia de producto, el
## espesor total pasa a ser la suma de las capas. Sin cambios, el propio sistema. null si un producto no vale.
func con_productos(productos: PackedStringArray) -> SistemaPintado:
	var cambia := false
	var nuevas: Array[CapaSistema] = []
	for k in capas.size():
		var id := productos[k] if k < productos.size() else ""
		var c := capas[k].con_producto(id) if capas[k] != null else null
		if c == null:
			return null
		cambia = cambia or c != capas[k]
		nuevas.append(c)
	if not cambia:
		return self
	var copia := duplicate() as SistemaPintado
	copia.capas = nuevas
	copia.espesor_total_objetivo_um = 0.0
	copia.espesor_total_min_um = 0.0
	copia.espesor_total_max_um = 0.0
	return copia


## "Imprimación epoxi 2K → Esmalte monocapa 2K".
func texto_capas() -> String:
	var nombres := PackedStringArray()
	for c: CapaSistema in capas:
		nombres.append(c.nombre_mostrado() if c != null else "?")
	return " → ".join(nombres)


## Lista de problemas de coherencia (vacía si el sistema es correcto).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if nombre.is_empty():
		errores.append("Falta el nombre.")
	if capas.is_empty():
		errores.append("El sistema no tiene capas.")
	for k in capas.size():
		var c := capas[k]
		if c == null:
			errores.append("La capa %d está vacía." % (k + 1))
			continue
		for error in c.validar():
			errores.append("Capa %d (%s): %s" % [k + 1, c.nombre_mostrado(), error])
	if capas.size() > 0:
		var minimo := espesor_total_min()
		var objetivo := espesor_total_objetivo()
		var maximo := espesor_total_max()
		if not (0.0 < minimo and minimo <= objetivo and objetivo <= maximo):
			errores.append("Espesor total: debe cumplirse 0 < mínimo ≤ objetivo ≤ máximo.")
	return errores


func _suma(campo: String) -> float:
	var total := 0.0
	for c: CapaSistema in capas:
		if c != null:
			total += float(c.get(campo))
	return total
