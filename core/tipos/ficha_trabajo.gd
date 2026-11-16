class_name FichaTrabajo
extends Resource
## Un trabajo de taller, tal como se le ofrece al alumno en el paso «¿Qué trabajo vas a hacer?»
## del menú: «Anclaje», «Imprimación epoxi», «Aparejo», «Acabado monocapa (esmalte)», «Bicapa»,
## «Tricapa» o «Sistema aeronáutico completo».
##
## Un trabajo NO lleva valores técnicos de pintura (espesores, manos, tiempos): solo dice cómo se
## llama, en qué grupo va (fondos o acabados), en qué orden sale y A QUÉ APUNTA: un producto suelto
## (data/productos/) o un sistema de capas (data/sistemas/). Los espesores salen siempre del
## producto o del sistema, así que hay un único sitio donde cambiarlos.
##
## El grupo lo da esta ficha, no el campo «tipo» del producto: el aparejo es un fondo aunque su
## ficha de producto diga «acabado».
##
## Valores en res://data/trabajos/<id>.tres. Ver data/trabajos/README.md.

const GRUPO_FONDO := "fondo"
const GRUPO_ACABADO := "acabado"
const GRUPOS := [GRUPO_FONDO, GRUPO_ACABADO]

## Identificador; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre para el menú («Imprimación epoxi», «Bicapa»…).
@export var nombre: String = ""
## GRUPO_FONDO o GRUPO_ACABADO: en qué columna del paso sale.
@export var grupo: String = GRUPO_ACABADO
## Orden dentro de su grupo (de menos a más).
@export var orden: int = 0

## Solo sistemas: de qué capas se compone, en pocas palabras («base de color + barniz»). Sale bajo el
## nombre del trabajo en el menú. Vacío en los productos sueltos.
@export var resumen: String = ""

@export_group("A qué apunta (uno solo de los dos)")
## Producto suelto, una sola capa (id de data/productos/). Vacío si el trabajo es un sistema.
@export var producto_id: String = ""
## Sistema de varias capas (id de data/sistemas/). Vacío si el trabajo es un producto suelto.
@export var sistema_id: String = ""


## true si el trabajo es un sistema de capas; false si es un producto suelto.
func es_sistema() -> bool:
	return not sistema_id.is_empty()


## Ficha del producto al que apunta (null si es un sistema o no existe).
func producto() -> FichaProducto:
	if producto_id.is_empty() or not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, producto_id)):
		return null
	return Fichas.producto(producto_id)


## Ficha del sistema al que apunta (null si es un producto o no existe).
func sistema() -> SistemaPintado:
	if sistema_id.is_empty() or not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_SISTEMAS, sistema_id)):
		return null
	return Fichas.sistema(sistema_id)


## Número de capas: 1 para un producto suelto.
func numero_capas() -> int:
	var ficha := sistema()
	return ficha.numero_capas() if ficha != null else 1


## true si la pieza admite este trabajo: el producto está en sus productos permitidos o, si es un
## sistema, lo están TODAS sus capas (regla aprobada el 16 nov 2026).
func admite(pieza: FichaPieza) -> bool:
	if pieza == null:
		return false
	if not es_sistema():
		return pieza.admite_producto(producto_id)
	var ficha := sistema()
	if ficha == null:
		return false
	for i in ficha.numero_capas():
		if not pieza.admite_producto(ficha.capa(i).producto_id):
			return false
	return true


## true si este es el trabajo que pide la pieza (su producto recomendado, producto_id, suelto).
func es_el_que_pide(pieza: FichaPieza) -> bool:
	return pieza != null and not es_sistema() and producto_id == pieza.producto_id


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if nombre.is_empty():
		errores.append("Falta el nombre.")
	if not GRUPOS.has(grupo):
		errores.append("El grupo debe ser «%s» o «%s»." % [GRUPO_FONDO, GRUPO_ACABADO])
	if producto_id.is_empty() == sistema_id.is_empty():
		errores.append("Tiene que apuntar a un producto o a un sistema (uno solo).")
	elif not es_sistema() and producto() == null:
		errores.append("El producto «%s» no existe en data/productos/." % producto_id)
	elif es_sistema():
		var ficha := sistema()
		if ficha == null:
			errores.append("El sistema «%s» no existe en data/sistemas/." % sistema_id)
		else:
			for error in ficha.validar():
				errores.append("Sistema «%s»: %s" % [sistema_id, error])
	return errores
