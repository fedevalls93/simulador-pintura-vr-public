class_name RigAlumno
extends Node3D
## El "cuerpo" del alumno: cabeza y dos mandos con gafas (OpenXR), o cámara
## con ratón y teclado sin gafas (modo escritorio, ver ControlEscritorio).
##
## Traduce la entrada de cada plataforma a lo mismo: un anclaje donde va la
## pistola, una apertura de gatillo 0–1, acciones (pausa, menú de mano, ayudas,
## coger un panel…), joysticks y vibración. No emite nada en EventBus: la pistola
## (gun/) publica gatillo y telemetría.
##
## Botones: los dice data/controles/por_defecto.tres (MapaControles). Por defecto,
## con la pistola en la derecha (con la izquierda se espeja):
##   Mano de la pistola: gatillo = pintar;  A/B = caudal − / +;  joystick = girar la pieza.
##   Mano libre:         X = menú de mano;  Y = ayudas visuales;  grip = coger un panel;
##                       joystick = recorrer listas y ajustar el valor elegido.
##   Mando izquierdo:    botón de menú = pausa.
##   Con un menú abierto (consulta_menu_abierto, la pone core/principal): A/B de la pistola =
##   Aceptar / Atrás (no el caudal) y su joystick recorre listas (no gira la pieza).
##
## Sesión de las gafas: CicloSesionXR sigue el estado de OpenXR (señales y sondeo en
## cada frame) y la pausa y reanudación de Android, en cualquier orden. Escribe una
## línea [sesion_xr] por cada cambio (logcat). El rig se procesa siempre, aunque el
## árbol esté en pausa (get_tree().paused), para que la vuelta no se quede bloqueada.
##
## Interfaz pública: ver xr/README.md.

## Se ha pasado de gafas a escritorio o al revés.
signal modo_cambiado(es_vr: bool)
## Se pide mover un regulador de la herramienta: parametro &"caudal", &"abanico" o
## &"presion"; pasos +1 abre, −1 cierra.
signal ajuste_pedido(parametro: StringName, pasos: int)
## Se ha pulsado (accion_pedida) o soltado (accion_soltada) el botón o la tecla de una
## acción (ver MapaControles.ACCION_*). Los reguladores salen además por ajuste_pedido.
signal accion_pedida(accion: StringName)
signal accion_soltada(accion: StringName)
## La herramienta ha cambiado de anclaje (cambio de mano o de modo).
signal anclaje_herramienta_cambiado(anclaje: Node3D)
## Con gafas: el alumno las lleva puestas y el simulador tiene el foco (true), o se
## las ha quitado, ha abierto el menú del sistema o se han desconectado (false).
signal gafas_en_uso_cambiado(en_uso: bool)
## Con gafas: el sistema ha recentrado el espacio de referencia (las gafas vuelven a
## ponerse o el alumno mantiene el botón de recentrado). Lo que se colocó delante de los
## ojos con la pose anterior (el menú de pausa) hay que volver a ponerlo.
signal pose_recentrada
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

## Qué hace cada botón (data/controles/). Público para la ayuda y los menús.
var mapa_controles: MapaControles = null
## true en el modo feria (feria/): los botones de caudal, abanico y presión no hacen nada (el público
## no puede descalibrar la pistola).
var reguladores_bloqueados: bool = false
## Dice si hay un menú abierto (-> bool): los botones y teclas de contexto "menu" mandan
## sobre los de "juego" (ver MapaControles). La pone core/principal; sin ella, nunca.
var consulta_menu_abierto: Callable = Callable()
## Dice si la mesa de preparación está a la vista (-> bool; la pone core/principal): valen las teclas del contexto «rutina».
var consulta_rutina_abierta: Callable = Callable()
## Estado de la sesión de las gafas (null sin OpenXR).
var ciclo_sesion: CicloSesionXR = null
## true en las Pico (APK): al pararse la sesión no hay escritorio al que pasar. Los
## tests lo cambian para probar los dos comportamientos.
var es_android: bool = OS.has_feature("android")

var _interfaz_xr: Object = null
## true si _interfaz_xr es el OpenXR de verdad (no uno de prueba): solo entonces se
## toca el viewport.
var _interfaz_real: bool = false
var _es_vr: bool = false
var _herramienta: Node3D = null
var _gatillo_bloqueado: bool = false
## Mano -> última posición y velocidad filtrada (para EntradaMano.velocidad).
var _posiciones_mano: Dictionary = {}
var _velocidades_mano: Dictionary = {}
## Mano -> VigilanteDispositivo.
var _vigilantes_mando: Dictionary = {
	MANO_DERECHA: VigilanteDispositivo.new(0.5),
	MANO_IZQUIERDA: VigilanteDispositivo.new(0.5),
}


