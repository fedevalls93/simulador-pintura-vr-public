class_name CopaViscosidad
extends RefCounted
## Medir la viscosidad con la copa Ford 4 (fase 3d, paso «Medir la viscosidad con la copa»). Es una máquina de
## estados sin nodos, para probarla en headless con gestos sintéticos:
##
##   1. Se sumerge la copa en el vaso (su centro sobre el vaso y un buen trozo de la copa bajo el líquido) y se
##      mantiene un rato: se llena.
##   2. Se saca: al salir del líquido empieza el chorro, que dura exactamente la viscosidad de la mezcla (en
##      segundos). Al acabar, el hilo pasa a gotas.
##   3. El cronómetro (el gatillo de la mano que NO lleva la copa) arranca y para: se arranca al sacar la copa y
##      se para cuando el chorro se corta.
##   4. La medida «vale» si la copa se ha mantenido derecha (por debajo de una inclinación) y encima del vaso
##      mientras corría el chorro. Se compara con el tiempo real de la mezcla.
##
## Medir NO cambia la pintura: lo que la cambia es la viscosidad de la mezcla. Lo que se mide sirve para
## corregirla (más diluyente) y volver a medir. Los valores salen de data/rutina/.

enum Fase { REPOSO, LLENANDO, LLENA, CHORRO, GOTAS }

## Se ha completado una medida: segundos medidos, segundos reales de la mezcla, si vale y por qué no.
signal medida_hecha(medido_s: float, real_s: float, valida: bool, motivo: String)

var fase: Fase = Fase.REPOSO
## Cronómetro en marcha y su tiempo (s): corriendo, lo que lleva; parado, lo que marcó.
var cronometro_corriendo: bool = false
var cronometro_s: float = 0.0
## true mientras sale el hilo del chorro (para dibujarlo) y mientras caen gotas.
var chorro_visible: bool = false
var gotas_visibles: bool = false
## Tiempo (s) que lleva el chorro (0 si no ha empezado) y lo que dura de verdad (viscosidad de la mezcla al sacar la copa).
var tiempo_chorro_s: float = 0.0
var duracion_chorro_s: float = 0.0
## Fracción de la copa (0–1) que está bajo el líquido.
var inmersion: float = 0.0

var _cfg: ConfiguracionRutina = null
var _reloj_s: float = 0.0
var _sumergida_s: float = 0.0
var _llena: bool = false
var _inicio_chorro_s: float = -1.0
var _corte_s: float = -1.0
var _inicio_cronometro_s: float = -1.0
var _inclinacion_maxima: float = 0.0
var _fuera_s: float = 0.0
var _hubo_chorro: bool = false
var _gotas_restantes_s: float = 0.0


func _init(cfg: ConfiguracionRutina) -> void:
	_cfg = cfg


## true si la copa se ha llenado y aún no se ha usado.
func esta_llena() -> bool:
	return _llena


## Deja la copa como al principio (otra medida desde cero).
func reiniciar() -> void:
	fase = Fase.REPOSO
	cronometro_corriendo = false
	cronometro_s = 0.0
	chorro_visible = false
	gotas_visibles = false
	tiempo_chorro_s = 0.0
	duracion_chorro_s = 0.0
	inmersion = 0.0
	_sumergida_s = 0.0
	_llena = false
	_inicio_chorro_s = -1.0
	_corte_s = -1.0
	_inicio_cronometro_s = -1.0
	_inclinacion_maxima = 0.0
	_fuera_s = 0.0
	_hubo_chorro = false
	_gotas_restantes_s = 0.0


