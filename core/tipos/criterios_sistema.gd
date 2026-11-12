class_name CriteriosSistema
extends Resource
## Cómo se evalúa un sistema de pintado completo (todas las capas juntas).
##
## Valores en res://data/evaluacion_sistemas/por_defecto.tres (marcados PENDIENTE VALIDAR
## (Fede)). Cada capa se evalúa con los criterios normales (data/evaluacion/) contra su
## espesor; aquí van los pesos que juntan las notas de las capas con la del conjunto y lo
## que restan los errores de orden y de secado. Cuánto restan de verdad lo decide el nivel de
## dificultad (PerfilDificultad.factor_penalizacion_orden_tiempos: en Fácil 0 = solo avisa).
## Explicación para Fede: docs/evaluacion.md («Sistemas de pintado»).

const ERROR_ORDEN := "orden"
## Se dejó secar menos que el mínimo de la ventana de repintado (entre manos o entre capas).
const ERROR_SECADO_CORTO := "secado_corto"
## Se dejó secar más que el máximo de la ventana de repintado.
const ERROR_SECADO_LARGO := "secado_largo"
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

@export_group("Puntos que restan los errores (en Difícil; × factor del nivel)")
## Aplicar una capa antes que otra que va debajo.
@export var puntos_error_orden: float = 0.0
## Pintar la capa siguiente fuera de la ventana de repintado de la de debajo (antes o después).
@export var puntos_secado_capas: float = 0.0
## Dar otra mano fuera de la ventana (antes del oreo o después del máximo de repintado).
@export var puntos_secado_manos: float = 0.0
## Terminar el sistema sin aplicar alguna capa (además, su nota de capa es 0).
@export var puntos_capa_sin_aplicar: float = 0.0
## Terminar una capa con menos manos de las que pide (el espesor ya lo cuenta: suele ser 0).
@export var puntos_manos_incompletas: float = 0.0

@export_group("Causas de los errores de secado (texto del informe)")
## Qué pasa si se pinta encima antes del mínimo de la ventana.
@export var causa_secado_corto: String = ""
## Qué pasa si se pinta encima después del máximo de la ventana.
@export var causa_secado_largo: String = ""

@export_group("Informes")
## Carpeta de los informes del sistema (dentro, una por alumno, como los de cada capa).
@export var carpeta_informes: String = "user://informes"


## Pesos de la nota del sistema normalizados (suman 1): {"capas", "conjunto"}.
func pesos_normalizados() -> Dictionary:
	var total := peso_capas + peso_conjunto
	if total <= 0.0:
		return {"capas": 0.5, "conjunto": 0.5}
	return {"capas": peso_capas / total, "conjunto": peso_conjunto / total}


## Puntos que resta un error antes de aplicar el factor del nivel. entre: para los de secado,
## VentanaRepintado.ENTRE_MANOS o ENTRE_CAPAS.
func puntos_error(tipo: String, entre: String = "") -> float:
	match tipo:
		ERROR_ORDEN:
			return puntos_error_orden
		ERROR_SECADO_CORTO, ERROR_SECADO_LARGO:
			return puntos_secado_manos if entre == VentanaRepintado.ENTRE_MANOS else puntos_secado_capas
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
	for puntos in [puntos_error_orden, puntos_secado_capas, puntos_secado_manos, puntos_capa_sin_aplicar,
			puntos_manos_incompletas]:
		if puntos < 0.0 or puntos > nota_maxima:
			errores.append("Los puntos de cada error deben estar entre 0 y la nota máxima.")
			break
	if causa_secado_corto.is_empty() or causa_secado_largo.is_empty():
		errores.append("Faltan las causas de los errores de secado (corto y largo).")
	return errores
