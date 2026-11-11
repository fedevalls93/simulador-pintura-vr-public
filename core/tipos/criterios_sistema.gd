class_name CriteriosSistema
extends Resource
## Cómo se evalúa un sistema de pintado completo (todas las capas juntas) y cómo va el reloj
## de espera entre manos y capas.
##
## Valores en res://data/evaluacion_sistemas/por_defecto.tres (marcados PENDIENTE VALIDAR
## (Fede)). Cada capa se evalúa con los criterios normales (data/evaluacion/) contra su
## espesor; aquí van los pesos que juntan las notas de las capas con la del conjunto y lo
## que restan los errores de orden y de tiempos. Cuánto restan de verdad lo decide el nivel de
## dificultad (PerfilDificultad.factor_penalizacion_orden_tiempos: en Fácil 0 = solo avisa).
## Explicación para Fede: docs/evaluacion.md («Sistemas de pintado»).

const ERROR_ORDEN := "orden"
const ERROR_ESPERA := "espera"
const ERROR_OREO_MANOS := "oreo_manos"
const ERROR_CAPA_SIN_APLICAR := "capa_sin_aplicar"
const ERROR_MANOS_INCOMPLETAS := "manos_incompletas"

@export var id: String = ""

@export_group("Nota del sistema")
@export var nota_maxima: float = 10.0
## Peso de la media de las capas (cada una contra su espesor) y del conjunto (espesor total
## frente al del sistema). Se normalizan: 70 / 30 = 0,7 / 0,3.
@export var peso_capas: float = 0.0
@export var peso_conjunto: float = 0.0
## Dentro del conjunto: superficie con el espesor total en tolerancia y uniformidad.
@export var conjunto_peso_tolerancia: float = 0.0
@export var conjunto_peso_uniformidad: float = 0.0
## La uniformidad del conjunto vale 0 cuando desviación / media llega a esto.
@export var coeficiente_variacion_maximo: float = 0.0
## "Sin cubrir" en el conjunto: espesor total por debajo de esta fracción del objetivo total.
@export var fraccion_sin_cubrir: float = 0.0

@export_group("Puntos que restan los errores de orden y tiempos (en Difícil; × factor del nivel)")
## Aplicar una capa antes que otra que va debajo.
@export var puntos_error_orden: float = 0.0
## Aplicar una capa encima de otra antes de que acabe su espera.
@export var puntos_error_espera: float = 0.0
## Dar otra mano antes de que acabe el oreo entre manos.
@export var puntos_error_oreo_manos: float = 0.0
## Terminar el sistema sin aplicar alguna capa (además, su nota de capa es 0).
@export var puntos_capa_sin_aplicar: float = 0.0
## Terminar una capa con menos manos de las que pide (el espesor ya lo cuenta: suele ser 0).
@export var puntos_manos_incompletas: float = 0.0
## Margen: una espera de al menos (1 − margen) × la exigida se da por buena (0,05 = 5 %).
@export var margen_espera: float = 0.0

@export_group("Reloj de espera")
## Velocidades del reloj que el alumno puede elegir en aprendizaje (× tiempo real). La
## primera debe ser 1 (tiempo real). En examen va siempre a tiempo real.
@export var factores_aceleracion: PackedFloat32Array = PackedFloat32Array([1.0])

@export_group("Informes")
## Carpeta de los informes del sistema (dentro, una por alumno, como los de cada capa).
@export var carpeta_informes: String = "user://informes"


## Pesos de la nota del sistema normalizados (suman 1): {"capas", "conjunto"}.
func pesos_normalizados() -> Dictionary:
	var total := peso_capas + peso_conjunto
	if total <= 0.0:
		return {"capas": 0.5, "conjunto": 0.5}
	return {"capas": peso_capas / total, "conjunto": peso_conjunto / total}


## Puntos que resta un error de este tipo antes de aplicar el factor del nivel.
func puntos_error(tipo: String) -> float:
	match tipo:
		ERROR_ORDEN:
			return puntos_error_orden
		ERROR_ESPERA:
			return puntos_error_espera
		ERROR_OREO_MANOS:
			return puntos_error_oreo_manos
		ERROR_CAPA_SIN_APLICAR:
			return puntos_capa_sin_aplicar
		ERROR_MANOS_INCOMPLETAS:
			return puntos_manos_incompletas
	return 0.0


## Lista de problemas de coherencia (vacía si es correcto).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if nota_maxima <= 0.0:
		errores.append("La nota máxima debe ser mayor que 0.")
	if peso_capas < 0.0 or peso_conjunto < 0.0 or peso_capas + peso_conjunto <= 0.0:
		errores.append("Los pesos de capas y conjunto no pueden ser negativos y deben sumar más de 0.")
	if conjunto_peso_tolerancia < 0.0 or conjunto_peso_uniformidad < 0.0 \
			or conjunto_peso_tolerancia + conjunto_peso_uniformidad <= 0.0:
		errores.append("Los pesos del conjunto no pueden ser negativos y deben sumar más de 0.")
	if coeficiente_variacion_maximo <= 0.0:
		errores.append("El coeficiente de variación máximo debe ser mayor que 0.")
	if fraccion_sin_cubrir <= 0.0 or fraccion_sin_cubrir >= 1.0:
		errores.append("La fracción de «sin cubrir» debe estar entre 0 y 1.")
	for puntos in [puntos_error_orden, puntos_error_espera, puntos_error_oreo_manos, puntos_capa_sin_aplicar,
			puntos_manos_incompletas]:
		if puntos < 0.0 or puntos > nota_maxima:
			errores.append("Los puntos de cada error deben estar entre 0 y la nota máxima.")
			break
	if margen_espera < 0.0 or margen_espera >= 1.0:
		errores.append("El margen de espera debe estar entre 0 y 1.")
	if factores_aceleracion.is_empty() or not is_equal_approx(factores_aceleracion[0], 1.0):
		errores.append("La primera velocidad del reloj debe ser 1 (tiempo real).")
	for factor in factores_aceleracion:
		if factor < 1.0:
			errores.append("Las velocidades del reloj deben ser 1 o más.")
			break
	return errores
