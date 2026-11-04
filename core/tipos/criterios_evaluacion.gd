class_name CriteriosEvaluacion
extends Resource
## Rangos de buena técnica, umbrales de defectos y pesos de la nota.
##
## Valores reales en res://data/evaluacion/<id>.tres.

## Identificador único; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre legible.
@export var nombre: String = ""

@export_group("Distancia boquilla–pieza (m)")
@export var distancia_optima_min_m: float = 0.0
@export var distancia_optima_max_m: float = 0.0
@export var distancia_aceptable_min_m: float = 0.0
@export var distancia_aceptable_max_m: float = 0.0

@export_group("Velocidad de pasada (m/s)")
@export var velocidad_optima_min_m_s: float = 0.0
@export var velocidad_optima_max_m_s: float = 0.0

@export_group("Solape entre pasadas (%)")
@export var solape_objetivo_pct: float = 0.0
@export var solape_tolerancia_pct: float = 0.0

@export_group("Ángulo respecto a la normal (grados)")
## Desviación máxima respecto a la perpendicular.
@export var angulo_maximo_grados: float = 0.0

@export_group("Defectos")
## Hay descuelgue si el espesor húmedo supera este factor × el húmedo objetivo.
@export var factor_descuelgue: float = 0.0
## Zona "sin cubrir" si el espesor seco es menor que esta fracción del objetivo.
@export var fraccion_sin_cubrir: float = 0.0

@export_group("Nota")
@export var nota_maxima: float = 0.0
@export var peso_espesor: float = 0.0
@export var peso_uniformidad: float = 0.0
@export var peso_tecnica: float = 0.0
@export var peso_eficiencia: float = 0.0
@export var peso_defectos: float = 0.0


## Pesos de la nota escalados para que sumen 1.
func pesos_normalizados() -> Dictionary:
	var pesos := {
		"espesor": peso_espesor,
		"uniformidad": peso_uniformidad,
		"tecnica": peso_tecnica,
		"eficiencia": peso_eficiencia,
		"defectos": peso_defectos,
	}
	var suma := peso_espesor + peso_uniformidad + peso_tecnica + peso_eficiencia + peso_defectos
	if suma <= 0.0:
		return pesos
	for clave: String in pesos.keys():
		pesos[clave] = float(pesos[clave]) / suma
	return pesos


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if not (0.0 < distancia_aceptable_min_m
			and distancia_aceptable_min_m <= distancia_optima_min_m
			and distancia_optima_min_m <= distancia_optima_max_m
			and distancia_optima_max_m <= distancia_aceptable_max_m):
		errores.append("Distancias: debe cumplirse 0 < aceptable_min ≤ óptima_min ≤ óptima_max ≤ aceptable_max.")
	if not (0.0 < velocidad_optima_min_m_s and velocidad_optima_min_m_s <= velocidad_optima_max_m_s):
		errores.append("Velocidad: debe cumplirse 0 < óptima_min ≤ óptima_max.")
	if solape_objetivo_pct <= 0.0 or solape_objetivo_pct >= 100.0:
		errores.append("El solape objetivo debe estar entre 0 y 100 %.")
	if solape_tolerancia_pct < 0.0:
		errores.append("La tolerancia de solape no puede ser negativa.")
	if angulo_maximo_grados <= 0.0 or angulo_maximo_grados >= 90.0:
		errores.append("El ángulo máximo debe estar entre 0 y 90 grados.")
	if factor_descuelgue <= 1.0:
		errores.append("El factor de descuelgue debe ser mayor que 1.")
	if fraccion_sin_cubrir <= 0.0 or fraccion_sin_cubrir >= 1.0:
		errores.append("La fracción sin cubrir debe estar entre 0 y 1.")
	if nota_maxima <= 0.0:
		errores.append("La nota máxima debe ser mayor que 0.")
	for peso: float in [peso_espesor, peso_uniformidad, peso_tecnica, peso_eficiencia, peso_defectos]:
		if peso < 0.0:
			errores.append("Ningún peso de la nota puede ser negativo.")
			break
	if peso_espesor + peso_uniformidad + peso_tecnica + peso_eficiencia + peso_defectos <= 0.0:
		errores.append("Al menos un peso de la nota debe ser mayor que 0.")
	return errores
