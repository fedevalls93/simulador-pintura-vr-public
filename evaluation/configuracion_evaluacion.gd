class_name ConfiguracionEvaluacion
extends Resource
## Parámetros propios de evaluation/ que no están en CriteriosEvaluacion (core/).
##
## Valores reales en res://data/criterios_evaluacion.tres.
##
## Reparto de responsabilidades:
##   - CriteriosEvaluacion (data/evaluacion/<id>.tres, core/): rangos de buena
##     técnica (distancia, velocidad, ángulo, solape), umbrales de descuelgue y de
##     "sin cubrir", y los 5 pesos principales de la nota.
##   - ConfiguracionEvaluacion (este fichero): pesos por zona de la pieza, pesos
##     dentro de la técnica, penalizaciones de defectos, niveles cualitativos,
##     detección de pasadas y recomendaciones.

const RUTA_POR_DEFECTO := "res://data/criterios_evaluacion.tres"

## Identificador; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
@export var nombre: String = ""

@export_group("Zonas de la pieza")
## Peso de cada zona en la nota (por nombre de zona de la máscara). Una zona
## crítica (bordes) pesa más: sus fallos restan más.
@export var pesos_zonas: Dictionary = {}
## Peso de una zona que no aparece en pesos_zonas.
@export var peso_zona_sin_definir: float = 1.0
## Zonas críticas: si quedan sin cubrir por encima del límite, se aplica el tope de nota.
@export var zonas_criticas: PackedStringArray = PackedStringArray()

@export_group("Uniformidad")
## Coeficiente de variación (desviación / media) al que la uniformidad puntúa 0.
@export var coeficiente_variacion_maximo: float = 0.0

@export_group("Técnica: pesos dentro del apartado")
@export var peso_tecnica_distancia: float = 0.0
@export var peso_tecnica_velocidad: float = 0.0
@export var peso_tecnica_angulo: float = 0.0
@export var peso_tecnica_solape: float = 0.0
@export var peso_tecnica_gatillo: float = 0.0
## Parte de la puntuación de distancia que da el tiempo en rango aceptable pero no óptimo (0–1).
@export var credito_distancia_aceptable: float = 0.0

@export_group("Detección de pasadas")
## Las muestras más separadas que esto en el tiempo se tratan como un hueco (s).
@export var intervalo_maximo_muestra_s: float = 0.0
## Por debajo de esta velocidad no se usa la dirección del movimiento (m/s).
@export var velocidad_minima_direccion_m_s: float = 0.0
## Giro de la dirección del movimiento que separa dos pasadas (grados).
@export var angulo_cambio_pasada_grados: float = 0.0
## Recorrido mínimo sobre la pieza para contar una pasada (m).
@export var longitud_minima_pasada_m: float = 0.0
## Dos pasadas se comparan para el solape si sus direcciones difieren menos de esto (grados).
@export var angulo_maximo_pasadas_paralelas_grados: float = 0.0

@export_group("Defectos")
## Área mínima de una mancha para contarla como defecto (cm²).
@export var area_minima_defecto_cm2: float = 0.0
## Área (en % de la pieza) a la que la severidad por tamaño llega al máximo.
@export var area_severidad_maxima_pct: float = 0.0
## Máximo de defectos que se listan de cada tipo (los más grandes).
@export var maximo_defectos_por_tipo: int = 0
## Cuánto resta de la puntuación de defectos (0–1) un defecto de severidad 1
## en una zona de peso 1. Claves: descuelgue, exceso_espesor, falta_espesor, sin_cubrir.
@export var penalizacion_defectos: Dictionary = {}
## Velocidad por debajo de la cual se considera que la pistola está parada (m/s).
@export var velocidad_parada_m_s: float = 0.0
## Tiempo parado encima de una zona que se señala como causa (s).
@export var tiempo_parada_causa_s: float = 0.0
## Número de pasadas encima de una zona que se señala como solape excesivo.
@export var pasadas_excesivas: int = 0

@export_group("Tope por zona crítica sin cubrir")
@export var aplicar_tope_zona_critica: bool = true
## % de una zona crítica sin cubrir a partir del cual se aplica el tope.
@export var porcentaje_sin_cubrir_zona_critica: float = 0.0
## Nota máxima posible si se aplica el tope.
@export var nota_tope_zona_critica: float = 0.0

@export_group("Niveles (sobre la nota máxima de CriteriosEvaluacion)")
@export var umbral_apto: float = 0.0
@export var umbral_bien: float = 0.0
@export var umbral_excelente: float = 0.0

@export_group("Recomendaciones")
@export var numero_recomendaciones: int = 3
## Puntos de nota que tiene que costar un fallo para recomendar corregirlo.
@export var perdida_minima_recomendacion: float = 0.0

@export_group("Informes")
## Carpeta raíz de los informes; dentro hay una subcarpeta por alumno.
@export var carpeta_informes: String = "user://informes"


