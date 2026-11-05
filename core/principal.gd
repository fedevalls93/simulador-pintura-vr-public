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
##   RegistroSesion (evaluation/)  graba la práctica y la evalúa al terminar.
##   Repeticion (replay/)          graba la práctica para verla otra vez y la reproduce.
##   Tutorial (tutorial/)          tutorial por pasos y guías visuales (se engancha solo).
## El flujo de la práctica lo lleva el autoload GestorSesion (core/).
##
## Conexiones que se hacen aquí:
##   - el rig sujeta la pistola y la pistola lee el gatillo del rig;
##   - con gafas, cada mando lleva un rayo para los menús;
##   - mientras el ratón, o el rayo del mando de la pistola, apunta a un panel de
##     menú, el gatillo no dispara: ese clic es para el menú;
##   - el cono de pulverización solo se ve con ayudas (aprendizaje y tutorial);
##   - sin gafas, la cámara empieza mirando la pieza de frente, con el menú a la vista.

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

## Rayos de menú de cada mano (solo con gafas): mano -> PunteroMando.
var _punteros_mando: Dictionary = {}


func _ready() -> void:
	modo_vr = rig.es_vr()
	if modo_vr:
		print("[principal] Gafas detectadas (OpenXR): modo VR.")
	else:
		print("[principal] Sin gafas: modo escritorio.")
	colocar_en_la_cabina()
	rig.sujetar_herramienta(pistola)
	pistola.establecer_fuente_entrada(rig)
	rig.modo_cambiado.connect(_al_cambiar_modo)
	GestorSesion.estado_cambiado.connect(_al_cambiar_estado)
	_preparar_punteros()
	if not modo_vr:
		encuadrar_escritorio()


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


func _al_cambiar_modo(es_vr: bool) -> void:
	# Las gafas se han desconectado: se sigue con ratón y teclado.
	modo_vr = es_vr
	var raton := interfaz.usar_raton(not es_vr)
	if raton != null and not raton.apuntando_a_panel_cambiado.is_connected(rig.establecer_gatillo_bloqueado):
		raton.apuntando_a_panel_cambiado.connect(rig.establecer_gatillo_bloqueado)
	rig.establecer_gatillo_bloqueado(false)
	if not es_vr:
		encuadrar_escritorio()


func _preparar_punteros() -> void:
	if interfaz.puntero_raton != null:
		interfaz.puntero_raton.apuntando_a_panel_cambiado.connect(rig.establecer_gatillo_bloqueado)
	if not modo_vr:
		return
	for mano: String in [RigAlumno.MANO_DERECHA, RigAlumno.MANO_IZQUIERDA]:
		var puntero := interfaz.crear_puntero_mando(rig.obtener_mando(mano))
		puntero.apuntando_a_panel_cambiado.connect(_al_apuntar_con_mando.bind(mano))
		_punteros_mando[mano] = puntero


## Solo bloquea el gatillo el rayo de la mano que lleva la pistola.
func _al_apuntar_con_mando(apuntando: bool, mano: String) -> void:
	if mano == rig.obtener_mano_pistola():
		rig.establecer_gatillo_bloqueado(apuntando)


## El cono de pulverización es una ayuda: nunca en examen. Se decide al
## empezar el intento (cuenta atrás o, si no la hay, directamente al pintar).
func _al_cambiar_estado(estado: StringName) -> void:
	if estado == GestorSesion.ESTADO_CUENTA_ATRAS or estado == GestorSesion.ESTADO_PINTANDO:
		pistola.establecer_cono_visible(GestorSesion.ayudas_visuales_activas())
