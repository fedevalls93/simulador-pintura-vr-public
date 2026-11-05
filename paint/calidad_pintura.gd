class_name CalidadPintura
extends Resource
## Qué efectos de pintura se calculan en cada plataforma y con qué detalle.
##
## Es la parte de paint/ del preset de calidad: se elige con el mismo id que el
## preset del autoload Calidad (core/, data/calidad/<id>.tres) y está en
## res://data/ajustes_pintura/calidad/<id>.tres. Si no existe uno con ese id, se
## usa el de PC. Los valores físicos no van aquí (están en AjustesPintura): aquí
## solo se decide qué se activa y la resolución de cada cálculo.

const CARPETA := "res://data/ajustes_pintura/calidad"
const ID_POR_DEFECTO := "pc_alta"

@export var id: String = ""
@export var nombre: String = ""

@export_group("Oclusión")
## Mapa de profundidad desde la boquilla: la pintura solo llega a lo que la
## boquilla ve (imprescindible en piezas cóncavas, remaches, nervios…).
@export var oclusion_activada: bool = false
## Lado (celdas) del mapa de profundidad desde la boquilla.
@export var resolucion_oclusion: int = 0

@export_group("Bordes y cantos")
## Acumulación en bordes y rincones y adelgazamiento en aristas vivas. Se calcula
## una vez al empezar la práctica.
@export var efectos_bordes_activados: bool = false

@export_group("Niebla de overspray")
## Niebla de overspray sobre el caballete y lo que hay alrededor (un "decal").
@export var niebla_overspray_activada: bool = false
## Lado (celdas) de la rejilla de la niebla.
@export var resolucion_niebla: int = 0
## Veces por segundo que se actualiza la textura de la niebla.
@export var frecuencia_niebla_hz: float = 0.0

@export_group("Acabado")
## Veces por segundo que se recalcula la textura de acabado (oreo, descuelgues, relieve).
@export var frecuencia_acabado_hz: float = 0.0
## Muestras a lo largo de la vertical para dibujar cada descuelgue (más = más suave, más caro).
@export var muestras_descuelgue: int = 0


static func ruta(id_: String) -> String:
	return "%s/%s.tres" % [CARPETA, id_]


## La de un preset de calidad (p. ej. "pico_standalone"), o la de PC si no hay una con ese id.
static func para_preset(id_preset: String) -> CalidadPintura:
	if not id_preset.is_empty() and ResourceLoader.exists(ruta(id_preset)):
		return load(ruta(id_preset)) as CalidadPintura
	return load(ruta(ID_POR_DEFECTO)) as CalidadPintura


## Lista de problemas de coherencia (vacía si es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if oclusion_activada and (resolucion_oclusion < 8 or resolucion_oclusion > 2048):
		errores.append("La resolución de oclusión debe estar entre 8 y 2048.")
	if niebla_overspray_activada and (resolucion_niebla < 4 or frecuencia_niebla_hz <= 0.0):
		errores.append("Niebla: resolución de al menos 4 y frecuencia mayor que 0.")
	if frecuencia_acabado_hz <= 0.0:
		errores.append("La frecuencia de acabado debe ser mayor que 0.")
	if muestras_descuelgue < 1:
		errores.append("Hace falta al menos una muestra de descuelgue.")
	return errores
