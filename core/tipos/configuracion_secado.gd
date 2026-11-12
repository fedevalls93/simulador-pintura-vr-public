class_name ConfiguracionSecado
extends Resource
## «Dejar secar»: los tiempos que el alumno puede elegir para dejar secar la pintura entre
## manos o entre capas (sin esperas reales: el tiempo salta de golpe) y la ayuda que ve según el
## nivel de dificultad.
##
## Valores en res://data/secado/por_defecto.tres (marcados PENDIENTE VALIDAR (Fede)); también
## se cambian con el editor de fichas del profesor.

## Ayuda: la ventana recomendada del producto («deja secar entre 5 h y 48 h»).
const AYUDA_VENTANA := "ventana"
## Ayuda: el alumno puede abrir la hoja técnica del producto (no se le dice qué elegir).
const AYUDA_HOJA_TECNICA := "hoja_tecnica"
## Sin ayuda.
const AYUDA_NINGUNA := "ninguna"
const AYUDAS: PackedStringArray = [AYUDA_VENTANA, AYUDA_HOJA_TECNICA, AYUDA_NINGUNA]

const RUTA := "res://data/secado/por_defecto.tres"

@export var id: String = ""
## Tiempos que se pueden elegir (s), de menor a mayor. En VR se eligen de la lista, sin teclear.
@export var tiempos_s: PackedFloat32Array = PackedFloat32Array()
## Ayuda de cada nivel de dificultad (id de data/dificultad/ -> AYUDA_*). Un nivel que no esté = sin ayuda.
@export var ayuda_por_dificultad: Dictionary = {}
## Ayuda en examen, sea cual sea el nivel.
@export var ayuda_examen: String = AYUDA_NINGUNA


static func por_defecto() -> ConfiguracionSecado:
	if not ResourceLoader.exists(RUTA):
		return ConfiguracionSecado.new()
	return Fichas.ficha(Fichas.CARPETA_SECADO, "por_defecto") as ConfiguracionSecado


## La ayuda que toca: en examen, ayuda_examen; si no, la del nivel.
func ayuda(dificultad_id: String, examen: bool) -> String:
	if examen:
		return ayuda_examen
	return str(ayuda_por_dificultad.get(dificultad_id, AYUDA_NINGUNA))


## «Fácil: ventana recomendada» (para el profesor).
static func nombre_ayuda(ayuda_: String) -> String:
	match ayuda_:
		AYUDA_VENTANA:
			return "ventana recomendada"
		AYUDA_HOJA_TECNICA:
			return "hoja técnica"
	return "sin ayuda"


## Lista de problemas de coherencia (vacía si es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	errores.append_array(validar_tiempos(tiempos_s))
	for nivel: Variant in ayuda_por_dificultad:
		if not AYUDAS.has(str(ayuda_por_dificultad[nivel])):
			errores.append("La ayuda del nivel «%s» debe ser «ventana», «hoja_tecnica» o «ninguna»." % nivel)
	if not AYUDAS.has(ayuda_examen):
		errores.append("La ayuda de examen debe ser «ventana», «hoja_tecnica» o «ninguna».")
	return errores


## Problemas de una lista de tiempos: vacía, valores no positivos, desordenados o repetidos.
static func validar_tiempos(tiempos: PackedFloat32Array) -> PackedStringArray:
	var errores := PackedStringArray()
	if tiempos.is_empty():
		errores.append("La lista de tiempos de secado no puede estar vacía.")
	for k in tiempos.size():
		if tiempos[k] <= 0.0:
			errores.append("Los tiempos de secado deben ser mayores que 0.")
			break
		if k > 0 and tiempos[k] <= tiempos[k - 1]:
			errores.append("Los tiempos de secado deben ir de menor a mayor y sin repetir.")
			break
	return errores
