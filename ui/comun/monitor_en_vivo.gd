class_name MonitorEnVivo
extends RefCounted
## Indicadores en directo de la técnica del alumno, para las ayudas visuales del
## modo aprendizaje y para el panel del profesor.
##
## Solo sirve para mostrar: la evaluación oficial la hace evaluation/. Se alimenta
## con las señales del EventBus (telemetría, gatillo, pintura aplicada) y compara
## con los rangos de CriteriosEvaluacion (data/evaluacion/).

const OPTIMO := &"optimo"
const ACEPTABLE := &"aceptable"
const FUERA := &"fuera"
const SIN_DATO := &"sin_dato"

## Constante de tiempo del suavizado de las lecturas (s). Solo afecta a la
## lectura en pantalla (evita que los números tiemblen), no a la evaluación.
const SUAVIZADO_S := 0.25
## Segundos de historia que se guardan para la gráfica de distancia.
const VENTANA_GRAFICA_S := 10.0

var criterios: CriteriosEvaluacion = null

var ultima: TelemetriaPistola = null
var distancia_m: float = 0.0
var velocidad_m_s: float = 0.0
var angulo_grados: float = 0.0
var apunta_a_pieza: bool = false
var gatillo_pulsado: bool = false
var tiempo_gatillo_s: float = 0.0
var pintura_emitida_ml: float = 0.0
var pintura_depositada_ml: float = 0.0
var arranques_sobre_pieza: int = 0
var paradas_sobre_pieza: int = 0
## Puntos [tiempo_s, distancia_m] de los últimos VENTANA_GRAFICA_S segundos (solo apuntando a la pieza).
var historia_distancia: Array[Vector2] = []

var _hay_lectura: bool = false


func _init(criterios_evaluacion: CriteriosEvaluacion = null) -> void:
	criterios = criterios_evaluacion


func reiniciar() -> void:
	ultima = null
	distancia_m = 0.0
	velocidad_m_s = 0.0
	angulo_grados = 0.0
	apunta_a_pieza = false
	gatillo_pulsado = false
	tiempo_gatillo_s = 0.0
	pintura_emitida_ml = 0.0
	pintura_depositada_ml = 0.0
	arranques_sobre_pieza = 0
	paradas_sobre_pieza = 0
	historia_distancia.clear()
	_hay_lectura = false


func registrar_telemetria(muestra: TelemetriaPistola) -> void:
	if muestra == null:
		return
	var dt := 0.0
	if ultima != null:
		dt = maxf(0.0, muestra.tiempo_s - ultima.tiempo_s)
	var alfa := 1.0 if not _hay_lectura else 1.0 - exp(-dt / SUAVIZADO_S)
	velocidad_m_s = lerpf(velocidad_m_s, muestra.rapidez_m_s(), alfa)
	apunta_a_pieza = muestra.apunta_a_pieza
	if apunta_a_pieza:
		var alfa_pieza := 1.0 if not _hay_lectura or ultima == null or not ultima.apunta_a_pieza else alfa
		distancia_m = lerpf(distancia_m, muestra.distancia_superficie_m, alfa_pieza)
		angulo_grados = lerpf(angulo_grados, muestra.angulo_normal_grados, alfa_pieza)
		historia_distancia.append(Vector2(muestra.tiempo_s, muestra.distancia_superficie_m))
	while not historia_distancia.is_empty() and muestra.tiempo_s - historia_distancia[0].x > VENTANA_GRAFICA_S:
		historia_distancia.pop_front()
	gatillo_pulsado = muestra.gatillo_pulsado
	if gatillo_pulsado:
		tiempo_gatillo_s += dt
	ultima = muestra
	_hay_lectura = true


## Al apretar o soltar el gatillo: cuenta si se hizo apuntando a la pieza (mala técnica).
func registrar_gatillo(pulsado: bool, muestra: TelemetriaPistola) -> void:
	gatillo_pulsado = pulsado
	if muestra != null and muestra.apunta_a_pieza:
		if pulsado:
			arranques_sobre_pieza += 1
		else:
			paradas_sobre_pieza += 1


func registrar_pintura(emitido_ml: float, depositado_ml: float) -> void:
	pintura_emitida_ml += emitido_ml
	pintura_depositada_ml += depositado_ml


func hay_lectura() -> bool:
	return _hay_lectura


## Fracción de pintura emitida que ha llegado a la pieza (0–1).
func eficiencia() -> float:
	return pintura_depositada_ml / pintura_emitida_ml if pintura_emitida_ml > 0.0 else 0.0


func estado_distancia() -> StringName:
	if not _hay_lectura or not apunta_a_pieza or criterios == null:
		return SIN_DATO
	return clasificar(distancia_m, criterios.distancia_optima_min_m, criterios.distancia_optima_max_m,
		criterios.distancia_aceptable_min_m, criterios.distancia_aceptable_max_m)


## La velocidad solo cuenta mientras sale pintura.
func estado_velocidad() -> StringName:
	if not _hay_lectura or not gatillo_pulsado or criterios == null or criterios.velocidad_correcta_m_s <= 0.0:
		return SIN_DATO
	return clasificar(velocidad_m_s, criterios.velocidad_optima_min_m_s, criterios.velocidad_optima_max_m_s,
		criterios.velocidad_optima_min_m_s, criterios.velocidad_optima_max_m_s)


func estado_angulo() -> StringName:
	if not _hay_lectura or not apunta_a_pieza or criterios == null:
		return SIN_DATO
	return clasificar(angulo_grados, 0.0, criterios.angulo_maximo_grados, 0.0, criterios.angulo_maximo_grados)


## OPTIMO dentro del rango óptimo, ACEPTABLE dentro del aceptable, FUERA si no.
static func clasificar(valor: float, optimo_min: float, optimo_max: float,
		aceptable_min: float, aceptable_max: float) -> StringName:
	if valor >= optimo_min and valor <= optimo_max:
		return OPTIMO
	if valor >= aceptable_min and valor <= aceptable_max:
		return ACEPTABLE
	return FUERA
