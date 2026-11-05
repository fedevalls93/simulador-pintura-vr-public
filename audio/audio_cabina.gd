class_name AudioCabina
extends Node
## Todo el sonido del simulador:
##   - pistola: siseo del aire y de la pintura, en 3D en la boquilla;
##   - ambiente: compresor y extracción de la cabina, de fondo;
##   - menús: clic al pulsar los botones.
##
## Uso: un nodo AudioCabina en la escena principal; no hay que hacer nada más.
## No toca nodos de otros módulos. Se entera de todo por EventBus:
##   telemetria_pistola_actualizada  posición de la boquilla, gatillo y caudal.
##   gatillo_cambiado                golpe de la aguja al empezar a salir pintura.
##   sesion_iniciada                 caudal máximo de la pistola de la práctica.
## Los clics no necesitan conexión: suena cualquier botón (BaseButton) que se pulse
## en la ventana principal, también los de los paneles 3D. Los de otras ventanas
## (la del profesor, en el monitor del PC) no suenan: el alumno no tiene por qué
## oírlos. Un botón con el metadato "sin_clic" tampoco suena.
##
## Los sonidos se generan por código (GeneradorSonidos) en otro hilo al arrancar,
## para no congelar la imagen en las gafas; hasta que están listos (unas décimas
## de segundo) no suena nada. Volúmenes y comportamiento: AjustesAudio, en
## data/audio/por_defecto.tres.

## Los sonidos ya están generados y asignados: a partir de ahora suena todo.
signal sonidos_preparados
## Ha sonado el clic de un botón.
signal clic_reproducido

## Buses de audio que crea este módulo (todos van al bus Master).
const BUS_PISTOLA := &"Pistola"
const BUS_AMBIENTE := &"Ambiente"
const BUS_MENUS := &"Menus"
## Metadato que silencia un botón concreto.
const META_SIN_CLIC := &"sin_clic"

## Ajustes de sonido. Vacío: los de data/audio/por_defecto.tres.
@export var ajustes: AjustesAudio
## Generar los sonidos en otro hilo (en las gafas tarda casi un segundo). Con
## false se generan al entrar en la escena (lo usan los tests).
@export var generar_en_segundo_plano: bool = true

var _modelo: ModeloSonidoPistola
var _compresor: CicloCompresor
## Reproductores por nombre de sonido (GeneradorSonidos.AIRE…).
var _reproductores: Dictionary = {}
## Si cada reproductor de bucle está sonando (lo lleva este nodo: el reproductor
## 3D tarda un frame de física en arrancar de verdad).
var _sonando: Dictionary = {}
var _preparados: bool = false
var _tarea: int = -1
var _generados_en_hilo: Dictionary = {}
## Velocidad de la extracción (0 = parada, 1 = a régimen).
var _arranque_extraccion: float = 0.0
var _rng := RandomNumberGenerator.new()

# Estado de la pistola en la última telemetría.
var _apertura: float = 0.0
var _sale_pintura: bool = false
var _caudal_ml_min: float = 0.0


func _ready() -> void:
	if ajustes == null:
		ajustes = AjustesAudio.por_defecto()
	var errores := ajustes.validar()
	if not errores.is_empty():
		push_error("AudioCabina: ajustes de sonido incoherentes: " + " ".join(errores))
	_modelo = ModeloSonidoPistola.new(ajustes)
	_compresor = CicloCompresor.new(ajustes)
	_crear_reproductores()
	aplicar_ajustes()
	EventBus.telemetria_pistola_actualizada.connect(_al_recibir_telemetria)
	EventBus.gatillo_cambiado.connect(_al_cambiar_gatillo)
	EventBus.sesion_iniciada.connect(_al_iniciar_sesion)
	get_tree().node_added.connect(_al_anadir_nodo)
	_conectar_botones(get_tree().root)
	if generar_en_segundo_plano and not GeneradorSonidos.todos_en_memoria():
		# En el otro hilo solo se crean sonidos nuevos (sin tocar nodos ni la memoria
		# compartida) en un diccionario que este nodo no mira hasta que acaba.
		_generados_en_hilo = {}
		_tarea = WorkerThreadPool.add_task(
				Callable(GeneradorSonidos, &"generar_todos_en").bind(_generados_en_hilo),
				false, "Generar sonidos del simulador")
	else:
		_usar_sonidos()


