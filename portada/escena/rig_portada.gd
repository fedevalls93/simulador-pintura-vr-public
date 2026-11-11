class_name RigPortada
extends Node3D
## Quien mira la portada: con gafas, la cabeza y los dos mandos con su rayo de menú;
## sin gafas, la cámara cinematográfica y el ratón.
##
## Es más sencillo que el rig de la práctica (xr/RigAlumno): aquí no hay pistola ni
## ayuda de controles en pantalla. Los rayos y el ratón son los de ui/ (PunteroMando y
## PunteroRaton), los mismos que en los menús de la práctica.
## Con gafas, al pasar el rayo por un botón del menú el mando vibra un instante.
##
## Sesión de las gafas: el mismo CicloSesionXR que la práctica (líneas [sesion_xr] en
## logcat). En Android no se pasa nunca a escritorio (no lo hay): al quitarse las gafas
## se espera a que la sesión vuelva. En el PC, con la sesión parada se pasa al ratón y,
## al volver, otra vez a VR.
##
## Mandos del menú (los mismos de data/controles/ que en la práctica, con el menú abierto):
## A/B de la mano de la pistola = Aceptar/Atrás, los dos joysticks recorren el menú y el
## grip del mando libre coge el panel. Salen por accion_pedida / accion_soltada y
## obtener_eje(); quien monta la portada decide qué hacen.

## Se ha pulsado un botón del mando, una tecla o el ratón (para saltar la entrada).
signal boton_pulsado
## Se ha pasado de gafas a escritorio (las gafas se han desconectado).
signal modo_cambiado(es_vr: bool)
## Botón de un mando con acción en data/controles/ (contexto de menú): pulsado o soltado.
signal accion_pedida(accion: StringName)
signal accion_soltada(accion: StringName)

## Vibración al pasar por un botón (0–1) y su duración (s).
const VIBRACION_FOCO := 0.22
const DURACION_VIBRACION_S := 0.03
const MANOS := {"ManoDerecha": &"right_hand", "ManoIzquierda": &"left_hand"}

var modo_vr: bool = false
var origen_xr: XROrigin3D = null
var camara_xr: XRCamera3D = null
var camara_escritorio: CamaraCinematica = null
var punteros_mando: Array[PunteroMando] = []
var puntero_raton: PunteroRaton = null

var ciclo_sesion: CicloSesionXR = null
var es_android: bool = OS.has_feature("android")
## Qué hace cada botón (data/controles/) y en qué mano va la pistola (espejo para zurdos).
var mapa_controles: MapaControles = null
var mano_pistola: StringName = MapaControles.MANO_DERECHA

var _interfaz_xr: Object = null
var _interfaz_real: bool = false


func _ready() -> void:
	# En las Pico los mandos llegan también como gamepad: se ignoran (docs/controles.md, «Error del botón 734»).
	FiltroMandosAndroid.aplicar()
	if mapa_controles == null:
		mapa_controles = MapaControles.new()
	origen_xr = XROrigin3D.new()
	origen_xr.name = "OrigenXR"
	add_child(origen_xr)
	camara_xr = XRCamera3D.new()
	camara_xr.name = "CamaraXR"
	camara_xr.near = 0.02
	camara_xr.position = Vector3(0.0, 1.6, 0.0)
	origen_xr.add_child(camara_xr)
	for nombre: String in MANOS:
		var mando := XRController3D.new()
		mando.name = nombre
		mando.tracker = MANOS[nombre]
		mando.pose = &"aim"
		origen_xr.add_child(mando)
		mando.add_child(_marcador_mando())
		mando.button_pressed.connect(func(_accion: String) -> void: boton_pulsado.emit())
		mando.button_pressed.connect(_al_cambiar_boton.bind(mando, true))
		mando.button_released.connect(_al_cambiar_boton.bind(mando, false))
		var puntero := PunteroMando.new()
		puntero.name = "PunteroMenu"
		mando.add_child(puntero)
		punteros_mando.append(puntero)

	camara_escritorio = CamaraCinematica.new()
	camara_escritorio.name = "CamaraCine"
	add_child(camara_escritorio)

	process_mode = Node.PROCESS_MODE_ALWAYS
	var bus := get_node_or_null(^"/root/EventBus")
	if bus != null:
		bus.connect(&"menu_elemento_resaltado", _al_resaltar_elemento)
	var openxr := XRServer.find_interface("OpenXR")
	if openxr != null and openxr.is_initialized():
		usar_interfaz_xr(openxr, true)
	else:
		_aplicar_modo(false)


