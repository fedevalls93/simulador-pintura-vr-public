class_name PracticaSistema
extends RefCounted
## Una práctica de un sistema de pintado en marcha: qué capas se han aplicado, en qué orden,
## cuántas manos y cuándo, el reloj de secado y los errores de orden y de tiempos.
##
## Es lógica pura (sin nodos): GestorSesion la alimenta y los tests la prueban sola.
##
##   empezar_capa(k)        el alumno elige la capa k para pintar (orden: ¿quedaban capas de
##                          debajo sin aplicar?)
##   registrar_pulverizado()  cada muestra en la que sale pintura hacia la pieza: la primera
##                          de la capa comprueba la espera tras la capa anterior; la primera
##                          tras terminar_mano(), el oreo entre manos
##   terminar_mano()        el alumno da la mano por terminada (empieza el oreo)
##   terminar_capa()        el alumno da la capa por terminada
##   guardar_resultado()    llega la evaluación de la capa (con su mapa de espesor seco)
##   avanzar(delta)         el reloj de secado (reloj_s), que se puede acelerar
##
## El reloj (reloj_s) cuenta segundos de secado de la pintura: corre siempre, también entre
## capas, en la cuenta atrás y mientras se evalúa (la pintura sigue secando), y en aprendizaje
## se puede acelerar (factor). Los errores se guardan con su causa en palabras para el informe.

## La capa todavía no se ha aplicado.
const CAPA_PENDIENTE := &"pendiente"
## Se está pintando.
const CAPA_EN_CURSO := &"en_curso"
## Terminada (con o sin evaluación todavía).
const CAPA_TERMINADA := &"terminada"

var sistema: SistemaPintado = null
## Criterios del sistema (margen de espera). Puede ser null (margen 0).
var criterios: CriteriosSistema = null
## Reloj de secado (s desde que empezó la práctica, acelerado si se ha pedido).
var reloj_s: float = 0.0
## Capa que se está pintando o la última pintada (-1 = ninguna todavía).
var indice_actual: int = -1
## Errores de orden y de tiempos, en el orden en que ocurrieron. Cada uno:
##   {"tipo": CriteriosSistema.ERROR_*, "capa": int, "texto": String (qué pasó, con números),
##    "causa": String (qué riesgo tiene), "momento_s": float, "exigido_s": float, "real_s": float}
var errores: Array[Dictionary] = []
## Orden real en que se aplicaron las capas (índices).
var orden_aplicado: PackedInt32Array = PackedInt32Array()

## Estado de cada capa: {"estado", "manos": int (manos con pintura), "mano_actual": int,
## "primer_pulverizado_s", "ultimo_pulverizado_s", "fin_mano_s" (-1 = mano en curso),
## "resultado": ResultadoEvaluacion (o null), "debajo": int (capa sobre la que se aplicó, -1 = sustrato)}
var _capas: Array[Dictionary] = []


func _init(sistema_: SistemaPintado = null, criterios_: CriteriosSistema = null) -> void:
	sistema = sistema_
	criterios = criterios_
	if sistema != null:
		for k in sistema.numero_capas():
			_capas.append(_capa_vacia())


static func _capa_vacia() -> Dictionary:
	return {"estado": CAPA_PENDIENTE, "manos": 0, "mano_actual": 1, "primer_pulverizado_s": -1.0,
		"ultimo_pulverizado_s": -1.0, "fin_mano_s": -1.0, "resultado": null, "debajo": -1}


func numero_capas() -> int:
	return _capas.size()


## Avanza el reloj de secado "delta" segundos reales × factor (≥ 1).
func avanzar(delta: float, factor: float = 1.0) -> void:
	reloj_s += maxf(delta, 0.0) * maxf(factor, 1.0)


# --- Capas ----------------------------------------------------------------------------

func estado_capa(indice: int) -> StringName:
	return _capas[indice]["estado"] if _valida(indice) else &""


func capa_aplicada(indice: int) -> bool:
	return _valida(indice) and _capas[indice]["estado"] != CAPA_PENDIENTE


## Índices de las capas aún sin aplicar, en el orden del sistema.
func capas_pendientes() -> PackedInt32Array:
	var lista := PackedInt32Array()
	for k in _capas.size():
		if _capas[k]["estado"] == CAPA_PENDIENTE:
			lista.append(k)
	return lista


## La capa que toca según el sistema (-1 = ninguna: todas aplicadas).
func siguiente_recomendada() -> int:
	var pendientes := capas_pendientes()
	return pendientes[0] if not pendientes.is_empty() else -1


## true si ya no quedan capas por aplicar y la última está terminada.
func completa() -> bool:
	if not capas_pendientes().is_empty():
		return false
	return indice_actual < 0 or _capas[indice_actual]["estado"] == CAPA_TERMINADA


## Capa aplicada justo antes que la actual (la que queda debajo): -1 = el sustrato.
func capa_debajo(indice: int) -> int:
	return int(_capas[indice]["debajo"]) if _valida(indice) else -1


## Última capa aplicada (terminada o en curso); -1 si ninguna.
func ultima_aplicada() -> int:
	return orden_aplicado[orden_aplicado.size() - 1] if not orden_aplicado.is_empty() else -1


