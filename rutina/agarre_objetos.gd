class_name AgarreObjetos
extends RefCounted
## Coger y soltar objetos con las manos, sin física (fase 3d). Cada objeto tiene un punto de agarre y un sitio en la
## mesa. Se coge con el agarre (squeeze) por encima de un umbral si la mano está a menos de un radio del punto de
## agarre (el más cercano, si hay varios) y se suelta por debajo de otro umbral más bajo (histéresis: no se cae por
## apretar un poco menos). Solo se coge al APRETAR (cuando el agarre cruza el umbral con la mano cerca), no al
## acercar una mano que ya estaba apretada. Mientras se lleva, el objeto sigue la pose de la mano con el desfase que
## tenía al cogerlo. Al soltarlo vuelve solo a su sitio en `segundos_volver_al_sitio`: nada se cae al suelo.
## Cualquier mano coge cualquier objeto.
##
## Es lógica pura (sin nodos): recibe una EntradaMano por mano y fotograma. Con gafas la rellena cada mando y en
## escritorio un adaptador con el ratón, y el resultado es el mismo. Los valores salen de data/rutina/.

## Se ha cogido o soltado un objeto.
signal cogido(id: StringName, mano: StringName)
signal soltado(id: StringName, mano: StringName)


## Un objeto que se puede coger.
class Objeto extends RefCounted:
	var id: StringName
	## Dónde está ahora (global).
	var pose: Transform3D
	## Dónde vuelve al soltarlo (global).
	var sitio: Transform3D
	## Punto de agarre en el sistema del propio objeto.
	var punto_agarre: Vector3
	## Mano que lo lleva (vacío = nadie).
	var mano: StringName = &""
	var desfase: Transform3D = Transform3D.IDENTITY
	var volviendo: bool = false
	## Si no está vacío, solo esa mano lo coge (la pistola: solo la mano de la pistola).
	var solo_mano: StringName = &""
	## false = no se puede coger ahora (la pistola mientras se rellena pintando).
	var disponible: bool = true
	## Distancia máxima (m) de la mano a su punto de agarre para cogerlo; 0 o menos = la de data/rutina/ (radio_agarre_m). La pistola colgada tiene
	## un radio más generoso.
	var radio_agarre: float = 0.0
	var _desde: Transform3D = Transform3D.IDENTITY
	var _avance: float = 0.0

	func _init(id_: StringName, sitio_: Transform3D, punto_agarre_: Vector3) -> void:
		id = id_
		sitio = sitio_
		pose = sitio_
		punto_agarre = punto_agarre_

	func punto_agarre_global() -> Vector3:
		return pose * punto_agarre

	func esta_llevado() -> bool:
		return mano != &""

	## El radio con el que se coge este objeto (m).
	func radio_efectivo(radio_por_defecto: float) -> float:
		return radio_agarre if radio_agarre > 0.0 else radio_por_defecto


var objetos: Dictionary = {}

var _cfg: ConfiguracionRutina = null
var _apretada: Dictionary = {}


func _init(cfg: ConfiguracionRutina) -> void:
	_cfg = cfg


## Añade un objeto en su sitio. Devuelve el objeto.
func registrar(id: StringName, sitio: Transform3D, punto_agarre: Vector3 = Vector3.ZERO) -> Objeto:
	var objeto := Objeto.new(id, sitio, punto_agarre)
	objetos[id] = objeto
	return objeto


func objeto(id: StringName) -> Objeto:
	return objetos.get(id)


## El objeto que lleva esa mano (null si ninguno).
func llevado_por(mano: StringName) -> Objeto:
	for o: Objeto in objetos.values():
		if o.mano == mano:
			return o
	return null


