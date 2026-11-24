extends Node3D
## Escena principal del simulador: monta los módulos y hace las conexiones que
## ninguno puede hacer solo (cada módulo habla con los demás por EventBus y por
## su interfaz pública, nunca tocando sus nodos internos).
##
##   Cabina (booth/)               escenario; dice dónde van la pieza y el alumno.
##   PuestoPieza (pieces/)         caballete con la pieza elegida, en el sitio de la pieza.
##                                 Cada pieza lleva su SuperficiePintable (paint/).
##   InterfazSesion (ui/)          menús 3D junto al caballete, menú de pausa, menú de
##                                 mano (y ventana del profesor en el PC).
##   Rig (xr/)                     gafas y mandos, o cámara con ratón y teclado sin gafas.
##   Pistola (gun/)                en la mano del alumno (o siguiendo al ratón).
##   RegistroSesion (evaluation/)  graba la práctica y la evalúa al terminar (en otro hilo).
##   Repeticion (replay/)          graba la práctica para verla otra vez y la reproduce.
##   Tutorial (tutorial/)          tutorial por pasos y guías visuales (se engancha solo).
##   GuardadoIntento (core/robustez/) guarda el intento en curso y lo recupera si el
##                                 programa se cerró de golpe.
##   Rutina (rutina/)              la mesa de preparación con las latas, el vaso y la copa: se ve en «Antes de
##                                 pintar» (y al «Rellenar» pintando) y se oculta al empezar la cuenta atrás. La
##                                 pistola cuelga de su gancho mientras tanto.
##   Feria (feria/)                modo feria para ferias y exposiciones: sus propias pantallas
##                                 en el panel, sin menús avanzados, sin guardar nada. Si está
##                                 activo, las acciones de los mandos que llevan a menús no
##                                 hacen nada y no se abre la pausa al quitarse las gafas.
## El flujo de la práctica lo lleva el autoload GestorSesion (core/).
##
## Conexiones que se hacen aquí:
##   - el rig sujeta la pistola y la pistola lee el gatillo del rig;
##   - con gafas, cada mando lleva un rayo para los menús;
##   - mientras el ratón, o el rayo del mando de la pistola, apunta a un panel de
##     menú, el gatillo no dispara: ese clic es para el menú;
##   - acciones de los mandos y del teclado (data/controles/): pausa, menú de mano,
##     ayudas visuales, coger un panel, joystick de listas y giro de la pieza;
##   - ayudas visuales (cono e indicador de distancia): solo en aprendizaje; el alumno
##     las enciende y apaga (Y o el menú de mano); en examen no se pueden encender y,
##     sin gafas, no se ven las medidas de la pistola;
##   - ajustes del jugador (AjustesJugador.compartidos(), los de la portada y el menú
##     de pausa): mano de la pistola y altura de la pieza según la estatura;
##   - sin gafas, la cámara empieza mirando la pieza de frente, con el menú a la vista;
##   - robustez: si el alumno se quita las gafas, se desconectan o el mando de la
##     pistola se queda sin señal, la práctica se pausa (GestorSesion.pausar); al
##     quitarse las gafas se abre además el menú de pausa (al volver, Continuar). La
##     pistola no pinta hasta que se suelte el gatillo;
##   - al recuperar un intento, la pistola se suspende mientras se repite lo guardado
##     y después sigue su reloj desde donde se quedó;
##   - rutina de preparación: GestorSesion dice cuándo se ve la mesa (mesa_cambiada); el rig le da las manos (mandos o
##     ratón); lo que cuenta (mezcla y medida) vuelve a GestorSesion; la pistola cuelga del gancho y vibra el mando al verter;
##     sin gafas, la cámara se acerca a la mesa;
##   - F10 (teclado del PC): vuelta de emergencia al menú desde cualquier fase.

## Tecla de emergencia: vuelve al menú desde cualquier fase (GestorSesion.forzar_menu).
const TECLA_EMERGENCIA := KEY_F10
const PAUSA_GAFAS := &"gafas"
const PAUSA_MANDO := &"mando"