## El alumno empieza a pintar la capa "indice". Devuelve false si no existe o ya se aplicó.
## Si quedan capas de debajo sin aplicar, anota el error de orden (con el motivo de la
## primera de ellas).
func empezar_capa(indice: int) -> bool:
	if not _valida(indice) or _capas[indice]["estado"] != CAPA_PENDIENTE:
		return false
	if indice_actual >= 0 and _capas[indice_actual]["estado"] == CAPA_EN_CURSO:
		terminar_capa()
	for j in range(indice):
		if _capas[j]["estado"] == CAPA_PENDIENTE:
			var saltada := sistema.capa(j)
			var aplicada := sistema.capa(indice)
			_anadir_error(CriteriosSistema.ERROR_ORDEN, indice,
				"Aplicaste «%s» antes que «%s» (capa %d de %d, que va debajo)." % [
					aplicada.nombre_mostrado(), saltada.nombre_mostrado(), j + 1, numero_capas()],
				saltada.motivo_orden, 0.0, 0.0)
			break
	_capas[indice]["estado"] = CAPA_EN_CURSO
	_capas[indice]["debajo"] = ultima_aplicada()
	indice_actual = indice
	orden_aplicado.append(indice)
	return true


## Sale pintura hacia la pieza en la capa en curso (una muestra de telemetría).
## La primera muestra de la capa comprueba la espera de la capa de debajo; la primera
## después de terminar_mano() empieza la mano siguiente y comprueba el oreo.
func registrar_pulverizado() -> void:
	if not _valida(indice_actual) or _capas[indice_actual]["estado"] != CAPA_EN_CURSO:
		return
	var c: Dictionary = _capas[indice_actual]
	var capa := sistema.capa(indice_actual)
	if float(c["primer_pulverizado_s"]) < 0.0:
		c["primer_pulverizado_s"] = reloj_s
		c["manos"] = 1
		_comprobar_espera(indice_actual)
	elif float(c["fin_mano_s"]) >= 0.0:
		# Primera pintura después de dar la mano por terminada: empieza la siguiente.
		var real := reloj_s - float(c["ultimo_pulverizado_s"])
		var exigido := capa.tiempo_oreo_entre_manos_s
		c["mano_actual"] = int(c["mano_actual"]) + 1
		c["manos"] = int(c["mano_actual"])
		c["fin_mano_s"] = -1.0
		if real < exigido * (1.0 - _margen()):
			_anadir_error(CriteriosSistema.ERROR_OREO_MANOS, indice_actual,
				"Diste la %d.ª mano de «%s» a los %s de la anterior (oreo entre manos: %s)." % [
					int(c["mano_actual"]), capa.nombre_mostrado(), texto_tiempo(real), texto_tiempo(exigido)],
				capa.riesgo_oreo_insuficiente, exigido, real)
	c["ultimo_pulverizado_s"] = reloj_s


## El alumno da por terminada la mano en curso: empieza el oreo. false si no hay mano con pintura.
func terminar_mano() -> bool:
	if not _valida(indice_actual) or _capas[indice_actual]["estado"] != CAPA_EN_CURSO:
		return false
	var c: Dictionary = _capas[indice_actual]
	if float(c["primer_pulverizado_s"]) < 0.0 or float(c["fin_mano_s"]) >= 0.0:
		return false
	c["fin_mano_s"] = reloj_s
	return true


## true si la mano en curso está terminada y oreando (aún no ha empezado la siguiente).
func oreando() -> bool:
	return _valida(indice_actual) and _capas[indice_actual]["estado"] == CAPA_EN_CURSO \
			and float(_capas[indice_actual]["fin_mano_s"]) >= 0.0


## Mano que se está dando (1, 2…) en la capa en curso; 0 si no hay capa.
func mano_actual() -> int:
	return int(_capas[indice_actual]["mano_actual"]) if _valida(indice_actual) else 0


## Manos con pintura de una capa.
func manos_dadas(indice: int) -> int:
	return int(_capas[indice]["manos"]) if _valida(indice) else 0


## El alumno termina la capa en curso. Si ha dado menos manos de las que pide, lo anota
## (aviso: el espesor ya lo cuenta en la nota de la capa).
func terminar_capa() -> bool:
	if not _valida(indice_actual) or _capas[indice_actual]["estado"] != CAPA_EN_CURSO:
		return false
	var c: Dictionary = _capas[indice_actual]
	c["estado"] = CAPA_TERMINADA
	c["fin_mano_s"] = -1.0
	var capa := sistema.capa(indice_actual)
	if int(c["manos"]) < capa.manos:
		_anadir_error(CriteriosSistema.ERROR_MANOS_INCOMPLETAS, indice_actual,
			"Terminaste «%s» con %d mano%s de %d." % [capa.nombre_mostrado(), int(c["manos"]),
				"" if int(c["manos"]) == 1 else "s", capa.manos],
			"la capa queda con menos espesor del que pide el sistema", 0.0, 0.0)
	return true


