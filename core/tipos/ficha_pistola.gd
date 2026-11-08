class_name FichaPistola
extends Resource
## Ficha técnica de una pistola aerográfica.
##
## Define el abanico de pulverización (cono elíptico con reparto gaussiano)
## que usa paint/. Valores reales en res://data/pistolas/<id>.tres.

## Identificador único; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre legible para menús e informes.
@export var nombre: String = ""
## Descripción del tipo (p. ej. "HVLP de gravedad").
@export var tipo: String = ""
## Diámetro de la boquilla (mm).
@export var diametro_boquilla_mm: float = 0.0
## Caudal de pintura con el gatillo a fondo (ml/min).
@export var caudal_maximo_ml_min: float = 0.0
## Distancia a la que se mide la anchura del abanico (m).
@export var distancia_referencia_m: float = 0.0
## Anchura del abanico (eje mayor de la elipse) a la distancia de referencia (m).
@export var anchura_abanico_m: float = 0.0
## Alto / ancho de la elipse del abanico (0–1].
@export var relacion_aspecto_abanico: float = 0.0
## Desviación típica de la gaussiana como fracción del semieje del abanico.
@export var sigma_relativa_abanico: float = 0.0
## Fracción de la pintura emitida que llega a la pieza en condiciones ideales (0–1).
@export_range(0.0, 1.0) var eficiencia_transferencia_base: float = 0.0

@export_group("Boquillas")
## Boquillas que se pueden montar (mm). La de diametro_boquilla_mm es la de serie.
## Vacío = solo la de serie.
@export var boquillas_disponibles_mm: PackedFloat32Array = PackedFloat32Array()
## Caudal con otra boquilla = caudal_maximo × (boquilla / la de serie) ^ exponente.
## 2 = el caudal crece con la sección de la boquilla.
@export var exponente_caudal_boquilla: float = 2.0


## Boquillas que se pueden montar (mm), de menor a mayor; al menos la de serie.
func boquillas() -> PackedFloat32Array:
	var lista := boquillas_disponibles_mm.duplicate()
	var tiene_serie := false
	for d in lista:
		tiene_serie = tiene_serie or absf(d - diametro_boquilla_mm) < 0.05
	if not tiene_serie:
		lista.append(diametro_boquilla_mm)
	lista.sort()
	return lista


## Cuánto multiplica el caudal una boquilla (mm) respecto a la de serie.
func factor_caudal_boquilla(diametro_mm: float) -> float:
	if diametro_boquilla_mm <= 0.0 or diametro_mm <= 0.0:
		return 1.0
	return pow(diametro_mm / diametro_boquilla_mm, exponente_caudal_boquilla)


## Anchura del abanico a una distancia dada, suponiendo cono de lados rectos (m).
func anchura_abanico_a(distancia_m: float) -> float:
	if distancia_referencia_m <= 0.0:
		return 0.0
	return anchura_abanico_m * distancia_m / distancia_referencia_m


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if nombre.is_empty():
		errores.append("Falta el nombre.")
	if diametro_boquilla_mm <= 0.0:
		errores.append("El diámetro de boquilla debe ser mayor que 0.")
	if caudal_maximo_ml_min <= 0.0:
		errores.append("El caudal máximo debe ser mayor que 0.")
	if distancia_referencia_m <= 0.0:
		errores.append("La distancia de referencia debe ser mayor que 0.")
	if anchura_abanico_m <= 0.0:
		errores.append("La anchura del abanico debe ser mayor que 0.")
	if relacion_aspecto_abanico <= 0.0 or relacion_aspecto_abanico > 1.0:
		errores.append("La relación de aspecto del abanico debe estar en (0, 1].")
	if sigma_relativa_abanico <= 0.0:
		errores.append("La sigma relativa del abanico debe ser mayor que 0.")
	if eficiencia_transferencia_base <= 0.0 or eficiencia_transferencia_base > 1.0:
		errores.append("La eficiencia de transferencia base debe estar en (0, 1].")
	for d in boquillas_disponibles_mm:
		if d <= 0.0:
			errores.append("Las boquillas disponibles deben ser mayores que 0 mm.")
			break
	if exponente_caudal_boquilla < 0.0:
		errores.append("El exponente de caudal de la boquilla no puede ser negativo.")
	return errores
