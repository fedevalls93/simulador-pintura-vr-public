class_name Portada
extends Node3D
## Portada del simulador, dentro de la propia cabina (booth/).
##
## Fases (EventBus.portada_fase_cambiada):
##   intro    -> se ve la cabina con la pieza recién pintada girando y la bruma en el aire.
##   titulo   -> aparece el título (se pinta con una pasada de aerógrafo).
##   menu     -> aparece el panel del menú principal.
##   saliendo -> se ha elegido un destino; el panel se pliega (Arranque funde a negro).
## Cualquier botón, tecla o clic durante intro/título salta directamente al menú.
##
## Sin gafas: la cámara recorre la pieza despacio (CamaraCinematica) y el título va "pegado" a
## la cámara para leerse siempre; con el menú a la vista, la cámara se queda mirando el panel.
## Con gafas: la cabeza no se mueve nunca sola; la pieza gira delante del alumno y el título
## flota por encima.
## El panel del menú, con gafas y sin ellas, va anclado a una pared de la cabina como todos los
## paneles de menú (AnclajePanel, ui/anclaje/, data/anclaje_paneles/, panel «portada»): se suelta con
## el grip del mando libre (o la rueda pulsada) y se vuelve a acoplar al soltarlo cerca de su zona o con
## «Volver a la pared».
##
## Mandos y teclas del menú (data/controles/, como en la práctica con un menú abierto):
## A/B de la mano de la pistola = Aceptar/Atrás (Intro/Esc en el PC), los dos joysticks
## recorren el menú (flechas en el PC) y el grip del mando libre coge el panel.
##
## No navega: emite opcion_elegida(id) y la escena de arranque (portada/arranque.gd) decide.
## Se puede abrir sola (botón "Ejecutar escena actual") para verla; entonces las opciones
## solo escriben un aviso en la consola.

## Se ha elegido una opción del menú (ver OpcionesMenuPrincipal).
signal opcion_elegida(id: StringName)

const FASE_INTRO := &"intro"
const FASE_TITULO := &"titulo"
const FASE_MENU := &"menu"
const FASE_SALIENDO := &"saliendo"
## Opciones que salen de la portada (las demás se quedan en el menú).
const OPCIONES_QUE_SALEN: Array[StringName] = [&"practica", &"practica_rapida", &"tutorial", &"repeticion", &"feria", &"salir"]

## 1,2 × 0,78 m (1536 × 998 px, la misma densidad que antes): a 1,12 m de los ojos ocupa unos
## 57° × 38°, dentro de los 60° × 45° máximos. Los ajustes necesitan ese alto para verse enteros.
## Es el tamaño del panel suelto; acoplado a la pared se agranda con la distancia.
const PANEL_TAMANO_M := Vector2(1.2, 0.78)
const PANEL_RESOLUCION := Vector2i(1536, 998)
## Con gafas: dónde va el título (delante y por encima de los ojos).
const VR_DISTANCIA_TITULO_M := 2.0
const VR_ANCHO_TITULO_M := 1.3
const VR_ALTURA_TITULO_INTRO_M := 0.12
const VR_ALTURA_TITULO_MENU_M := 0.5
## Sin gafas: a qué distancia de la cámara va el título.
const ESCRITORIO_DISTANCIA_M := 1.2
const DURACION_PESO_MENU_S := 1.6
const DURACION_APARICION_PANEL_S := 0.5

var configuracion: ConfiguracionPortada = null
var ajustes: AjustesJugador = null
var calidad: CalidadPortada = null
## Si se puede abrir la ventana del profesor (PC, no en las gafas ni en headless).
var admite_ventanas: bool = true
var fase: StringName = &""
var modo_vr: bool = false

var cabina: Cabina = null
var escenario: Node3D = null
var pieza: PiezaHeroe = null
var aire: AireCabina = null
var rig: RigPortada = null
var titulo: Titulo3D = null
var panel: PanelMenu3D = null
var menu: MenuPrincipal = null
var sonido: SonidoPortada = null
var entorno: Environment = null

var _tiempo_fase: float = 0.0
var _peso_menu: float = 0.0
var _aparicion_panel: float = 0.0
var _pie_vr: Transform3D = Transform3D.IDENTITY
var _ojos_vr_m: float = 1.6
var _configuracion_anclajes: ConfiguracionAnclajes = null
var _sin_anclaje: Node3D = null
## Pasos de los joysticks del menú: mando libre [x, y] y pistola [x, y].
var _pasos_libre: Array[PasosEje] = []
var _pasos_pistola: Array[PasosEje] = []