func _ready() -> void:
	# En las Pico los mandos llegan también como gamepad: se ignoran (docs/controles.md, «Error del botón 734»).
	FiltroMandosAndroid.aplicar()
	# Siempre activo: aunque alguien pause el árbol, los mandos se siguen moviendo y la
	# vuelta de las gafas se detecta.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if mapa_controles == null:
		mapa_controles = MapaControles.new()
	for error in mapa_controles.validar():
		push_error("RigAlumno: data/controles incorrecto: %s" % error)
	_escritorio.mapa_controles = mapa_controles
	_escritorio.consulta_menu_abierto = menu_abierto
	_escritorio.consulta_rutina_abierta = rutina_abierta
	_mando_derecho.button_pressed.connect(_al_cambiar_boton.bind(_mando_derecho, true))
	_mando_derecho.button_released.connect(_al_cambiar_boton.bind(_mando_derecho, false))
	_mando_izquierdo.button_pressed.connect(_al_cambiar_boton.bind(_mando_izquierdo, true))
	_mando_izquierdo.button_released.connect(_al_cambiar_boton.bind(_mando_izquierdo, false))
	# Las teclas salen por las mismas señales que los botones de los mandos.
	_escritorio.accion_pedida.connect(_al_pedir_accion)
	_escritorio.accion_soltada.connect(func(accion: StringName) -> void: accion_soltada.emit(accion))

	# La frecuencia de la física con gafas la pone el autoload Calidad (core/).
	var openxr := XRServer.find_interface("OpenXR")
	if openxr != null and openxr.is_initialized():
		usar_interfaz_xr(openxr, true)
	else:
		_aplicar_modo(false)


func _process(delta: float) -> void:
	if _interfaz_xr != null and ciclo_sesion != null and _interfaz_xr.has_method(&"get_session_state"):
		# Corrige las señales que se pierdan (STOPPING -> IDLE no tiene señal; en Android
		# llegan de golpe al volver a primer plano).
		ciclo_sesion.sondear(int(_interfaz_xr.call(&"get_session_state")))
	if not _es_vr or not gafas_en_uso():
		# Sin foco OpenXR no actualiza los mandos: no se cuenta como "sin señal".
		return
	for mano: String in [MANO_DERECHA, MANO_IZQUIERDA]:
		var mando := obtener_mando(mano)
		var hay_senal := mando.get_is_active() and mando.get_has_tracking_data()
		var vigilante: VigilanteDispositivo = _vigilantes_mando[mano]
		if vigilante.actualizar(hay_senal, delta):
			_avisar_mando(mano, vigilante.disponible)


func _notification(que: int) -> void:
	# Android (Pico): el sistema manda el simulador a segundo plano (botón Pico, gafas
	# quitadas o dormidas) y lo trae de vuelta.
	if ciclo_sesion == null:
		return
	if que == NOTIFICATION_APPLICATION_PAUSED:
		ciclo_sesion.aplicacion_en_segundo_plano(true)
	elif que == NOTIFICATION_APPLICATION_RESUMED:
		ciclo_sesion.aplicacion_en_segundo_plano(false)


# --- Interfaz pública -------------------------------------------------------

## true si se está usando con gafas.
func es_vr() -> bool:
	return _es_vr


## Engancha el rig a una interfaz OpenXR (la de verdad al arrancar; en los tests, un
## objeto con las mismas señales y get_session_state()). real = false: no se toca el
## viewport (use_xr) ni la cámara.
func usar_interfaz_xr(interfaz: Object, real: bool = false) -> void:
	_interfaz_xr = interfaz
	_interfaz_real = real
	var inicial := CicloSesionXR.UNKNOWN
	if interfaz.has_method(&"get_session_state"):
		inicial = int(interfaz.call(&"get_session_state"))
	ciclo_sesion = CicloSesionXR.new(inicial)
	if not real:
		ciclo_sesion.escribir = func(_linea: String) -> void: pass
	ciclo_sesion.anotar("inicio: sesión %s, %s" % [CicloSesionXR.nombre(inicial),
			"Android" if es_android else "PC"])
	ciclo_sesion.estado_cambiado.connect(_al_cambiar_estado_sesion)
	ciclo_sesion.en_uso_cambiado.connect(_al_cambiar_en_uso)
	for senal: StringName in CicloSesionXR.SENALES:
		if interfaz.has_signal(senal):
			interfaz.connect(senal, ciclo_sesion.recibir_senal.bind(senal))
	if interfaz.has_signal(&"user_presence_changed"):
		interfaz.connect(&"user_presence_changed", ciclo_sesion.presencia_usuario)
	if interfaz.has_signal(&"pose_recentered"):
		interfaz.connect(&"pose_recentered", _al_recentrar)
	var inicializada: bool = interfaz.has_method(&"is_initialized") and bool(interfaz.call(&"is_initialized"))
	_aplicar_modo(inicializada)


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
	if not gafas_en_uso() or not mando.get_is_active() or not mando.get_has_tracking_data():
		# Sin seguimiento la pistola se queda congelada: mejor no pintar.
		return 0.0
	var entrada := mapa_controles.entrada_de(MapaControles.ACCION_PINTAR, mano_pistola)
	var nombre: StringName = entrada.get("entrada", &"trigger")
	return remapear_gatillo(mando.get_float(nombre), zona_muerta_gatillo, valor_gatillo_a_fondo)