## Sin gafas: dónde empieza la cámara, en coordenadas del puesto (origen en el
## suelo bajo la pieza, +Z hacia el alumno). A la izquierda para ver también el menú.
@export var posicion_camara_escritorio := Vector3(-0.3, 1.25, 1.35)
## Sin gafas: distancia boquilla–pieza con la que empieza la pistola (m). Solo
## coloca la pistola al arrancar; no es un valor de pintura (lo valora evaluation/).
@export var distancia_inicial_boquilla_m := 0.17

## true si OpenXR arrancó con unas gafas conectadas.
var modo_vr: bool = false
## El alumno quiere ver las ayudas visuales (solo cuentan en aprendizaje).
var ayudas_visibles: bool = true
## Ajustes del jugador (los mismos que la portada y el menú de pausa).
var ajustes: AjustesJugador = null

@onready var cabina: Cabina = $Cabina
@onready var puesto: PuestoPieza = $PuestoPieza
@onready var interfaz: InterfazSesion = $InterfazSesion
@onready var rig: RigAlumno = $Rig
@onready var pistola: Pistola = $Pistola
@onready var registro: RegistroSesion = $RegistroSesion
@onready var guardado: GuardadoIntento = $GuardadoIntento
@onready var feria: ControladorFeria = $Feria
@onready var rutina: ControladorRutina = $Rutina

## Rayos de menú de cada mano (solo con gafas): mano -> PunteroMando.
var _punteros_mando: Dictionary = {}
## true si en algún momento ha habido gafas (para saber si perderlas es un problema).
var _hubo_gafas: bool = false
## Indicador de distancia (anillo sobre la pieza) de las ayudas visuales.
var _indicador_distancia: GuiaTutorialDistancia = null
## Pasos del joystick de cada mano para recorrer menús: [x, y] del mando libre y de la pistola.
var _pasos_libre: Array[PasosEje] = []
var _pasos_pistola: Array[PasosEje] = []


func _ready() -> void:
	modo_vr = rig.es_vr()
	_hubo_gafas = modo_vr
	if modo_vr:
		print("[principal] Gafas detectadas (OpenXR): modo VR.")
	else:
		print("[principal] Sin gafas: modo escritorio.")
	ajustes = AjustesJugador.compartidos()
	rig.establecer_mano_pistola(String(ajustes.mano_dominante))
	ajustes.cambiado.connect(_al_cambiar_ajustes)
	colocar_en_la_cabina()
	rig.sujetar_herramienta(pistola)
	pistola.establecer_fuente_entrada(rig)
	rig.segundos_gracia_mando = GestorSesion.configuracion.segundos_gracia_mando
	rig.establecer_apertura_solo_aire(pistola.ajustes.umbral_apertura_pintura * 0.5)
	rig.modo_cambiado.connect(_al_cambiar_modo)
	rig.gafas_en_uso_cambiado.connect(_al_cambiar_uso_gafas)
	rig.pose_recentrada.connect(_al_recentrar_pose)
	rig.mando_disponible_cambiado.connect(_al_cambiar_mando)
	rig.accion_pedida.connect(_al_pedir_accion)
	rig.accion_soltada.connect(_al_soltar_accion)
	rig.anclaje_herramienta_cambiado.connect(func(_a: Node3D) -> void: _anclar_menu_mano())
	var controles := rig.mapa_controles.configuracion
	for lista: Array[PasosEje] in [_pasos_libre, _pasos_pistola]:
		for k in 2:
			lista.append(PasosEje.new(controles.umbral_paso_joystick, controles.espera_repeticion_s, controles.intervalo_repeticion_s))
	# Con un menú abierto, A/B y el joystick de la pistola son del menú (data/controles/).
	rig.consulta_menu_abierto = interfaz.hay_menu_abierto
	GestorSesion.estado_cambiado.connect(_al_cambiar_estado)
	GestorSesion.pausa_cambiada.connect(_al_cambiar_pausa)
	GestorSesion.configuracion_cambiada.connect(_al_cambiar_configuracion)
	EventBus.pieza_seleccionada.connect(_al_seleccionar_pieza)
	EventBus.telemetria_pistola_actualizada.connect(_al_recibir_telemetria)
	guardado.repeticion_terminada.connect(pistola.continuar_desde)
	interfaz.menu_mano.establecer_pistola(pistola)
	# La preparación del equipo (menú) ajusta la misma pistola que el menú de mano.
	interfaz.menu.pistola = pistola
	# La vista de espectador (PC) copia la cámara del alumno.
	interfaz.establecer_camara_alumno(rig.obtener_camara())
	interfaz.ayudas_pedidas.connect(alternar_ayudas)
	interfaz.medir_estatura_pedido.connect(_medir_estatura)
	if interfaz.puntero_raton != null:
		interfaz.puntero_raton.apuntando_a_panel_cambiado.connect(rig.establecer_gatillo_bloqueado)
	_crear_indicador_distancia()
	if modo_vr:
		_preparar_punteros_mando()
	else:
		encuadrar_escritorio()
	_anclar_menu_mano()
	# La pistola como toca en la fase actual (normalmente, el menú).
	_al_cambiar_estado(GestorSesion.estado)
	_preparar_rutina()
	# Si el modo feria está guardado como activo, arranca en feria.
	feria.vincular(self)