static func cargar_por_defecto() -> ConfiguracionEvaluacion:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		push_error("ConfiguracionEvaluacion: no existe '%s'." % RUTA_POR_DEFECTO)
		return null
	return load(RUTA_POR_DEFECTO) as ConfiguracionEvaluacion


## Peso de una zona por su nombre.
func peso_zona(nombre_zona: String) -> float:
	return float(pesos_zonas.get(nombre_zona, peso_zona_sin_definir))


func es_zona_critica(nombre_zona: String) -> bool:
	return zonas_criticas.has(nombre_zona)


## Penalización de un tipo de defecto (0 si no está definido).
func penalizacion(tipo: String) -> float:
	return float(penalizacion_defectos.get(tipo, 0.0))


## Pesos de los sub-apartados de la técnica (sin normalizar).
func pesos_tecnica() -> Dictionary:
	return {
		"distancia": peso_tecnica_distancia,
		"velocidad": peso_tecnica_velocidad,
		"angulo": peso_tecnica_angulo,
		"solape": peso_tecnica_solape,
		"gatillo": peso_tecnica_gatillo,
	}


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	for clave: Variant in pesos_zonas.keys():
		if float(pesos_zonas[clave]) < 0.0:
			errores.append("El peso de la zona '%s' no puede ser negativo." % str(clave))
	if peso_zona_sin_definir < 0.0:
		errores.append("El peso de zona sin definir no puede ser negativo.")
	if coeficiente_variacion_maximo <= 0.0:
		errores.append("El coeficiente de variación máximo debe ser mayor que 0.")
	var suma_tecnica := 0.0
	for peso: float in pesos_tecnica().values():
		if peso < 0.0:
			errores.append("Ningún peso de técnica puede ser negativo.")
		suma_tecnica += peso
	if suma_tecnica <= 0.0:
		errores.append("Al menos un peso de técnica debe ser mayor que 0.")
	if credito_distancia_aceptable < 0.0 or credito_distancia_aceptable > 1.0:
		errores.append("El crédito de distancia aceptable debe estar entre 0 y 1.")
	if intervalo_maximo_muestra_s <= 0.0:
		errores.append("El intervalo máximo entre muestras debe ser mayor que 0.")
	if velocidad_minima_direccion_m_s <= 0.0:
		errores.append("La velocidad mínima de dirección debe ser mayor que 0.")
	if angulo_cambio_pasada_grados <= 0.0 or angulo_cambio_pasada_grados >= 180.0:
		errores.append("El ángulo de cambio de pasada debe estar entre 0 y 180 grados.")
	if longitud_minima_pasada_m <= 0.0:
		errores.append("La longitud mínima de pasada debe ser mayor que 0.")
	if angulo_maximo_pasadas_paralelas_grados <= 0.0 or angulo_maximo_pasadas_paralelas_grados >= 90.0:
		errores.append("El ángulo de pasadas paralelas debe estar entre 0 y 90 grados.")
	if area_minima_defecto_cm2 <= 0.0:
		errores.append("El área mínima de defecto debe ser mayor que 0.")
	if area_severidad_maxima_pct <= 0.0:
		errores.append("El área de severidad máxima debe ser mayor que 0.")
	if maximo_defectos_por_tipo <= 0:
		errores.append("El máximo de defectos por tipo debe ser mayor que 0.")
	for tipo: String in DetectorDefectos.TIPOS:
		if not penalizacion_defectos.has(tipo):
			errores.append("Falta la penalización del defecto '%s'." % tipo)
		elif penalizacion(tipo) < 0.0:
			errores.append("La penalización de '%s' no puede ser negativa." % tipo)
	if velocidad_parada_m_s <= 0.0:
		errores.append("La velocidad de parada debe ser mayor que 0.")
	if tiempo_parada_causa_s <= 0.0:
		errores.append("El tiempo de parada debe ser mayor que 0.")
	if pasadas_excesivas < 2:
		errores.append("Las pasadas excesivas deben ser 2 o más.")
	if porcentaje_sin_cubrir_zona_critica < 0.0 or porcentaje_sin_cubrir_zona_critica > 100.0:
		errores.append("El % sin cubrir de zona crítica debe estar entre 0 y 100.")
	if nota_tope_zona_critica < 0.0:
		errores.append("La nota tope no puede ser negativa.")
	if not (0.0 < umbral_apto and umbral_apto <= umbral_bien and umbral_bien <= umbral_excelente):
		errores.append("Niveles: debe cumplirse 0 < apto ≤ bien ≤ excelente.")
	if numero_recomendaciones <= 0:
		errores.append("El número de recomendaciones debe ser mayor que 0.")
	if perdida_minima_recomendacion < 0.0:
		errores.append("La pérdida mínima de recomendación no puede ser negativa.")
	if carpeta_informes.is_empty():
		errores.append("Falta la carpeta de informes.")
	return errores
