class_name AnalizadorPasadasTutorial
extends RefCounted
## Detecta en directo las pasadas que el alumno va terminando, para dar
## respuesta al momento (tutorial y línea de la siguiente pasada).
##
## Usa la misma detección de pasadas y el mismo cálculo de solape que la
## evaluación (MetricasTecnica, de evaluation/): lo que el tutorial dice de una
## pasada es lo mismo que contará en la nota.
##
## Para que el coste no crezca con la duración de la práctica, solo guarda una
## ventana de telemetría: la última pasada terminada (para calcular el solape de
## la siguiente) y lo que ha venido después. Los ratos con el gatillo suelto se
## resumen en dos muestras (no cambian nada en la detección de pasadas).
##
## Cada pasada terminada se devuelve como un diccionario con lo que da
## MetricasTecnica ("inicio_s", "fin_s", "longitud_m", "distancia_media_m",
## "velocidad_media_m_s", "angulo_medio_grados", "anchura_abanico_m" y, si se pudo
## comparar con la anterior, "solape_anterior_pct") y además:
##   "indice": orden de la pasada en la práctica (0 = la primera)
##   "variacion_velocidad_pct": desviación típica / media de la velocidad sobre la pieza (%)
##   "desviacion_lateral_m": lo máximo que se separa de la recta entre su principio y su fin
##   "inclinacion_grados": ángulo de la pasada con la horizontal
##   "arranque_sobre_pieza" / "parada_sobre_pieza": si el gatillo se apretó / soltó
##       con la pistola apuntando a la pieza (mala técnica)
##   "inicio_m", "fin_m", "centro_m": puntos de impacto (globales, m)
##   "direccion": dirección de avance (vector unitario global)
##   "normal": normal media de la superficie

## Con el gatillo apretado, cada cuánto se mira si una pasada ha terminado por un
## cambio de sentido sin soltar el gatillo (s). Ajuste del programa, no de pintura.
const INTERVALO_ANALISIS_S := 0.2

## Con en_segundo_plano: pasadas que han terminado (las mismas que devolvería
## anadir_muestra()). Se emite en el hilo principal, unos frames después.
signal pasadas_terminadas(nuevas: Array[Dictionary])

## true: el análisis (detectar pasadas y calcular su solape en toda la ventana, varios
## ms en GDScript y más en las Pico) se hace en otro hilo, y las pasadas llegan con
## pasadas_terminadas en vez de como resultado de anadir_muestra(). Lo usa
## ControladorTutorial; los tests de la lógica lo usan sin hilo.
var en_segundo_plano: bool = false

var criterios: CriteriosEvaluacion = null
var pistola: FichaPistola = null
## Pasadas terminadas en esta práctica, en orden.
var pasadas: Array[Dictionary] = []

## Ventana de telemetría (copias de las muestras).
var _muestras: Array[TelemetriaPistola] = []
var _ultimo_inicio_s: float = -INF
var _hay_pasada_en_ventana: bool = false
var _gatillo_anterior: bool = false
var _t_ultimo_analisis: float = -INF
## Análisis en marcha en otro hilo (null si no hay) y si se ha pedido otro mientras tanto.
var _tarea: TareaSegundoPlano = null
var _otro_pendiente: bool = false


func _init(criterios_evaluacion: CriteriosEvaluacion, ficha_pistola: FichaPistola) -> void:
	criterios = criterios_evaluacion
	pistola = ficha_pistola


func reiniciar() -> void:
	_tarea = null
	_otro_pendiente = false
	pasadas.clear()
	_muestras.clear()
	_ultimo_inicio_s = -INF
	_hay_pasada_en_ventana = false
	_gatillo_anterior = false
	_t_ultimo_analisis = -INF


## Muestras que hay ahora en la ventana (para los tests).
func muestras_en_ventana() -> int:
	return _muestras.size()


