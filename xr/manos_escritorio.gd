class_name ManosEscritorio
extends RefCounted
## Las manos de la rutina física (mesa de preparación) con ratón y teclado, para trabajar sin gafas. Fabrica las
## mismas EntradaMano que los mandos, así que lo que decide la rutina (rutina/) es idéntico con los dos manejos:
##
##   Ratón .............. la mano flota sobre la mesa donde apunta el cursor (a la altura de la mano)
##   Clic izquierdo ..... coger lo que hay bajo la mano; otro clic lo suelta
##   Rueda .............. inclinar lo que se lleva (verter); hacia el otro lado, inclina al contrario
##   Mayús + rueda ...... subir o bajar la mano (meter y sacar la copa del vaso, o llegar a la boca del depósito de la pistola)
##   Ctrl + rueda ....... girar lo que se lleva sobre su eje (leer las columnas de las escalas del vaso, que dan la vuelta entera)
##   T .................. la otra mano tapa (o destapa) el orificio de la copa: se pone justo debajo de él (al destaparla llena, el
##                        cronómetro de la copa arranca solo; no hay tecla de cronómetro)
##   Trapo antiestático . con él en la mano, la mano va por la PIEZA donde apunta el cursor (consulta_punto_frotado): arrastrar = pasarlo
##   R .................. el pulsador «Empezar la mezcla de nuevo» (también un clic sobre él)
##   Clic derecho + ratón, WASD ... mirar y moverse, como siempre
##
## Con la pistola cogida del gancho (tecla G, contexto «rutina» de data/controles/; fase 3d-2) el clic y la rueda dejan de ser de la mano: son de la
## pistola, como al pintar (apuntar con el ratón, clic = gatillo, rueda = distancia), salvo la rueda con la boquilla dentro del cubo, que la gira
## (con el trapo en la mano, arrastrar el ratón es frotar: es solo mover la mano).
##
## La mano del ratón es la mano &"derecha"; la &"izquierda" solo tapa el orificio de la copa (tecla T). Los valores (altura, grados por
## muesca) salen de data/rutina/. Lo usa ControlEscritorio (xr/control_escritorio.gd).

## Dice si esa mano lleva algo ahora (-> bool): lo pone quien monta la escena (core/principal) con la rutina. Con él,
## un clic que no ha cogido nada no deja el agarre apretado (el siguiente clic vuelve a intentarlo).
var consulta_lleva: Callable = Callable()
## Dice si la boquilla de la pistola está dentro del cubo de purga (-> bool): con ella, la rueda gira la boquilla.
var consulta_boquilla_en_cubo: Callable = Callable()
## Dice dónde está el orificio de la copa (-> Vector3 global): con la tecla T, la otra mano se pone ahí (lo tapa).
var consulta_orificio_copa: Callable = Callable()
## Con el trapo antiestático en la mano: dónde corta el rayo del cursor (origen, dirección) la pieza (-> Vector3 global, o null si no la
## corta o la mano no lleva ese trapo). Lo pone quien monta la escena (core/principal).
var consulta_punto_frotado: Callable = Callable()
## true mientras la pistola está en la mano del ratón: el clic y la rueda son de la pistola.
var modo_pistola: bool = false
## true mientras la otra mano tapa el orificio de la copa (tecla T).
var tapando_copa: bool = false

var activo: bool = false
## Altura de la mano (m, global) y lo que se ha inclinado (grados; + hacia la derecha de la pantalla).
var altura_m: float = 0.0
var inclinacion_grados: float = 0.0
## Lo que se ha girado lo que se lleva sobre su eje vertical (grados; Ctrl + rueda).
var giro_grados_vertical: float = 0.0
var agarre: float = 0.0

var _cfg: ConfiguracionRutina = null
var _altura_mesa_m: float = 0.0
var _posicion := Vector3.ZERO
var _hay_posicion: bool = false
var _desde_clic_s: float = 0.0
var _giro_pendiente_grados: float = 0.0


func _init(cfg: ConfiguracionRutina = null) -> void:
	_cfg = cfg if cfg != null else ConfiguracionRutina.por_defecto()


## Enciende las manos del ratón sobre una mesa a esa altura (m, global) y las deja como al empezar.
func activar(altura_mesa_m: float) -> void:
	activo = _cfg != null
	_altura_mesa_m = altura_mesa_m
	altura_m = altura_mesa_m + (_cfg.escritorio_altura_inicial_m if _cfg != null else 0.0)
	inclinacion_grados = 0.0
	giro_grados_vertical = 0.0
	agarre = 0.0
	_hay_posicion = false
	_desde_clic_s = 0.0
	modo_pistola = false
	tapando_copa = false
	_giro_pendiente_grados = 0.0


func desactivar() -> void:
	activo = false
	agarre = 0.0
	modo_pistola = false
	tapando_copa = false
	_giro_pendiente_grados = 0.0


## La otra mano tapa el orificio de la copa (o lo destapa, si ya lo tapaba).
func alternar_tapar_copa() -> void:
	tapando_copa = activo and not tapando_copa


## La pistola pasa a la mano del ratón (true: el agarre queda apretado y el clic y la rueda son de la pistola) o se cuelga (false).
func forzar_agarre(pistola_en_mano: bool) -> void:
	modo_pistola = pistola_en_mano and activo
	agarre = 1.0 if modo_pistola else 0.0
	_desde_clic_s = 0.0