## Joystick de una acción (MapaControles.ACCION_DESPLAZAR o ACCION_GIRAR_PIEZA), con
## la zona muerta quitada: x a la derecha, y hacia delante (arriba), de −1 a 1.
## Sin gafas sale de las teclas de data/controles/ (flechas, Z/X).
func obtener_eje(accion: StringName) -> Vector2:
	if not _es_vr:
		return _escritorio.obtener_eje(accion)
	if not gafas_en_uso():
		return Vector2.ZERO
	var entrada := mapa_controles.entrada_de(accion, mano_pistola)
	if entrada.is_empty():
		return Vector2.ZERO
	var mando := obtener_mando(entrada["mano"])
	if not mando.get_is_active():
		return Vector2.ZERO
	return mapa_controles.aplicar_zona_muerta(mando.get_vector2(entrada["entrada"]))


## true si la mesa de preparación está a la vista (ver consulta_rutina_abierta).
func rutina_abierta() -> bool:
	return consulta_rutina_abierta.is_valid() and bool(consulta_rutina_abierta.call())


## Sin gafas: la pistola pasa a la mano del ratón (el clic dispara y la rueda la aleja o gira la boquilla) o se cuelga. Con gafas no hace nada.
func activar_pistola_escritorio(en_mano: bool) -> void:
	if not _es_vr:
		_escritorio.manos.forzar_agarre(en_mano)


## Sin gafas: dice si la boquilla está dentro del cubo de purga (-> bool): con ella, la rueda gira la boquilla.
func establecer_consulta_boquilla_en_cubo(consulta: Callable) -> void:
	_escritorio.manos.consulta_boquilla_en_cubo = consulta


## Dónde está el orificio de la copa (-> Vector3 global): sin gafas, la tecla T pone ahí la otra mano (lo tapa).
func establecer_consulta_orificio_copa(consulta: Callable) -> void:
	_escritorio.manos.consulta_orificio_copa = consulta


## Sin gafas, con el trapo antiestático en la mano: dónde corta el cursor la pieza (ManosEscritorio.consulta_punto_frotado).
func establecer_consulta_punto_frotado(consulta: Callable) -> void:
	_escritorio.manos.consulta_punto_frotado = consulta


## Sin gafas: la otra mano tapa o destapa el orificio de la copa (tecla T). Con gafas no hace nada (se tapa con la mano).
func alternar_tapar_copa_escritorio() -> void:
	if not _es_vr:
		_escritorio.manos.alternar_tapar_copa()


## true si hay un menú abierto (ver consulta_menu_abierto).
func menu_abierto() -> bool:
	return consulta_menu_abierto.is_valid() and bool(consulta_menu_abierto.call())


## Sin gafas: apertura del gatillo con Ctrl + clic ("solo aire", por debajo del umbral
## de pintura de la pistola). La pone quien monta la escena con el umbral de gun/.
func establecer_apertura_solo_aire(apertura: float) -> void:
	_escritorio.apertura_solo_aire = clampf(apertura, 0.0, 1.0)


## Bloquea el gatillo (la pistola no pinta) mientras el puntero de menú de la mano
## de la pistola (o el ratón) apunta a un panel: ese clic es para el menú. Lo
## conecta quien monta la escena (core/principal) con las señales de ui/.
func establecer_gatillo_bloqueado(bloqueado: bool) -> void:
	_gatillo_bloqueado = bloqueado


func gatillo_bloqueado() -> bool:
	return _gatillo_bloqueado


