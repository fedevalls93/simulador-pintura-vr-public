class_name CapaSistema
extends Resource
## Una capa de un sistema de pintado (SistemaPintado): qué producto, cuántas manos y qué
## espesor seco se le pide. Cuánto hay que dejar secar entre manos y antes de pintar encima es
## del producto (su ventana de repintado, data/productos/; ver VentanaRepintado).
##
## Valores en res://data/sistemas/<id>.tres (sub-recursos), marcados PENDIENTE VALIDAR (Fede).
## Los valores de partida salen de la ficha del producto (data/productos/): la capa puede
## pedir otro espesor u otros tiempos que el producto suelto (p. ej. un barniz más fino en
## un tricapa). producto_efectivo() da una copia de la ficha del producto con el espesor y las
## manos de la capa: la usa toda la práctica (velocidad correcta, pintura, nota) sin tocar data/.

## Nombre para el alumno (vacío = el del producto), p. ej. «Capa intermedia (perlada)».
@export var nombre: String = ""
## Producto de la capa (id de data/productos/).
@export var producto_id: String = ""
## Manos con las que se llega al espesor de la capa.
@export var manos: int = 1
## Espesor seco objetivo de la capa y su tolerancia (µm).
@export var espesor_seco_objetivo_um: float = 0.0
@export var espesor_seco_min_um: float = 0.0
@export var espesor_seco_max_um: float = 0.0
## Peso de esta capa en la nota de las capas (1 = como las demás).
@export var peso: float = 1.0

## Por qué esta capa va antes que las de encima (texto para el informe). Sale si el alumno
## aplica una capa posterior sin haber aplicado esta, p. ej. «el barniz protege la base: sin
## base debajo no hay color que proteger».
@export_multiline var motivo_orden: String = ""


## Ficha del producto de data/ (null si no existe).
func producto_base() -> FichaProducto:
	if producto_id.is_empty() or not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, producto_id)):
		return null
	return Fichas.producto(producto_id)


## Copia de la ficha del producto con los valores de esta capa: espesor y tolerancia y manos.
## La capa fina no se usa en los sistemas (cada capa se da con manos normales).
## null si el producto no existe.
func producto_efectivo() -> FichaProducto:
	var base := producto_base()
	if base == null:
		return null
	var copia := base.duplicate() as FichaProducto
	copia.espesor_seco_objetivo_um = espesor_seco_objetivo_um
	copia.espesor_seco_min_um = espesor_seco_min_um
	copia.espesor_seco_max_um = espesor_seco_max_um
	copia.manos_recomendadas = manos
	copia.capa_fina_objetivo_um = 0.0
	copia.capa_fina_min_um = 0.0
	copia.capa_fina_max_um = 0.0
	return copia


## Nombre para el alumno: el de la capa o, si no tiene, el del producto.
func nombre_mostrado() -> String:
	if not nombre.is_empty():
		return nombre
	var base := producto_base()
	return base.nombre if base != null else producto_id


## Lista de problemas de coherencia (vacía si la capa es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if producto_id.is_empty():
		errores.append("Falta el producto de la capa.")
	elif producto_base() == null:
		errores.append("El producto «%s» no existe en data/productos/." % producto_id)
	if manos < 1:
		errores.append("Las manos deben ser 1 o más.")
	if espesor_seco_min_um <= 0.0:
		errores.append("El espesor seco mínimo debe ser mayor que 0 µm.")
	if not (espesor_seco_min_um <= espesor_seco_objetivo_um and espesor_seco_objetivo_um <= espesor_seco_max_um):
		errores.append("Debe cumplirse mínimo ≤ objetivo ≤ máximo de espesor seco.")
	if peso < 0.0:
		errores.append("El peso de la capa no puede ser negativo.")
	return errores