## El objeto que está al alcance de esa mano (el de punto de agarre más cercano dentro del radio, sin llevar ya
## nadie). null si ninguno.
func al_alcance(entrada: EntradaMano) -> Objeto:
	var mejor: Objeto = null
	var mejor_relativa := INF
	for o: Objeto in objetos.values():
		if o.esta_llevado() or not o.disponible or (o.solo_mano != &"" and o.solo_mano != entrada.mano):
			continue
		var radio := o.radio_efectivo(_cfg.radio_agarre_m)
		var distancia := entrada.pose.origin.distance_to(o.punto_agarre_global())
		# El más cercano, medido sobre su propio radio: un objeto con un radio generoso (la pistola) no le quita el agarre a otro que se tiene al lado.
		if distancia <= radio and distancia / radio < mejor_relativa:
			mejor_relativa = distancia / radio
			mejor = o
	return mejor


## Avanza un fotograma con las manos de este fotograma.
func actualizar(entradas: Array, delta: float) -> void:
	for entrada: EntradaMano in entradas:
		_actualizar_mano(entrada)
	for o: Objeto in objetos.values():
		if o.volviendo:
			_avanzar_vuelta(o, delta)


## Pone el objeto en la mano ya (sin acercar la mano ni apretar): la tecla de coger la pistola sin gafas. Lo suelta la mano al soltar el
## agarre o `soltar_objeto`. Devuelve false si el objeto no existe, ya lo lleva alguien o la mano ya lleva otro.
func coger_a_la_fuerza(id: StringName, mano: StringName, pose_mano: Transform3D) -> bool:
	var o := objeto(id)
	if o == null or o.esta_llevado() or llevado_por(mano) != null:
		return false
	o.mano = mano
	o.volviendo = false
	o.desfase = pose_mano.affine_inverse() * o.pose
	# La mano ya está apretando (si no, en el siguiente fotograma soltaría lo que acaba de coger).
	_apretada[mano] = true
	cogido.emit(id, mano)
	return true


## Suelta ese objeto (si lo lleva alguien) y lo manda a su sitio.
func soltar_objeto(id: StringName) -> void:
	var o := objeto(id)
	if o != null and o.esta_llevado():
		_soltar(o)


## Suelta lo que lleve cada mano (sin esperar al agarre) y lo manda a su sitio. Al cerrar la mesa.
func soltar_todo() -> void:
	for o: Objeto in objetos.values():
		if o.esta_llevado():
			_soltar(o)
	_apretada.clear()


## Pone todos los objetos en su sitio ya (sin viaje).
func reiniciar() -> void:
	for o: Objeto in objetos.values():
		o.mano = &""
		o.volviendo = false
		o.pose = o.sitio
	_apretada.clear()


func _actualizar_mano(entrada: EntradaMano) -> void:
	var antes: bool = _apretada.get(entrada.mano, false)
	var apretada := false
	if entrada.activa:
		apretada = entrada.agarre > _cfg.umbral_soltar if antes else entrada.agarre >= _cfg.umbral_coger
	_apretada[entrada.mano] = apretada
	var llevado := llevado_por(entrada.mano)
	if apretada and not antes and llevado == null:
		var o := al_alcance(entrada)
		if o != null:
			o.mano = entrada.mano
			o.volviendo = false
			o.desfase = entrada.pose.affine_inverse() * o.pose
			llevado = o
			cogido.emit(o.id, entrada.mano)
	elif not apretada and llevado != null:
		_soltar(llevado)
		return
	if llevado != null:
		llevado.pose = entrada.pose * llevado.desfase


func _soltar(o: Objeto) -> void:
	var mano := o.mano
	o.mano = &""
	o.volviendo = true
	o._desde = o.pose
	o._avance = 0.0
	soltado.emit(o.id, mano)


func _avanzar_vuelta(o: Objeto, delta: float) -> void:
	if _cfg.segundos_volver_al_sitio <= 0.0:
		o.pose = o.sitio
		o.volviendo = false
		return
	o._avance = minf(o._avance + delta / _cfg.segundos_volver_al_sitio, 1.0)
	o.pose = o._desde.interpolate_with(o.sitio, smoothstep(0.0, 1.0, o._avance))
	if o._avance >= 1.0:
		o.pose = o.sitio
		o.volviendo = false
