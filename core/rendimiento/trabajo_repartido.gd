class_name TrabajoRepartido
extends RefCounted
## Trabajo que tiene que hacerse en el hilo principal (toca nodos, la GPU o el
## EventBus) y que es demasiado largo para un solo frame: se reparte en pasos y
## en cada frame se hacen los que caben en el presupuesto (ms).
##
## Uso:
##     var trabajo := TrabajoRepartido.new("recuperación", total_pasos, func(i: int) -> void: ...)
##     trabajo.terminado.connect(...)
##     trabajo.iniciar()
## El paso i se llama una vez para cada i de 0 a total − 1, en orden. Lo que es
## solo cálculo (sin nodos) va mejor en una TareaSegundoPlano.

## Tras cada frame con trabajo: pasos hechos de los totales.
signal progreso(hechos: int, total: int)
## Se han hecho todos los pasos.
signal terminado

## Nombre para el perfilado (autoload Rendimiento).
var nombre: String = ""
## Milisegundos de trabajo por frame como máximo. Al menos se hace un paso por frame.
var presupuesto_ms: float = 2.0
## Pasos por frame como máximo (0 = sin límite: solo manda el presupuesto). Sirve
## cuando cada paso tiene un coste que no se ve en el reloj del hilo principal (GPU).
var maximo_pasos_por_frame: int = 0

var _total: int = 0
var _hechos: int = 0
var _paso: Callable
var _activo: bool = false
var _cancelado: bool = false
var _avisado: bool = false

## Trabajos en marcha (los mantiene vivos mientras están conectados al árbol).
static var _en_marcha: Array[TrabajoRepartido] = []


func _init(nombre_trabajo: String, total_pasos: int, paso: Callable, presupuesto: float = 2.0) -> void:
	nombre = nombre_trabajo
	_total = maxi(total_pasos, 0)
	_paso = paso
	presupuesto_ms = presupuesto


## Empieza a avanzar solo, un trozo en cada frame (antes de los _process de los nodos).
func iniciar() -> void:
	if esta_terminado():
		_terminar()
		return
	if _activo or _cancelado:
		return
	_activo = true
	_en_marcha.append(self)
	var arbol := Engine.get_main_loop() as SceneTree
	if arbol != null:
		arbol.process_frame.connect(_al_frame)


## Hace los pasos que caben en el presupuesto. Devuelve true si aún queda trabajo.
## Normalmente se llama sola en cada frame tras iniciar(); los tests la llaman a mano.
func avanzar_frame() -> bool:
	if _cancelado or esta_terminado():
		return false
	var inicio := Time.get_ticks_usec()
	var limite_us := int(presupuesto_ms * 1000.0)
	var en_este_frame := 0
	while _hechos < _total:
		_paso.call(_hechos)
		_hechos += 1
		en_este_frame += 1
		if maximo_pasos_por_frame > 0 and en_este_frame >= maximo_pasos_por_frame:
			break
		if Time.get_ticks_usec() - inicio >= limite_us:
			break
	var arbol := Engine.get_main_loop() as SceneTree
	var rendimiento: Node = arbol.root.get_node_or_null(^"Rendimiento") if arbol != null else null
	if rendimiento != null:
		rendimiento.anotar(nombre, inicio)
	progreso.emit(_hechos, _total)
	return _hechos < _total


## Hace ya todo lo que falta (bloquea). Para tests y emergencias.
func completar_ya() -> void:
	while avanzar_frame():
		pass
	if esta_terminado():
		_terminar()


## Deja de avanzar; no emite `terminado`.
func cancelar() -> void:
	_cancelado = true
	_desconectar()


func esta_terminado() -> bool:
	return _hechos >= _total and not _cancelado


func esta_cancelado() -> bool:
	return _cancelado


func pasos_hechos() -> int:
	return _hechos


func pasos_totales() -> int:
	return _total


static func en_marcha() -> int:
	return _en_marcha.size()


func _al_frame() -> void:
	if not avanzar_frame():
		if esta_terminado():
			_terminar()
		else:
			_desconectar()


func _terminar() -> void:
	_desconectar()
	if _avisado:
		return
	_avisado = true
	terminado.emit()


func _desconectar() -> void:
	_activo = false
	var arbol := Engine.get_main_loop() as SceneTree
	if arbol != null and arbol.process_frame.is_connected(_al_frame):
		arbol.process_frame.disconnect(_al_frame)
	_en_marcha.erase(self)
