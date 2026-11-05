extends Node3D
## Escena principal del simulador: monta los módulos y hace las conexiones que
## ninguno puede hacer solo (cada módulo habla con los demás por EventBus y por
## su interfaz pública, nunca tocando sus nodos internos).
##
##   Cabina (booth/)               escenario; dice dónde van la pieza y el alumno.
##   PuestoPieza (pieces/)         caballete con la pieza elegida, en el sitio de la pieza.
##                                 Cada pieza lleva su SuperficiePintable (paint/).
##   InterfazSesion (ui/)          menús 3D junto al caballete (y ventana del profesor en el PC).
##   Rig (xr/)                     gafas y mandos, o cámara con ratón y teclado sin gafas.
##   Pistola (gun/)                en la mano del alumno (o siguiendo al ratón).
##   RegistroSesion (evaluation/)  graba la práctica y la evalúa al terminar (en otro hilo).
##   Repeticion (replay/)          graba la práctica para verla otra vez y la reproduce.
##   Tutorial (tutorial/)          tutorial por pasos y guías visuales (se engancha solo).
##   GuardadoIntento (core/robustez/) guarda el intento en curso y lo recupera si el
##                                 programa se cerró de golpe.
## El flujo de la práctica lo lleva el autoload GestorSesion (core/).
##
## Conexiones que se hacen aquí:
##   - el rig sujeta la pistola y la pistola lee el gatillo del rig;
##   - con gafas, cada mando lleva un rayo para los menús;
##   - mientras el ratón, o el rayo del mando de la pistola, apunta a un panel de
##     menú, el gatillo no dispara: ese clic es para el menú;
##   - el cono de pulverización solo se ve con ayudas (aprendizaje y tutorial); en
##     examen no se puede encender y, sin gafas, no se ven las medidas de la pistola;
##   - sin gafas, la cámara empieza mirando la pieza de frente, con el menú a la vista;
##   - robustez: si el alumno se quita las gafas, se desconectan o el mando de la
##     pistola se queda sin señal, la práctica se pausa (GestorSesion.pausar) y la
##     pistola no pinta hasta que vuelva y se suelte el gatillo;
##   - al recuperar un intento, la pistola se suspende mientras se repite lo guardado
##     y después sigue su reloj desde donde se quedó;
##   - F10 (teclado del PC): vuelta de emergencia al menú desde cualquier fase.

## Tecla de emergencia: vuelve al menú desde cualquier fase (GestorSesion.forzar_menu).
const TECLA_EMERGENCIA := KEY_F10
const PAUSA_GAFAS := &"gafas"
const PAUSA_MANDO := &"mando"
const PAUSA_APLICACION := &"aplicacion"

## Sin gafas: dónde empieza la cámara, en coordenadas del puesto (origen en el
## suelo bajo la pieza, +Z hacia el alumno). A la izquierda para ver también el menú.
@export var posicion_camara_escritorio := Vector3(-0.3, 1.25, 1.35)
## Sin gafas: distancia boquilla–pieza con la que empieza la pistola (m). Solo
## coloca la pistola al arrancar; no es un valor de pintura (lo valora evaluation/).
@export var distancia_inicial_boquilla_m := 0.17

## true si OpenXR arrancó con unas gafas conectadas.
var modo_vr: bool = false

@onready var cabina: Cabina = $Cabina
@onready var puesto: PuestoPieza = $PuestoPieza
@onready var interfaz: InterfazSesion = $InterfazSesion
@onready var rig: RigAlumno = $Rig
@onready var pistola: Pistola = $Pistola
@onready var registro: RegistroSesion = $RegistroSesion
@onready var guardado: GuardadoIntento = $GuardadoIntento

## Rayos de menú de cada mano (solo con gafas): mano -> PunteroMando.
var _punteros_mando: Dictionary = {}
## true si en algún momento ha habido gafas (para saber si perderlas es un problema).
var _hubo_gafas: bool = false


