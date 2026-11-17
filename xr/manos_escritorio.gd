class_name ManosEscritorio
extends RefCounted
## Las manos de la rutina física (mesa de preparación) con ratón y teclado, para trabajar sin gafas. Fabrica las
## mismas EntradaMano que los mandos, así que lo que decide la rutina (rutina/) es idéntico con los dos manejos:
##
##   Ratón .............. la mano flota sobre la mesa donde apunta el cursor (a la altura de la mano)
##   Clic izquierdo ..... coger lo que hay bajo la mano; otro clic lo suelta
##   Rueda .............. inclinar lo que se lleva (verter); hacia el otro lado, inclina al contrario
##   Mayús + rueda ...... subir o bajar la mano (meter y sacar la copa del vaso)
##   Espacio (o la tecla de data/rutina/) .... cronómetro: el gatillo de la otra mano
##   Clic derecho + ratón, WASD ... mirar y moverse, como siempre
##
## La mano del ratón es la mano &"derecha" y el gatillo de la otra mano (el cronómetro), la &"izquierda". Los
## valores (altura, grados por muesca, tecla) salen de data/rutina/. Lo usa ControlEscritorio (xr/control_escritorio.gd).

## Dice si esa mano lleva algo ahora (-> bool): lo pone quien monta la escena (core/principal) con la rutina. Con él,
## un clic que no ha cogido nada no deja el agarre apretado (el siguiente clic vuelve a intentarlo).
var consulta_lleva: Callable = Callable()

var activo: bool = false
## Altura de la mano (m, global) y lo que se ha inclinado (grados; + hacia la derecha de la pantalla).
var altura_m: float = 0.0
var inclinacion_grados: float = 0.0
var agarre: float = 0.0

var _cfg: ConfiguracionRutina = null
var _altura_mesa_m: float = 0.0
var _posicion := Vector3.ZERO
var _hay_posicion: bool = false
var _desde_clic_s: float = 0.0


func _init(cfg: ConfiguracionRutina = null) -> void:
	_cfg = cfg if cfg != null else ConfiguracionRutina.por_defecto()


## Enciende las manos del ratón sobre una mesa a esa altura (m, global) y las deja como al empezar.
func activar(altura_mesa_m: float) -> void:
	activo = _cfg != null
	_altura_mesa_m = altura_mesa_m
	altura_m = altura_mesa_m + (_cfg.escritorio_altura_inicial_m if _cfg != null else 0.0)
	inclinacion_grados = 0.0
	agarre = 0.0
	_hay_posicion = false
	_desde_clic_s = 0.0


func desactivar() -> void:
	activo = false
	agarre = 0.0


## Un botón del ratón. Devuelve true si lo ha atendido (clic izquierdo y rueda); el resto, para quien mira y mueve.
func al_pulsar_raton(boton: InputEventMouseButton) -> bool:
	if not activo:
		return false
	match boton.button_index:
		MOUSE_BUTTON_LEFT:
			if boton.pressed:
				_clic()
			return true
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if boton.pressed:
				var sentido := 1.0 if boton.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
				var muescas := maxf(boton.factor, 1.0)
				if boton.shift_pressed:
					altura_m = clampf(altura_m + sentido * _cfg.escritorio_paso_altura_m * muescas,
							_altura_mesa_m + _cfg.escritorio_altura_min_m, _altura_mesa_m + _cfg.escritorio_altura_max_m)
				else:
					inclinacion_grados = clampf(inclinacion_grados + sentido * _cfg.escritorio_grados_por_muesca * muescas,
							-_cfg.escritorio_inclinacion_max_grados, _cfg.escritorio_inclinacion_max_grados)
			return true
	return false


## La entrada de una mano en este fotograma. camara y posicion_raton: de dónde sale el rayo del cursor.
func entrada(mano: StringName, camara: Camera3D, posicion_raton: Vector2, delta: float) -> EntradaMano:
	if mano == &"izquierda":
		var tecla := OS.find_keycode_from_string(_cfg.escritorio_tecla_cronometro) if _cfg != null else KEY_NONE
		var pulsada := tecla != KEY_NONE and Input.is_physical_key_pressed(tecla)
		var aux := EntradaMano.crear(mano, Transform3D.IDENTITY, 0.0, 1.0 if pulsada else 0.0)
		aux.activa = activo
		return aux
	var posicion := _punto_del_cursor(camara, posicion_raton)
	var adelante := -camara.global_transform.basis.z if camara != null else Vector3.FORWARD
	adelante.y = 0.0
	adelante = adelante.normalized() if not adelante.is_zero_approx() else Vector3.FORWARD
	var base := Basis(adelante, deg_to_rad(inclinacion_grados))
	_actualizar_agarre(delta)
	return EntradaMano.crear(mano, Transform3D(base, posicion), agarre, 0.0, Vector3.ZERO, activo)


## El punto en que el rayo del cursor corta el plano horizontal de la mano (si no lo corta, el último).
func _punto_del_cursor(camara: Camera3D, posicion_raton: Vector2) -> Vector3:
	if camara != null:
		var origen := camara.project_ray_origin(posicion_raton)
		var direccion := camara.project_ray_normal(posicion_raton)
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
