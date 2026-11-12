class_name FlujoFeria
extends RefCounted
## Las fases del modo feria y cuándo se pasa de una a otra, sin nodos ni escenas:
##
##   ESPERA ──gatillo──> MANO ──elige mano──> TUTORIAL ──pasos / saltar / tiempo──> RETO
##      ^                                                                              │
##      │                                                              90 s o «terminar»
##      │                                                                              v
##      └──────── «Siguiente persona» / se quita las gafas / inactividad ── RESULTADO <── EVALUANDO
##
## Quien monta la escena (feria/controlador_feria.gd) le pasa el tiempo (avanzar), lo que
## pasa en la pistola (registrar_lectura), si hay una práctica a punto (practica_corriendo),
## las gafas (gafas_cambiado) y la nota cuando llega (resultado_listo), y reacciona a
## fase_cambiada. Todos los tiempos y textos salen de ConfiguracionFeria (data/feria/).
## Se prueba en headless (tests/feria/test_flujo_feria.gd).

## Ha cambiado la fase (también al volver a ESPERA estando ya en ESPERA si se fuerza).
signal fase_cambiada(fase: StringName)
## Se ha dado un paso del tutorial (indice = el nuevo).
signal paso_cambiado(indice: int)
## Se acabó el tiempo del reto (o el visitante ha dicho que ha terminado): hay que terminar la
## práctica para que se evalúe.
signal fin_de_reto_pedido
## La nota supera la mejor del día (y el umbral de celebración).
signal celebracion_pedida(nota: int)

const ESPERA := &"espera"
const MANO := &"mano"
const TUTORIAL := &"tutorial"
const RETO := &"reto"
const EVALUANDO := &"evaluando"
const RESULTADO := &"resultado"

var config: ConfiguracionFeria = null
var estado: EstadoFeria = null
var fase: StringName = ESPERA
## Mano con la que pinta el visitante (&"izquierda" o &"derecha"); vacía hasta que la elige.
var mano: StringName = &""
var paso: int = 0
var tiempo_fase_s: float = 0.0
var tiempo_tutorial_s: float = 0.0
var tiempo_reto_s: float = 0.0
## Hay una práctica en marcha y se puede pintar (ni cuenta atrás ni pausa): solo entonces corren el
## tutorial y el reto.
var practica_corriendo: bool = false
## Nota final (0-100) y si supera la mejor del día y el umbral de celebración.
var nota: int = 0
var celebrar: bool = false
var consejos: PackedStringArray = PackedStringArray()
var gafas_puestas: bool = true
## Segundos (reloj de pared) del momento actual. Se mide con el reloj de pared y no con delta
## porque, al quitarse las gafas, la app de las Pico puede quedarse dormida y no recibir frames.
var reloj: Callable = func() -> float: return Time.get_unix_time_from_system()

## Por qué se volvió a la espera la última vez (para los registros y los tests).
var motivo_reinicio: StringName = &""

var _gafas_fuera_desde_s: float = -1.0
var _tiempo_paso_s: float = 0.0
var _condicion_s: float = 0.0
var _lectura: Dictionary = {}


func _init(configuracion: ConfiguracionFeria, estado_feria: EstadoFeria) -> void:
	config = configuracion
	estado = estado_feria


# --- Entradas -------------------------------------------------------------------------

## Gatillo (o clic en la pantalla grande de espera). Solo vale en ESPERA.
func disparar() -> bool:
	if fase != ESPERA:
		return false
	_poner_fase(MANO)
	return true


## Mano con la que pinta (&"izquierda" o &"derecha"). Solo vale en MANO.
func elegir_mano(nueva: StringName) -> bool:
	if fase != MANO or (nueva != &"izquierda" and nueva != &"derecha"):
		return false
	mano = nueva
	if config.tutorial_activo and not config.pasos_tutorial.is_empty():
		paso = 0
		tiempo_tutorial_s = 0.0
		_tiempo_paso_s = 0.0
		_condicion_s = 0.0
		_poner_fase(TUTORIAL)
		paso_cambiado.emit(0)
	else:
		_empezar_reto()
	return true


func saltar_tutorial() -> bool:
	if fase != TUTORIAL:
		return false
	_empezar_reto()
	return true


## El visitante dice que ha terminado antes de tiempo.
func terminar_reto() -> bool:
	if fase != RETO:
		return false
	_poner_fase(EVALUANDO)
	fin_de_reto_pedido.emit()
	return true


## La nota de la práctica (la evaluación de siempre). Vale en EVALUANDO (o en RETO, si la
## práctica acabó por otro lado).
func resultado_listo(nota_obtenida: float, nota_maxima: float, lista_consejos: PackedStringArray) -> bool:
	if fase != EVALUANDO and fase != RETO:
		return false
	nota = clampi(roundi(nota_obtenida / nota_maxima * 100.0), 0, 100) if nota_maxima > 0.0 else 0
	consejos = lista_consejos
	var supera := estado.registrar_nota(nota)
	celebrar = supera and nota >= config.nota_minima_celebracion
	_poner_fase(RESULTADO)
	if celebrar:
		celebracion_pedida.emit(nota)
	return true


## «Siguiente persona»: todo como al principio.
func siguiente_persona() -> bool:
	if fase != RESULTADO:
		return false
	reiniciar(&"siguiente")
	return true