## Antes de añadirla al árbol: configuración y ajustes del jugador compartidos con el
## arranque. Si no se llama, la portada carga los de por defecto.
func configurar(config: ConfiguracionPortada, ajustes_jugador: AjustesJugador) -> void:
	configuracion = config
	ajustes = ajustes_jugador


func _ready() -> void:
	if configuracion == null:
		configuracion = ConfiguracionPortada.por_defecto()
	if ajustes == null:
		ajustes = AjustesJugador.compartidos()
		ajustes.aplicar_volumen()
	admite_ventanas = admite_ventanas and not OS.has_feature("android") and DisplayServer.get_name() != "headless"
	var calidad_global := get_node_or_null(^"/root/Calidad")
	var id_preset := ""
	if calidad_global != null and calidad_global.get("preset_actual") != null:
		id_preset = (calidad_global.get("preset_actual") as PresetCalidad).id
	calidad = configuracion.calidad_para(id_preset)
	cabina = $Cabina as Cabina

	_montar_escenario()
	_montar_rig()
	_montar_titulo()
	_montar_menu()
	sonido = SonidoPortada.new(configuracion)
	add_child(sonido)
	rig.boton_pulsado.connect(_al_pulsar_boton)
	rig.modo_cambiado.connect(_al_cambiar_modo)
	rig.accion_pedida.connect(_al_pedir_accion)
	rig.accion_soltada.connect(_al_soltar_accion)
	rig.mano_pistola = ajustes.mano_dominante
	ajustes.cambiado.connect(func() -> void: rig.mano_pistola = ajustes.mano_dominante)
	var controles := rig.mapa_controles.configuracion
	for lista: Array[PasosEje] in [_pasos_libre, _pasos_pistola]:
		for k in 2:
			lista.append(PasosEje.new(controles.umbral_paso_joystick, controles.espera_repeticion_s, controles.intervalo_repeticion_s))
	_cambiar_fase(FASE_INTRO)
	_colocar_todo()


func _process(delta: float) -> void:
	avanzar(delta)
	if fase == FASE_MENU:
		_joystick(MapaControles.ACCION_DESPLAZAR, _pasos_libre, rig.mando_libre(), rig.mando_pistola(), delta)
		_joystick(MapaControles.ACCION_DESPLAZAR_PISTOLA, _pasos_pistola, rig.mando_pistola(), rig.mando_libre(), delta)


## Joystick de un mando en el menú: con su rayo (o el del otro) sobre el panel, desplaza
## la lista que hay debajo; si no, el menú entero (o cambia la opción resaltada).
func _joystick(accion: StringName, pasos: Array[PasosEje], mando: XRController3D, otro: XRController3D, delta: float) -> void:
	var eje := rig.obtener_eje(accion)
	var paso_x := pasos[0].actualizar(eje.x, delta)
	var paso_y := pasos[1].actualizar(eje.y, delta)
	if paso_y != 0:
		var marco := menu.marco_activo()
		var rayo := _rayo_sobre_panel([mando, otro])
		if marco != null and rayo != null:
			marco.desplazar_en(panel.pixel_a_maqueta(rayo.puntero.impacto["pixel"]), -paso_y)
		else:
			menu.desplazar(-paso_y)
	if paso_x != 0:
		menu.ajustar(paso_x)


func _rayo_sobre_panel(mandos: Array) -> PunteroMando:
	if not modo_vr:
		return null
	for mando: Variant in mandos:
		var rayo := rig.puntero_de(mando as XRController3D)
		if rayo != null and rayo.puntero.panel == panel and not rayo.puntero.impacto.is_empty():
			return rayo
	return null


func _al_pedir_accion(accion: StringName) -> void:
	if fase != FASE_MENU:
		return
	match accion:
		MapaControles.ACCION_ACEPTAR:
			menu.aceptar()
		MapaControles.ACCION_ATRAS:
			menu.atras()
		MapaControles.ACCION_COGER_PANEL:
			# El grip del mando libre coge el panel si cualquiera de los dos rayos lo apunta.
			var libre := rig.mando_libre()
			if modo_vr and libre != null and _rayo_sobre_panel([libre, rig.mando_pistola()]) != null:
				panel.anclaje.coger(func() -> Transform3D: return libre.global_transform)