func _ready() -> void:
	modo_vr = rig.es_vr()
	_hubo_gafas = modo_vr
	if modo_vr:
		print("[principal] Gafas detectadas (OpenXR): modo VR.")
	else:
		print("[principal] Sin gafas: modo escritorio.")
	colocar_en_la_cabina()
	rig.sujetar_herramienta(pistola)
	pistola.establecer_fuente_entrada(rig)
	rig.segundos_gracia_mando = GestorSesion.configuracion.segundos_gracia_mando
	rig.modo_cambiado.connect(_al_cambiar_modo)
	rig.gafas_en_uso_cambiado.connect(_al_cambiar_uso_gafas)
	rig.mando_disponible_cambiado.connect(_al_cambiar_mando)
	GestorSesion.estado_cambiado.connect(_al_cambiar_estado)
	GestorSesion.pausa_cambiada.connect(_al_cambiar_pausa)
	guardado.repeticion_terminada.connect(pistola.continuar_desde)
	if interfaz.puntero_raton != null:
		interfaz.puntero_raton.apuntando_a_panel_cambiado.connect(rig.establecer_gatillo_bloqueado)
	if modo_vr:
		_preparar_punteros_mando()
	else:
		encuadrar_escritorio()
	# La pistola como toca en la fase actual (normalmente, el menú).
	_al_cambiar_estado(GestorSesion.estado)


## Mano que lleva la pistola ("derecha" o "izquierda"). La pasa la portada
## (portada/arranque.gd) con la mano dominante de los ajustes del jugador.
func establecer_mano_pistola(mano: String) -> void:
	rig.establecer_mano_pistola(mano)


## Pone el caballete y los menús en el sitio de la pieza de la cabina, y al alumno
## en el suyo. El puesto mira hacia el alumno (+Z) con el origen en el suelo.
func colocar_en_la_cabina() -> void:
	var punto_pieza := cabina.obtener_punto_pieza()
	var hacia_alumno := -punto_pieza.basis.z
	hacia_alumno.y = 0.0
	if hacia_alumno.is_zero_approx():
		hacia_alumno = Vector3.BACK
	var suelo := cabina.obtener_aabb_interior().position.y
	var base := Basis.looking_at(-hacia_alumno.normalized(), Vector3.UP)
	var origen := Vector3(punto_pieza.origin.x, suelo, punto_pieza.origin.z)
	puesto.global_transform = Transform3D(base, origen)
	interfaz.global_transform = puesto.global_transform
	rig.global_transform = cabina.obtener_punto_alumno()


## Sin gafas: cámara mirando la pieza de frente (la pistola queda perpendicular a
## ella) y pistola a distancia_inicial_boquilla_m de la pieza.
func encuadrar_escritorio() -> void:
	var base := puesto.global_transform.basis
	var posicion := puesto.global_transform * posicion_camara_escritorio
	var direccion := -base.z
	# Profundidad de la pieza (su cara delantera está en z = 0 del puesto) menos la
	# distancia a la boquilla y lo que mide la pistola del anclaje a la boquilla.
	var largo_pistola := -pistola.posicion_boquilla_local().z
	var profundidad := posicion_camara_escritorio.z - distancia_inicial_boquilla_m - largo_pistola
	rig.encuadrar_escritorio(posicion, direccion, profundidad)


func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == TECLA_EMERGENCIA:
		print("[principal] F10: vuelta de emergencia al menú.")
		GestorSesion.forzar_menu()
		get_viewport().set_input_as_handled()


func _notification(que: int) -> void:
	# Android (Pico): el sistema manda el simulador a segundo plano (botón de inicio,
	# gafas dormidas). Al volver, la práctica sigue parada hasta que todo esté bien.
	if que == NOTIFICATION_APPLICATION_PAUSED:
		GestorSesion.pausar(PAUSA_APLICACION, "El simulador ha estado en segundo plano.")
	elif que == NOTIFICATION_APPLICATION_RESUMED:
		GestorSesion.reanudar(PAUSA_APLICACION)


