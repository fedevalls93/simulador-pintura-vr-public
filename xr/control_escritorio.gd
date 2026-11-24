class_name ControlEscritorio
extends Node3D
## Modo escritorio (sin gafas): cámara con ratón y teclado, y una pistola que
## sigue al ratón a una distancia que se cambia con la rueda.
##
## Controles (también salen en pantalla; H los oculta):
##   Botón derecho + mover ratón ... mirar alrededor
##   W A S D ........................ moverse;  Q / E bajar / subir;  Mayús = rápido
##   Rueda .......................... alejar / acercar la pistola
##   Clic izquierdo ................. gatillo (con rampa, como un gatillo real)
##   Mayús + clic izquierdo ......... medio gatillo
##   Ctrl + clic izquierdo .......... solo aire (el primer tramo del gatillo, sin pintura)
##   R .............................. girar la pistola 90° sobre su eje (abanico vertical / horizontal)
##   H .............................. mostrar / ocultar esta ayuda
##   Las teclas de las acciones (Esc = pausa, Tab = menú de mano, C = ayudas, 1/2 caudal,
##   3/4 abanico, 5/6 presión, flechas, Z/X, rueda pulsada = coger panel; con un menú
##   abierto Esc = Atrás e Intro = Aceptar) salen de data/controles/por_defecto.tres
##   (MapaControles), igual que los botones de los mandos.
##
## Lo usa RigAlumno (xr/rig_alumno.gd); no se usa suelto.

## Se pulsa o se suelta la tecla de una acción (ver MapaControles.ACCION_*).
signal accion_pedida(accion: StringName)
signal accion_soltada(accion: StringName)

@export_group("Cámara")
@export var velocidad_movimiento_m_s: float = 1.2
@export var multiplicador_rapido: float = 3.0
@export var sensibilidad_raton_grados_por_pixel: float = 0.15
@export var inclinacion_maxima_grados: float = 80.0

@export_group("Pistola")
## true: la pistola apunta siempre hacia donde mira la cámara y el ratón la mueve
## por un plano paralelo a la vista. Mirando la pieza de frente queda
## perpendicular a ella y a distancia constante, como la mueve un pintor.
## false: la pistola apunta por el rayo del ratón (se inclina hacia los bordes).
@export var pistola_paralela_a_la_vista: bool = true
## Distancia inicial de la cámara a la pistola (m): la profundidad del plano por
## el que se mueve (o, sin pistola_paralela_a_la_vista, a lo largo del rayo del ratón).
@export var distancia_herramienta_m: float = 0.45
@export var distancia_minima_m: float = 0.15
@export var distancia_maxima_m: float = 2.5
## Cuánto cambia la distancia con cada paso de la rueda (m).
@export var paso_rueda_m: float = 0.02
## Desplazamiento de la pistola respecto al rayo del ratón, en ejes de la
## cámara (m). Hacia abajo para que la pistola no tape el punto al que apunta.
@export var desplazamiento_herramienta: Vector3 = Vector3(0.0, -0.1, 0.0)

@export_group("Gatillo")
## Tiempo en apretar el gatillo a fondo con el clic (s).
@export var tiempo_subida_gatillo_s: float = 0.25
## Tiempo en soltarlo (s).
@export var tiempo_bajada_gatillo_s: float = 0.1
## Apertura con Mayús + clic (0–1).
@export_range(0.0, 1.0) var apertura_medio_gatillo: float = 0.5
## Apertura con Ctrl + clic: solo aire. La pone el rig con el umbral de la pistola.
var apertura_solo_aire: float = 0.15

## Las manos de la rutina de preparación con el ratón (xr/manos_escritorio.gd): mientras la mesa está a la vista, el clic, la
## rueda y el espacio son de las manos y no de la pistola (que cuelga de su gancho).
var manos := ManosEscritorio.new()

## Qué hace cada tecla (lo pone el rig; si no, el de data/controles/).
var mapa_controles: MapaControles = null
## Dice si hay un menú abierto (-> bool; la pone el rig): entonces Esc = Atrás e
## Intro = Aceptar (data/controles/).
var consulta_menu_abierto: Callable = Callable()
## Dice si la mesa de preparación está a la vista (-> bool; la pone el rig): entonces valen las teclas de contexto «rutina» (data/controles/).
var consulta_rutina_abierta: Callable = Callable()

## Cada cuánto se refresca el texto de la pantalla (s).
const _PERIODO_TEXTO_S := 0.1

