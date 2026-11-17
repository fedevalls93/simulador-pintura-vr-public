class_name PurgaPistola
extends RefCounted
## Purgar la pistola (paso 3 de docs/propuesta-fase-3d.md): el alumno coge la pistola del gancho, apunta la boquilla al cubo de purga y
## aprieta el gatillo hasta que sale la pintura limpia. Es lógica pura (sin nodos): recibe una muestra de la telemetría de la pistola
## en cada fotograma y cuenta cuánta pintura y cuánto tiempo han ido al cubo. De ahí sale el residuo de la pistola
## (EstadoRutina.residuo_pistola: exp(−ml ÷ ml_purga)), que es la «carga de suciedad» que saca motas al pintar.
##
## Cuenta como purga solo lo que sale con el gatillo por encima de lo que deja salir la pistola (la telemetría trae gatillo_pulsado y
## el caudal) y con el eje de la boquilla cortando la boca del cubo a menos de `distancia_maxima_cubo_m`. Disparar fuera del cubo gasta
## pintura pero no purga (y si se apunta a la pieza, avisa: aún no se está pintando). Los valores salen de data/rutina/.

## Un disparo que va a la pieza (no al cubo) mientras se prepara.
signal disparo_a_la_pieza

var ml: float = 0.0
var segundos: float = 0.0
var ml_fuera: float = 0.0
## true si en el último fotograma salía pintura al cubo (para el chorro teñido y la vibración).
var purgando: bool = false

var _cfg: ConfiguracionRutina = null
var _avisado: bool = false


func _init(cfg: ConfiguracionRutina) -> void:
	_cfg = cfg


## Vuelve a empezar (otro intento): nada purgado. ml_ y segundos_: lo que ya se hubiera purgado (se vuelve a la mesa).
func reiniciar(ml_: float = 0.0, segundos_: float = 0.0, ml_fuera_: float = 0.0) -> void:
	ml = ml_
	segundos = segundos_
	ml_fuera = ml_fuera_
	purgando = false
	_avisado = false


## true si el eje de la boquilla (desde `boquilla`, hacia `direccion`) corta el círculo de la boca del cubo (horizontal, a la altura de
## su borde, centrado en `centro_boca`) a menos de distancia_maxima_cubo_m. Con la pistola apuntando hacia arriba o de lado, no.
func apunta_al_cubo(boquilla: Vector3, direccion: Vector3, centro_boca: Vector3) -> bool:
	var d := direccion.normalized()
	if d.y >= -1e-4:
		return false
	var t := (centro_boca.y - boquilla.y) / d.y
	if t <= 0.0 or t > _cfg.distancia_maxima_cubo_m:
		return false
	var corte := boquilla + d * t
	return Vector2(corte.x - centro_boca.x, corte.z - centro_boca.z).length() <= _cfg.radio_cubo_m


## Un fotograma de la pistola: delta (s) desde la muestra anterior y la muestra. Devuelve los ml que han ido al cubo en este fotograma.
func procesar(delta: float, muestra: TelemetriaPistola, centro_boca: Vector3) -> float:
	purgando = false
	if muestra == null or delta <= 0.0:
		return 0.0
	if not muestra.gatillo_pulsado or muestra.caudal_ml_min <= 0.0 or muestra.sin_pintura:
		_avisado = false
		return 0.0
	var sale_ml := muestra.caudal_ml_min / 60.0 * delta
	if apunta_al_cubo(muestra.posicion_boquilla_m, muestra.direccion, centro_boca):
		ml += sale_ml
		segundos += delta
		purgando = true
		return sale_ml
	ml_fuera += sale_ml
	if muestra.apunta_a_pieza and not _avisado:
		_avisado = true
		disparo_a_la_pieza.emit()
	return 0.0
