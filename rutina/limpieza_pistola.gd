class_name LimpiezaPistola
extends RefCounted
## Limpiar la pistola (docs/propuesta-fase-3d.md, pasos 3 y 4): dos gestos, los dos con las manos.
##
##   La BOQUILLA, en el cubo: con la boquilla dentro del cubo se gira la muñeca (giro ACUMULADO alrededor del eje de la pistola, en
##   valor absoluto: se puede soltar y volver a coger) hasta `giro_limpiar_boquilla_grados` (720° = 2 vueltas). Limpia la boquilla (el
##   abanico vuelve a salir simétrico). Con el ratón, la rueda suma `escritorio_grados_giro_boquilla_por_muesca` por muesca.
##
##   La PISTOLA, con el trapo con disolvente: se frota la boquilla y la cabeza con el trapo (el trapo a menos de `radio_trapo_m` de la
##   boquilla); cuenta el camino que recorre el trapo, y si va más deprisa de `velocidad_maxima_frotado_m_s` cuenta la mitad, hasta
##   `frotado_minimo_m`. Quita los restos del intento o de la capa anterior.
##
## Es lógica pura (sin nodos); los valores salen de data/rutina/. Con los mandos y con el ratón llega lo mismo (EntradaMano y giros
## sueltos), así que el resultado es el mismo.

## Giro máximo que se cuenta en un solo fotograma (grados): descarta saltos del seguimiento del mando.
const GIRO_MAXIMO_POR_FOTOGRAMA := 45.0

var giro_grados: float = 0.0
var frotado_m: float = 0.0

var _cfg: ConfiguracionRutina = null
var _trapo_anterior := Vector3.ZERO
## true si en el fotograma anterior el trapo estaba tocando la boquilla (solo cuenta el camino recorrido tocándola).
var _hay_trapo_anterior: bool = false


func _init(cfg: ConfiguracionRutina) -> void:
	_cfg = cfg


func reiniciar(giro_: float = 0.0, frotado_: float = 0.0) -> void:
	giro_grados = giro_
	frotado_m = frotado_
	_hay_trapo_anterior = false


func boquilla_limpia() -> bool:
	return giro_grados >= _cfg.giro_limpiar_boquilla_grados


func pistola_limpia() -> bool:
	return frotado_m >= _cfg.frotado_minimo_m


## true si la boquilla está dentro del cubo (a menos de distancia_boquilla_cubo_m del centro de su boca).
func boquilla_en_cubo(boquilla: Vector3, centro_boca: Vector3) -> bool:
	return boquilla.distance_to(centro_boca) <= _cfg.distancia_boquilla_cubo_m


## Suma un giro (grados, con signo o sin él) con la boquilla en el cubo. Lo usa la rueda del ratón y `girar_mano`.
func anadir_giro(grados: float, boquilla_en_cubo_: bool) -> void:
	if boquilla_en_cubo_:
		giro_grados += minf(absf(grados), GIRO_MAXIMO_POR_FOTOGRAMA)


## El giro (grados, con signo) de la orientación `ahora` respecto a `antes` alrededor del eje `eje` (unitario).
static func giro_alrededor(eje: Vector3, antes: Basis, ahora: Basis) -> float:
	var relativa := (ahora * antes.inverse()).get_rotation_quaternion()
	var angulo := relativa.get_angle()
	var e := relativa.get_axis()
	if angulo > PI:
		angulo -= TAU
	return rad_to_deg(angulo * e.dot(eje.normalized()))


## El giro de la muñeca de la mano de la pistola entre dos fotogramas, alrededor del eje de la pistola (con la boquilla en el cubo).
func girar_mano(eje: Vector3, antes: Basis, ahora: Basis, boquilla_en_cubo_: bool) -> void:
	anadir_giro(giro_alrededor(eje, antes, ahora), boquilla_en_cubo_)


## Un fotograma del trapo con disolvente: su punto de agarre y la boquilla (global). Devuelve el camino (m) que ha contado.
func frotar(delta: float, punto_trapo: Vector3, boquilla: Vector3) -> float:
	if delta <= 0.0:
		return 0.0
	var cerca := punto_trapo.distance_to(boquilla) <= _cfg.radio_trapo_m
	var camino := 0.0
	# Solo cuenta lo que recorre tocando la boquilla: el viaje del trapo desde la mesa hasta ella no es frotar.
	if cerca and _hay_trapo_anterior:
		camino = punto_trapo.distance_to(_trapo_anterior)
		if camino / delta > _cfg.velocidad_maxima_frotado_m_s:
			camino *= 0.5
	_trapo_anterior = punto_trapo
	_hay_trapo_anterior = cerca
	frotado_m += camino
	return camino


## El trapo se ha soltado: el siguiente fotograma no cuenta el salto desde donde estaba.
func soltar_trapo() -> void:
	_hay_trapo_anterior = false
