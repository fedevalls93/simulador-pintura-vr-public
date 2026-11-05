class_name RigAlumno
extends Node3D
## El "cuerpo" del alumno: cabeza y dos mandos con gafas (OpenXR), o cámara
## con ratón y teclado sin gafas (modo escritorio, ver ControlEscritorio).
##
## Traduce la entrada de cada plataforma a lo mismo: un anclaje donde va la
## pistola, una apertura de gatillo 0–1, peticiones de ajuste y vibración.
## No emite nada en EventBus: la pistola (gun/) publica gatillo y telemetría.
##
## Botones con gafas (Pico 4 / perfil por defecto de OpenXR de Godot):
##   Mano de la pistola: gatillo = gatillo;  A/X = cerrar caudal;  B/Y = abrir caudal;
##                       pulsar joystick = mostrar/ocultar cono.
##   Otra mano:          A/X = cerrar abanico;  B/Y = abrir abanico.
##
## Interfaz pública: ver xr/README.md.

## Se ha pasado de gafas a escritorio o al revés.
signal modo_cambiado(es_vr: bool)
## Se pide mover un regulador de la herramienta: parametro &"caudal" o &"abanico";
## pasos +1 abre, −1 cierra.
signal ajuste_pedido(parametro: StringName, pasos: int)
## Se pide mostrar u ocultar el cono de pulverización.
signal visualizacion_cono_alternada
## La herramienta ha cambiado de anclaje (cambio de mano o de modo).
signal anclaje_herramienta_cambiado(anclaje: Node3D)
## Con gafas: el alumno las lleva puestas y el simulador tiene el foco (true), o se
## las ha quitado, ha abierto el menú del sistema o se han desconectado (false).
signal gafas_en_uso_cambiado(en_uso: bool)
## Con gafas: un mando se ha quedado sin señal (batería, fuera de la vista de las
## cámaras) más de segundos_gracia_mando, o ha vuelto.
signal mando_disponible_cambiado(mano: String, disponible: bool)

const MANO_DERECHA := &"derecha"
const MANO_IZQUIERDA := &"izquierda"

## Mano que sujeta la pistola.
@export_enum("derecha", "izquierda") var mano_pistola: String = "derecha":
	set = establecer_mano_pistola

@export_group("Gatillo del mando")
## Por debajo de este valor del mando el gatillo cuenta como suelto
## (el gatillo de reposo no siempre marca 0 exacto).
@export_range(0.0, 0.5) var zona_muerta_gatillo: float = 0.02
## A partir de este valor del mando el gatillo cuenta como a fondo.
@export_range(0.5, 1.0) var valor_gatillo_a_fondo: float = 0.98

@export_group("Dispositivos")
## Segundos que un mando puede estar sin señal antes de avisar con
## mando_disponible_cambiado (evita avisos por cortes de un instante).
@export var segundos_gracia_mando: float = 0.5:
	set(valor):
		segundos_gracia_mando = maxf(valor, 0.0)
		for vigilante: VigilanteDispositivo in _vigilantes_mando.values():
			vigilante.gracia_s = segundos_gracia_mando

@export_group("Vibración")
## Frecuencia de la vibración (Hz). 0 = la que elija el mando.
@export var frecuencia_vibracion_hz: float = 0.0
## Duración de cada pulso (s). Se renueva en cada frame mientras haya que vibrar,
## así que debe ser algo mayor que un frame.
@export var duracion_pulso_vibracion_s: float = 0.05

@onready var _origen_xr: XROrigin3D = $OrigenXR
@onready var _camara_xr: XRCamera3D = $OrigenXR/CamaraXR
@onready var _mando_derecho: XRController3D = $OrigenXR/ManoDerecha
@onready var _mando_izquierdo: XRController3D = $OrigenXR/ManoIzquierda
@onready var _escritorio: ControlEscritorio = $Escritorio

var _interfaz_xr: XRInterface = null
var _es_vr: bool = false
var _herramienta: Node3D = null
var _gatillo_bloqueado: bool = false
var _gafas_en_uso: bool = true
## Mano -> VigilanteDispositivo.
var _vigilantes_mando: Dictionary = {
	MANO_DERECHA: VigilanteDispositivo.new(0.5),
	MANO_IZQUIERDA: VigilanteDispositivo.new(0.5),
}