## La mano (MANO_DERECHA o MANO_IZQUIERDA) como EntradaMano: dónde está, cómo se mueve y cuánto aprieta el agarre y el gatillo.
## Con gafas sale del mando (pose del mando, botón de agarre y gatillo). Sin gafas, de ratón y teclado (ManosEscritorio): la derecha
## es la mano del ratón y la izquierda solo tapa el orificio de la copa (tecla T). Es lo que lee la rutina de preparación (rutina/).
func entrada_mano(mano: StringName) -> EntradaMano:
	if not _es_vr:
		return _escritorio.entrada_mano(mano)
	var mando := obtener_mando(mano)
	var activa := gafas_en_uso() and mando.get_is_active() and mando.get_has_tracking_data()
	var pose := mando.global_transform
	var delta := get_physics_process_delta_time()
	var velocidad: Vector3 = _velocidades_mano.get(mano, Vector3.ZERO)
	if _posiciones_mano.has(mano) and delta > 0.0 and activa:
		velocidad = velocidad.lerp((pose.origin - Vector3(_posiciones_mano[mano])) / delta, 0.5)
	elif not activa:
		velocidad = Vector3.ZERO
	_posiciones_mano[mano] = pose.origin
	_velocidades_mano[mano] = velocidad
	var agarre := mando.get_float(&"grip") if activa else 0.0
	var gatillo := remapear_gatillo(mando.get_float(&"trigger"), zona_muerta_gatillo, valor_gatillo_a_fondo) if activa else 0.0
	return EntradaMano.crear(mano, pose, agarre, gatillo, velocidad, activa)


## Sin gafas: enciende (con la altura global de la tapa de la mesa) o apaga las manos del ratón para la rutina de preparación.
## Con gafas no hace nada (las manos son los mandos).
func activar_manos_escritorio(activas: bool, altura_mesa_m: float = 0.0) -> void:
	_escritorio.activar_manos(activas and not _es_vr, altura_mesa_m)


## Dice si esa mano lleva algo ahora (mano -> bool): sin gafas, un clic que no ha cogido nada se suelta solo.
func establecer_consulta_agarre(consulta: Callable) -> void:
	_escritorio.manos.consulta_lleva = consulta


## Sin gafas: pone la cámara de escritorio en "posicion" (global) mirando en
## "direccion", con la pistola a "distancia_herramienta_m" de la cámara (la
## profundidad del plano por el que la mueve el ratón). Con gafas no hace nada.
func encuadrar_escritorio(posicion: Vector3, direccion: Vector3, distancia_herramienta_m: float) -> void:
	if not _es_vr:
		_escritorio.encuadrar(posicion, direccion, distancia_herramienta_m)


## Ayudas visuales del rig (sin gafas: las medidas de la pistola en el texto de la
## pantalla). Con false (modo examen) no se enseñan.
func establecer_ayudas_visuales(activas: bool) -> void:
	_escritorio.establecer_medidas_visibles(activas)


## Cámara de escritorio (null con gafas).
func obtener_camara_escritorio() -> Camera3D:
	return null if _es_vr else _escritorio.obtener_camara()


## La cámara que ve el alumno (la de las gafas o la de escritorio).
func obtener_camara() -> Camera3D:
	return _camara_xr if _es_vr else _escritorio.obtener_camara()


## Mando de una mano (MANO_DERECHA o MANO_IZQUIERDA), p. ej. para colgarle el
## rayo de los menús. Solo tiene sentido con gafas.
func obtener_mando(mano: String) -> XRController3D:
	return _mando_izquierdo if mano == MANO_IZQUIERDA else _mando_derecho


## La mano que no lleva la pistola.
func obtener_mano_libre() -> String:
	return MANO_DERECHA if mano_pistola == MANO_IZQUIERDA else MANO_IZQUIERDA


## Vibración del mando de la pistola. amplitud 0–1; hay que llamarla en cada
## frame mientras deba vibrar. Sin gafas no hace nada.
func vibrar(amplitud: float) -> void:
	if not _es_vr or amplitud <= 0.0 or not gafas_en_uso():
		return
	_mando_pistola().trigger_haptic_pulse(&"haptic", frecuencia_vibracion_hz,
			clampf(amplitud, 0.0, 1.0), duracion_pulso_vibracion_s, 0.0)


## Vibración del mando de esa mano (amplitud 0–1; hay que llamarla en cada frame mientras deba vibrar). Es la de la mesa de
## preparación (verter): cualquiera de las dos manos. Sin gafas no hace nada.
func vibrar_mano(mano: StringName, amplitud: float) -> void:
	if not _es_vr or amplitud <= 0.0 or not gafas_en_uso():
		return
	obtener_mando(mano).trigger_haptic_pulse(&"haptic", frecuencia_vibracion_hz, clampf(amplitud, 0.0, 1.0),
			duracion_pulso_vibracion_s, 0.0)