func _process(delta: float) -> void:
	if _tarea != -1 and WorkerThreadPool.is_task_completed(_tarea):
		_terminar_tarea()
	avanzar(delta)


func _exit_tree() -> void:
	# No se puede dejar el hilo suelto: se espera a que acabe.
	if _tarea != -1:
		_terminar_tarea()
	for nombre: StringName in _sonando:
		_parar(nombre)


# --- Interfaz pública -----------------------------------------------------------

## Aplica los ajustes (los mismos u otros): volúmenes de los buses, eco de la
## cabina y sonido 3D de la boquilla. Se puede llamar en cualquier momento
## después de entrar en la escena.
func aplicar_ajustes(nuevos: AjustesAudio = null) -> void:
	if _modelo == null:
		push_error("AudioCabina: aplicar_ajustes() antes de entrar en la escena.")
		return
	if nuevos != null:
		ajustes = nuevos
		_modelo.ajustes = nuevos
		_compresor.ajustes = nuevos
	_poner_volumen_bus(AudioServer.get_bus_index(&"Master"), ajustes.volumen_general)
	_poner_volumen_bus(_asegurar_bus(BUS_PISTOLA), ajustes.volumen_pistola)
	_poner_volumen_bus(_asegurar_bus(BUS_AMBIENTE), ajustes.volumen_ambiente)
	_poner_volumen_bus(_asegurar_bus(BUS_MENUS), ajustes.volumen_menus)
	_configurar_eco(_asegurar_bus(BUS_PISTOLA))
	for nombre: StringName in [GeneradorSonidos.AIRE, GeneradorSonidos.PINTURA]:
		var r: AudioStreamPlayer3D = _reproductores[nombre]
		r.unit_size = ajustes.distancia_referencia_m
		r.max_db = ajustes.refuerzo_maximo_cerca_db
		r.max_distance = ajustes.distancia_maxima_m
	# Los sonidos grabados de data/ pueden haber cambiado.
	if _preparados:
		_usar_sonidos()


## Clic de un botón (lo hace solo con cualquier botón; se puede llamar a mano).
func reproducir_clic() -> void:
	var r: AudioStreamPlayer = _reproductores[GeneradorSonidos.CLIC]
	if not _preparados or r.stream == null or ajustes.volumen_clic <= 0.0:
		return
	r.volume_db = linear_to_db(ajustes.volumen_clic)
	r.play()
	clic_reproducido.emit()


## true cuando los sonidos ya están generados y puede sonar todo.
func sonidos_listos() -> bool:
	return _preparados


## true si el sonido (GeneradorSonidos.AIRE, PINTURA, COMPRESOR o EXTRACCION) está sonando.
func sonando(nombre: StringName) -> bool:
	return _sonando.get(nombre, false)


## El reproductor de un sonido (AudioStreamPlayer3D los de la pistola,
## AudioStreamPlayer los demás). Para los tests y la demo.
func obtener_reproductor(nombre: StringName) -> Node:
	return _reproductores.get(nombre)


## Cálculo del sonido de la pistola (para los tests y la demo).
func obtener_modelo_pistola() -> ModeloSonidoPistola:
	return _modelo


## Cálculo del compresor (para los tests y la demo).
func obtener_compresor() -> CicloCompresor:
	return _compresor


## Avanza el sonido delta segundos. Lo llama _process(); los tests lo llaman a mano.
func avanzar(delta: float) -> void:
	_modelo.actualizar(_apertura, _sale_pintura, _caudal_ml_min, delta)
	_compresor.actualizar(_modelo.fraccion_aire, delta)
	if ajustes.segundos_arranque_extraccion > 0.0:
		_arranque_extraccion = move_toward(_arranque_extraccion, 1.0, delta / ajustes.segundos_arranque_extraccion)
	else:
		_arranque_extraccion = 1.0
	if not _preparados:
		return
	_aplicar(GeneradorSonidos.AIRE, _modelo.volumen_aire * ajustes.volumen_aire, _modelo.tono_aire)
	_aplicar(GeneradorSonidos.PINTURA, _modelo.volumen_pintura * ajustes.volumen_pintura, _modelo.tono_pintura)
	_aplicar(GeneradorSonidos.COMPRESOR, _compresor.volumen() * ajustes.volumen_compresor, _compresor.tono())
	_aplicar(GeneradorSonidos.EXTRACCION, _arranque_extraccion * ajustes.volumen_extraccion,
			lerpf(ajustes.tono_extraccion_parada, 1.0, _arranque_extraccion))


