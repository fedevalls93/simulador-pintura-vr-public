class_name PracticaSistema
extends RefCounted
## Una práctica de un sistema de pintado en marcha: qué capas se han aplicado, en qué orden,
## cuántas manos, cuánto se ha dejado secar y los errores de orden y de secado.
##
## Es lógica pura (sin nodos): GestorSesion la alimenta y los tests la prueban sola.
##
##   empezar_capa(k)        el alumno elige la capa k para pintar (orden: ¿quedaban capas de
##                          debajo sin aplicar?)
##   dejar_secar(s)         «Dejar secar»: el tiempo salta s segundos de golpe. Pintando, da la
##                          mano por terminada; entre capas, seca la última capa.
##   registrar_pulverizado()  cada muestra en la que sale pintura hacia la pieza: la primera de
##                          la capa juzga lo que se dejó secar la capa de debajo; la primera tras
##                          dejar secar, lo que se dejó secar la mano anterior
##   terminar_capa()        el alumno da la capa por terminada
##   guardar_resultado()    llega la evaluación de la capa (con su mapa de espesor seco)
##
## No hay esperas reales: el reloj de secado (reloj_s) solo avanza con dejar_secar(). Lo dejado
## secar se juzga contra la ventana de repintado del producto (VentanaRepintado): menos del
## mínimo o más del máximo es un error con su causa y sus números para el informe.

## La capa todavía no se ha aplicado.
const CAPA_PENDIENTE := &"pendiente"
## Se está pintando.
const CAPA_EN_CURSO := &"en_curso"
## Terminada (con o sin evaluación todavía).
const CAPA_TERMINADA := &"terminada"

var sistema: SistemaPintado = null
## Criterios del sistema (causas de los errores de secado). Puede ser null.
var criterios: CriteriosSistema = null
## Reloj de secado (s): la suma de lo que se ha dejado secar.
var reloj_s: float = 0.0
## Capa que se está pintando o la última pintada (-1 = ninguna todavía).
var indice_actual: int = -1
## Errores de orden y de secado, en el orden en que ocurrieron. Cada uno:
##   {"tipo": CriteriosSistema.ERROR_*, "capa": int, "entre": "manos"/"capas"/"", "texto": String
##    (qué pasó, con números), "causa": String, "momento_s": float, "secado_s", "minimo_s", "maximo_s"}
var errores: Array[Dictionary] = []
## Orden real en que se aplicaron las capas (índices).
var orden_aplicado: PackedInt32Array = PackedInt32Array()
## Cada «Dejar secar»: {"capa": int (la que se secaba), "entre": "manos"/"capas", "segundos": float}.
var secados: Array[Dictionary] = []

## Estado de cada capa: {"estado", "manos": int (manos con pintura), "mano_actual": int,
## "primer_pulverizado_s", "ultimo_pulverizado_s", "mano_terminada": bool,
## "resultado": ResultadoEvaluacion (o null), "debajo": int (capa sobre la que se aplicó, -1 = sustrato),
## "producto": FichaProducto (el de la capa, con su espesor y manos)}
var _capas: Array[Dictionary] = []


func _init(sistema_: SistemaPintado = null, criterios_: CriteriosSistema = null) -> void:
	sistema = sistema_
	criterios = criterios_
	if sistema != null:
		for k in sistema.numero_capas():
			_capas.append(_capa_vacia())


static func _capa_vacia() -> Dictionary:
	return {"estado": CAPA_PENDIENTE, "manos": 0, "mano_actual": 1, "primer_pulverizado_s": -1.0,
		"ultimo_pulverizado_s": -1.0, "mano_terminada": false, "resultado": null, "debajo": -1, "producto": null}


func numero_capas() -> int:
	return _capas.size()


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