@onready var _camara: Camera3D = $Camara
@onready var _anclaje: Node3D = $AnclajeHerramienta
@onready var _hud: CanvasLayer = $Hud
@onready var _texto: Label = $Hud/Texto

var _rampa: RampaGatillo
var _guinada_rad: float = 0.0
var _inclinacion_rad: float = 0.0
var _mirando: bool = false
var _posicion_raton := Vector2.ZERO
var _abanico_girado: bool = false
var _activo: bool = false
var _ayuda_visible: bool = true
var _tiempo_texto_s: float = 0.0
var _ultima_telemetria: TelemetriaPistola = null
## false en examen: el texto no enseña distancia, ángulo ni velocidad (son ayudas).
var _medidas_visibles: bool = true


func _ready() -> void:
	if mapa_controles == null:
		mapa_controles = MapaControles.new()
	_rampa = RampaGatillo.new(tiempo_subida_gatillo_s, tiempo_bajada_gatillo_s)
	_guinada_rad = _camara.rotation.y
	_inclinacion_rad = _camara.rotation.x
	_anclaje.top_level = true
	_posicion_raton = get_viewport().get_visible_rect().size * 0.5
	EventBus.telemetria_pistola_actualizada.connect(_al_recibir_telemetria)
	desactivar()


func _process(delta: float) -> void:
	_actualizar_anclaje()
	_tiempo_texto_s += delta
	if _tiempo_texto_s >= _PERIODO_TEXTO_S:
		_tiempo_texto_s = 0.0
		_actualizar_texto()


func _physics_process(delta: float) -> void:
	_mover_camara(delta)
	_rampa.actualizar(delta)
	_actualizar_anclaje()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var movimiento := event as InputEventMouseMotion
		if _mirando:
			_girar_camara(movimiento.relative)
		else:
			_posicion_raton = movimiento.position
	elif event is InputEventMouseButton:
		_al_pulsar_raton(event as InputEventMouseButton)
	elif event is InputEventKey and not event.is_echo():
		_al_pulsar_tecla(event as InputEventKey)


# --- Interfaz para RigAlumno ------------------------------------------------

func activar() -> void:
	_activo = true
	process_mode = Node.PROCESS_MODE_INHERIT
	_camara.current = true
	_hud.visible = true
	_rampa.reiniciar()


func desactivar() -> void:
	_activo = false
	process_mode = Node.PROCESS_MODE_DISABLED
	_camara.current = false
	_hud.visible = false
	_dejar_de_mirar()
	_rampa.reiniciar()


func esta_activo() -> bool:
	return _activo


## Gatillo simulado (0–1).
func obtener_apertura_gatillo() -> float:
	return _rampa.valor()


## Joystick simulado con las teclas de data/controles/ (izquierda, derecha, abajo, arriba).
func obtener_eje(accion: StringName) -> Vector2:
	if not _activo or mapa_controles == null:
		return Vector2.ZERO
	var teclas := mapa_controles.teclas_eje(accion)
	var eje := Vector2.ZERO
	if teclas[0] != KEY_NONE and Input.is_physical_key_pressed(teclas[0]):
		eje.x -= 1.0
	if teclas[1] != KEY_NONE and Input.is_physical_key_pressed(teclas[1]):
		eje.x += 1.0
	if teclas[2] != KEY_NONE and Input.is_physical_key_pressed(teclas[2]):
		eje.y -= 1.0
	if teclas[3] != KEY_NONE and Input.is_physical_key_pressed(teclas[3]):
		eje.y += 1.0
	return eje


## Nodo donde se cuelga la pistola en modo escritorio.
func obtener_anclaje_herramienta() -> Node3D:
	return _anclaje


## Enciende (con la altura de la tapa de la mesa, global) o apaga las manos del ratón para la rutina de preparación.
func activar_manos(activas: bool, altura_mesa_m: float = 0.0) -> void:
	if activas:
		manos.activar(altura_mesa_m)
	else:
		manos.desactivar()
	_actualizar_texto()


## La mano (&"derecha" = la del ratón; &"izquierda" = la que tapa el orificio de la copa, tecla T) como EntradaMano.
func entrada_mano(mano: StringName) -> EntradaMano:
	return manos.entrada(mano, _camara, _posicion_raton, get_physics_process_delta_time())


# --- Interno ----------------------------------------------------------------