func _process(delta: float) -> void:
	var mapa := rig.mapa_controles
	var menu_abierto := interfaz.hay_menu_abierto()
	# Joystick del mando libre (o flechas): listas, valores y menú de mano, siempre.
	_joystick_de_menu(MapaControles.ACCION_DESPLAZAR, _pasos_libre, _mando_libre(), _mando_pistola(), delta)
	# Joystick de la mano de la pistola: con un menú abierto, lo mismo que el del mando
	# libre; sin menú (pintando), gira la pieza en el soporte giratorio (o Z/X).
	if mapa.accion_activa(MapaControles.ACCION_DESPLAZAR_PISTOLA, menu_abierto):
		_joystick_de_menu(MapaControles.ACCION_DESPLAZAR_PISTOLA, _pasos_pistola, _mando_pistola(), _mando_libre(), delta)
	else:
		for pasos in _pasos_pistola:
			pasos.reiniciar()
	if mapa.accion_activa(MapaControles.ACCION_GIRAR_PIEZA, menu_abierto) and not feria.activo:
		var giro := rig.obtener_eje(MapaControles.ACCION_GIRAR_PIEZA).x
		if not is_zero_approx(giro) and not GestorSesion.en_pausa():
			puesto.girar_pieza(giro * mapa.configuracion.velocidad_giro_pieza_grados_s * delta)


## Un joystick que recorre menús: pasos sueltos (con repetición) a InterfazSesion.desplazar,
## con el rayo de ese mando primero y, si no apunta a un panel, el del otro.
func _joystick_de_menu(accion: StringName, pasos: Array[PasosEje], mando: Node3D, otro: Node3D, delta: float) -> void:
	var eje := rig.obtener_eje(accion)
	var paso_x := pasos[0].actualizar(eje.x, delta)
	var paso_y := pasos[1].actualizar(eje.y, delta)
	if paso_x != 0 or paso_y != 0:
		interfaz.desplazar(paso_x, paso_y, mando, otro)


## Si la escena se va (vuelta a la portada) con alguna pausa suya puesta, se quita: si
## no, el siguiente intento empezaría en pausa y no saldría nunca de ella.
func _exit_tree() -> void:
	GestorSesion.reanudar(PAUSA_GAFAS)
	GestorSesion.reanudar(PAUSA_MANDO)


## Mano que lleva la pistola ("derecha" o "izquierda"). Normalmente sale de los ajustes
## del jugador; esto la cambia solo en esta escena.
func establecer_mano_pistola(mano: String) -> void:
	rig.establecer_mano_pistola(mano)
	_anclar_menu_mano()
	# Con la mesa abierta, el orden de los objetos de la mesa y el lado del gancho se espejan (el puesto sigue en la pared izquierda).
	if rutina != null and rutina.abierta:
		rutina.colocar(_marco_del_puesto_de_preparacion(), mano == String(RigAlumno.MANO_DERECHA))
		_colgar_pistola_si_hace_falta()


## Lo llama la portada (portada/arranque.gd) al entrar desde una de sus opciones:
## &"tutorial" (pide el nombre y entra en el tutorial) o &"repeticion" (lista de
## prácticas guardadas para volver a verlas). Otras: el menú normal.
func abrir_destino(destino: StringName) -> void:
	match destino:
		&"feria":
			feria.activar()
		&"tutorial":
			interfaz.menu.preparar_tutorial()
		&"repeticion":
			interfaz.menu.mostrar_repeticiones()


