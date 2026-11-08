class_name SonidoPortada
extends Node
## Sonido propio de la portada: música ambiental y efectos de aparición, de paso del
## rayo por los botones y de selección.
##
## Solo escucha el EventBus (portada_fase_cambiada, menu_elemento_resaltado,
## menu_elemento_pulsado), así que el módulo de audio puede sustituirlo escuchando las
## mismas señales: en ese caso, poner sonido_propio = false en data/portada/.
## Los sonidos los genera tools/generar_sonidos_portada.py (obra propia, CC0).
## Usa los buses de la configuración si existen; si no, "Master".

## Efectos que se pueden solapar a la vez.
const VOCES_EFECTOS := 4
## Separación mínima entre dos sonidos de foco (al barrer la lista con el rayo).
const SEGUNDOS_ENTRE_FOCOS := 0.045
const VOLUMEN_SILENCIO_DB := -48.0
const IDS_ATRAS: Array[StringName] = [&"atras", &"cancelar"]

var configuracion: ConfiguracionPortada = null
var musica: AudioStreamPlayer = null
## Último efecto lanzado (para los tests y para depurar).
var ultimo_efecto: AudioStream = null

var _voces: Array[AudioStreamPlayer] = []
var _siguiente_voz: int = 0
var _ultimo_foco_ms: int = -100000
var _fundido_musica: Tween = null


func _init(config: ConfiguracionPortada = null) -> void:
	configuracion = config
	name = "SonidoPortada"


func _ready() -> void:
	if configuracion == null:
		configuracion = ConfiguracionPortada.por_defecto()
	if configuracion == null or not configuracion.sonido_propio:
		return
	musica = AudioStreamPlayer.new()
	musica.name = "Musica"
	musica.bus = bus_o_master(configuracion.bus_musica)
	musica.stream = configuracion.musica
	if musica.stream is AudioStreamOggVorbis:
		(musica.stream as AudioStreamOggVorbis).loop = true
	musica.volume_db = VOLUMEN_SILENCIO_DB
	add_child(musica)
	for k in VOCES_EFECTOS:
		var voz := AudioStreamPlayer.new()
		voz.name = "Efecto%d" % k
		voz.bus = bus_o_master(configuracion.bus_efectos)
		voz.volume_db = configuracion.volumen_efectos_db
		add_child(voz)
		_voces.append(voz)
	var bus := get_node_or_null(^"/root/EventBus")
	if bus != null:
		bus.connect(&"portada_fase_cambiada", _al_cambiar_fase)
		bus.connect(&"menu_elemento_resaltado", _al_resaltar)
		bus.connect(&"menu_elemento_pulsado", _al_pulsar)


## El bus si existe; si no, "Master".
static func bus_o_master(nombre: StringName) -> StringName:
	return nombre if AudioServer.get_bus_index(nombre) >= 0 else &"Master"


## Arranca la música subiendo el volumen poco a poco.
func iniciar_musica(fundido_s: float = 2.5) -> void:
	if musica == null or musica.stream == null:
		return
	if not musica.playing:
		musica.volume_db = VOLUMEN_SILENCIO_DB
		musica.play()
	_fundir_musica(configuracion.volumen_musica_db, fundido_s)


## Baja la música hasta pararla.
func parar_musica(fundido_s: float = 1.0) -> void:
	if musica == null or not musica.playing:
		return
	_fundir_musica(VOLUMEN_SILENCIO_DB, fundido_s, true)


func reproducir(sonido: AudioStream) -> void:
	if sonido == null or _voces.is_empty():
		return
	var voz := _voces[_siguiente_voz]
	_siguiente_voz = (_siguiente_voz + 1) % _voces.size()
	voz.stream = sonido
	voz.play()
	ultimo_efecto = sonido


func _al_cambiar_fase(fase: StringName) -> void:
	match fase:
		&"intro":
			iniciar_musica()
		&"titulo":
			reproducir(configuracion.sonido_titulo)
		&"menu":
			iniciar_musica(1.0)
			reproducir(configuracion.sonido_menu)
		&"saliendo":
			reproducir(configuracion.sonido_transicion)
			parar_musica(maxf(configuracion.duracion_fundido_s, 0.3))


func _al_resaltar(_id: StringName) -> void:
	var ahora := Time.get_ticks_msec()
	if ahora - _ultimo_foco_ms < SEGUNDOS_ENTRE_FOCOS * 1000.0:
		return
	_ultimo_foco_ms = ahora
	reproducir(configuracion.sonido_foco)


func _al_pulsar(id: StringName, disponible: bool) -> void:
	if not disponible:
		reproducir(configuracion.sonido_no_disponible)
	elif IDS_ATRAS.has(id):
		reproducir(configuracion.sonido_atras)
	else:
		reproducir(configuracion.sonido_seleccion)


func _fundir_musica(objetivo_db: float, duracion: float, parar_al_final: bool = false) -> void:
	if _fundido_musica != null:
		_fundido_musica.kill()
		_fundido_musica = null
	if duracion <= 0.0 or not is_inside_tree():
		musica.volume_db = objetivo_db
		if parar_al_final:
			musica.stop()
		return
	_fundido_musica = create_tween()
	_fundido_musica.tween_property(musica, ^"volume_db", objetivo_db, duracion) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if objetivo_db > musica.volume_db else Tween.EASE_IN)
	if parar_al_final:
		_fundido_musica.tween_callback(musica.stop)