func _al_soltar_accion(accion: StringName) -> void:
	if accion == MapaControles.ACCION_COGER_PANEL:
		panel.anclaje.soltar()


## Sin gafas, la rueda pulsada del ratón coge el panel (apuntándolo) y al soltarla lo suelta, como el
## grip del mando libre con gafas (el doble clic del botón central lo devuelve a la pared: PunteroRaton).
func _al_pulsar_raton_central(evento: InputEventMouseButton) -> bool:
	if modo_vr or fase != FASE_MENU or not rig.mapa_controles.usa_raton_central(MapaControles.ACCION_COGER_PANEL):
		return false
	if not evento.pressed:
		panel.anclaje.soltar()
		return false
	var puntero := rig.puntero_raton.puntero if rig.puntero_raton != null else null
	if puntero == null or puntero.panel != panel:
		return false
	var camara := rig.camara_activa()
	panel.anclaje.coger(func() -> Transform3D: return AgarrePanel.mano_del_raton(camara, get_viewport().get_mouse_position()))
	return true


## Avanza la portada (lo llama _process; los tests, a mano).
func avanzar(delta: float) -> void:
	_tiempo_fase += delta
	match fase:
		FASE_INTRO:
			if _tiempo_fase >= configuracion.segundos_antes_del_titulo:
				_cambiar_fase(FASE_TITULO)
				avanzar(0.0)
		FASE_TITULO:
			var duracion := configuracion.duracion_titulo_s
			titulo.establecer_progreso(_tiempo_fase / duracion if duracion > 0.0 else 1.0)
			if _tiempo_fase >= duracion + configuracion.segundos_titulo_antes_del_menu:
				mostrar_menu()
	var hacia_menu := 1.0 if fase == FASE_MENU or fase == FASE_SALIENDO else 0.0
	_peso_menu = move_toward(_peso_menu, hacia_menu, delta / DURACION_PESO_MENU_S)
	var hacia_panel := 1.0 if fase == FASE_MENU else 0.0
	_aparicion_panel = move_toward(_aparicion_panel, hacia_panel, delta / DURACION_APARICION_PANEL_S)
	_colocar_todo()


## Salta la entrada: título entero y menú a la vista.
func saltar_intro() -> void:
	if fase == FASE_INTRO or fase == FASE_TITULO:
		titulo.establecer_progreso(1.0)
		mostrar_menu()


func mostrar_menu() -> void:
	if fase == FASE_MENU:
		return
	if titulo.progreso < 1.0:
		titulo.establecer_progreso(1.0)
	_cambiar_fase(FASE_MENU)
	panel.visible = true
	panel.interactivo = true
	menu.animar_entrada()


## Vuelve a dejar la portada en el menú (p. ej. si el destino elegido no se pudo abrir).
func volver_al_menu() -> void:
	if fase == FASE_SALIENDO:
		fase = &""
		mostrar_menu()


## Mensaje corto en el panel del menú.
func avisar(texto: String) -> void:
	menu.mostrar_aviso(texto)


# --- Montaje -----------------------------------------------------------------------------------