## Añade una muestra de telemetría. Devuelve las pasadas que han terminado con
## ella (normalmente ninguna; una al soltar el gatillo o al cambiar de sentido).
func anadir_muestra(muestra: TelemetriaPistola) -> Array[Dictionary]:
	var nuevas: Array[Dictionary] = []
	if muestra == null or criterios == null:
		return nuevas
	# gun/ crea una muestra nueva en cada frame y no la vuelve a tocar: no hace falta copiarla.
	var copia := muestra
	var n := _muestras.size()
	if not copia.gatillo_pulsado and n >= 2 and not _muestras[n - 1].gatillo_pulsado and not _muestras[n - 2].gatillo_pulsado:
		# Gatillo suelto un rato: basta con la muestra de soltar y la más reciente.
		_muestras[n - 1] = copia
	else:
		_muestras.append(copia)
	var soltado := _gatillo_anterior and not copia.gatillo_pulsado
	var toca := copia.gatillo_pulsado and copia.tiempo_s - _t_ultimo_analisis >= INTERVALO_ANALISIS_S
	_gatillo_anterior = copia.gatillo_pulsado
	if soltado or toca:
		_t_ultimo_analisis = copia.tiempo_s
		if en_segundo_plano:
			_lanzar_analisis()
		else:
			nuevas = _analizar()
	return nuevas


## Cierra lo que quede pendiente (p. ej. al terminar la práctica con el gatillo
## apretado) y devuelve las pasadas que salgan.
func cerrar() -> Array[Dictionary]:
	# Lo que esté analizándose en otro hilo, antes (sale por pasadas_terminadas).
	esperar_analisis()
	if _muestras.is_empty():
		var ninguna: Array[Dictionary] = []
		return ninguna
	var ultima := _muestras[_muestras.size() - 1].duplicate() as TelemetriaPistola
	ultima.gatillo_pulsado = false
	ultima.caudal_ml_min = 0.0
	ultima.tiempo_s += 1.0 / 90.0
	_muestras.append(ultima)
	_gatillo_anterior = false
	return _analizar()


## Espera (bloqueando) al análisis que esté en marcha en otro hilo. Sus pasadas salen
## por pasadas_terminadas, como siempre. Al cerrar y en los tests.
func esperar_analisis() -> void:
	while _tarea != null:
		var tarea := _tarea
		tarea.esperar()
		if _tarea == tarea:
			# Ya había avisado antes y se procesó: no debería pasar, pero que no se cuelgue.
			_tarea = null


func _lanzar_analisis() -> void:
	if _tarea != null:
		_otro_pendiente = true
		return
	_otro_pendiente = false
	_tarea = TareaSegundoPlano.lanzar(_trabajo(_muestras.duplicate(), criterios, pistola), "tutorial: pasadas")
	_tarea.terminada.connect(_al_terminar_tarea.bind(_tarea))


func _al_terminar_tarea(salida: Variant, tarea: TareaSegundoPlano) -> void:
	if tarea != _tarea:
		return
	var nuevas := _procesar(salida)
	if not nuevas.is_empty():
		pasadas_terminadas.emit(nuevas)
	if _otro_pendiente:
		_lanzar_analisis()


## El cálculo pesado, para otro hilo: solo datos (copias de la ventana).
static func _trabajo(muestras: Array[TelemetriaPistola], criterios_: CriteriosEvaluacion,
		pistola_: FichaPistola) -> Callable:
	return func() -> Dictionary:
		return _calcular(muestras, criterios_, pistola_)


## Pasadas de la ventana ya completadas (ver _completar). Solo datos.
static func _calcular(muestras: Array[TelemetriaPistola], criterios_: CriteriosEvaluacion,
		pistola_: FichaPistola) -> Dictionary:
	var dts := MetricasTecnica.duraciones(muestras, criterios_)
	var calculo := MetricasTecnica.calcular(muestras, dts, criterios_, pistola_)
	var lista: Array[Dictionary] = []
	for pasada: Dictionary in calculo["pasadas"]:
		var completa := _completar(muestras, pasada, dts)
		completa["indices"] = pasada["indices"]
		lista.append(completa)
	return {"n": muestras.size(), "pasadas": lista}


