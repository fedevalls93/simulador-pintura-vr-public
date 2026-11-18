class_name CopaViscosidad
extends RefCounted
## Medir la viscosidad con la copa Ford 4 sobre su trípode (fase 3d, paso «Medir la viscosidad con la copa»), como en el taller. Es una
## máquina de estados sin nodos, para probarla en headless con gestos sintéticos:
##
##   1. Con una mano se TAPA el orificio por debajo (la mano a menos de distancia_tapar_orificio_m de él). Destapado, lo que entra
##      en la copa sale por el orificio: la copa se vacía y no se llena.
##   2. Se vierte la mezcla del vaso en la copa (el mismo vertido que las latas). Está llena cuando rebosa por el canal: lo que sobra
##      cae a la bandeja (rebosado_ml).
##   3. Al retirar la mano sale el hilo: la copa se vacía a un caudal de capacidad ÷ viscosidad (ml/s), así que llena dura justo la
##      viscosidad de la mezcla que tiene (en segundos). Cuando se vacía, el hilo se corta y caen unas gotas.
##   4. El cronómetro (el gatillo de la otra mano) arranca y para: se arranca al soltar y se para cuando se corta el hilo.
##   5. La medida «vale» si la copa rebosó antes de soltar, el orificio estuvo tapado al menos segundos_tapado_minimo antes de soltar,
##      no se siguió vertiendo durante la medida y se paró el cronómetro después del corte.
##
## Lo que sale por el orificio lo devuelve actualizar() para que quien la usa lo eche donde caiga (el vaso de recogida). Medir NO
## cambia la pintura: lo que la cambia es la viscosidad de la mezcla. Los valores salen de data/rutina/.

enum Fase { VACIA, LLENANDO, LLENA, CHORRO, GOTAS }

## Se ha completado una medida: segundos medidos, segundos reales del hilo, si vale y por qué no.
signal medida_hecha(medido_s: float, real_s: float, valida: bool, motivo: String)

var fase: Fase = Fase.VACIA
## La mezcla que hay en la copa (con su forma: el nivel sale del volumen).
var contenido: VasoMezcla = null
## true si ahora hay una mano tapando el orificio.
var tapada: bool = false
## Cronómetro en marcha y su tiempo (s): corriendo, lo que lleva; parado, lo que marcó.
var cronometro_corriendo: bool = false
var cronometro_s: float = 0.0
## true mientras sale el hilo (para dibujarlo) y mientras caen gotas.
var chorro_visible: bool = false
var gotas_visibles: bool = false
## Tiempo (s) que lleva el hilo de la medida y lo que tiene que durar (copa llena: la viscosidad de la mezcla).
var tiempo_chorro_s: float = 0.0
var duracion_chorro_s: float = 0.0
## ml que han rebosado por el canal a la bandeja (se tiran).
var rebosado_ml: float = 0.0

var _cfg: ConfiguracionRutina = null
var _reloj_s: float = 0.0
var _tapada_s: float = 0.0
var _rebosada: bool = false
var _entrado_frame_ml: float = 0.0
# La medida en curso (desde que se suelta la copa llena… o no).
var _hubo_chorro: bool = false
var _midiendo: bool = false
var _inicio_chorro_s: float = -1.0
var _corte_s: float = -1.0
var _llena_al_soltar: bool = false
var _tapada_bastante: bool = false
var _vertido_durante: bool = false
var _inicio_cronometro_s: float = -1.0
var _gotas_restantes_s: float = 0.0


func _init(cfg: ConfiguracionRutina) -> void:
	_cfg = cfg
	contenido = VasoMezcla.copa(cfg)


## ml que hay en la copa.
func nivel_ml() -> float:
	return contenido.total_ml()


## true si la copa ha rebosado (está llena hasta el canal) y aún no se ha soltado.
func esta_llena() -> bool:
	return _rebosada and nivel_ml() >= contenido.capacidad_ml - 0.01


## Deja la copa vacía y el cronómetro a cero (otra medida desde cero).
func reiniciar() -> void:
	contenido.vaciar()
	fase = Fase.VACIA
	tapada = false
	cronometro_corriendo = false
	cronometro_s = 0.0
	chorro_visible = false
	gotas_visibles = false
	tiempo_chorro_s = 0.0
	duracion_chorro_s = 0.0
	rebosado_ml = 0.0
	_tapada_s = 0.0
	_rebosada = false
	_entrado_frame_ml = 0.0
	_olvidar_medida()
	_inicio_cronometro_s = -1.0
	_gotas_restantes_s = 0.0


func _olvidar_medida() -> void:
	_hubo_chorro = false
	_midiendo = false
	_inicio_chorro_s = -1.0
	_corte_s = -1.0
	_llena_al_soltar = false
	_tapada_bastante = false
	_vertido_durante = false


## Cae mezcla en la copa (ml de cada componente) en este fotograma. Lo que no cabe rebosa por el canal a la bandeja.
func recibir(mezcla: Dictionary) -> void:
	var total := 0.0
	for c: StringName in mezcla:
		total += maxf(float(mezcla[c]), 0.0)
	if total <= 0.0:
		return
	_entrado_frame_ml += total
	var antes := contenido.derramado_ml
	contenido.anadir_mezcla(mezcla)
	var rebosa := contenido.derramado_ml - antes
	contenido.derramado_ml = antes
	if rebosa > 0.0:
		rebosado_ml += rebosa
		_rebosada = true