func _montar_escenario() -> void:
	var punto := cabina.obtener_punto_pieza()
	var interior := cabina.obtener_aabb_interior()
	var hacia_alumno := -punto.basis.z
	hacia_alumno.y = 0.0
	hacia_alumno = hacia_alumno.normalized() if not hacia_alumno.is_zero_approx() else Vector3.BACK
	var suelo := interior.position.y if interior.has_volume() else 0.0
	escenario = Node3D.new()
	escenario.name = "Escenario"
	add_child(escenario)
	escenario.global_transform = Transform3D(Basis.looking_at(-hacia_alumno, Vector3.UP), Vector3(punto.origin.x, suelo, punto.origin.z))

	pieza = PiezaHeroe.new()
	pieza.name = "PiezaHeroe"
	pieza.altura_pieza_m = configuracion.altura_pieza_m
	pieza.altura_techo_m = interior.size.y if interior.has_volume() else 2.8
	pieza.amplitud_giro_grados = configuracion.giro_pieza_amplitud_grados
	pieza.periodo_giro_s = configuracion.giro_pieza_periodo_s
	pieza.color_pintura = configuracion.color_pintura
	pieza.color_franja = configuracion.color_franja
	pieza.divisiones_perfil = calidad.divisiones_perfil
	pieza.divisiones_envergadura = calidad.divisiones_envergadura
	# Viga del techo a lo largo del eje largo de la cabina, de pared a pared.
	if interior.has_volume():
		var eje := Vector3.RIGHT if interior.size.x >= interior.size.z else Vector3.BACK
		var largo := interior.size.x if eje == Vector3.RIGHT else interior.size.z
		var centro := Vector3(punto.origin.x, suelo, punto.origin.z)
		var mitad := interior.get_center() - centro
		mitad = Vector3(mitad.x, 0.0, mitad.z) * eje.abs()
		var a := centro + mitad - eje * (largo * 0.5)
		var b := centro + mitad + eje * (largo * 0.5)
		pieza.extremos_viga = [escenario.global_transform.affine_inverse() * a, escenario.global_transform.affine_inverse() * b]
	escenario.add_child(pieza)

	if calidad.luz_recorte:
		var recorte := SpotLight3D.new()
		recorte.name = "LuzRecorte"
		recorte.light_color = Color(1.0, 0.86, 0.68)
		recorte.light_energy = 2.6
		recorte.spot_range = 5.0
		recorte.spot_angle = 26.0
		recorte.shadow_enabled = false
		recorte.light_bake_mode = Light3D.BAKE_DISABLED
		escenario.add_child(recorte)
		var centro_pieza := pieza.centro_global()
		var origen_luz := centro_pieza - hacia_alumno * 1.7 + Vector3.UP * 0.9 + escenario.global_transform.basis.x * 0.6
		recorte.look_at_from_position(origen_luz, centro_pieza, Vector3.UP)

	aire = AireCabina.new()
	aire.name = "Aire"
	add_child(aire)
	var aire_global := cabina.global_transform.basis * configuracion.direccion_aire
	aire.construir(cabina.luces(), interior, pieza.centro_global(), calidad, aire_global, configuracion.velocidad_aire_m_s)

	entorno = crear_entorno(calidad, _glow_del_preset(), _reflejos_del_preset())


func _montar_rig() -> void:
	rig = RigPortada.new()
	rig.name = "Rig"
	add_child(rig)
	modo_vr = rig.modo_vr
	# Con gafas: el alumno de pie, a distancia_vr_m de la pieza, mirándola.
	var centro := pieza.centro_global()
	var hacia_alumno := escenario.global_transform.basis.z
	var interior := cabina.obtener_aabb_interior()
	var pie := Vector3(centro.x, escenario.global_position.y, centro.z) + hacia_alumno * configuracion.distancia_vr_m
	if interior.has_volume():
		var dentro := interior.grow(-0.4)
		pie = Vector3(clampf(pie.x, dentro.position.x, dentro.end.x), pie.y, clampf(pie.z, dentro.position.z, dentro.end.z))
	_pie_vr = Transform3D(Basis.looking_at(-hacia_alumno, Vector3.UP), pie)
	rig.origen_xr.global_transform = _pie_vr
	_ojos_vr_m = ajustes.altura_ojos_m()

	var camara := rig.camara_escritorio
	camara.objetivo = centro
	camara.frente = hacia_alumno
	camara.limites = interior.grow(-0.35) if interior.has_volume() else AABB()
	var atributos := CameraAttributesPractical.new()
	atributos.dof_blur_far_enabled = calidad.profundidad_campo
	atributos.dof_blur_far_transition = 2.5
	atributos.dof_blur_amount = 0.045
	rig.establecer_entorno(entorno, atributos)
	camara.aplicar()
	_sin_anclaje = Node3D.new()
	_sin_anclaje.name = "AnclajeMundo"
	add_child(_sin_anclaje)


func _montar_titulo() -> void:
	titulo = Titulo3D.new()
	titulo.name = "Titulo"
	_anclaje().add_child(titulo)
	titulo.construir(configuracion.titulo, configuracion.distintivo, configuracion.centro, configuracion.lema,
		calidad.particulas_titulo)
	titulo.establecer_progreso(0.0)
	titulo.aparicion_terminada.connect(func() -> void: _avisar_bus(&"portada_titulo_mostrado", []))