func _al_pulsar_raton(boton: InputEventMouseButton) -> void:
	# Con la mesa a la vista, el clic izquierdo y la rueda son de las manos (coger, soltar, inclinar, subir y bajar).
	if manos.activo and manos.al_pulsar_raton(boton):
		return
	match boton.button_index:
		MOUSE_BUTTON_LEFT:
			if boton.pressed:
				if boton.ctrl_pressed:
					_rampa.objetivo = apertura_solo_aire
				else:
					_rampa.objetivo = apertura_medio_gatillo if boton.shift_pressed else 1.0
			else:
				_rampa.objetivo = 0.0
		MOUSE_BUTTON_RIGHT:
			if boton.pressed:
				_mirando = true
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				_dejar_de_mirar()
		MOUSE_BUTTON_MIDDLE:
			if mapa_controles.usa_raton_central(MapaControles.ACCION_COGER_PANEL):
				if boton.pressed:
					accion_pedida.emit(MapaControles.ACCION_COGER_PANEL)
				else:
					accion_soltada.emit(MapaControles.ACCION_COGER_PANEL)
		MOUSE_BUTTON_WHEEL_UP:
			if boton.pressed:
				_cambiar_distancia(paso_rueda_m * maxf(boton.factor, 1.0))
		MOUSE_BUTTON_WHEEL_DOWN:
			if boton.pressed:
				_cambiar_distancia(-paso_rueda_m * maxf(boton.factor, 1.0))


func _al_pulsar_tecla(tecla: InputEventKey) -> void:
	var codigo := tecla.physical_keycode if tecla.physical_keycode != KEY_NONE else tecla.keycode
	var menu := consulta_menu_abierto.is_valid() and bool(consulta_menu_abierto.call())
	var rutina := consulta_rutina_abierta.is_valid() and bool(consulta_rutina_abierta.call())
	var accion := mapa_controles.accion_de_tecla(codigo, menu, rutina)
	if accion != &"":
		if tecla.pressed:
			accion_pedida.emit(accion)
		else:
			accion_soltada.emit(accion)
		return
	if not tecla.pressed:
		return
	match codigo:
		KEY_R:
			_abanico_girado = not _abanico_girado
		KEY_H:
			_ayuda_visible = not _ayuda_visible
			_actualizar_texto()


func _dejar_de_mirar() -> void:
	if _mirando:
		_mirando = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# El cursor vuelve a donde estaba para que la pistola no salte.
		get_viewport().warp_mouse(_posicion_raton)


func _girar_camara(relativo: Vector2) -> void:
	var factor := deg_to_rad(sensibilidad_raton_grados_por_pixel)
	_guinada_rad -= relativo.x * factor
	var limite := deg_to_rad(inclinacion_maxima_grados)
	_inclinacion_rad = clampf(_inclinacion_rad - relativo.y * factor, -limite, limite)
	_camara.rotation = Vector3(_inclinacion_rad, _guinada_rad, 0.0)


func _mover_camara(delta: float) -> void:
	var entrada := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		entrada.z -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		entrada.z += 1.0
	if Input.is_physical_key_pressed(KEY_A):
		entrada.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		entrada.x += 1.0
	if Input.is_physical_key_pressed(KEY_Q):
		entrada.y -= 1.0
	if Input.is_physical_key_pressed(KEY_E):
		entrada.y += 1.0
	if entrada.is_zero_approx():
		return
	var velocidad := velocidad_movimiento_m_s
	if Input.is_physical_key_pressed(KEY_SHIFT):
		velocidad *= multiplicador_rapido
	# Se avanza en horizontal hacia donde mira la cámara (sin volar al mirar arriba).
	var horizontal := Basis(Vector3.UP, _guinada_rad)
	var desplazamiento := horizontal * Vector3(entrada.x, 0.0, entrada.z)
	desplazamiento.y = entrada.y
	_camara.position += desplazamiento.normalized() * velocidad * delta


func _cambiar_distancia(incremento_m: float) -> void:
	distancia_herramienta_m = clampf(distancia_herramienta_m + incremento_m, distancia_minima_m, distancia_maxima_m)


