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

@export_group("Generación procedural")
## Medidas y opciones del generador de pieces/ (metros, número de remaches…).
## Cada generador documenta sus claves en pieces/README.md. Con esto se pueden
## crear variantes de una pieza solo con una ficha nueva, sin tocar código.
@export var parametros_generador: Dictionary = {}

@export_group("Montaje en el caballete")
## Altura (m) del centro de la pieza sobre el suelo al elegirla.
## 0 = la altura por defecto de la configuración de sesión (data/sesion/).
@export var altura_trabajo_m: float = 0.0
## Cuánto se corre la pieza (con su soporte) a lo largo de su largo, respecto al centro del puesto (m): + hacia la
## derecha del alumno (la pared de los menús), − hacia la izquierda (la del puesto de preparación). 0 = centrada.
@export var desplazamiento_lateral_m: float = 0.0

@export_group("Productos")
## Productos (ids de data/productos/) que el alumno puede elegir para esta pieza.
## Vacío = cualquiera. El recomendado es producto_id.
@export var productos_permitidos: PackedStringArray = PackedStringArray()

@export_group("Zonas de evaluación")
## Zonas que se evalúan por separado (bordes, remaches…). Ver ZonaEvaluacion.
@export var zonas: Array[ZonaEvaluacion] = []


## Espesor seco objetivo efectivo (µm): el de la pieza o, si no hay, el del producto.
func objetivo_seco_um(producto: FichaProducto) -> float:
	return espesor_seco_objetivo_um if espesor_seco_objetivo_um > 0.0 else producto.espesor_seco_objetivo_um


## Mínimo seco efectivo (µm).
func minimo_seco_um(producto: FichaProducto) -> float:
	return espesor_seco_min_um if espesor_seco_min_um > 0.0 else producto.espesor_seco_min_um


## Máximo seco efectivo (µm).
func maximo_seco_um(producto: FichaProducto) -> float:
	return espesor_seco_max_um if espesor_seco_max_um > 0.0 else producto.espesor_seco_max_um


## true si el alumno puede pintar esta pieza con ese producto.
func admite_producto(id_producto: String) -> bool:
	return productos_permitidos.is_empty() or productos_permitidos.has(id_producto)


## Zonas marcadas como críticas.
func zonas_criticas() -> Array[ZonaEvaluacion]:
	var lista: Array[ZonaEvaluacion] = []
	for zona: ZonaEvaluacion in zonas:
		if zona != null and zona.critica:
			lista.append(zona)
	return lista


## Zonas que contienen un punto UV (p. ej. la posición de un defecto).
func zonas_en_uv(uv: Vector2) -> Array[ZonaEvaluacion]:
	var lista: Array[ZonaEvaluacion] = []
	for zona: ZonaEvaluacion in zonas:
		if zona != null and zona.contiene_uv(uv):
			lista.append(zona)
	return lista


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
	if altura_trabajo_m < 0.0:
		errores.append("La altura de trabajo no puede ser negativa.")
	if not productos_permitidos.is_empty() and not productos_permitidos.has(producto_id):
		errores.append("productos_permitidos debe incluir el producto recomendado (producto_id).")
	var ids_zonas := PackedStringArray()
	for zona: ZonaEvaluacion in zonas:
		if zona == null:
			errores.append("Hay una zona vacía en la lista de zonas.")
			continue
		errores.append_array(zona.validar())
		if ids_zonas.has(zona.id):
			errores.append("Zona repetida: '%s'." % zona.id)
		ids_zonas.append(zona.id)
	return errores