# --- EventBus -----------------------------------------------------------------------

func _al_recibir_telemetria(t: TelemetriaPistola) -> void:
	if t == null:
		return
	# Al recuperar un intento interrumpido, core/ vuelve a publicar la telemetría
	# guardada a toda velocidad: no es la pistola de verdad y no debe sonar.
	if _recuperando():
		_apertura = 0.0
		_sale_pintura = false
		return
	_apertura = t.apertura_gatillo
	_sale_pintura = t.gatillo_pulsado
	_caudal_ml_min = t.caudal_ml_min
	for nombre: StringName in [GeneradorSonidos.AIRE, GeneradorSonidos.PINTURA]:
		var r: AudioStreamPlayer3D = _reproductores[nombre]
		if r.is_inside_tree():
			r.global_position = t.posicion_boquilla_m


func _al_cambiar_gatillo(pulsado: bool, t: TelemetriaPistola) -> void:
	if _recuperando():
		return
	_al_recibir_telemetria(t)
	_modelo.al_cambiar_gatillo(pulsado)


func _al_iniciar_sesion(_id_sesion: String, _ficha_pieza: FichaPieza, _ficha_producto: FichaProducto, ficha_pistola: FichaPistola) -> void:
	if ficha_pistola != null:
		_modelo.configurar_caudal_maximo(ficha_pistola.caudal_maximo_ml_min)


## true mientras GestorSesion (core/) rehace un intento interrumpido.
func _recuperando() -> bool:
	var gestor := get_node_or_null(^"/root/GestorSesion")
	return gestor != null and gestor.get(&"estado") == &"recuperando"


# --- Clics de los menús -----------------------------------------------------------------

func _al_anadir_nodo(nodo: Node) -> void:
	if nodo is BaseButton:
		_conectar_boton(nodo)


func _conectar_botones(raiz: Node) -> void:
	if raiz is BaseButton:
		_conectar_boton(raiz)
	for hijo in raiz.get_children():
		_conectar_botones(hijo)


func _conectar_boton(boton: BaseButton) -> void:
	# Solo los botones de la ventana principal (la del alumno, con sus paneles 3D).
	if boton.get_window() != get_tree().root:
		return
	if not boton.pressed.is_connected(_al_pulsar_boton):
		boton.pressed.connect(_al_pulsar_boton.bind(boton))


func _al_pulsar_boton(boton: BaseButton) -> void:
	if is_instance_valid(boton) and boton.has_meta(META_SIN_CLIC):
		return
	reproducir_clic()


# --- Interno --------------------------------------------------------------------------

func _crear_reproductores() -> void:
	for nombre: StringName in [GeneradorSonidos.AIRE, GeneradorSonidos.PINTURA]:
		var r := AudioStreamPlayer3D.new()
		r.bus = BUS_PISTOLA
		# Volumen según la distancia boquilla–oído (unit_size, max_db en aplicar_ajustes).
		r.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		# Sin el filtro que apaga los agudos con la distancia: a 1 m no se nota.
		r.attenuation_filter_cutoff_hz = 20500.0
		r.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		_anadir_reproductor(nombre, r)
	for nombre: StringName in [GeneradorSonidos.COMPRESOR, GeneradorSonidos.EXTRACCION]:
		var r := AudioStreamPlayer.new()
		r.bus = BUS_AMBIENTE
		_anadir_reproductor(nombre, r)
	var clic := AudioStreamPlayer.new()
	clic.bus = BUS_MENUS
	clic.max_polyphony = 4
	_anadir_reproductor(GeneradorSonidos.CLIC, clic)
	# Los buses existen antes de que suene nada (el reproductor elige su bus al arrancar).
	for bus: StringName in [BUS_PISTOLA, BUS_AMBIENTE, BUS_MENUS]:
		_asegurar_bus(bus)