## Enciende o apaga las ayudas visuales (cono e indicador de distancia). Solo en
## aprendizaje: en examen y en el tutorial no hace nada (devuelve false).
func alternar_ayudas() -> bool:
	if feria.activo:
		return false
	if GestorSesion.modo != GestorSesion.MODO_APRENDIZAJE:
		return false
	ayudas_visibles = not ayudas_visibles
	_aplicar_ayudas()
	return true


## true si ahora se ven las ayudas visuales del alumno.
func ayudas_activas() -> bool:
	return GestorSesion.ayudas_visuales_activas() and (ayudas_visibles or GestorSesion.modo == GestorSesion.MODO_TUTORIAL)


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
	# Los paneles de menú se anclan a una pared de la cabina, vista desde donde empieza el alumno.
	interfaz.establecer_cabina(cabina.obtener_aabb_interior(), cabina.obtener_punto_alumno(), cabina.obtener_altura_pared_m())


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
		interfaz.cerrar_pausa()
		GestorSesion.forzar_menu()
		get_viewport().set_input_as_handled()


# --- Rutina de preparación (la mesa) -------------------------------------------------

## Conecta la mesa (rutina/) con quien manda en ella (GestorSesion) y con las manos (rig): GestorSesion dice cuándo se ve, el rig
## da las manos y lo que cuenta la mesa vuelve a GestorSesion.
func _preparar_rutina() -> void:
	if rutina == null or rutina.configuracion == null:
		return
	rutina.establecer_fuente_manos(rig)
	rig.establecer_consulta_agarre(func(mano: StringName) -> bool: return rutina.objeto_llevado_por(mano))
	rutina.mezcla_cambiada.connect(GestorSesion.registrar_mezcla)
	rutina.recipientes_cambiados.connect(GestorSesion.registrar_recipientes)
	rutina.mezcla_reiniciada.connect(GestorSesion.registrar_reinicio)
	rutina.medida_hecha.connect(GestorSesion.registrar_medida)
	rutina.vibracion_pedida.connect(_vibrar_mano)
	rutina.purga_cambiada.connect(GestorSesion.registrar_purga)
	rutina.limpieza_cambiada.connect(GestorSesion.registrar_limpieza)
	rutina.probeta_cambiada.connect(GestorSesion.registrar_probeta)
	rutina.antiestatico_cambiado.connect(GestorSesion.registrar_antiestatico)
	# Con la mesa abierta, la barra de nivel de la pistola enseña lo que se vierte en su depósito.
	rutina.deposito_cambiado.connect(pistola.mostrar_nivel_mesa)
	# «Rellenar» con la pintura ya preparada repone el depósito lleno: GestorSesion pregunta cuánto queda.
	GestorSesion.consulta_deposito_ml = pistola.deposito_ml
	rutina.pistola_cogida.connect(_al_coger_pistola)
	rutina.pistola_soltada.connect(_al_soltar_pistola)
	# La pistola (gun/) manda su telemetría por el bus: la mesa cuenta lo que se purga en el cubo y lo que se echa en la probeta.
	EventBus.telemetria_pistola_actualizada.connect(rutina.procesar_pistola)
	EventBus.presion_aire_cambiada.connect(rutina.establecer_presion)
	rig.consulta_rutina_abierta = func() -> bool: return rutina.abierta
	rig.establecer_consulta_boquilla_en_cubo(func() -> bool: return rutina.boquilla_en_cubo())
	rig.establecer_consulta_orificio_copa(func() -> Vector3: return rutina.orificio_copa())
	rig.establecer_consulta_punto_frotado(_punto_frotado_en_pieza)
	GestorSesion.mesa_cambiada.connect(_al_cambiar_mesa)
	rig.anclaje_herramienta_cambiado.connect(func(_a: Node3D) -> void: _colgar_pistola_si_hace_falta())
	if GestorSesion.mesa_visible():
		_al_cambiar_mesa(true)