## Producto de una capa con su espesor y sus manos (el mismo objeto durante toda la práctica).
func producto_de(indice: int) -> FichaProducto:
	if not _valida(indice):
		return null
	if _capas[indice]["producto"] == null:
		_capas[indice]["producto"] = sistema.capa(indice).producto_efectivo()
	return _capas[indice]["producto"]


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
			_anadir_error(CriteriosSistema.ERROR_ORDEN, indice, "",
				"Aplicaste «%s» antes que «%s» (capa %d de %d, que va debajo)." % [
					aplicada.nombre_mostrado(), saltada.nombre_mostrado(), j + 1, numero_capas()],
				saltada.motivo_orden, {})
			break
	_capas[indice]["estado"] = CAPA_EN_CURSO
	_capas[indice]["debajo"] = ultima_aplicada()
	indice_actual = indice
	orden_aplicado.append(indice)
	return true


## Sale pintura hacia la pieza en la capa en curso (una muestra de telemetría).
## La primera muestra de la capa juzga lo que se dejó secar la capa de debajo; la primera
## después de dejar secar empieza la mano siguiente y juzga lo que se dejó secar la anterior.
func registrar_pulverizado() -> void:
	if not _valida(indice_actual) or _capas[indice_actual]["estado"] != CAPA_EN_CURSO:
		return
	var c: Dictionary = _capas[indice_actual]
	if float(c["primer_pulverizado_s"]) < 0.0:
		c["primer_pulverizado_s"] = reloj_s
		c["manos"] = 1
		var debajo := int(c["debajo"])
		if debajo >= 0 and float(_capas[debajo]["ultimo_pulverizado_s"]) >= 0.0:
			_juzgar_secado(indice_actual, debajo, VentanaRepintado.ENTRE_CAPAS)
	elif c["mano_terminada"]:
		# Primera pintura después de dejar secar: empieza la mano siguiente.
		c["mano_actual"] = int(c["mano_actual"]) + 1
		c["manos"] = int(c["mano_actual"])
		c["mano_terminada"] = false
		_juzgar_secado(indice_actual, indice_actual, VentanaRepintado.ENTRE_MANOS)
	c["ultimo_pulverizado_s"] = reloj_s


## «Dejar secar»: el tiempo salta "segundos" de golpe. Pintando una capa con pintura, da la
## mano por terminada; entre capas (o con la capa siguiente elegida pero aún sin pintura), seca
## la capa de debajo. Devuelve false si no hay nada que secar.
func dejar_secar(segundos: float) -> bool:
	if segundos <= 0.0:
		return false
	var que := _que_se_seca()
	var k: int = que[0]
	var entre: String = que[1]
	if k < 0:
		return false
	if entre == VentanaRepintado.ENTRE_MANOS:
		_capas[k]["mano_terminada"] = true
	reloj_s += segundos
	secados.append({"capa": k, "entre": entre, "segundos": segundos})
	return true


## true si la mano en curso está terminada (se ha dejado secar) y aún no ha empezado la siguiente.
func mano_terminada() -> bool:
	return _valida(indice_actual) and _capas[indice_actual]["estado"] == CAPA_EN_CURSO \
			and bool(_capas[indice_actual]["mano_terminada"])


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
	c["mano_terminada"] = false
	var capa := sistema.capa(indice_actual)
	if int(c["manos"]) < capa.manos:
		_anadir_error(CriteriosSistema.ERROR_MANOS_INCOMPLETAS, indice_actual, "",
			"Terminaste «%s» con %d mano%s de %d." % [capa.nombre_mostrado(), int(c["manos"]),
				"" if int(c["manos"]) == 1 else "s", capa.manos],
			"la capa queda con menos espesor del que pide el sistema", {})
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
		_anadir_error(CriteriosSistema.ERROR_CAPA_SIN_APLICAR, k, "",
			"No aplicaste «%s» (capa %d de %d)." % [capa.nombre_mostrado(), k + 1, numero_capas()],
			capa.motivo_orden, {})


# --- Secado ------------------------------------------------------------------------------