## Avanza un fotograma. tapada_ahora: hay una mano en el orificio. viscosidad_s: la de la mezcla que hay en la copa.
## gatillo_cronometro: el gatillo de la otra mano se ha pulsado en ESTE fotograma (el cambio de suelto a apretado).
## Devuelve lo que ha salido por el orificio en este fotograma (ml de cada componente).
func actualizar(delta: float, tapada_ahora: bool, viscosidad_s: float, gatillo_cronometro: bool) -> Dictionary:
	_reloj_s += delta
	if cronometro_corriendo:
		cronometro_s = _reloj_s - _inicio_cronometro_s
	var sale := {}
	if tapada_ahora:
		if not tapada and _midiendo:
			# Se vuelve a tapar en mitad del hilo: esa medida ya no vale para nada (la copa no saldrá llena).
			_midiendo = false
		_tapada_s += delta
		chorro_visible = false
	else:
		if tapada and nivel_ml() > 0.0:
			_soltar()
		_tapada_s = 0.0
		sale = _vaciar(delta, viscosidad_s)
	tapada = tapada_ahora
	if _entrado_frame_ml > 0.0 and _midiendo:
		_vertido_durante = true
	_entrado_frame_ml = 0.0
	if gotas_visibles:
		_gotas_restantes_s -= delta
		if _gotas_restantes_s <= 0.0:
			gotas_visibles = false
	if _hubo_chorro and _inicio_chorro_s >= 0.0:
		tiempo_chorro_s = (_reloj_s if _corte_s < 0.0 else _corte_s) - _inicio_chorro_s
	if gatillo_cronometro:
		_pulsar_cronometro()
	fase = _fase()
	return sale


func _fase() -> Fase:
	if chorro_visible:
		return Fase.CHORRO
	if gotas_visibles:
		return Fase.GOTAS
	if esta_llena():
		return Fase.LLENA
	return Fase.LLENANDO if nivel_ml() > 0.0 else Fase.VACIA


## Se retira la mano con mezcla en la copa: empieza el hilo (y, si estaba llena, la medida).
func _soltar() -> void:
	_olvidar_medida()
	_hubo_chorro = true
	_midiendo = true
	_inicio_chorro_s = _reloj_s
	_llena_al_soltar = esta_llena()
	_tapada_bastante = _tapada_s >= _cfg.segundos_tapado_minimo
	duracion_chorro_s = 0.0
	tiempo_chorro_s = 0.0
	_rebosada = false


## Destapada: sale mezcla por el orificio a capacidad ÷ viscosidad (ml/s). Al vaciarse se corta el hilo (con el instante exacto).
func _vaciar(delta: float, viscosidad_s: float) -> Dictionary:
	var nivel := nivel_ml()
	if nivel <= 0.0:
		chorro_visible = false
		return {}
	var caudal := contenido.capacidad_ml / maxf(viscosidad_s, 0.1)
	if _midiendo and duracion_chorro_s <= 0.0:
		duracion_chorro_s = nivel / caudal
	var sale_ml := minf(nivel, caudal * delta)
	var sale := contenido.sacar(sale_ml)
	chorro_visible = true
	if nivel_ml() <= 1.0e-6 and _entrado_frame_ml > 0.0:
		# Se vacía, pero sigue entrando (destapada mientras se vierte): el hilo no se corta.
		return sale
	if nivel_ml() <= 1.0e-6:
		chorro_visible = false
		gotas_visibles = _cfg.segundos_gotas > 0.0
		_gotas_restantes_s = _cfg.segundos_gotas
		_rebosada = false
		if _midiendo:
			_corte_s = _reloj_s - delta + sale_ml / caudal
			_midiendo = false
	return sale


func _pulsar_cronometro() -> void:
	if not cronometro_corriendo:
		cronometro_corriendo = true
		_inicio_cronometro_s = _reloj_s
		cronometro_s = 0.0
		return
	cronometro_corriendo = false
	cronometro_s = _reloj_s - _inicio_cronometro_s
	_terminar_medida()


func _terminar_medida() -> void:
	if not _hubo_chorro:
		# Sin hilo no hay nada que medir: se vuelve a empezar sin contar como medida.
		cronometro_s = 0.0
		return
	var medido := cronometro_s
	var real := (_corte_s - _inicio_chorro_s) if _corte_s >= 0.0 else duracion_chorro_s
	var valida := true
	var motivo := ""
	if not _llena_al_soltar:
		valida = false
		motivo = "la copa no estaba llena (llénala hasta que rebose por el canal)"
	elif not _tapada_bastante:
		valida = false
		motivo = "el orificio no estuvo tapado %s s antes de soltar" % String.num(_cfg.segundos_tapado_minimo, 0)
	elif _vertido_durante:
		valida = false
		motivo = "seguiste vertiendo en la copa durante la medida"
	elif _corte_s < 0.0:
		valida = false
		motivo = "paraste el cronómetro antes de que se cortara el hilo"
	medida_hecha.emit(medido, real, valida, motivo)
	# Lista para otra medida (hay que volver a tapar y llenar la copa).
	_olvidar_medida()


## true si el tiempo medido está dentro del error que se da por bueno.
func es_buena(medido_s: float, real_s: float) -> bool:
	return absf(medido_s - real_s) <= _cfg.error_maximo_medida_s