## GestorSesion pide ver (o ocultar) la mesa. Visible: el puesto de preparación se coloca en la pared izquierda, bajo el cartel, la pistola
## cuelga de su gancho y, sin gafas, la cámara mira la mesa. Oculta: la pistola vuelve a la mano y la cámara, a su sitio.
func _al_cambiar_mesa(visible_: bool) -> void:
	if rutina == null or rutina.configuracion == null:
		return
	# Al irse la escena (vuelta a la portada) la pantalla se va con la mesa abierta: el rig ya no está para recolocar nada.
	if not is_inside_tree() or not rig.is_inside_tree():
		return
	if not visible_:
		rutina.cerrar()
		pistola.mostrar_nivel_mesa(-1.0, 0.0)
		rig.activar_pistola_escritorio(false)
		rig.activar_manos_escritorio(false)
		pistola.establecer_colgada(false)
		rig.sujetar_herramienta(pistola)
		if not rig.es_vr():
			encuadrar_escritorio()
		return
	var estado := GestorSesion.estado_mesa()
	var producto := GestorSesion.producto_mesa()
	if estado == null or producto == null:
		return
	rutina.colocar(_marco_del_puesto_de_preparacion(), rig.obtener_mano_pistola() == String(RigAlumno.MANO_DERECHA))
	# La pistola de la práctica (con ella se pinta el cartón de pruebas); en el relleno (pintando) no se purga ni se prueba.
	rutina.configurar_equipo(GestorSesion.pistola)
	# La cara de la pieza por la que se pasa el trapo antiestático (con la pieza en su sitio).
	var pieza_montada := puesto.obtener_pieza()
	var malla_pieza := pieza_montada.obtener_malla() if pieza_montada != null else null
	rutina.establecer_pieza(TrapoAntiestatico.puntos_de_malla(malla_pieza.mesh if malla_pieza != null else null,
			malla_pieza.global_transform if malla_pieza != null else Transform3D.IDENTITY, rutina.configuracion.puntos_cobertura_antiestatico))
	rutina.establecer_presion(pistola.obtener_presion_bar())
	rutina.establecer_pistola_permitida(not GestorSesion.mesa_rellenando())
	rutina.establecer_modo_escritorio(not rig.es_vr())
	rutina.modo_guia = GestorSesion.modo_guia_mesa()
	# Al rellenar pintando, el depósito de la pistola ya lleva la pintura que queda: solo cabe lo que falta.
	var previo := maxf(pistola.deposito_ml(), 0.0) if GestorSesion.mesa_rellenando() else 0.0
	rutina.abrir(producto, estado.temperatura_c, estado.ayuda_visual, {"base": estado.base_ml, "endurecedor": estado.endurecedor_ml,
			"diluyente": estado.diluyente_ml, "derramado": estado.derramado_ml, "mesa": estado.mesa_previa, "pistola": estado.previa_pistola(),
			"deposito_previo_ml": previo, "antiestatico": estado.antiestatico_cobertura})
	_colgar_pistola_si_hace_falta()
	rig.activar_manos_escritorio(true, rutina.altura_tapa_m())
	if not rig.es_vr():
		_encuadrar_mesa()


## Sin gafas, con el trapo antiestático en la mano del ratón: dónde corta el rayo del cursor la pieza (o null). Así el trapo se pasa por la pieza
## arrastrando el ratón sobre ella.
func _punto_frotado_en_pieza(origen: Vector3, direccion: Vector3) -> Variant:
	if rutina == null or not rutina.lleva_trapo_antiestatico(RigAlumno.MANO_DERECHA):
		return null
	var consulta := PhysicsRayQueryParameters3D.create(origen, origen + direccion * 20.0, 1 << (PiezaMontada.CAPA_FISICA_PIEZAS - 1))
	var choque := get_world_3d().direct_space_state.intersect_ray(consulta)
	return choque["position"] if not choque.is_empty() else null


## La pistola cuelga de su gancho mientras la mesa está abierta (y no sale pintura aunque se apriete el gatillo).
func _colgar_pistola_si_hace_falta() -> void:
	# Con la pistola en la mano (cogida del gancho) no se cuelga: coger la pistola cambia el anclaje del rig, y eso no puede volver a colgarla.
	if rutina == null or not rutina.abierta or rutina.pistola_en_mano():
		return
	pistola.establecer_colgada(true)
	var gancho := rutina.punto_gancho()
	if gancho != null and pistola.get_parent() != gancho:
		pistola.reparent(gancho, false)
	pistola.transform = Transform3D.IDENTITY
	pistola.reiniciar_seguimiento()


