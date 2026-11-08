class_name PaletaColores
extends Resource
## Colores que el alumno puede elegir en el menú de mano, solo entre piezas (nunca a
## mitad de capa). Valores en res://data/colores/por_defecto.tres.
## El color no cambia nada de la pintura salvo cómo se ve: espesor, defectos y nota
## salen del mapa de espesor.

const RUTA_POR_DEFECTO := "res://data/colores/por_defecto.tres"

@export var id: String = ""
## Nombre de cada color (para el menú y el informe).
@export var nombres: PackedStringArray = PackedStringArray()
@export var colores: PackedColorArray = PackedColorArray()
## Para qué productos vale cada color: "imprimacion", "acabado" o "" (todos).
@export var tipos: PackedStringArray = PackedStringArray()


static func por_defecto() -> PaletaColores:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		return PaletaColores.new()
	return load(RUTA_POR_DEFECTO) as PaletaColores


func cantidad() -> int:
	return mini(nombres.size(), colores.size())


## true si el color k se puede usar con este producto.
func vale_para(k: int, producto: FichaProducto) -> bool:
	if k < 0 or k >= cantidad():
		return false
	var tipo := tipos[k] if k < tipos.size() else ""
	return tipo.is_empty() or producto == null or tipo == producto.tipo


## Índices de los colores que valen para el producto, en orden.
func indices_para(producto: FichaProducto) -> PackedInt32Array:
	var lista := PackedInt32Array()
	for k in cantidad():
		if vale_para(k, producto):
			lista.append(k)
	return lista


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if nombres.size() != colores.size():
		errores.append("Hay %d nombres y %d colores." % [nombres.size(), colores.size()])
	if not tipos.is_empty() and tipos.size() != colores.size():
		errores.append("tipos debe tener un valor por color (o estar vacío).")
	for t in tipos:
		if not t.is_empty() and t != "imprimacion" and t != "acabado":
			errores.append("Tipo '%s' desconocido (imprimacion, acabado o vacío)." % t)
	return errores