## Guarda la evaluación de una capa (la de evaluation/, con su mapa de espesor seco).
func guardar_resultado(indice: int, resultado: ResultadoEvaluacion) -> void:
	if _valida(indice):
		_capas[indice]["resultado"] = resultado


func resultado(indice: int) -> ResultadoEvaluacion:
	return _capas[indice]["resultado"] if _valida(indice) else null


## Al terminar el sistema con capas sin aplicar: un error por cada una.
func cerrar() -> void:
	if _valida(indice_actual) and _capas[indice_actual]["estado"] == CAPA_EN_CURSO:
		terminar_capa()
	for k in capas_pendientes():
		var capa := sistema.capa(k)
		_anadir_error(CriteriosSistema.ERROR_CAPA_SIN_APLICAR, k,
			"No aplicaste «%s» (capa %d de %d)." % [capa.nombre_mostrado(), k + 1, numero_capas()],
			capa.motivo_orden, 0.0, 0.0)


# --- Reloj de espera ---------------------------------------------------------------------

## Lo que falta de espera ahora (s): el oreo de la mano terminada (si se está pintando una
## capa) o la espera de la última capa terminada (entre capas). 0 = ya se puede seguir.
func espera_restante_s() -> float:
	var info := espera_actual()
	return maxf(float(info["exigido_s"]) - float(info["transcurrido_s"]), 0.0)


## Qué se está esperando ahora: {"tipo": "oreo" / "capa" / "", "capa": int,
## "exigido_s", "transcurrido_s"}. tipo vacío = nada que esperar.
func espera_actual() -> Dictionary:
	if oreando():
		var c: Dictionary = _capas[indice_actual]
		return {"tipo": "oreo", "capa": indice_actual, "exigido_s": sistema.capa(indice_actual).tiempo_oreo_entre_manos_s,
			"transcurrido_s": reloj_s - float(c["ultimo_pulverizado_s"])}
	var ultima := ultima_aplicada()
	if ultima >= 0 and _capas[ultima]["estado"] == CAPA_EN_CURSO:
		# Capa empezada: si aún no ha salido pintura, lo que cuenta es la espera de la de debajo.
		if float(_capas[ultima]["primer_pulverizado_s"]) >= 0.0:
			return {"tipo": "", "capa": -1, "exigido_s": 0.0, "transcurrido_s": 0.0}
		ultima = int(_capas[ultima]["debajo"])
	if ultima >= 0 and _capas[ultima]["estado"] == CAPA_TERMINADA and float(_capas[ultima]["ultimo_pulverizado_s"]) >= 0.0:
		return {"tipo": "capa", "capa": ultima, "exigido_s": sistema.capa(ultima).tiempo_espera_siguiente_s,
			"transcurrido_s": reloj_s - float(_capas[ultima]["ultimo_pulverizado_s"])}
	return {"tipo": "", "capa": -1, "exigido_s": 0.0, "transcurrido_s": 0.0}


## Errores de un tipo.
func errores_de(tipo: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for e in errores:
		if e["tipo"] == tipo:
			lista.append(e)
	return lista


## "45 s", "3 min", "1 h 20 min".
static func texto_tiempo(segundos: float) -> String:
	var s := maxf(segundos, 0.0)
	if s < 60.0:
		return "%d s" % roundi(s)
	if s < 3600.0:
		var minutos := s / 60.0
		if minutos < 10.0 and absf(minutos - roundf(minutos)) > 0.05:
			return "%s min" % String.num(minutos, 1).replace(".", ",")
		return "%d min" % roundi(minutos)
	var horas := floori(s / 3600.0)
	var resto := roundi((s - horas * 3600.0) / 60.0)
	return "%d h" % horas if resto == 0 else "%d h %d min" % [horas, resto]


# --- Interno -----------------------------------------------------------------------------

func _valida(indice: int) -> bool:
	return indice >= 0 and indice < _capas.size()


func _margen() -> float:
	return criterios.margen_espera if criterios != null else 0.0


## Primera pintura de una capa: ¿ha esperado lo que pide la capa de debajo?
func _comprobar_espera(indice: int) -> void:
	var debajo := int(_capas[indice]["debajo"])
	if debajo < 0:
		return
	var fin_debajo := float(_capas[debajo]["ultimo_pulverizado_s"])
	if fin_debajo < 0.0:
		return
	var capa_debajo_ := sistema.capa(debajo)
	var exigido := capa_debajo_.tiempo_espera_siguiente_s
	var real := reloj_s - fin_debajo
	if real < exigido * (1.0 - _margen()):
		_anadir_error(CriteriosSistema.ERROR_ESPERA, indice,
			"Aplicaste «%s» con «%s» aún sin secar: esperaste %s de %s." % [
				sistema.capa(indice).nombre_mostrado(), capa_debajo_.nombre_mostrado(), texto_tiempo(real), texto_tiempo(exigido)],
			capa_debajo_.riesgo_espera_insuficiente, exigido, real)


func _anadir_error(tipo: String, capa: int, texto: String, causa: String, exigido_s: float, real_s: float) -> void:
	errores.append({"tipo": tipo, "capa": capa, "texto": texto, "causa": causa, "momento_s": reloj_s,
		"exigido_s": exigido_s, "real_s": real_s})
