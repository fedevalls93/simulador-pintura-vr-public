class_name FichaProducto
extends Resource
## Ficha técnica de un producto de pintura (imprimación, acabado…).
##
## Aquí solo se define la forma de los datos. Los valores reales viven en
## res://data/productos/<id>.tres y se cargan con Fichas.producto(id).

## Identificador único; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre legible para menús e informes.
@export var nombre: String = ""
## Tipo de capa.
@export_enum("imprimacion", "acabado") var tipo: String = "imprimacion"
## Color de la película (para el render).
@export var color: Color = Color.WHITE
## Sólidos en volumen (%): parte de la película húmeda que queda al secar.
@export_range(0.0, 100.0, 0.1, "suffix:%") var solidos_volumen_pct: float = 0.0
## Espesor de película seca objetivo (µm).
@export var espesor_seco_objetivo_um: float = 0.0
## Tolerancia: espesor seco mínimo aceptable (µm).
@export var espesor_seco_min_um: float = 0.0
## Tolerancia: espesor seco máximo aceptable (µm).
@export var espesor_seco_max_um: float = 0.0


## Convierte espesor seco a húmedo (µm) según los sólidos en volumen.
func seco_a_humedo_um(seco_um: float) -> float:
	if solidos_volumen_pct <= 0.0:
		return 0.0
	return seco_um * 100.0 / solidos_volumen_pct


## Convierte espesor húmedo a seco (µm) según los sólidos en volumen.
func humedo_a_seco_um(humedo_um: float) -> float:
	return humedo_um * solidos_volumen_pct / 100.0


## Espesor húmedo objetivo (µm).
func espesor_humedo_objetivo_um() -> float:
	return seco_a_humedo_um(espesor_seco_objetivo_um)


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if nombre.is_empty():
		errores.append("Falta el nombre.")
	if solidos_volumen_pct <= 0.0 or solidos_volumen_pct > 100.0:
		errores.append("Los sólidos en volumen deben estar entre 0 y 100 %.")
	if espesor_seco_min_um <= 0.0:
		errores.append("El espesor seco mínimo debe ser mayor que 0.")
	if not (espesor_seco_min_um <= espesor_seco_objetivo_um and espesor_seco_objetivo_um <= espesor_seco_max_um):
		errores.append("Debe cumplirse mínimo ≤ objetivo ≤ máximo de espesor seco.")
	return errores