## Vuelve a la pantalla de espera desde cualquier fase (motivo: &"siguiente", &"gafas",
## &"inactividad", &"resultado", &"emergencia"…).
func reiniciar(motivo: StringName = &"") -> void:
	var ya_en_espera := fase == ESPERA
	mano = &""
	paso = 0
	tiempo_tutorial_s = 0.0
	tiempo_reto_s = 0.0
	nota = 0
	celebrar = false
	consejos = PackedStringArray()
	practica_corriendo = false
	_gafas_fuera_desde_s = -1.0
	_tiempo_paso_s = 0.0
	_condicion_s = 0.0
	_lectura = {}
	motivo_reinicio = motivo
	if ya_en_espera:
		tiempo_fase_s = 0.0
		fase_cambiada.emit(ESPERA)
	else:
		_poner_fase(ESPERA)


## Las gafas se han puesto o quitado.
func gafas_cambiado(puestas: bool) -> void:
	if puestas == gafas_puestas:
		return
	gafas_puestas = puestas
	if not puestas:
		_gafas_fuera_desde_s = float(reloj.call())
		return
	var desde := _gafas_fuera_desde_s
	_gafas_fuera_desde_s = -1.0
	if desde >= 0.0 and fase != ESPERA and float(reloj.call()) - desde >= config.segundos_gafas_quitadas:
		reiniciar(&"gafas")


## Lo que pasa en la pistola ahora (lo mismo que los indicadores en directo): apunta a la pieza,
## gatillo apretado y estado (MonitorEnVivo) de la distancia y de la velocidad.
func registrar_lectura(apunta: bool, gatillo: bool, estado_distancia: StringName, estado_velocidad: StringName) -> void:
	_lectura = {"apunta": apunta, "gatillo": gatillo, "distancia": estado_distancia, "velocidad": estado_velocidad}


## Avanza el tiempo (lo llama el controlador en cada frame).
func avanzar(delta: float) -> void:
	tiempo_fase_s += delta
	if not gafas_puestas and _gafas_fuera_desde_s >= 0.0 and fase != ESPERA \
			and float(reloj.call()) - _gafas_fuera_desde_s >= config.segundos_gafas_quitadas:
		reiniciar(&"gafas")
		return
	match fase:
		MANO:
			if tiempo_fase_s >= config.segundos_inactividad_mano:
				reiniciar(&"inactividad")
		TUTORIAL:
			if practica_corriendo:
				_avanzar_tutorial(delta)
		RETO:
			if practica_corriendo:
				tiempo_reto_s += delta
				if tiempo_reto_s >= config.segundos_reto:
					terminar_reto()
		RESULTADO:
			if config.segundos_resultado_max > 0.0 and tiempo_fase_s >= config.segundos_resultado_max:
				reiniciar(&"resultado")


# --- Consultas ------------------------------------------------------------------------

## Segundos que quedan del reto (con el tiempo que lleva pintando).
func segundos_reto_restantes() -> float:
	return maxf(0.0, config.segundos_reto - tiempo_reto_s)


func segundos_tutorial_restantes() -> float:
	return maxf(0.0, config.segundos_tutorial - tiempo_tutorial_s)


func paso_actual() -> PasoFeria:
	if fase != TUTORIAL or paso < 0 or paso >= config.pasos_tutorial.size():
		return null
	return config.pasos_tutorial[paso]


## Fracción (0-1) del paso actual que ya se cumple (para una barra).
func progreso_paso() -> float:
	var p := paso_actual()
	if p == null:
		return 0.0
	if p.segundos_condicion <= 0.0:
		return 1.0 if _condicion_s > 0.0 else 0.0
	return clampf(_condicion_s / p.segundos_condicion, 0.0, 1.0)


## true si, con esta lectura, se cumple la condición de un paso.
static func cumple(condicion: StringName, lectura: Dictionary) -> bool:
	var apunta := bool(lectura.get("apunta", false))
	match condicion:
		PasoFeria.CONDICION_APUNTAR:
			return apunta
		PasoFeria.CONDICION_DISTANCIA:
			return apunta and lectura.get("distancia", &"") == MonitorEnVivo.OPTIMO
		PasoFeria.CONDICION_GATILLO:
			return apunta and bool(lectura.get("gatillo", false))
		PasoFeria.CONDICION_VELOCIDAD:
			return apunta and bool(lectura.get("gatillo", false)) and lectura.get("velocidad", &"") == MonitorEnVivo.OPTIMO
	return false


# --- Interno --------------------------------------------------------------------------

func _poner_fase(nueva: StringName) -> void:
	fase = nueva
	tiempo_fase_s = 0.0
	fase_cambiada.emit(nueva)


func _empezar_reto() -> void:
	tiempo_reto_s = 0.0
	estado.registrar_visitante()
	_poner_fase(RETO)


func _avanzar_tutorial(delta: float) -> void:
	tiempo_tutorial_s += delta
	if tiempo_tutorial_s >= config.segundos_tutorial:
		_empezar_reto()
		return
	var actual := paso_actual()
	if actual == null:
		_empezar_reto()
		return
	_tiempo_paso_s += delta
	if cumple(actual.condicion, _lectura):
		_condicion_s += delta
	else:
		_condicion_s = 0.0
	if (_condicion_s >= actual.segundos_condicion and _condicion_s > 0.0) or _tiempo_paso_s >= actual.segundos_max:
		_siguiente_paso()


func _siguiente_paso() -> void:
	paso += 1
	_tiempo_paso_s = 0.0
	_condicion_s = 0.0
	if paso >= config.pasos_tutorial.size():
		_empezar_reto()
	else:
		paso_cambiado.emit(paso)