## Un botón del ratón. Devuelve true si lo ha atendido (clic izquierdo y rueda); el resto, para quien mira y mueve.
func al_pulsar_raton(boton: InputEventMouseButton) -> bool:
	if not activo:
		return false
	if modo_pistola:
		return _al_pulsar_con_pistola(boton)
	match boton.button_index:
		MOUSE_BUTTON_LEFT:
			if boton.pressed:
				_clic()
			return true
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if boton.pressed:
				var sentido := 1.0 if boton.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
				var muescas := maxf(boton.factor, 1.0)
				if boton.ctrl_pressed:
					giro_grados_vertical = fposmod(giro_grados_vertical + sentido * _cfg.escritorio_grados_giro_vertical_por_muesca * muescas, 360.0)
				elif boton.shift_pressed:
					altura_m = clampf(altura_m + sentido * _cfg.escritorio_paso_altura_m * muescas,
							_altura_mesa_m + _cfg.escritorio_altura_min_m, _altura_mesa_m + _cfg.escritorio_altura_max_m)
				else:
					inclinacion_grados = clampf(inclinacion_grados + sentido * _cfg.escritorio_grados_por_muesca * muescas,
							-_cfg.escritorio_inclinacion_max_grados, _cfg.escritorio_inclinacion_max_grados)
			return true
	return false


## Con la pistola en la mano: el clic es el gatillo (no es de la mano) y la rueda gira la boquilla solo si está en el cubo (si no, es la distancia).
func _al_pulsar_con_pistola(boton: InputEventMouseButton) -> bool:
	if boton.button_index != MOUSE_BUTTON_WHEEL_UP and boton.button_index != MOUSE_BUTTON_WHEEL_DOWN:
		return false
	if not (consulta_boquilla_en_cubo.is_valid() and bool(consulta_boquilla_en_cubo.call())):
		return false
	if boton.pressed:
		_giro_pendiente_grados += _cfg.escritorio_grados_giro_boquilla_por_muesca * maxf(boton.factor, 1.0)
	return true


## La entrada de una mano en este fotograma. camara y posicion_raton: de dónde sale el rayo del cursor.
func entrada(mano: StringName, camara: Camera3D, posicion_raton: Vector2, delta: float) -> EntradaMano:
	if mano == &"izquierda":
		var pose_otra := Transform3D.IDENTITY
		if tapando_copa and consulta_orificio_copa.is_valid():
			# Justo debajo del orificio: lo tapa (la mesa decide con la distancia, igual que con un mando).
			pose_otra.origin = Vector3(consulta_orificio_copa.call()) + Vector3(0.0, -0.01, 0.0)
		var aux := EntradaMano.crear(mano, pose_otra, 0.0, 0.0)
		aux.activa = activo
		# No es una mano de verdad: solo quien tapa el orificio (sin bola que marque su punto de agarre).
		aux.con_marca = false
		return aux
	var posicion := _punto_del_cursor(camara, posicion_raton)
	var adelante := -camara.global_transform.basis.z if camara != null else Vector3.FORWARD
	adelante.y = 0.0
	adelante = adelante.normalized() if not adelante.is_zero_approx() else Vector3.FORWARD
	# Primero gira sobre su propio eje y después se inclina: el vertido sigue yendo hacia el mismo lado.
	var base := Basis(adelante, deg_to_rad(inclinacion_grados)) * Basis(Vector3.UP, deg_to_rad(giro_grados_vertical))
	_actualizar_agarre(delta)
	var entrada_derecha := EntradaMano.crear(mano, Transform3D(base, posicion), agarre, 0.0, Vector3.ZERO, activo)
	entrada_derecha.giro_grados = _giro_pendiente_grados
	_giro_pendiente_grados = 0.0
	return entrada_derecha


## El punto en que el rayo del cursor corta el plano horizontal de la mano (si no lo corta, el último).
func _punto_del_cursor(camara: Camera3D, posicion_raton: Vector2) -> Vector3:
	if camara != null:
		var origen := camara.project_ray_origin(posicion_raton)
		var direccion := camara.project_ray_normal(posicion_raton)
		if consulta_punto_frotado.is_valid():
			# Con el trapo antiestático: la mano va pegada a la pieza donde apunta el cursor (se pasa el trapo arrastrando).
			var en_pieza: Variant = consulta_punto_frotado.call(origen, direccion)
			if en_pieza is Vector3:
				_posicion = en_pieza
				_hay_posicion = true
				return _posicion
		var corte: Variant = Plane(Vector3.UP, altura_m).intersects_ray(origen, direccion)
		if corte != null:
			_posicion = corte
			_hay_posicion = true
	if not _hay_posicion:
		_posicion = Vector3(0.0, altura_m, 0.0)
	_posicion.y = altura_m
	return _posicion


func _clic() -> void:
	if agarre > 0.0:
		agarre = 0.0
		return
	agarre = 1.0
	_desde_clic_s = 0.0


func _actualizar_agarre(delta: float) -> void:
	if agarre <= 0.0:
		return
	_desde_clic_s += delta
	var lleva := consulta_lleva.is_valid() and bool(consulta_lleva.call(&"derecha"))
	# Un clic que no coge nada no se queda apretado: se suelta a los pocos segundos para poder volver a intentarlo.
	if not lleva and _desde_clic_s >= _cfg.escritorio_segundos_clic:
		agarre = 0.0