## Qué se está secando ahora (para «Dejar secar» y su ayuda):
## {"entre": "manos" / "capas" / "", "capa": int (la que seca), "producto": FichaProducto,
##  "secado_s": lo dejado secar hasta ahora, "ventana": Vector2 (mínimo, máximo; 0 = sin máximo)}.
## entre vacío = no hay nada que secar (capa sin pintura todavía o ninguna capa).
func secado_actual() -> Dictionary:
	var que := _que_se_seca()
	var k: int = que[0]
	var entre: String = que[1]
	if k < 0:
		return {"entre": "", "capa": -1, "producto": null, "secado_s": 0.0, "ventana": Vector2.ZERO}
	var producto := producto_de(k)
	return {"entre": entre, "capa": k, "producto": producto,
		"secado_s": reloj_s - float(_capas[k]["ultimo_pulverizado_s"]),
		"ventana": VentanaRepintado.de(producto, entre)}


## Errores de un tipo.
func errores_de(tipo: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for e in errores:
		if e["tipo"] == tipo:
			lista.append(e)
	return lista


# --- Interno -----------------------------------------------------------------------------

func _valida(indice: int) -> bool:
	return indice >= 0 and indice < _capas.size()


## [capa que se seca, ENTRE_MANOS / ENTRE_CAPAS]; [−1, ""] si no hay nada que secar.
func _que_se_seca() -> Array:
	var k := indice_actual
	if not _valida(k):
		return [-1, ""]
	if _capas[k]["estado"] == CAPA_EN_CURSO:
		if float(_capas[k]["primer_pulverizado_s"]) >= 0.0:
			return [k, VentanaRepintado.ENTRE_MANOS]
		# Capa elegida pero aún sin pintura: se sigue secando la de debajo.
		k = int(_capas[k]["debajo"])
		if not _valida(k):
			return [-1, ""]
	if float(_capas[k]["ultimo_pulverizado_s"]) < 0.0:
		return [-1, ""]
	return [k, VentanaRepintado.ENTRE_CAPAS]


## Juzga lo que se ha dejado secar la capa "seca" antes de pintar la capa "pinta" (la misma
## si es otra mano) contra la ventana de repintado del producto de "seca".
func _juzgar_secado(pinta: int, seca: int, entre: String) -> void:
	var producto := producto_de(seca)
	var ventana := VentanaRepintado.de(producto, entre)
	var secado := reloj_s - float(_capas[seca]["ultimo_pulverizado_s"])
	var juicio := VentanaRepintado.juzgar(secado, ventana)
	if juicio == VentanaRepintado.BIEN:
		return
	var que := ""
	if entre == VentanaRepintado.ENTRE_MANOS:
		que = "%d.ª mano de «%s»" % [mano_actual(), sistema.capa(pinta).nombre_mostrado()]
	else:
		que = "«%s» sobre «%s»" % [sistema.capa(pinta).nombre_mostrado(), sistema.capa(seca).nombre_mostrado()]
	var texto := "%s: dejaste secar %s; la ficha de «%s» pide %s." % [que, VentanaRepintado.texto_tiempo(secado),
		producto.nombre, VentanaRepintado.texto(ventana)]
	var corto := juicio == VentanaRepintado.CORTO
	var causa := ""
	if criterios != null:
		causa = criterios.causa_secado_corto if corto else criterios.causa_secado_largo
	_anadir_error(CriteriosSistema.ERROR_SECADO_CORTO if corto else CriteriosSistema.ERROR_SECADO_LARGO, pinta, entre,
		texto, causa, {"secado_s": secado, "minimo_s": ventana.x, "maximo_s": ventana.y})


func _anadir_error(tipo: String, capa: int, entre: String, texto: String, causa: String, numeros: Dictionary) -> void:
	var e := {"tipo": tipo, "capa": capa, "entre": entre, "texto": texto, "causa": causa, "momento_s": reloj_s,
		"secado_s": 0.0, "minimo_s": 0.0, "maximo_s": 0.0}
	e.merge(numeros, true)
	errores.append(e)
