class_name TareaSegundoPlano
extends RefCounted
## Trabajo pesado que se hace en otro hilo (WorkerThreadPool de Godot) para que
## el hilo principal, el que dibuja las gafas, no se pare. Al acabar avisa en el
## hilo principal con la señal `terminada`.
##
## Uso:
##     var tarea := TareaSegundoPlano.lanzar(trabajo, "evaluación")
##     tarea.terminada.connect(func(resultado: Variant) -> void: ...)
##
## Reglas del trabajo (el Callable):
##   - No puede tocar nodos del árbol, ni el EventBus, ni la GPU: solo datos
##     (Resources, arrays, Image, ficheros). Lo que haya que hacer con nodos se
##     hace al recibir `terminada`.
##   - Los datos que recibe no deben cambiar mientras trabaja: pasarle copias o
##     datos que ya nadie modifica.
##   - Mejor crearlo en una función estática (una lambda dentro de un método de un
##     nodo deja de ser válida si el nodo se borra antes de que acabe).
##   - Si falla (error de script), `resultado` queda en null: quien lo reciba debe
##     contar con ello. Nunca se queda colgada.
##
## Carriles: las tareas con el mismo `carril` se hacen de una en una y en orden
## (p. ej. todas las escrituras del mismo fichero). Sin carril, en paralelo.
##
## El autoload Rendimiento llama a sondear() en cada frame para entregar los
## resultados; esperar() y esperar_todas() bloquean (tests y cierre del programa).

## Ya ha acabado. Se emite en el hilo principal. resultado = lo que devolvió el trabajo.
signal terminada(resultado: Variant)

## Nombre para la consola y el perfilado (p. ej. "evaluación").
var nombre: String = ""
## Carril (vacío = ninguno).
var carril: String = ""
## Lo que devolvió el trabajo (null hasta que termina o si falló).
var resultado: Variant = null
## Milisegundos que tardó el trabajo en su hilo (no cuenta la espera en la cola).
var duracion_ms: float = 0.0

var _trabajo: Callable
var _id: int = -1
var _avisada: bool = false

## Tareas lanzadas o en cola que aún no han avisado (las mantiene vivas).
static var _pendientes: Array[TareaSegundoPlano] = []
## Carril -> tarea en marcha en ese carril.
static var _activas_por_carril: Dictionary = {}
## Carril -> lista de tareas esperando turno.
static var _colas: Dictionary = {}


## Lanza un trabajo en otro hilo. Devuelve la tarea (para conectarse a `terminada`).
static func lanzar(trabajo: Callable, nombre_tarea: String = "", carril_tarea: String = "") -> TareaSegundoPlano:
	var tarea := TareaSegundoPlano.new()
	tarea.nombre = nombre_tarea
	tarea.carril = carril_tarea
	tarea._trabajo = trabajo
	_pendientes.append(tarea)
	if carril_tarea.is_empty() or not _activas_por_carril.has(carril_tarea):
		tarea._arrancar()
	else:
		if not _colas.has(carril_tarea):
			_colas[carril_tarea] = []
		(_colas[carril_tarea] as Array).append(tarea)
	return tarea


## Entrega los resultados de las tareas acabadas (hilo principal). La llama el
## autoload Rendimiento en cada frame.
static func sondear() -> void:
	if _pendientes.is_empty():
		return
	for tarea: TareaSegundoPlano in _pendientes.duplicate():
		if tarea._id >= 0 and WorkerThreadPool.is_task_completed(tarea._id):
			tarea._finalizar()


## Número de tareas que aún no han avisado (lanzadas o en cola).
static func pendientes() -> int:
	return _pendientes.size()


## Espera (bloqueando) a que acaben todas. Para los tests y al cerrar el programa.
static func esperar_todas() -> void:
	while not _pendientes.is_empty():
		_pendientes[0].esperar()


## true cuando ya ha acabado y ha avisado con `terminada`.
func esta_terminada() -> bool:
	return _avisada


## Espera (bloqueando el hilo principal) a que acabe y devuelve el resultado.
## Solo para tests y para el cierre del programa: en juego, usar `terminada`.
func esperar() -> Variant:
	if _avisada:
		return resultado
	# En cola: antes tienen que acabar las tareas que van delante en su carril.
	while _id < 0:
		var delante: TareaSegundoPlano = _activas_por_carril.get(carril)
		if delante == null:
			(_colas.get(carril, []) as Array).erase(self)
			_arrancar()
		else:
			delante.esperar()
	_finalizar()
	return resultado


func _arrancar() -> void:
	if not carril.is_empty():
		_activas_por_carril[carril] = self
	_id = WorkerThreadPool.add_task(_ejecutar, false, "Simulador: %s" % nombre)


## Se ejecuta en el hilo del WorkerThreadPool.
func _ejecutar() -> void:
	var inicio := Time.get_ticks_usec()
	if _trabajo.is_valid():
		resultado = _trabajo.call()
	duracion_ms = (Time.get_ticks_usec() - inicio) / 1000.0


func _finalizar() -> void:
	if _avisada:
		return
	# Obligatorio con WorkerThreadPool: libera la tarea (y garantiza ver su resultado).
	WorkerThreadPool.wait_for_task_completion(_id)
	_avisada = true
	_trabajo = Callable()
	_pendientes.erase(self)
	if not carril.is_empty():
		if _activas_por_carril.get(carril) == self:
			_activas_por_carril.erase(carril)
		var cola: Array = _colas.get(carril, [])
		if not cola.is_empty():
			var siguiente: TareaSegundoPlano = cola.pop_front()
			if cola.is_empty():
				_colas.erase(carril)
			siguiente._arrancar()
	terminada.emit(resultado)