## La mano de la pistola ha cogido la pistola del gancho: pasa a la mano (con gafas) o al ratón (sin ellas) y ya puede disparar (al cubo, a la probeta).
func _al_coger_pistola(_mano: StringName) -> void:
	if rutina == null or not rutina.abierta:
		return
	pistola.establecer_colgada(false)
	rig.sujetar_herramienta(pistola)
	rig.activar_pistola_escritorio(true)
	pistola.reiniciar_seguimiento()


## La pistola se ha dejado: vuelve al gancho.
func _al_soltar_pistola() -> void:
	rig.activar_pistola_escritorio(false)
	_colgar_pistola_si_hace_falta()


## El marco del puesto de preparación: pegado a la pared izquierda de la cabina y debajo de su cartel de titulaciones (no depende del
## caballete ni de la mano de la pistola).
func _marco_del_puesto_de_preparacion() -> Transform3D:
	return ColocacionPuesto.marco(cabina.obtener_punto_cartel(), cabina.obtener_aabb_interior().position.y, rutina.configuracion)


## Sin gafas: la cámara se acerca a la mesa, por encima y desde el lado del alumno (el de delante de la mesa), mirando al punto medio entre la mesa y el
## gancho de la pistola, para que se vean los dos (el depósito de la pistola se llena colgada).
func _encuadrar_mesa() -> void:
	var centro := (rutina.centro_mesa() + rutina.punto_gancho().global_position) * 0.5
	var desde := centro + rutina.marco_puesto().basis * rutina.configuracion.escritorio_encuadre_m
	rig.encuadrar_escritorio(desde, (centro - desde).normalized(), 0.45)


func _vibrar_mano(mano: StringName, amplitud: float) -> void:
	# El mando de la mano que vierte vibra con el caudal (sin gafas no hace nada).
	rig.vibrar_mano(mano, amplitud)


# --- Acciones de los mandos y del teclado -------------------------------------------

func _al_pedir_accion(accion: StringName) -> void:
	# En feria, ningún botón lleva a menús (pausa, menú de mano, ayudas, paneles, aceptar/atrás).
	if feria.activo:
		return
	match accion:
		MapaControles.ACCION_PAUSA:
			interfaz.alternar_pausa()
		MapaControles.ACCION_MENU_MANO:
			interfaz.alternar_menu_mano()
		MapaControles.ACCION_AYUDAS:
			alternar_ayudas()
		MapaControles.ACCION_PISTOLA_MESA:
			# Escritorio con la mesa a la vista: coger la pistola del gancho o colgarla (con gafas se coge con el agarre).
			if rutina != null and rutina.abierta and not rig.es_vr():
				if rutina.pistola_en_mano():
					rutina.colgar_pistola()
				else:
					rutina.coger_pistola()
		MapaControles.ACCION_REINICIAR_MEZCLA:
			# Escritorio con la mesa a la vista: el pulsador «Empezar la mezcla de nuevo» (con gafas se pulsa en la mesa).
			if rutina != null and rutina.abierta:
				rutina.reiniciar_mezcla()
		MapaControles.ACCION_TAPAR_COPA:
			# Escritorio: la otra mano tapa o destapa el orificio de la copa (con gafas se tapa con la mano).
			if rutina != null and rutina.abierta and not rig.es_vr():
				rig.alternar_tapar_copa_escritorio()
		MapaControles.ACCION_COGER_PANEL:
			interfaz.coger_panel(_mando_libre(), _mando_pistola())
		MapaControles.ACCION_ACEPTAR:
			interfaz.aceptar()
		MapaControles.ACCION_ATRAS:
			interfaz.atras()


func _al_soltar_accion(accion: StringName) -> void:
	if accion == MapaControles.ACCION_COGER_PANEL:
		interfaz.soltar_panel()


## Con gafas, el mando libre (su rayo coge paneles y su joystick recorre listas).
## Sin gafas, null (el ratón).
func _mando_libre() -> Node3D:
	return rig.obtener_mando(rig.obtener_mano_libre()) if rig.es_vr() else null