func _al_cambiar_modo(es_vr: bool) -> void:
	modo_vr = es_vr
	var raton := interfaz.usar_raton(not es_vr)
	if raton != null and not raton.apuntando_a_panel_cambiado.is_connected(rig.establecer_gatillo_bloqueado):
		raton.apuntando_a_panel_cambiado.connect(rig.establecer_gatillo_bloqueado)
	rig.establecer_gatillo_bloqueado(false)
	if es_vr:
		# Las gafas han vuelto (o han llegado después de arrancar).
		_hubo_gafas = true
		_preparar_punteros_mando()
		GestorSesion.reanudar(PAUSA_GAFAS)
	else:
		# Las gafas se han desconectado: el menú pasa al ratón (el profesor puede
		# terminar o cancelar) y la práctica se para hasta que vuelvan.
		encuadrar_escritorio()
		if _hubo_gafas:
			GestorSesion.pausar(PAUSA_GAFAS, "Las gafas se han desconectado. Vuelve a conectarlas o termina el intento con el ratón.")


func _al_cambiar_uso_gafas(en_uso: bool) -> void:
	if en_uso:
		GestorSesion.reanudar(PAUSA_GAFAS)
	else:
		GestorSesion.pausar(PAUSA_GAFAS, "Te has quitado las gafas o has abierto el menú del sistema.")


func _al_cambiar_mando(mano: String, disponible: bool) -> void:
	if mano != rig.obtener_mano_pistola():
		return
	if disponible:
		GestorSesion.reanudar(PAUSA_MANDO)
	else:
		GestorSesion.pausar(PAUSA_MANDO, "El mando de la pistola no tiene señal: ¿batería? ¿fuera de la vista de las gafas?")


## Mientras la práctica está en pausa la pistola no pinta (y al seguir, no pinta
## hasta que se suelte el gatillo).
func _al_cambiar_pausa(en_pausa: bool, _motivo: String) -> void:
	pistola.establecer_bloqueada(en_pausa)


func _preparar_punteros_mando() -> void:
	for mano: String in [RigAlumno.MANO_DERECHA, RigAlumno.MANO_IZQUIERDA]:
		if _punteros_mando.has(mano):
			continue
		var puntero := interfaz.crear_puntero_mando(rig.obtener_mando(mano))
		puntero.apuntando_a_panel_cambiado.connect(_al_apuntar_con_mando.bind(mano))
		_punteros_mando[mano] = puntero


## Solo bloquea el gatillo el rayo de la mano que lleva la pistola.
func _al_apuntar_con_mando(apuntando: bool, mano: String) -> void:
	if mano == rig.obtener_mano_pistola():
		rig.establecer_gatillo_bloqueado(apuntando)


## El cono de pulverización es una ayuda: nunca en examen. Se decide al
## empezar el intento (cuenta atrás o, si no la hay, directamente al pintar).
## Mientras se recupera un intento, la pistola no publica (lo hace GuardadoIntento).
## En examen, desde la cuenta atrás hasta los resultados, ninguna ayuda: el cono no
## se puede volver a encender y sin gafas no se ven las medidas de la pistola.
func _al_cambiar_estado(estado: StringName) -> void:
	pistola.suspender(estado == GestorSesion.ESTADO_RECUPERANDO)
	var practica_en_curso := estado != GestorSesion.ESTADO_MENU and estado != GestorSesion.ESTADO_RESULTADOS
	var ayudas := GestorSesion.ayudas_visuales_activas() or not practica_en_curso
	pistola.establecer_ayudas_permitidas(ayudas)
	rig.establecer_ayudas_visuales(ayudas)
	if estado == GestorSesion.ESTADO_CUENTA_ATRAS or estado == GestorSesion.ESTADO_PINTANDO \
			or estado == GestorSesion.ESTADO_RECUPERANDO:
		pistola.establecer_cono_visible(GestorSesion.ayudas_visuales_activas())