func _process(_delta: float) -> void:
	if ciclo_sesion != null and _interfaz_xr.has_method(&"get_session_state"):
		ciclo_sesion.sondear(int(_interfaz_xr.call(&"get_session_state")))


func _notification(que: int) -> void:
	if ciclo_sesion == null:
		return
	if que == NOTIFICATION_APPLICATION_PAUSED:
		ciclo_sesion.aplicacion_en_segundo_plano(true)
	elif que == NOTIFICATION_APPLICATION_RESUMED:
		ciclo_sesion.aplicacion_en_segundo_plano(false)


## Engancha la interfaz OpenXR (la de verdad; en los tests, una simulada con real = false).
func usar_interfaz_xr(interfaz: Object, real: bool = false) -> void:
	_interfaz_xr = interfaz
	_interfaz_real = real
	ciclo_sesion = CicloSesionXR.new(int(interfaz.call(&"get_session_state")) if interfaz.has_method(&"get_session_state") else 0)
	if not real:
		ciclo_sesion.escribir = func(_l: String) -> void: pass
	ciclo_sesion.anotar("portada: sesión %s" % CicloSesionXR.nombre(ciclo_sesion.estado))
	for senal: StringName in CicloSesionXR.SENALES:
		if interfaz.has_signal(senal):
			interfaz.connect(senal, ciclo_sesion.recibir_senal.bind(senal))
	if interfaz.has_signal(&"user_presence_changed"):
		interfaz.connect(&"user_presence_changed", ciclo_sesion.presencia_usuario)
	ciclo_sesion.estado_cambiado.connect(_al_cambiar_estado_sesion)
	_aplicar_modo(bool(interfaz.call(&"is_initialized")) if interfaz.has_method(&"is_initialized") else false)


## Mando de una mano (&"derecha" / &"izquierda"), o null.
func obtener_mando(mano: StringName) -> XRController3D:
	return origen_xr.get_node_or_null(^"ManoDerecha" if mano == MapaControles.MANO_DERECHA else ^"ManoIzquierda") as XRController3D


## El mando que no lleva la pistola (el del grip para coger el panel).
func mando_libre() -> XRController3D:
	return obtener_mando(MapaControles.mano_fisica(MapaControles.MANO_LIBRE, mano_pistola))


func mando_pistola() -> XRController3D:
	return obtener_mando(MapaControles.mano_fisica(MapaControles.MANO_PISTOLA, mano_pistola))


## Joystick de una acción (ACCION_DESPLAZAR o ACCION_DESPLAZAR_PISTOLA), con la zona
## muerta quitada; sin gafas, de las teclas de data/controles/ (flechas).
func obtener_eje(accion: StringName) -> Vector2:
	if not modo_vr:
		var teclas := mapa_controles.teclas_eje(accion)
		var eje := Vector2.ZERO
		for k in 4:
			if teclas[k] != KEY_NONE and Input.is_physical_key_pressed(teclas[k]):
				eje += [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP][k]
		return eje
	var entrada := mapa_controles.entrada_de(accion, mano_pistola)
	if entrada.is_empty():
		return Vector2.ZERO
	var mando := obtener_mando(entrada["mano"])
	if mando == null or not mando.get_is_active():
		return Vector2.ZERO
	return mapa_controles.aplicar_zona_muerta(mando.get_vector2(entrada["entrada"]))


## El puntero (rayo) de un mando, o null.
func puntero_de(mando: XRController3D) -> PunteroMando:
	return mando.get_node_or_null(^"PunteroMenu") as PunteroMando if mando != null else null


func _al_cambiar_boton(nombre: String, mando: XRController3D, pulsado: bool) -> void:
	if not modo_vr:
		return
	var mano := MapaControles.MANO_DERECHA if mando.name == "ManoDerecha" else MapaControles.MANO_IZQUIERDA
	# En la portada siempre hay un menú abierto.
	var accion := mapa_controles.accion_de_boton(mano, StringName(nombre), mano_pistola, true)
	if accion == &"":
		return
	if pulsado:
		accion_pedida.emit(accion)
	else:
		accion_soltada.emit(accion)


## Cámara con la que se ve ahora la portada.
func camara_activa() -> Camera3D:
	return camara_xr if modo_vr else camara_escritorio