func _ready() -> void:
	_mando_derecho.button_pressed.connect(_al_pulsar_boton.bind(_mando_derecho))
	_mando_izquierdo.button_pressed.connect(_al_pulsar_boton.bind(_mando_izquierdo))
	# Las peticiones del teclado salen por las mismas señales que las de los mandos.
	_escritorio.ajuste_pedido.connect(
			func(parametro: StringName, pasos: int) -> void: ajuste_pedido.emit(parametro, pasos))
	_escritorio.visualizacion_cono_alternada.connect(
			func() -> void: visualizacion_cono_alternada.emit())

	# La frecuencia de la física con gafas la pone el autoload Calidad (core/).
	_interfaz_xr = XRServer.find_interface("OpenXR")
	if _interfaz_xr != null:
		_conectar_si_existe(_interfaz_xr, &"session_stopping", _al_parar_sesion_xr)
		_conectar_si_existe(_interfaz_xr, &"session_begun", _al_empezar_sesion_xr)
		_conectar_si_existe(_interfaz_xr, &"session_focussed", _establecer_gafas_en_uso.bind(true))
		_conectar_si_existe(_interfaz_xr, &"session_visible", _establecer_gafas_en_uso.bind(false))
		_conectar_si_existe(_interfaz_xr, &"session_loss_pending", _establecer_gafas_en_uso.bind(false))
		_conectar_si_existe(_interfaz_xr, &"user_presence_changed", _establecer_gafas_en_uso)
		_conectar_si_existe(_interfaz_xr, &"pose_recentered", _al_recentrar)
	_aplicar_modo(_interfaz_xr != null and _interfaz_xr.is_initialized())


func _process(delta: float) -> void:
	if not _es_vr:
		return
	for mano: String in [MANO_DERECHA, MANO_IZQUIERDA]:
		var mando := obtener_mando(mano)
		var hay_senal := mando.get_is_active() and mando.get_has_tracking_data()
		var vigilante: VigilanteDispositivo = _vigilantes_mando[mano]
		if vigilante.actualizar(hay_senal, delta):
			print("[xr] Mando %s %s." % [mano, "con señal" if vigilante.disponible else "SIN SEÑAL (¿batería?)"])
			mando_disponible_cambiado.emit(mano, vigilante.disponible)


# --- Interfaz pública -------------------------------------------------------

## true si se está usando con gafas.
func es_vr() -> bool:
	return _es_vr


## Nodo donde va la herramienta: la mano elegida con gafas, o el punto que
## sigue al ratón en escritorio.
func obtener_anclaje_herramienta() -> Node3D:
	if _es_vr:
		return _mando_pistola().get_node("AnclajeHerramienta") as Node3D
	return _escritorio.obtener_anclaje_herramienta()


## Cuelga la herramienta (la pistola) del anclaje activo. El rig la cambia
## de sitio solo al cambiar de mano o de modo.
func sujetar_herramienta(herramienta: Node3D) -> void:
	_herramienta = herramienta
	_recolocar_herramienta()


## Recorrido del gatillo: 0 = suelto, 1 = a fondo. Vale 0 mientras esté bloqueado.
func obtener_apertura_gatillo() -> float:
	if _gatillo_bloqueado:
		return 0.0
	if not _es_vr:
		return _escritorio.obtener_apertura_gatillo()
	var mando := _mando_pistola()
	if not mando.get_is_active() or not mando.get_has_tracking_data():
		# Sin seguimiento la pistola se queda congelada: mejor no pintar.
		return 0.0
	return remapear_gatillo(mando.get_float(&"trigger"), zona_muerta_gatillo, valor_gatillo_a_fondo)


## Bloquea el gatillo (la pistola no pinta) mientras el puntero de menú de la mano
## de la pistola (o el ratón) apunta a un panel: ese clic es para el menú. Lo
## conecta quien monta la escena (core/principal) con las señales de ui/.
func establecer_gatillo_bloqueado(bloqueado: bool) -> void:
	_gatillo_bloqueado = bloqueado


func gatillo_bloqueado() -> bool:
	return _gatillo_bloqueado


## Sin gafas: pone la cámara de escritorio en "posicion" (global) mirando en
## "direccion", con la pistola a "distancia_herramienta_m" de la cámara (la
## profundidad del plano por el que la mueve el ratón). Con gafas no hace nada.
func encuadrar_escritorio(posicion: Vector3, direccion: Vector3, distancia_herramienta_m: float) -> void:
	if not _es_vr:
		_escritorio.encuadrar(posicion, direccion, distancia_herramienta_m)


## Cámara de escritorio (null con gafas).
## Ayudas visuales del rig (sin gafas: las medidas de la pistola en el texto de la
## pantalla). Con false (modo examen) no se enseñan.
func establecer_ayudas_visuales(activas: bool) -> void:
	_escritorio.establecer_medidas_visibles(activas)


func obtener_camara_escritorio() -> Camera3D:
	return null if _es_vr else _escritorio.obtener_camara()


## Mando de una mano (MANO_DERECHA o MANO_IZQUIERDA), p. ej. para colgarle el
## rayo de los menús. Solo tiene sentido con gafas.
func obtener_mando(mano: String) -> XRController3D:
	return _mando_izquierdo if mano == MANO_IZQUIERDA else _mando_derecho


## Vibración del mando de la pistola. amplitud 0–1; hay que llamarla en cada
## frame mientras deba vibrar. Sin gafas no hace nada.
func vibrar(amplitud: float) -> void:
	if not _es_vr or amplitud <= 0.0:
		return
	_mando_pistola().trigger_haptic_pulse(&"haptic", frecuencia_vibracion_hz,
			clampf(amplitud, 0.0, 1.0), duracion_pulso_vibracion_s, 0.0)


## Con gafas: si el alumno las lleva puestas y el simulador tiene el foco.
## Sin gafas: siempre true.
func gafas_en_uso() -> bool:
	return not _es_vr or _gafas_en_uso


