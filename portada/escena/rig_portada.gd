class_name RigPortada
extends Node3D
## Quien mira la portada: con gafas, la cabeza y los dos mandos con su rayo de menú;
## sin gafas, la cámara cinematográfica y el ratón.
##
## Es más sencillo que el rig de la práctica (xr/RigAlumno): aquí no hay pistola ni
## ayuda de controles en pantalla. Los rayos y el ratón son los de ui/ (PunteroMando y
## PunteroRaton), los mismos que en los menús de la práctica.
## Con gafas, al pasar el rayo por un botón del menú el mando vibra un instante.

## Se ha pulsado un botón del mando, una tecla o el ratón (para saltar la entrada).
signal boton_pulsado
## Se ha pasado de gafas a escritorio (las gafas se han desconectado).
signal modo_cambiado(es_vr: bool)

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

var _interfaz_xr: XRInterface = null


func _ready() -> void:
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
		var puntero := PunteroMando.new()
		puntero.name = "PunteroMenu"
		mando.add_child(puntero)
		punteros_mando.append(puntero)

	camara_escritorio = CamaraCinematica.new()
	camara_escritorio.name = "CamaraCine"
	add_child(camara_escritorio)

	_interfaz_xr = XRServer.find_interface("OpenXR")
	if _interfaz_xr != null and _interfaz_xr.has_signal(&"session_stopping"):
		_interfaz_xr.connect(&"session_stopping", _al_parar_sesion_xr)
	var bus := get_node_or_null(^"/root/EventBus")
	if bus != null:
		bus.connect(&"menu_elemento_resaltado", _al_resaltar_elemento)
	_aplicar_modo(_interfaz_xr != null and _interfaz_xr.is_initialized())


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
	elif evento is InputEventJoypadButton:
		pulsado = (evento as InputEventJoypadButton).pressed
	if pulsado:
		boton_pulsado.emit()


func _aplicar_modo(vr: bool) -> void:
	modo_vr = vr
	get_viewport().use_xr = vr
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


func _al_parar_sesion_xr() -> void:
	if modo_vr:
		_aplicar_modo(false)
		modo_cambiado.emit(false)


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