func _montar_menu() -> void:
	panel = PanelMenu3D.new()
	panel.name = "PanelMenu"
	panel.tamano_m = PANEL_TAMANO_M
	panel.resolucion_px = PANEL_RESOLUCION
	panel.visible = false
	panel.interactivo = false
	menu = MenuPrincipal.new(configuracion, ajustes, admite_ventanas, modo_vr)
	menu.opcion_elegida.connect(_al_elegir_opcion)
	menu.medir_estatura_pedido.connect(func() -> void: ajustes.medir_estatura(rig.altura_ojos(_ojos_vr_m)))
	panel.establecer_contenido(menu)
	add_child(panel)
	_configuracion_anclajes = ConfiguracionAnclajes.por_defecto()
	AnclajePanel.instalar(panel, _configuracion_anclajes, RegistroPaneles.PORTADA, contexto_anclaje)
	panel.anclaje.recolocar()
	ajustes.cambiado.connect(func() -> void: panel.anclaje.recolocar())


## Entorno visual de la portada: el de la cabina con algo más de ambiente (niebla suave y,
## en el PC, brillo de los paneles y de los reflejos). Se pone en las cámaras de la
## portada, así no se toca el de booth/. Con reflejos = true, la pieza refleja la cabina
## (la panorámica de booth/, ReflejosCabina), como en la práctica.
static func crear_entorno(calidad_portada: CalidadPortada, glow: bool, reflejos: bool = false) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.032, 0.036)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.82, 0.85, 0.9)
	e.ambient_light_energy = 0.22
	ReflejosCabina.aplicar(e, reflejos)
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = glow
	e.glow_intensity = 0.55
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.05
	if calidad_portada != null and calidad_portada.niebla:
		e.fog_enabled = true
		e.fog_light_color = Color(0.7, 0.74, 0.8)
		e.fog_light_energy = 0.6
		e.fog_density = 0.016
		e.fog_sky_affect = 0.0
	return e


# --- Colocación --------------------------------------------------------------------------------

## Padre del título: la cámara sin gafas; el mundo con gafas.
func _anclaje() -> Node3D:
	if modo_vr:
		if _sin_anclaje == null:
			_sin_anclaje = Node3D.new()
			_sin_anclaje.name = "AnclajeMundo"
			add_child(_sin_anclaje)
		return _sin_anclaje
	return rig.camara_escritorio


func _colocar_todo() -> void:
	if titulo == null or panel == null:
		return
	rig.camara_escritorio.peso_menu = _peso_menu
	var m := _suave(_peso_menu)
	if modo_vr:
		_colocar_vr(m)
	else:
		_colocar_escritorio(m)
	# El panel se abre de arriba abajo como una persiana y se pliega al salir.
	var a := _aparicion_panel
	var apertura := 1.0 + 2.2 * pow(a - 1.0, 3.0) + 1.2 * pow(a - 1.0, 2.0) if a > 0.0 else 0.0
	panel.establecer_apertura(apertura)
	panel.visible = a > 0.0
	panel.interactivo = fase == FASE_MENU and a > 0.6


## Lo que el anclaje necesita saber de la portada: su cabina, dónde está el alumno de pie y su cabeza.
func contexto_anclaje() -> ContextoAnclaje:
	var contexto := ContextoAnclaje.new()
	contexto.interior = cabina.obtener_aabb_interior()
	contexto.pie = _pie_vr
	contexto.altura_ojos_m = _ojos_vr_m
	contexto.altura_pared_m = cabina.obtener_altura_pared_m()
	contexto.con_gafas = modo_vr
	contexto.cabeza = rig.camara_activa
	return contexto


func _colocar_vr(m: float) -> void:
	var ojos := rig.altura_ojos(_ojos_vr_m)
	var pie := _pie_vr
	var adelante := -pie.basis.z
	var posicion_titulo := pie.origin + adelante * VR_DISTANCIA_TITULO_M \
			+ Vector3.UP * (ojos + lerpf(VR_ALTURA_TITULO_INTRO_M, VR_ALTURA_TITULO_MENU_M, m))
	titulo.global_transform = Transform3D(pie.basis, posicion_titulo)
	titulo.ajustar_ancho(lerpf(VR_ANCHO_TITULO_M, VR_ANCHO_TITULO_M * 0.85, m))