## Pone el mismo entorno (luz, niebla, brillo) a las dos cámaras.
func establecer_entorno(entorno: Environment, atributos_escritorio: CameraAttributes) -> void:
	camara_xr.environment = entorno
	camara_escritorio.environment = entorno
	camara_escritorio.attributes = atributos_escritorio


## Altura de los ojos sobre el suelo del rig (m), o "defecto" si las gafas aún no
## dan una posición creíble.
func altura_ojos(defecto: float) -> float:
	if not modo_vr:
		return defecto
	var altura := camara_xr.global_position.y - origen_xr.global_position.y
	return altura if altura > 0.8 and altura < 2.4 else defecto


## Dirección horizontal a la que mira la cabeza (global).
func direccion_mirada() -> Vector3:
	var adelante := -camara_activa().global_transform.basis.z
	adelante.y = 0.0
	return adelante.normalized() if not adelante.is_zero_approx() else -global_transform.basis.z


func _unhandled_input(evento: InputEvent) -> void:
	var pulsado := false
	if evento is InputEventMouseButton:
		pulsado = (evento as InputEventMouseButton).pressed
	elif evento is InputEventKey:
		var tecla := evento as InputEventKey
		pulsado = tecla.pressed and not tecla.echo
	# Los botones de gamepad no cuentan: en las Pico son los mismos mandos que ya avisan
	# por OpenXR (button_pressed) y contarían dos veces (xr/filtro_mandos_android.gd).
	if pulsado:
		boton_pulsado.emit()


func _aplicar_modo(vr: bool) -> void:
	modo_vr = vr
	if _interfaz_real or not vr:
		get_viewport().use_xr = vr and _interfaz_real
	origen_xr.visible = vr
	if vr:
		camara_xr.current = true
		if puntero_raton != null:
			puntero_raton.queue_free()
			puntero_raton = null
		print("[portada] Gafas detectadas (OpenXR): portada en VR.")
	else:
		camara_escritorio.current = true
		if puntero_raton == null:
			puntero_raton = PunteroRaton.new()
			puntero_raton.name = "PunteroRaton"
			add_child(puntero_raton)
		print("[portada] Sin gafas: portada en modo escritorio.")
	for puntero in punteros_mando:
		puntero.set_process(vr)


func _al_cambiar_estado_sesion(_anterior: int, nuevo: int, _origen: String) -> void:
	if ciclo_sesion.sesion_parada():
		# PC: el profesor sigue con el ratón. Android: se espera a que vuelva la sesión.
		if modo_vr and not es_android and nuevo != CicloSesionXR.IDLE:
			_aplicar_modo(false)
			modo_cambiado.emit(false)
	elif ciclo_sesion.sesion_corriendo() and not modo_vr:
		_aplicar_modo(true)
		modo_cambiado.emit(true)


func _al_resaltar_elemento(_id: StringName) -> void:
	if not modo_vr:
		return
	for puntero in punteros_mando:
		var mando := puntero.get_parent() as XRController3D
		if mando != null and puntero.apunta_a_panel():
			mando.trigger_haptic_pulse(&"haptic", 0.0, VIBRACION_FOCO, DURACION_VIBRACION_S, 0.0)


## Mando visible: un cilindro grafito con la punta amarilla (el color de los rayos).
func _marcador_mando() -> Node3D:
	var marcador := Node3D.new()
	marcador.name = "Marcador"
	var cuerpo := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.018
	cilindro.bottom_radius = 0.022
	cilindro.height = 0.11
	cilindro.radial_segments = 12
	cilindro.rings = 1
	cuerpo.mesh = cilindro
	cuerpo.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	cuerpo.position = Vector3(0.0, 0.0, 0.04)
	var grafito := StandardMaterial3D.new()
	grafito.albedo_color = Color("252b31")
	grafito.roughness = 0.5
	cuerpo.material_override = grafito
	marcador.add_child(cuerpo)
	var punta := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.012
	esfera.height = 0.024
	esfera.radial_segments = 12
	esfera.rings = 6
	punta.mesh = esfera
	punta.position = Vector3(0.0, 0.0, -0.016)
	var amarillo := StandardMaterial3D.new()
	amarillo.albedo_color = TemaIndustrial.ACENTO
	amarillo.emission_enabled = true
	amarillo.emission = TemaIndustrial.ACENTO
	amarillo.emission_energy_multiplier = 0.6
	punta.material_override = amarillo
	marcador.add_child(punta)
	return marcador
