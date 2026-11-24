class_name CopaViscosidad
extends RefCounted
## Medir la viscosidad con la copa Ford 4 sobre su trípode (fase 3d, paso «Medir la viscosidad con la copa»), como en el taller, con el
## cronómetro AUTOMÁTICO (petición de Fede, nov 2026). Es una máquina de estados sin nodos, para probarla en headless con gestos sintéticos:
##
##   1. Con la mano libre se TAPA el orificio por debajo (la mano a menos de distancia_tapar_orificio_m de él). Destapado, lo que entra
##      en la copa sale por el orificio: la copa se vacía y no se llena.
##   2. Se vierte la mezcla del vaso en la copa (el mismo vertido que las latas). Está llena cuando rebosa por el canal: lo que sobra
##      cae a la bandeja (rebosado_ml).
##   3. Se SUELTA la mano del orificio: sale el hilo (a un caudal de capacidad ÷ viscosidad, así que llena dura justo la viscosidad de la
##      mezcla en segundos). Si la copa estaba llena hasta el borde, el cronómetro ARRANCA SOLO; si no, no se mide y avisa
##      («Llena la copa hasta que rebose»: aviso_pedido("copa_llena_rebosar")).
##   4. El cronómetro se PARA SOLO cuando la copa se vacía (el hilo se corta, en el instante exacto) y sale la medida.
##   5. Volver a tapar el orificio mientras mide la ANULA (aviso_pedido("copa_medicion_anulada")): hay que volver a llenarla.
##
## El gatillo no interviene en nada: pulsarlo no arranca, no para ni anula la medida (actualizar() ni siquiera lo recibe). La medida no vale
## si se sigue vertiendo en la copa mientras mide. Lo que sale por el orificio lo devuelve actualizar() para que quien la usa lo eche donde
## caiga (el vaso de recogida). Medir NO cambia la pintura: lo que la cambia es la viscosidad de la mezcla (ModeloMezcla). Los valores
## salen de data/rutina/.

enum Fase { VACIA, LLENANDO, LLENA, CHORRO, GOTAS }

## Se ha completado una medida: segundos medidos (los del cronómetro), segundos reales del hilo, si vale y por qué no.
signal medida_hecha(medido_s: float, real_s: float, valida: bool, motivo: String)
## Hay que avisar al alumno (clave del texto de data/rutina/: "copa_llena_rebosar" o "copa_medicion_anulada").
signal aviso_pedido(clave: String)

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
var _rebosada: bool = false
var _entrado_frame_ml: float = 0.0
# La medida en curso (desde que se suelta la copa llena).
var _midiendo: bool = false
var _inicio_s: float = -1.0
var _vertido_durante: bool = false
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


## true mientras el cronómetro está midiendo (la copa se vacía tras soltarla llena).
func midiendo() -> bool:
	return _midiendo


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
	_rebosada = false
	_entrado_frame_ml = 0.0
	_midiendo = false
	_inicio_s = -1.0
	_vertido_durante = false
	_gotas_restantes_s = 0.0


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
## Devuelve lo que ha salido por el orificio en este fotograma (ml de cada componente).
func actualizar(delta: float, tapada_ahora: bool, viscosidad_s: float) -> Dictionary:
	_reloj_s += delta
	if _entrado_frame_ml > 0.0 and _midiendo:
		_vertido_durante = true
	var sale := {}
	if tapada_ahora:
		if not tapada and _midiendo:
			_anular()
		chorro_visible = false
	else:
		if tapada and nivel_ml() > 0.0:
			_soltar()
		sale = _vaciar(delta, viscosidad_s)
	tapada = tapada_ahora
	_entrado_frame_ml = 0.0
	if cronometro_corriendo:
		cronometro_s = _reloj_s - _inicio_s
		tiempo_chorro_s = cronometro_s
	if gotas_visibles:
		_gotas_restantes_s -= delta
		if _gotas_restantes_s <= 0.0:
			gotas_visibles = false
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


## Se retira la mano con mezcla en la copa: sale el hilo. Llena hasta el borde: el cronómetro arranca solo. Si no, aviso y no se mide.
func _soltar() -> void:
	_vertido_durante = false
	if not esta_llena():
		_rebosada = false
		aviso_pedido.emit("copa_llena_rebosar")
		return
	_rebosada = false
	_midiendo = true
	_inicio_s = _reloj_s
	cronometro_corriendo = true
	cronometro_s = 0.0
	tiempo_chorro_s = 0.0
	duracion_chorro_s = 0.0


## Se vuelve a tapar mientras mide: la medida se anula (el cronómetro se para a cero y hay que volver a llenar la copa).
func _anular() -> void:
	_midiendo = false
	cronometro_corriendo = false
	cronometro_s = 0.0
	tiempo_chorro_s = 0.0
	_vertido_durante = false
	aviso_pedido.emit("copa_medicion_anulada")


## Destapada: sale mezcla por el orificio a capacidad ÷ viscosidad (ml/s). Al vaciarse se corta el hilo (con el instante exacto) y, si se
## estaba midiendo, el cronómetro se para ahí.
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
			_terminar(_reloj_s - delta + sale_ml / caudal)
	return sale


## El hilo se ha cortado en el instante `corte_s` con el cronómetro en marcha: se para ahí (lo medido es lo que dura de verdad el hilo).
func _terminar(corte_s: float) -> void:
	_midiendo = false
	cronometro_corriendo = false
	cronometro_s = corte_s - _inicio_s
	tiempo_chorro_s = cronometro_s
	var valida := not _vertido_durante
	var motivo := "" if valida else "seguiste vertiendo en la copa durante la medida"
	_vertido_durante = false
	medida_hecha.emit(cronometro_s, cronometro_s, valida, motivo)