## Con gafas: si el alumno las lleva puestas y el simulador tiene el foco.
## Sin gafas: siempre true.
func gafas_en_uso() -> bool:
	return not _es_vr or (ciclo_sesion != null and ciclo_sesion.en_uso)


## Con gafas: si el mando de esa mano tiene señal. Sin gafas: siempre true.
func mando_disponible(mano: String) -> bool:
	if not _es_vr:
		return true
	var vigilante: VigilanteDispositivo = _vigilantes_mando.get(mano)
	return vigilante == null or vigilante.disponible


## Cambia la mano de la pistola: MANO_DERECHA o MANO_IZQUIERDA. Los botones se
## espejan solos (MapaControles).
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
	if _interfaz_real or not vr:
		get_viewport().use_xr = vr and _interfaz_real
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


func _al_cambiar_boton(nombre: String, mando: XRController3D, pulsado: bool) -> void:
	if not _es_vr:
		return
	var mano := MANO_IZQUIERDA if mando == _mando_izquierdo else MANO_DERECHA
	var accion := mapa_controles.accion_de_boton(mano, StringName(nombre), mano_pistola, menu_abierto())
	if accion == &"":
		return
	if pulsado:
		_al_pedir_accion(accion)
	else:
		accion_soltada.emit(accion)


## Una acción pedida por un botón o una tecla. Los reguladores de la pistola salen
## además por ajuste_pedido (gun/ los escucha).
func _al_pedir_accion(accion: StringName) -> void:
	if reguladores_bloqueados:
		accion_pedida.emit(accion)
		return
	match accion:
		MapaControles.ACCION_CAUDAL_MENOS:
			ajuste_pedido.emit(&"caudal", -1)
		MapaControles.ACCION_CAUDAL_MAS:
			ajuste_pedido.emit(&"caudal", 1)
		MapaControles.ACCION_ABANICO_MENOS:
			ajuste_pedido.emit(&"abanico", -1)
		MapaControles.ACCION_ABANICO_MAS:
			ajuste_pedido.emit(&"abanico", 1)
		MapaControles.ACCION_PRESION_MENOS:
			ajuste_pedido.emit(&"presion", -1)
		MapaControles.ACCION_PRESION_MAS:
			ajuste_pedido.emit(&"presion", 1)
	accion_pedida.emit(accion)


func _al_cambiar_estado_sesion(_anterior: int, nuevo: int, _origen: String) -> void:
	if ciclo_sesion.sesion_parada():
		# Las gafas se han desconectado o el runtime se cierra. En el PC se sigue con el
		# ratón (el profesor puede terminar el intento). En Android no hay escritorio:
		# se sigue en VR esperando a que vuelva la sesión (cambiar a escritorio dejaba de
		# mandar imágenes a las gafas y la vuelta se quedaba colgada).
		if _es_vr and not es_android and nuevo != CicloSesionXR.IDLE:
			_aplicar_modo(false)
		if nuevo == CicloSesionXR.LOSS_PENDING:
			ciclo_sesion.anotar("el runtime de las gafas ha perdido la sesión; si no vuelve sola, hay que reiniciar el simulador")
		return
	if ciclo_sesion.sesion_corriendo() and not _es_vr:
		# La sesión de las gafas vuelve a empezar (cable enchufado otra vez en el PC).
		var inicializada: bool = _interfaz_xr.has_method(&"is_initialized") and bool(_interfaz_xr.call(&"is_initialized"))
		if inicializada:
			print("[xr] Las gafas han vuelto: modo VR otra vez.")
			_aplicar_modo(true)


func _al_cambiar_en_uso(en_uso: bool) -> void:
	if en_uso:
		# Al recuperar el foco los mandos empiezan de cero: si alguno se había dado por
		# perdido, se avisa de que ha vuelto (si no, su pausa no se quitaría nunca).
		for mano: String in [MANO_DERECHA, MANO_IZQUIERDA]:
			var vigilante: VigilanteDispositivo = _vigilantes_mando[mano]
			if vigilante.reiniciar():
				_avisar_mando(mano, true)
	print("[xr] Gafas %s." % ("en uso" if en_uso else "sin usar (quitadas, menú del sistema o desconectadas)"))
	gafas_en_uso_cambiado.emit(en_uso)


func _avisar_mando(mano: String, disponible: bool) -> void:
	print("[xr] Mando %s %s." % [mano, "con señal" if disponible else "SIN SEÑAL (¿batería?)"])
	mando_disponible_cambiado.emit(mano, disponible)


func _al_recentrar() -> void:
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)
	pose_recentrada.emit()