## Coloca el anclaje sobre el rayo que sale de la cámara por el cursor. Apunta
## hacia donde mira la cámara (o por el rayo, sin pistola_paralela_a_la_vista).
func _actualizar_anclaje() -> void:
	if not _activo:
		return
	var origen := _camara.project_ray_origin(_posicion_raton)
	var direccion := _camara.project_ray_normal(_posicion_raton)
	var base_camara := _camara.global_transform.basis.orthonormalized()
	var delante := -base_camara.z
	var base := Basis.looking_at(delante if pistola_paralela_a_la_vista else direccion, base_camara.y)
	if _abanico_girado:
		base = base * Basis(Vector3.BACK, PI * 0.5)
	var avance := distancia_herramienta_m
	if pistola_paralela_a_la_vista:
		# Punto del rayo del ratón en el plano a esa profundidad.
		avance /= maxf(direccion.dot(delante), 0.1)
	var posicion := origen + direccion * avance + base_camara * desplazamiento_herramienta
	_anclaje.global_transform = Transform3D(base, posicion)


## Coloca la cámara en "posicion" (global) mirando en "direccion" y la pistola a
## "distancia_herramienta" de ella. Lo usa el rig (encuadrar_escritorio).
func encuadrar(posicion: Vector3, direccion: Vector3, distancia_herramienta: float) -> void:
	if direccion.is_zero_approx():
		return
	_camara.global_position = posicion
	_camara.look_at(posicion + direccion, Vector3.UP)
	_guinada_rad = _camara.rotation.y
	_inclinacion_rad = _camara.rotation.x
	distancia_herramienta_m = clampf(distancia_herramienta, distancia_minima_m, distancia_maxima_m)
	_posicion_raton = get_viewport().get_visible_rect().size * 0.5
	_actualizar_anclaje()


## Cámara de escritorio (para quien necesite saber qué se ve, p. ej. capturas).
func obtener_camara() -> Camera3D:
	return _camara


func _al_recibir_telemetria(telemetria: TelemetriaPistola) -> void:
	_ultima_telemetria = telemetria


func _actualizar_texto() -> void:
	var lineas := PackedStringArray()
	var t := _ultima_telemetria
	if t != null and not _medidas_visibles:
		lineas.append("Modo examen: sin medidas de distancia, ángulo ni velocidad.")
	elif t != null:
		var distancia := "%s cm" % _coma(t.distancia_superficie_m * 100.0, 1) if t.apunta_a_pieza else "—"
		var angulo := "%s°" % _coma(t.angulo_normal_grados, 0) if t.apunta_a_pieza else "—"
		lineas.append("Distancia a la pieza: %s   Ángulo: %s   Velocidad: %s m/s" % [
				distancia, angulo, _coma(t.rapidez_m_s(), 2)])
		lineas.append("Gatillo: %d %%   Caudal: %s ml/min%s" % [
				roundi(t.apertura_gatillo * 100.0), _coma(t.caudal_ml_min, 0),
				"   (sale pintura)" if t.gatillo_pulsado else ""])
		lineas.append("Regulador caudal: %d %%   Regulador abanico: %d %% (%s cm)   Abanico %s" % [
				roundi(t.regulacion_caudal * 100.0), roundi(t.regulacion_abanico * 100.0),
				_coma(t.anchura_abanico_m * 100.0, 1), _orientacion_abanico(t.eje_abanico)])
	lineas.append("Distancia cámara–pistola: %s m" % _coma(distancia_herramienta_m, 2))
	if manos.activo:
		lineas.append("MESA: clic izq. = coger / soltar · rueda = inclinar (verter) · Mayús + rueda = subir / bajar · T = tapar la copa (el cronómetro va solo)")
	if _ayuda_visible:
		lineas.append("")
		lineas.append("Botón derecho + ratón: mirar · WASD: moverse · Q/E: bajar/subir · Mayús: rápido")
		lineas.append("Rueda: alejar/acercar pistola · Clic izq.: gatillo · Mayús+clic: medio gatillo · Ctrl+clic: solo aire")
		lineas.append("R: girar abanico · H: ocultar ayuda")
		lineas.append(mapa_controles.texto_teclas())
	_texto.text = "\n".join(lineas)


## "horizontal" si el eje mayor del abanico va más tumbado que de pie.
static func _orientacion_abanico(eje: Vector3) -> String:
	return "vertical" if absf(eje.y) > Vector2(eje.x, eje.z).length() else "horizontal"


## Con false (modo examen) el texto de la pantalla no enseña distancia, ángulo ni
## velocidad de la pistola.
func establecer_medidas_visibles(visibles: bool) -> void:
	_medidas_visibles = visibles
	if _texto != null:
		_actualizar_texto()


func medidas_visibles() -> bool:
	return _medidas_visibles


## Número con coma decimal (estilo español).
static func _coma(x: float, decimales: int) -> String:
	return String.num(x, decimales).replace(".", ",")