func _anadir_reproductor(nombre: StringName, r: Node) -> void:
	r.name = String(nombre).capitalize()
	_reproductores[nombre] = r
	if nombre != GeneradorSonidos.CLIC:
		_sonando[nombre] = false
	add_child(r)


func _terminar_tarea() -> void:
	WorkerThreadPool.wait_for_task_completion(_tarea)
	_tarea = -1
	GeneradorSonidos.guardar_en_memoria(_generados_en_hilo)
	_generados_en_hilo = {}
	_usar_sonidos()


func _usar_sonidos() -> void:
	var grabados := {
		GeneradorSonidos.AIRE: ajustes.sonido_aire,
		GeneradorSonidos.PINTURA: ajustes.sonido_pintura,
		GeneradorSonidos.COMPRESOR: ajustes.sonido_compresor,
		GeneradorSonidos.EXTRACCION: ajustes.sonido_extraccion,
		GeneradorSonidos.CLIC: ajustes.sonido_clic,
	}
	for nombre: StringName in grabados:
		var sonido: AudioStream = grabados[nombre]
		if sonido == null:
			sonido = GeneradorSonidos.obtener(nombre)
		var r: Node = _reproductores[nombre]
		if r.get(&"stream") != sonido:
			if _sonando.get(nombre, false):
				_parar(nombre)
			r.set(&"stream", sonido)
	var ya_preparados := _preparados
	_preparados = true
	if not ya_preparados:
		sonidos_preparados.emit()


## Pone un bucle a sonar con ese volumen (lineal) y tono, o lo para si es silencio.
func _aplicar(nombre: StringName, volumen: float, tono: float) -> void:
	var r: Node = _reproductores[nombre]
	if volumen < ModeloSonidoPistola.SILENCIO or r.get(&"stream") == null:
		_parar(nombre)
		return
	r.set(&"volume_db", linear_to_db(volumen))
	r.set(&"pitch_scale", maxf(tono, 0.01))
	if not _sonando[nombre]:
		# Cada vez desde un punto distinto del bucle, para que no suene igual.
		var stream: AudioStream = r.get(&"stream")
		r.call(&"play", _rng.randf() * stream.get_length())
		_sonando[nombre] = true


func _parar(nombre: StringName) -> void:
	if _sonando.get(nombre, false):
		_reproductores[nombre].call(&"stop")
		_sonando[nombre] = false


## Índice del bus (lo crea, enviando a Master, si no existe).
static func _asegurar_bus(nombre: StringName) -> int:
	var indice := AudioServer.get_bus_index(nombre)
	if indice == -1:
		AudioServer.add_bus()
		indice = AudioServer.bus_count - 1
		AudioServer.set_bus_name(indice, nombre)
		AudioServer.set_bus_send(indice, &"Master")
	return indice


## Factor de volumen (0 = silencio, 1 = normal) en dB, o bus silenciado si es 0.
static func _poner_volumen_bus(indice: int, factor: float) -> void:
	if indice < 0:
		return
	AudioServer.set_bus_mute(indice, factor <= 0.0)
	AudioServer.set_bus_volume_db(indice, linear_to_db(factor) if factor > 0.0 else -80.0)


## Eco de la cabina en el bus de la pistola (un AudioEffectReverb, creado una vez).
func _configurar_eco(indice: int) -> void:
	var eco: AudioEffectReverb = null
	var posicion := -1
	for k in AudioServer.get_bus_effect_count(indice):
		if AudioServer.get_bus_effect(indice, k) is AudioEffectReverb:
			eco = AudioServer.get_bus_effect(indice, k)
			posicion = k
			break
	if eco == null:
		if ajustes.eco_cabina <= 0.0:
			return
		eco = AudioEffectReverb.new()
		AudioServer.add_bus_effect(indice, eco)
		posicion = AudioServer.get_bus_effect_count(indice) - 1
	# Cabina de chapa de unos 7 × 4 m: primeras reflexiones a los pocos milisegundos.
	eco.predelay_msec = 12.0
	eco.predelay_feedback = 0.2
	eco.room_size = ajustes.tamano_sala_eco
	eco.damping = 0.4
	eco.spread = 1.0
	eco.dry = 1.0
	eco.wet = ajustes.eco_cabina
	AudioServer.set_bus_effect_enabled(indice, posicion, ajustes.eco_cabina > 0.0)