## Con gafas, el mando de la pistola (su joystick también recorre los menús). Sin gafas, null.
func _mando_pistola() -> Node3D:
	return rig.obtener_mando(rig.obtener_mano_pistola()) if rig.es_vr() else null


## El menú de mano va sobre la muñeca del mando libre (con gafas) o en la vista (sin ellas).
func _anclar_menu_mano() -> void:
	if rig == null or interfaz == null:
		return
	if rig.es_vr():
		interfaz.establecer_ancla_menu_mano(rig.obtener_mando(rig.obtener_mano_libre()), true)
	else:
		interfaz.establecer_ancla_menu_mano(rig.obtener_camara(), false)


# --- Ajustes del jugador ----------------------------------------------------------------

func _al_cambiar_ajustes() -> void:
	if rig.obtener_mano_pistola() != String(ajustes.mano_dominante):
		print("[principal] Mano de la pistola: %s." % ajustes.mano_dominante)
		establecer_mano_pistola(String(ajustes.mano_dominante))
	# La estatura sube o baja la pieza cuando se puede (no pintando).
	if GestorSesion.pieza != null:
		GestorSesion.establecer_altura_soporte(_altura_para(GestorSesion.pieza))


## La pieza elegida empieza a una altura proporcionada a la estatura del alumno.
## (GestorSesion ya la ha puesto a la altura de la ficha: se conectó antes.)
func _al_seleccionar_pieza(ficha: FichaPieza) -> void:
	if _indicador_distancia != null:
		_indicador_distancia.criterios = null
	if ficha == null or GestorSesion.pieza != ficha:
		return
	GestorSesion.establecer_altura_soporte(_altura_para(ficha))


func _altura_para(ficha: FichaPieza) -> float:
	var altura := ficha.altura_trabajo_m if ficha.altura_trabajo_m > 0.0 else GestorSesion.configuracion.altura_soporte_defecto_m
	return ajustes.altura_pieza_para(altura)


## Con gafas puestas y de pie: la estatura sale de la altura de los ojos sobre el suelo.
func _medir_estatura() -> void:
	if not rig.es_vr():
		return
	var ojos := rig.obtener_camara().global_position.y - cabina.obtener_aabb_interior().position.y
	ajustes.medir_estatura(ojos)


## Alumno nuevo: los pomos de la pistola vuelven a como empiezan.
func _al_cambiar_configuracion() -> void:
	if GestorSesion.alumno.is_empty():
		pistola.reiniciar_reguladores()


# --- Gafas, mandos y pausa -------------------------------------------------------------

func _al_cambiar_modo(es_vr: bool) -> void:
	modo_vr = es_vr
	interfaz.establecer_camara_alumno(rig.obtener_camara())
	var raton := interfaz.usar_raton(not es_vr)
	if raton != null and not raton.apuntando_a_panel_cambiado.is_connected(rig.establecer_gatillo_bloqueado):
		raton.apuntando_a_panel_cambiado.connect(rig.establecer_gatillo_bloqueado)
	rig.establecer_gatillo_bloqueado(false)
	interfaz.soltar_panel()
	_anclar_menu_mano()
	# Con la mesa abierta, las manos son los mandos (con gafas) o el ratón (sin ellas).
	if rutina != null and rutina.abierta:
		rig.activar_manos_escritorio(not es_vr, rutina.altura_tapa_m())
		# El cartel del gancho dice «G» sin gafas y la mano con gafas.
		rutina.establecer_modo_escritorio(not es_vr)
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
			var texto := "Las gafas se han desconectado. Vuelve a conectarlas o termina el intento con el ratón."
			GestorSesion.pausar(PAUSA_GAFAS, texto)
			# En feria no hay menú de pausa a la vista del visitante: vuelve solo a la espera.
			if GestorSesion.practica_en_marcha() and not feria.activo:
				interfaz.abrir_pausa(texto)


## El sistema ha recentrado el espacio: la cámara tarda un frame en tener la pose nueva.
func _al_recentrar_pose() -> void:
	await get_tree().process_frame
	interfaz.recolocar_pausa()