func _colocar_escritorio(m: float) -> void:
	var camara := rig.camara_escritorio
	var aspecto := 16.0 / 9.0
	var vista := get_viewport()
	if vista != null:
		var tamano := vista.get_visible_rect().size
		if tamano.y > 0.0:
			aspecto = tamano.x / tamano.y
	var d := ESCRITORIO_DISTANCIA_M
	var medio_alto := d * tan(deg_to_rad(camara.fov * 0.5))
	var medio_ancho := medio_alto * aspecto
	# Título: centrado durante la entrada; arriba a la izquierda con el menú.
	var ndc_titulo := Vector2(0.0, 0.1).lerp(Vector2(-0.5, 0.68), m)
	var ancho_titulo := lerpf(1.24, 0.82, m) * medio_ancho
	titulo.position = Vector3(ndc_titulo.x * medio_ancho, ndc_titulo.y * medio_alto, -d)
	titulo.rotation = Vector3.ZERO
	titulo.ajustar_ancho(ancho_titulo)
	# Con el menú a la vista, la cámara se queda mirando el panel (que está en la pared): desde donde
	# estaría el alumno de pie, con la pieza también en la imagen.
	camara.vista_menu = _vista_del_menu()


## Desde dónde y hacia dónde mira la cámara de escritorio con el menú a la vista: desde los ojos del
## alumno de pie, algo más atrás para que el panel entre entero, hacia el panel (y algo hacia la pieza,
## para que también se vea).
func _vista_del_menu() -> Dictionary:
	var contexto := contexto_anclaje()
	var centro_panel := panel.anclaje.transformacion_acoplada().origin
	var atras := _horizontal(contexto.pie.basis.z)
	return {"posicion": contexto.ojos() + atras * configuracion.retroceso_vista_menu_m,
			"mira": centro_panel.lerp(pieza.centro_global(), configuracion.mirada_menu_hacia_pieza)}


static func _horizontal(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if not v.is_zero_approx() else Vector3.BACK


# --- Eventos -----------------------------------------------------------------------------------

func _cambiar_fase(nueva: StringName) -> void:
	fase = nueva
	_tiempo_fase = 0.0
	_avisar_bus(&"portada_fase_cambiada", [fase])


func _al_pulsar_boton() -> void:
	if fase == FASE_INTRO or fase == FASE_TITULO:
		saltar_intro()


func _unhandled_input(evento: InputEvent) -> void:
	var raton := evento as InputEventMouseButton
	if raton != null and raton.button_index == MOUSE_BUTTON_MIDDLE and _al_pulsar_raton_central(raton):
		get_viewport().set_input_as_handled()
		return
	var tecla := evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo or fase != FASE_MENU:
		return
	var codigo := tecla.physical_keycode if tecla.physical_keycode != KEY_NONE else tecla.keycode
	# Las teclas de data/controles/ con un menú abierto: Esc = Atrás, Intro = Aceptar.
	match rig.mapa_controles.accion_de_tecla(codigo, true):
		MapaControles.ACCION_ATRAS:
			menu.atras()
			get_viewport().set_input_as_handled()
		MapaControles.ACCION_ACEPTAR:
			menu.aceptar()
			get_viewport().set_input_as_handled()


func _al_elegir_opcion(id: StringName) -> void:
	if fase != FASE_MENU:
		return
	if opcion_elegida.get_connections().is_empty():
		print("[portada] Opción '%s': ábrela desde portada/arranque.tscn para ir a ella." % id)
		return
	if OPCIONES_QUE_SALEN.has(id):
		_cambiar_fase(FASE_SALIENDO)
	opcion_elegida.emit(id)


func _al_cambiar_modo(es_vr: bool) -> void:
	# Las gafas se han desconectado: título y panel pasan a ir con la cámara.
	modo_vr = es_vr
	var transformacion := titulo.global_transform
	titulo.get_parent().remove_child(titulo)
	_anclaje().add_child(titulo)
	titulo.global_transform = transformacion
	panel.anclaje.soltar()
	_colocar_todo()


func _reflejos_del_preset() -> bool:
	var calidad_global := get_node_or_null(^"/root/Calidad")
	if calidad_global != null and calidad_global.get("preset_actual") != null:
		return (calidad_global.get("preset_actual") as PresetCalidad).reflejos_panoramica
	return false


func _glow_del_preset() -> bool:
	var calidad_global := get_node_or_null(^"/root/Calidad")
	if calidad_global != null and calidad_global.get("preset_actual") != null:
		return (calidad_global.get("preset_actual") as PresetCalidad).glow_activado
	return false


static func _suave(x: float) -> float:
	var t := clampf(x, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _avisar_bus(senal: StringName, argumentos: Array) -> void:
	var bus := get_node_or_null(^"/root/EventBus")
	if bus != null:
		bus.callv(&"emit_signal", [senal] + argumentos)