## Con lo calculado (aquí o en otro hilo): apunta las pasadas nuevas y recorta la ventana.
func _procesar(salida: Variant) -> Array[Dictionary]:
	_tarea = null
	var nuevas: Array[Dictionary] = []
	if not salida is Dictionary:
		return nuevas
	var n := int(salida["n"])
	var ultima_cerrada: Dictionary = {}
	for pasada: Dictionary in salida["pasadas"]:
		var indices: PackedInt32Array = pasada["indices"]
		# Sigue abierta si llega hasta la última muestra (gatillo aún apretado).
		if indices[indices.size() - 1] >= n - 1:
			continue
		ultima_cerrada = pasada
		if float(pasada["inicio_s"]) <= _ultimo_inicio_s:
			continue
		var completa := pasada.duplicate()
		completa.erase("indices")
		completa["indice"] = pasadas.size()
		pasadas.append(completa)
		nuevas.append(completa)
	if not ultima_cerrada.is_empty():
		_ultimo_inicio_s = maxf(_ultimo_inicio_s, float(ultima_cerrada["inicio_s"]))
		_recortar((ultima_cerrada["indices"] as PackedInt32Array)[0])
		_hay_pasada_en_ventana = true
	elif not _hay_pasada_en_ventana and n >= 1 and n <= _muestras.size() and not _muestras[n - 1].gatillo_pulsado:
		# Nada que conservar: tramos demasiado cortos para ser pasada.
		_recortar(n - 1)
	return nuevas


func _analizar() -> Array[Dictionary]:
	var nuevas: Array[Dictionary] = []
	if _muestras.size() < 2:
		return nuevas
	return _procesar(_calcular(_muestras, criterios, pistola))


func _recortar(desde: int) -> void:
	if desde > 0:
		_muestras = _muestras.slice(desde)


## Añade a la pasada de MetricasTecnica lo que necesita el tutorial. Solo datos.
static func _completar(ventana: Array[TelemetriaPistola], pasada: Dictionary, dts: PackedFloat32Array) -> Dictionary:
	var indices: PackedInt32Array = pasada["indices"]
	var completa := {}
	for clave: String in ["inicio_s", "fin_s", "longitud_m", "distancia_media_m", "velocidad_media_m_s",
			"angulo_medio_grados", "anchura_abanico_m", "solape_anterior_pct", "separacion_anterior_m"]:
		if pasada.has(clave):
			completa[clave] = pasada[clave]
	var sobre := PackedInt32Array()
	for i: int in indices:
		if ventana[i].apunta_a_pieza:
			sobre.append(i)
	var inicio := ventana[sobre[0]].punto_impacto_m
	var fin := ventana[sobre[sobre.size() - 1]].punto_impacto_m
	var direccion := (fin - inicio).normalized()
	var normal := Vector3.ZERO
	var centro := Vector3.ZERO
	var peso := 0.0
	var suma_v := 0.0
	var suma_v2 := 0.0
	for i: int in sobre:
		var m := ventana[i]
		normal += m.normal_superficie if m.normal_superficie != Vector3.ZERO else -m.direccion
		centro += m.punto_impacto_m
		var p := maxf(dts[i], 0.0)
		var v := m.rapidez_m_s()
		peso += p
		suma_v += v * p
		suma_v2 += v * v * p
	normal = normal.normalized()
	centro /= float(sobre.size())
	var media_v := suma_v / peso if peso > 0.0 else 0.0
	var desviacion_v := sqrt(maxf(suma_v2 / peso - media_v * media_v, 0.0)) if peso > 0.0 else 0.0
	var lateral := normal.cross(direccion)
	var desviacion_lateral := 0.0
	if lateral.length_squared() > 1e-10:
		lateral = lateral.normalized()
		for i: int in sobre:
			desviacion_lateral = maxf(desviacion_lateral, absf((ventana[i].punto_impacto_m - inicio).dot(lateral)))
	completa["variacion_velocidad_pct"] = 100.0 * desviacion_v / media_v if media_v > 0.0 else 0.0
	completa["desviacion_lateral_m"] = desviacion_lateral
	completa["inclinacion_grados"] = rad_to_deg(asin(clampf(absf(direccion.dot(Vector3.UP)), 0.0, 1.0)))
	completa["arranque_sobre_pieza"] = ventana[indices[0]].apunta_a_pieza
	completa["parada_sobre_pieza"] = ventana[indices[indices.size() - 1]].apunta_a_pieza
	completa["inicio_m"] = inicio
	completa["fin_m"] = fin
	completa["centro_m"] = centro
	completa["direccion"] = direccion
	completa["normal"] = normal
	return completa