## Avanza un fotograma.
##   fondo: centro del fondo de la copa (global) y eje: hacia dónde apunta su boca (+Y de la copa).
##   centro_vaso: centro del fondo del vaso (global) y nivel_y: altura (global) de la superficie del líquido.
##   viscosidad_s: la de la mezcla ahora. gatillo_cronometro: true si el gatillo de la otra mano se ha pulsado
##   en ESTE fotograma (el cambio de suelto a apretado).
func actualizar(delta: float, fondo: Vector3, eje: Vector3, centro_vaso: Vector3, nivel_y: float, viscosidad_s: float,
		gatillo_cronometro: bool) -> void:
	_reloj_s += delta
	var horizontal := Vector2(fondo.x - centro_vaso.x, fondo.z - centro_vaso.z).length()
	var sobre_el_vaso := horizontal <= _cfg.tolerancia_vertido_m
	inmersion = clampf((nivel_y - fondo.y) / _cfg.alto_copa_m, 0.0, 1.0) if sobre_el_vaso else 0.0
	var sumergida := inmersion >= _cfg.inmersion_llenado
	if cronometro_corriendo:
		cronometro_s = _reloj_s - _inicio_cronometro_s

	match fase:
		Fase.REPOSO, Fase.LLENANDO, Fase.LLENA:
			_actualizar_llenado(delta, sumergida)
		Fase.CHORRO:
			_actualizar_chorro(delta, sobre_el_vaso, eje)
		Fase.GOTAS:
			_gotas_restantes_s -= delta
			if _gotas_restantes_s <= 0.0:
				gotas_visibles = false
			if sumergida:
				# Se vuelve a meter la copa sin haber parado el cronómetro: otra llenada (el cronómetro sigue como está).
				_hubo_chorro = false
				gotas_visibles = false
				_sumergida_s = 0.0
				fase = Fase.REPOSO
	# Con la copa llena y fuera del líquido empieza el chorro (también si ya se había llenado y se ha vuelto a meter).
	if (fase == Fase.LLENA) and not sumergida and fondo.y > nivel_y:
		_empezar_chorro(viscosidad_s)
	if gatillo_cronometro:
		_pulsar_cronometro()


func _actualizar_llenado(delta: float, sumergida: bool) -> void:
	if sumergida:
		_sumergida_s += delta
		if _llena:
			fase = Fase.LLENA
		elif _sumergida_s >= _cfg.segundos_llenado:
			_llena = true
			fase = Fase.LLENA
		else:
			fase = Fase.LLENANDO
	else:
		_sumergida_s = 0.0
		fase = Fase.LLENA if _llena else Fase.REPOSO


func _empezar_chorro(viscosidad_s: float) -> void:
	fase = Fase.CHORRO
	_hubo_chorro = true
	_llena = false
	_inicio_chorro_s = _reloj_s
	_corte_s = -1.0
	duracion_chorro_s = viscosidad_s
	tiempo_chorro_s = 0.0
	chorro_visible = true
	gotas_visibles = false
	_inclinacion_maxima = 0.0
	_fuera_s = 0.0


func _actualizar_chorro(delta: float, sobre_el_vaso: bool, eje: Vector3) -> void:
	tiempo_chorro_s = _reloj_s - _inicio_chorro_s
	_inclinacion_maxima = maxf(_inclinacion_maxima, Vertido.inclinacion_grados(eje))
	if not sobre_el_vaso:
		_fuera_s += delta
	if tiempo_chorro_s >= duracion_chorro_s:
		_corte_s = _inicio_chorro_s + duracion_chorro_s
		tiempo_chorro_s = duracion_chorro_s
		chorro_visible = false
		fase = Fase.GOTAS
		_gotas_restantes_s = _cfg.segundos_gotas
		gotas_visibles = _gotas_restantes_s > 0.0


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
		# Sin chorro no hay nada que medir: se vuelve a empezar sin contar como medida.
		cronometro_s = 0.0
		return
	var medido := cronometro_s
	var real := duracion_chorro_s
	var valida := true
	var motivo := ""
	if _inclinacion_maxima > _cfg.inclinacion_maxima_copa_grados:
		valida = false
		motivo = "copa inclinada %s°" % String.num(_inclinacion_maxima, 0)
	elif _fuera_s > _cfg.segundos_fuera_tolerancia:
		valida = false
		motivo = "la copa se salió de encima del vaso"
	elif _corte_s < 0.0:
		valida = false
		motivo = "paraste el cronómetro antes de que se cortara el chorro"
	medida_hecha.emit(medido, real, valida, motivo)
	# Lista para otra medida (hay que volver a llenar la copa).
	var cuerpo := cronometro_s
	reiniciar()
	cronometro_s = cuerpo


## true si el tiempo medido está dentro del error que se da por bueno.
func es_buena(medido_s: float, real_s: float) -> bool:
	return absf(medido_s - real_s) <= _cfg.error_maximo_medida_s
