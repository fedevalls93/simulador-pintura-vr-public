class_name ModeloSonidoPistola
extends RefCounted
## Cálculo puro (sin nodos) de cómo suena la pistola en cada instante, a partir
## del gatillo y del caudal de la telemetría. Lo usa AudioCabina; se prueba en
## headless (tests/audio/).
##
## Dos capas que suenan a la vez, cada una con su volumen (lineal, 1 = normal) y
## su tono (1 = original):
##   aire     siseo del aire por el casquillo. Empieza con el primer tramo del
##            gatillo, cuando aún no sale pintura, y llega a tope en
##            apertura_aire_pleno. Más agudo cuanto más abierta la válvula.
##            Mientras sale pintura baja un poco (atenuacion_aire_con_pintura_db).
##   pintura  pulverización: solo si sale pintura. Más fuerte y más grave cuanto
##            mayor es el caudal. Al abrirse la aguja da un golpe breve.
##
## Los cambios se suavizan (tiempo_subida_s / tiempo_bajada_s) como lo hace el aire
## real dentro de la pistola, y así no se oyen escalones entre frames.

## Por debajo de este volumen se considera silencio (−60 dB).
const SILENCIO := 0.001
## Distancia al objetivo a la que el suavizado se da por terminado.
const _CERCA := 0.00001

var ajustes: AjustesAudio

## Volumen del aire (lineal; 1 = gatillo a fondo sin pintura).
var volumen_aire: float = 0.0
## Volumen de la pintura (lineal; 1 = caudal máximo).
var volumen_pintura: float = 0.0
var tono_aire: float = 1.0
var tono_pintura: float = 1.0

## Apertura de la válvula de aire (0–1), suavizada. Es también el gasto de aire
## que ve el compresor.
var fraccion_aire: float = 0.0
## Caudal de pintura respecto al máximo (0–1), suavizado.
var fraccion_caudal: float = 0.0

var _caudal_maximo_ml_min: float = 0.0
## Cuánto pesa la atenuación del aire por la pintura (0 = nada, 1 = entera), suavizado.
var _mezcla_pintura: float = 0.0
## Segundos desde que se abrió la aguja (INF = no hay golpe en curso).
var _tiempo_golpe_s: float = INF


func _init(p_ajustes: AjustesAudio) -> void:
	ajustes = p_ajustes
	_caudal_maximo_ml_min = ajustes.caudal_referencia_ml_min
	tono_aire = ajustes.tono_aire_poco_abierto
	tono_pintura = ajustes.tono_pintura_poco_caudal


## Caudal (ml/min) con el que la pintura suena a volumen normal: el máximo de la
## ficha de la pistola. Si no es válido (≤ 0) se queda el que había.
func configurar_caudal_maximo(caudal_ml_min: float) -> void:
	if caudal_ml_min > 0.0:
		_caudal_maximo_ml_min = caudal_ml_min


func caudal_maximo_ml_min() -> float:
	return _caudal_maximo_ml_min


## Apertura de la válvula de aire (0–1) para un recorrido del gatillo: crece en el
## primer tramo y está a tope desde apertura_aire_pleno (o en cuanto sale pintura).
func objetivo_aire(apertura: float, sale_pintura: bool) -> float:
	if apertura <= 0.0:
		return 0.0
	if sale_pintura:
		return 1.0
	return clampf(apertura / ajustes.apertura_aire_pleno, 0.0, 1.0)


## Caudal respecto al máximo (0–1). 0 si no sale pintura.
func objetivo_caudal(sale_pintura: bool, caudal_ml_min: float) -> float:
	if not sale_pintura or caudal_ml_min <= 0.0 or _caudal_maximo_ml_min <= 0.0:
		return 0.0
	return clampf(caudal_ml_min / _caudal_maximo_ml_min, 0.0, 1.0)


## Avanza delta segundos con el estado de la pistola de la última telemetría.
func actualizar(apertura: float, sale_pintura: bool, caudal_ml_min: float, delta: float) -> void:
	if delta < 0.0:
		delta = 0.0
	fraccion_aire = _seguir(fraccion_aire, objetivo_aire(apertura, sale_pintura), delta)
	fraccion_caudal = _seguir(fraccion_caudal, objetivo_caudal(sale_pintura, caudal_ml_min), delta)
	_mezcla_pintura = _seguir(_mezcla_pintura, 1.0 if sale_pintura else 0.0, delta)
	if _tiempo_golpe_s != INF:
		_tiempo_golpe_s += delta
		if _tiempo_golpe_s >= ajustes.duracion_golpe_aguja_s:
			_tiempo_golpe_s = INF

	var atenuacion := db_to_linear(-ajustes.atenuacion_aire_con_pintura_db)
	volumen_aire = fraccion_aire * lerpf(1.0, atenuacion, _mezcla_pintura)
	volumen_pintura = maxf(pow(fraccion_caudal, ajustes.exponente_volumen_pintura), volumen_golpe())
	tono_aire = lerpf(ajustes.tono_aire_poco_abierto, ajustes.tono_aire_abierto, fraccion_aire)
	tono_pintura = lerpf(ajustes.tono_pintura_poco_caudal, ajustes.tono_pintura_caudal_maximo, fraccion_caudal)
	if volumen_aire < SILENCIO:
		volumen_aire = 0.0
	if volumen_pintura < SILENCIO:
		volumen_pintura = 0.0


## La pintura empieza (pulsado = true) o deja de salir. Al empezar, golpe de la aguja.
func al_cambiar_gatillo(pulsado: bool) -> void:
	if pulsado and ajustes.volumen_golpe_aguja > 0.0 and ajustes.duracion_golpe_aguja_s > 0.0:
		_tiempo_golpe_s = 0.0
	elif not pulsado:
		_tiempo_golpe_s = INF


## Volumen del golpe de la aguja ahora mismo (0 si no hay golpe): empieza en
## volumen_golpe_aguja y se apaga en duracion_golpe_aguja_s.
func volumen_golpe() -> float:
	if _tiempo_golpe_s == INF or ajustes.duracion_golpe_aguja_s <= 0.0:
		return 0.0
	var resto := 1.0 - _tiempo_golpe_s / ajustes.duracion_golpe_aguja_s
	return ajustes.volumen_golpe_aguja * resto * resto if resto > 0.0 else 0.0


## Acerca valor a objetivo con un filtro exponencial: constante de tiempo
## tiempo_subida_s al subir y tiempo_bajada_s al bajar. Lo que queda a menos de
## _CERCA del objetivo se da por llegado (si no, nunca llegaría a 0 del todo).
func _seguir(valor: float, objetivo: float, delta: float) -> float:
	var tau := ajustes.tiempo_subida_s if objetivo > valor else ajustes.tiempo_bajada_s
	if tau <= 0.0:
		return objetivo
	var nuevo := lerpf(valor, objetivo, 1.0 - exp(-delta / tau))
	return objetivo if absf(nuevo - objetivo) < _CERCA else nuevo
