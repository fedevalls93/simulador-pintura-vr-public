class_name ParametrosAhorro
extends Resource
## Lo que costaría hacer de verdad, en la cabina real, la práctica que se acaba de hacer
## en el simulador: para el resumen de ahorro de resultados y del informe.
## Valores en res://data/ahorro/por_defecto.tres (marcados PENDIENTE VALIDAR (Fede)).
## El precio y los COV de cada pintura están en su ficha (data/productos/).
## Lo calcula evaluation/resumen_ahorro.gd.

const RUTA_POR_DEFECTO := "res://data/ahorro/por_defecto.tres"

@export_group("Tiempo de la práctica real")
## Preparar la pintura y la pieza (mezclar, colar, ajustar viscosidad, enmascarar) (min).
@export var minutos_preparacion: float = 0.0
## Limpiar la pistola y recoger al terminar (min).
@export var minutos_limpieza: float = 0.0

@export_group("Pintura")
## Lo mínimo que se prepara para una práctica real aunque se gaste menos (ml de mezcla).
## Lo que sobra se tira.
@export var volumen_minimo_mezcla_ml: float = 0.0

@export_group("Limpieza")
## Disolvente para limpiar la pistola tras cada práctica (ml).
@export var disolvente_limpieza_ml: float = 0.0
@export var precio_disolvente_eur_litro: float = 0.0
## Compuestos orgánicos volátiles del disolvente (g/l).
@export var cov_disolvente_g_l: float = 0.0

@export_group("Otros")
## Pieza, papel de enmascarar, filtros, guantes y mono desechable por práctica (€).
@export var consumibles_eur: float = 0.0


static func por_defecto() -> ParametrosAhorro:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		return ParametrosAhorro.new()
	return load(RUTA_POR_DEFECTO) as ParametrosAhorro


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	for par: Array in [[minutos_preparacion, "minutos de preparación"], [minutos_limpieza, "minutos de limpieza"],
			[volumen_minimo_mezcla_ml, "volumen mínimo de mezcla"], [disolvente_limpieza_ml, "disolvente de limpieza"],
			[precio_disolvente_eur_litro, "precio del disolvente"], [cov_disolvente_g_l, "COV del disolvente"],
			[consumibles_eur, "consumibles"]]:
		if float(par[0]) < 0.0:
			errores.append("El valor de %s no puede ser negativo." % par[1])
	return errores