## Con gafas: si el mando de esa mano tiene señal. Sin gafas: siempre true.
func mando_disponible(mano: String) -> bool:
	if not _es_vr:
		return true
	var vigilante: VigilanteDispositivo = _vigilantes_mando.get(mano)
	return vigilante == null or vigilante.disponible


## Cambia la mano de la pistola: MANO_DERECHA o MANO_IZQUIERDA.
func establecer_mano_pistola(mano: String) -> void:
	if mano != MANO_DERECHA and mano != MANO_IZQUIERDA:
		push_error("RigAlumno: mano desconocida '%s' (usa 'derecha' o 'izquierda')." % mano)
		return
	mano_pistola = mano
	if is_node_ready():
		_recolocar_herramienta()


func obtener_mano_pistola() -> String:
	return mano_pistola


## Valor del gatillo del mando (0–1) a apertura 0–1, quitando la zona muerta
## del reposo y el tramo final que algunos mandos no alcanzan.
static func remapear_gatillo(valor: float, zona_muerta: float, a_fondo: float) -> float:
	if a_fondo <= zona_muerta:
		return 1.0 if valor > zona_muerta else 0.0
	return clampf(inverse_lerp(zona_muerta, a_fondo, valor), 0.0, 1.0)


# --- Interno ----------------------------------------------------------------

func _mando_pistola() -> XRController3D:
	return _mando_izquierdo if mano_pistola == MANO_IZQUIERDA else _mando_derecho


func _aplicar_modo(vr: bool) -> void:
	_es_vr = vr
	get_viewport().use_xr = vr
	if vr:
		_escritorio.desactivar()
		_camara_xr.current = true
		print("[xr] Modo VR: pistola en la mano %s." % mano_pistola)
	else:
		_escritorio.activar()
		print("[xr] Modo escritorio: ratón y teclado.")
	_recolocar_herramienta()
	modo_cambiado.emit(vr)


func _recolocar_herramienta() -> void:
	_actualizar_marcadores_manos()
	if _herramienta == null or not is_instance_valid(_herramienta):
		return
	var anclaje := obtener_anclaje_herramienta()
	var padre := _herramienta.get_parent()
	if padre == null:
		anclaje.add_child(_herramienta)
	elif padre != anclaje:
		_herramienta.reparent(anclaje, false)
	_herramienta.transform = Transform3D.IDENTITY
	if _herramienta.has_method(&"reiniciar_seguimiento"):
		_herramienta.call(&"reiniciar_seguimiento")
	anclaje_herramienta_cambiado.emit(anclaje)


## Con gafas, la mano libre muestra una bolita para que el alumno la vea; la de
## la pistola no (ya se ve la pistola). Sin gafas no se ve ninguna (los mandos no
## se mueven y la bolita se quedaría en el suelo).
func _actualizar_marcadores_manos() -> void:
	if not is_node_ready():
		return
	var pistola_en_derecha := mano_pistola == MANO_DERECHA
	(_mando_derecho.get_node("Marcador") as Node3D).visible = _es_vr and not pistola_en_derecha
	(_mando_izquierdo.get_node("Marcador") as Node3D).visible = _es_vr and pistola_en_derecha


func _al_pulsar_boton(nombre: String, mando: XRController3D) -> void:
	if not _es_vr:
		return
	var es_mano_pistola := mando == _mando_pistola()
	var regulador := &"caudal" if es_mano_pistola else &"abanico"
	match nombre:
		"ax_button":
			ajuste_pedido.emit(regulador, -1)
		"by_button":
			ajuste_pedido.emit(regulador, 1)
		"primary_click":
			if es_mano_pistola:
				visualizacion_cono_alternada.emit()


func _al_parar_sesion_xr() -> void:
	# Las gafas se han desconectado o el runtime se cierra: se sigue en escritorio.
	_establecer_gafas_en_uso(false)
	if _es_vr:
		_aplicar_modo(false)


## La sesión de las gafas vuelve a empezar (se han vuelto a conectar o a poner tras
## dormirse): se vuelve a modo VR. Al arrancar con gafas ya se está en VR.
func _al_empezar_sesion_xr() -> void:
	if not _es_vr and _interfaz_xr != null and _interfaz_xr.is_initialized():
		print("[xr] Las gafas han vuelto: modo VR otra vez.")
		for vigilante: VigilanteDispositivo in _vigilantes_mando.values():
			vigilante.reiniciar()
		_aplicar_modo(true)
	_establecer_gafas_en_uso(true)


func _establecer_gafas_en_uso(en_uso: bool) -> void:
	if en_uso == _gafas_en_uso:
		return
	_gafas_en_uso = en_uso
	print("[xr] Gafas %s." % ("en uso" if en_uso else "sin usar (quitadas, menú del sistema o desconectadas)"))
	gafas_en_uso_cambiado.emit(en_uso)


func _al_recentrar() -> void:
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


static func _conectar_si_existe(objeto: Object, senal: StringName, destino: Callable) -> void:
	if objeto.has_signal(senal):
		objeto.connect(senal, destino)
