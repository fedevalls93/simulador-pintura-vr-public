class_name FichaPieza
extends Resource
## Ficha de una pieza que se puede pintar y de lo que se le exige.
##
## Valores reales en res://data/piezas/<id>.tres.

## Identificador único; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre legible para menús e informes.
@export var nombre: String = ""
## Descripción para el alumno.
@export_multiline var descripcion: String = ""
## Cómo se construye la geometría: con un generador de pieces/ o desde un .glb.
@export_enum("procedural", "modelo") var origen: String = "procedural"
## Nombre del generador procedural de pieces/ (si origen == "procedural").
@export var generador: String = ""
## Ruta al modelo, p. ej. "res://assets/piezas/flap.glb" (si origen == "modelo").
@export_file("*.glb", "*.tscn") var ruta_modelo: String = ""
## Medidas de la caja que envuelve la pieza (m).
@export var dimensiones_m: Vector3 = Vector3.ZERO
## Lado (texels) del mapa de espesor en espacio UV.
@export var resolucion_mapa_espesor: int = 0
## Producto que se debe aplicar (id de data/productos/).
@export var producto_id: String = ""
## Criterios de evaluación que se aplican (id de data/evaluacion/).
@export var criterios_evaluacion_id: String = ""
## Espesor seco exigido en esta pieza (µm). 0 = usar el de la ficha del producto.
@export var espesor_seco_objetivo_um: float = 0.0
## Mínimo seco exigido (µm). 0 = usar el de la ficha del producto.
@export var espesor_seco_min_um: float = 0.0
## Máximo seco exigido (µm). 0 = usar el de la ficha del producto.
@export var espesor_seco_max_um: float = 0.0


## Espesor seco objetivo efectivo (µm): el de la pieza o, si no hay, el del producto.
func objetivo_seco_um(producto: FichaProducto) -> float:
	return espesor_seco_objetivo_um if espesor_seco_objetivo_um > 0.0 else producto.espesor_seco_objetivo_um


## Mínimo seco efectivo (µm).
func minimo_seco_um(producto: FichaProducto) -> float:
	return espesor_seco_min_um if espesor_seco_min_um > 0.0 else producto.espesor_seco_min_um


## Máximo seco efectivo (µm).
func maximo_seco_um(producto: FichaProducto) -> float:
	return espesor_seco_max_um if espesor_seco_max_um > 0.0 else producto.espesor_seco_max_um


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if nombre.is_empty():
		errores.append("Falta el nombre.")
	if origen == "procedural" and generador.is_empty():
		errores.append("Una pieza procedural necesita el nombre de su generador.")
	if origen == "modelo" and ruta_modelo.is_empty():
		errores.append("Una pieza de modelo necesita ruta_modelo.")
	if dimensiones_m.x <= 0.0 or dimensiones_m.y <= 0.0 or dimensiones_m.z <= 0.0:
		errores.append("Las dimensiones deben ser mayores que 0.")
	if resolucion_mapa_espesor <= 0:
		errores.append("La resolución del mapa de espesor debe ser mayor que 0.")
	if producto_id.is_empty():
		errores.append("Falta producto_id.")
	if criterios_evaluacion_id.is_empty():
		errores.append("Falta criterios_evaluacion_id.")
	return errores