func _al_cambiar_uso_gafas(en_uso: bool) -> void:
	if en_uso:
		# Las gafas vuelven: el menú de pausa (si se abrió solo) espera a Continuar. Se abrió
		# con la pose de las gafas en el momento de perder el foco (en la mesa, o antes de
		# recentrar el espacio): se vuelve a poner delante de los ojos de ahora.
		GestorSesion.reanudar(PAUSA_GAFAS)
		interfaz.soltar_panel()
		interfaz.recolocar_pausa()
	else:
		var texto := "Te has quitado las gafas o has abierto el menú del sistema."
		GestorSesion.pausar(PAUSA_GAFAS, texto)
		if GestorSesion.practica_en_marcha() and not feria.activo:
			interfaz.abrir_pausa(texto)


func _al_cambiar_mando(mano: String, disponible: bool) -> void:
	if mano != rig.obtener_mano_pistola():
		return
	if disponible:
		GestorSesion.reanudar(PAUSA_MANDO)
	else:
		GestorSesion.pausar(PAUSA_MANDO, "El mando de la pistola no tiene señal: ¿batería? ¿fuera de la vista de las gafas?")


## Mientras la práctica está en pausa la pistola no pinta ni cuenta tiempo (y al
## seguir, no pinta hasta que se suelte el gatillo).
func _al_cambiar_pausa(en_pausa: bool, _motivo: String) -> void:
	pistola.establecer_bloqueada(en_pausa)
	if en_pausa and _indicador_distancia != null:
		# Sin telemetría en pausa se quedaría quieto (y se ve por encima del menú).
		_indicador_distancia.visible = false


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


# --- Ayudas visuales -------------------------------------------------------------------

## El cono de pulverización y el indicador de distancia son ayudas: nunca en examen.
## Se deciden al empezar el intento (cuenta atrás o, si no la hay, directamente al
## pintar). Mientras se recupera un intento, la pistola no publica (lo hace
## GuardadoIntento). En examen, desde la cuenta atrás hasta los resultados, ninguna
## ayuda: el cono no se puede volver a encender y sin gafas no se ven las medidas.
func _al_cambiar_estado(estado: StringName) -> void:
	pistola.suspender(estado == GestorSesion.ESTADO_RECUPERANDO)
	if estado == GestorSesion.ESTADO_MENU:
		# Cada intento empieza con las ayudas encendidas (en aprendizaje).
		ayudas_visibles = true
	_aplicar_ayudas()


func _aplicar_ayudas() -> void:
	var estado := GestorSesion.estado
	var practica_en_curso := estado != GestorSesion.ESTADO_MENU and estado != GestorSesion.ESTADO_RESULTADOS
	var permitidas := GestorSesion.ayudas_visuales_activas() or not practica_en_curso
	pistola.establecer_ayudas_permitidas(permitidas)
	rig.establecer_ayudas_visuales(permitidas and (ayudas_visibles or not practica_en_curso))
	if estado == GestorSesion.ESTADO_CUENTA_ATRAS or estado == GestorSesion.ESTADO_PINTANDO \
			or estado == GestorSesion.ESTADO_RECUPERANDO:
		pistola.establecer_cono_visible(ayudas_activas())
	interfaz.menu_mano.establecer_ayudas_visibles(ayudas_visibles)
	if _indicador_distancia != null and not _indicador_mostrable():
		_indicador_distancia.visible = false


## El indicador de distancia de las ayudas: solo en aprendizaje (el tutorial tiene el suyo)
## y pintando.
func _indicador_mostrable() -> bool:
	return GestorSesion.modo == GestorSesion.MODO_APRENDIZAJE and ayudas_visibles \
			and (GestorSesion.estado == GestorSesion.ESTADO_PINTANDO or GestorSesion.estado == GestorSesion.ESTADO_CUENTA_ATRAS)


func _crear_indicador_distancia() -> void:
	_indicador_distancia = GuiaTutorialDistancia.new()
	_indicador_distancia.name = "IndicadorDistancia"
	add_child(_indicador_distancia)


func _al_recibir_telemetria(muestra: TelemetriaPistola) -> void:
	if _indicador_distancia == null or not _indicador_mostrable():
		return
	if _indicador_distancia.criterios == null and GestorSesion.pieza != null:
		_indicador_distancia.criterios = GestorSesion.criterios_practica(GestorSesion.pieza)
	_indicador_distancia.actualizar(muestra)
