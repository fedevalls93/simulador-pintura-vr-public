class_name InterfazSesion
extends Node3D
## Todo lo que ve y toca el alumno fuera de la pistola: el panel de menú en el
## mundo 3D (que se aparta mientras pinta) y, en el PC, la ventana del profesor.
##
## Uso: instanciar ui/interfaz_sesion.tscn en la escena principal, cerca del
## caballete, y decirle dónde está la cabina con establecer_cabina().
## - Escritorio (sin gafas): crea un PunteroRaton (el ratón maneja el panel).
## - VR: quien monta el rig añade un PunteroMando a un mando con crear_puntero_mando().
## - Si las gafas se desconectan, quien monta el rig llama a usar_raton(true).
## - Los punteros avisan con apuntando_a_panel_cambiado: quien monta la escena lo
##   usa para que el clic sobre un panel no dispare la pistola.
## - F2 enseña u oculta la ventana del profesor.
## - F4 abre o cierra la vista de espectador (VistaEspectador, solo PC): lo que ve el
##   alumno, o la cabina desde fuera, para proyectarlo en clase.
## - Menú de pausa (MenuPausa) en su propio panel: abrir_pausa() / cerrar_pausa(). Mientras
##   está abierto, la práctica está en pausa (GestorSesion.pausar con PAUSA_MENU).
## - Menú de mano (MenuMano) en un panel pequeño pegado a la muñeca del mando libre (o
##   abajo a la derecha de la vista en escritorio): alternar_menu_mano(). NO se ancla a la
##   pared ni se suelta: es el único panel fuera del registro (RegistroPaneles).
## - Anclaje a la pared: el panel principal y la pausa llevan el componente AnclajePanel
##   (ui/anclaje/): nacen acoplados a una pared de la cabina, se sueltan con coger_panel() (grip
##   del mando libre o rueda pulsada) y se acoplan al soltarlos cerca de su zona o con «Volver a la
##   pared». El panel principal cambia de sitio según lo que enseña: menú, práctica o feria.
## - Navegación común (ui/comun/marco_menu.gd): hay_menu_abierto(), atras(), aceptar() y
##   desplazar() llevan los botones A/B, Esc/Intro y los dos joysticks al menú que manda
##   (pausa > menú de mano > panel principal).
## - desplazar(): cualquiera de los dos joysticks recorre la lista que hay bajo su rayo (o
##   bajo el rayo del otro mando, o la del menú que manda si ninguno apunta a un panel) y
##   ajusta el valor elegido; con el menú de mano abierto, maneja ese menú.
## Los paneles flotantes usan la escala de resolución del preset de calidad
## (escala_paneles_flotantes: menos píxeles en las Pico) y no gastan nada cerrados.

## Crear la ventana del profesor (nunca en Android).
@export var mostrar_panel_profesor: bool = true
## Cómo se anclan los paneles a la pared (data/anclaje_paneles/por_defecto.tres).
@export var configuracion_anclajes: ConfiguracionAnclajes = null

@export_group("Menú de pausa")
## 0,78 × 0,60 m: a 0,75 m de los ojos, unos 55° × 44° (máximo 60° × 45°). Es el tamaño del
## panel suelto; acoplado a la pared se agranda con la distancia (data/anclaje_paneles/).
@export var tamano_pausa_m: Vector2 = Vector2(0.78, 0.60)
@export var resolucion_pausa_px: Vector2i = Vector2i(1138, 853)

@export_group("Menú de mano")
## 0,34 × 0,316 m a 0,40 m de los ojos: unos 46° × 43° (máximo 60° × 45°). Misma densidad de
## píxeles que antes: solo crece el alto, para que todas las filas se vean a la vez.
@export var tamano_menu_mano_m: Vector2 = Vector2(0.34, 0.316)
@export var resolucion_menu_mano_px: Vector2i = Vector2i(1000, 930)
## Con gafas: dónde va respecto al mando libre (pose "aim": −Z hacia delante): sobre la
## muñeca, inclinado hacia los ojos. PENDIENTE VALIDAR (gafas): comodidad.
@export var transform_menu_mano_vr: Transform3D = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-40.0)), Vector3(0.0, 0.07, 0.11))
## Sin gafas: dónde va respecto a la cámara (abajo a la derecha de la vista).
@export var transform_menu_mano_escritorio: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.13, -0.42))

const PAUSA_MENU := &"menu_pausa"

## Se abre o se cierra el menú de pausa.
signal pausa_cambiada(abierta: bool)
## Se abre o se cierra el menú de mano.
signal menu_mano_cambiado(abierto: bool)
## El menú de mano pide encender o apagar las ayudas visuales.
signal ayudas_pedidas
## Ajustes del menú de pausa: medir la estatura con las gafas.
signal medir_estatura_pedido

var panel: PanelMenu3D = null
var menu: MenuSesion = null
var panel_profesor: PanelProfesor = null
## Ventana para proyectar en clase (null en Android y sin pantalla).
var vista_espectador: VistaEspectador = null
var puntero_raton: PunteroRaton = null
var panel_pausa: PanelMenu3D = null
var menu_pausa: MenuPausa = null
var panel_mano: PanelMenu3D = null
var menu_mano: MenuMano = null

## Panel que lleva ahora el alumno en la mano (ver coger_panel()).
var _panel_cogido: PanelMenu3D = null
## Dónde está la cabina y dónde empieza el alumno (establecer_cabina()).
var _hay_cabina: bool = false
var _interior := AABB()
var _pie := Transform3D.IDENTITY
var _altura_pared_m: float = 2.2
## El modo feria usa el panel principal con sus propias pantallas (establecer_modo_feria()).
var _feria: bool = false
## Había un alumno con nombre (para notar que entra uno nuevo).
var _habia_alumno: bool = false
## El panel de la práctica está escondido porque la pausa está abierta.
var _panel_oculto_por_pausa: bool = false
## A qué va pegado el menú de mano y cómo.
var _ancla_mano: Node3D = null
var _transform_ancla_mano := Transform3D.IDENTITY


func _ready() -> void:
	# Los menús funcionan aunque alguien pause el árbol (get_tree().paused).
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = $PanelMenu as PanelMenu3D
	panel.top_level = true
	if configuracion_anclajes == null:
		configuracion_anclajes = ConfiguracionAnclajes.por_defecto()
	menu = MenuSesion.new()
	menu.name = "MenuSesion"
	panel.establecer_contenido(menu)
	AnclajePanel.instalar(panel, configuracion_anclajes, _perfil_del_panel_principal(), contexto_anclaje)
	_crear_menu_pausa()
	_crear_menu_mano()
	usar_raton(not es_vr())
	if mostrar_panel_profesor and not OS.has_feature("android") and DisplayServer.get_name() != "headless":
		panel_profesor = PanelProfesor.new()
		panel_profesor.name = "PanelProfesor"
		add_child(panel_profesor)
		vista_espectador = VistaEspectador.new()
		vista_espectador.name = "VistaEspectador"
		add_child(vista_espectador)
		panel_profesor.proyectar_pedido.connect(alternar_vista_espectador)
		panel_profesor.camara_espectador_pedida.connect(func() -> void: vista_espectador.alternar_camara())
		vista_espectador.visibilidad_cambiada.connect(panel_profesor.al_cambiar_proyeccion)
	GestorSesion.estado_cambiado.connect(_al_cambiar_estado)
	GestorSesion.configuracion_cambiada.connect(_al_cambiar_configuracion)
	_habia_alumno = not GestorSesion.alumno.is_empty()
	# Las letras de todos los tamaños, dibujadas por adelantado en el menú (un tamaño por
	# frame): al cambiar de pantalla o salir la nota no hay que dibujarlas de golpe.
	PrecalentadorTexto.lanzar(TemaIndustrial.tema())


## true si OpenXR está funcionando con unas gafas.
static func es_vr() -> bool:
	var interfaz := XRServer.find_interface("OpenXR")
	return interfaz != null and interfaz.is_initialized()


## Activa (o quita) el manejo de los paneles con el ratón (modo escritorio).
## Devuelve el puntero (null si se quita).
func usar_raton(activo: bool) -> PunteroRaton:
	if activo and puntero_raton == null:
		puntero_raton = PunteroRaton.new()
		puntero_raton.name = "PunteroRaton"
		add_child(puntero_raton)
	elif not activo and puntero_raton != null:
		puntero_raton.queue_free()
		puntero_raton = null
	return puntero_raton


## Crea un rayo de menú y lo cuelga de un mando (XRController3D).
func crear_puntero_mando(mando: XRController3D) -> PunteroMando:
	var puntero := PunteroMando.new()
	puntero.name = "PunteroMenu"
	mando.add_child(puntero)
	return puntero


func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == KEY_F2 and panel_profesor != null:
		panel_profesor.visible = not panel_profesor.visible
		get_viewport().set_input_as_handled()
	elif tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == VistaEspectador.TECLA_ABRIR:
		alternar_vista_espectador()
		get_viewport().set_input_as_handled()


## Abre o cierra la vista de espectador (F4 o «Proyectar» del panel del profesor).
## Devuelve true si queda abierta.
func alternar_vista_espectador() -> bool:
	if vista_espectador == null:
		return false
	vista_espectador.alternar()
	return vista_espectador.abierta()


## La cámara que lleva el alumno (gafas o ratón): la que copia la vista de espectador.
func establecer_camara_alumno(camara: Node3D) -> void:
	if vista_espectador != null:
		vista_espectador.establecer_camara_alumno(camara)


## Si la escena se va (vuelta a la portada) con el menú de pausa abierto, su motivo de
## pausa no puede quedarse en GestorSesion (el siguiente intento empezaría en pausa).
func _exit_tree() -> void:
	GestorSesion.reanudar(PAUSA_MENU)


func _process(_delta: float) -> void:
	if panel_mano != null and panel_mano.visible and _ancla_mano != null and is_instance_valid(_ancla_mano):
		panel_mano.global_transform = _ancla_mano.global_transform * _transform_ancla_mano


# --- Menú de pausa -------------------------------------------------------------------

## Abre el menú de pausa delante del alumno y pausa la práctica. motivo: por qué se ha
## abierto solo ("" si lo ha abierto el alumno).
func abrir_pausa(motivo: String = "") -> void:
	if pausa_abierta():
		if not motivo.is_empty():
			menu_pausa.preparar(motivo)
		return
	cerrar_menu_mano()
	menu_pausa.preparar(motivo)
	# La pausa sale en su sitio de la pared, cerca del panel principal: se solaparían y el rayo
	# podría acertar al que no toca. El principal se esconde hasta que la pausa se cierre.
	if panel.visible:
		panel.visible = false
		_panel_oculto_por_pausa = true
	panel_pausa.visible = true
	recolocar_pausa()
	GestorSesion.pausar(PAUSA_MENU, "Menú de pausa abierto.")
	pausa_cambiada.emit(true)


## Pone el menú de pausa (si está abierto) en su sitio: acoplado a su pared si el alumno la tiene a la
## vista y, si no, delante de él (AnclajePanel.abrir()). Se llama al abrirlo, al volver a ponerse las
## gafas y al recentrar el espacio de referencia: abierto con las gafas en la mesa, o antes de
## recentrar, se quedaría en un sitio que ya no es el del alumno. Si el alumno lo lleva cogido, se
## queda donde él lo tiene.
func recolocar_pausa() -> void:
	if pausa_abierta():
		panel_pausa.anclaje.abrir()


## Cierra el menú de pausa (Continuar). La práctica sigue si no hay otro motivo de
## pausa; la pistola no pinta hasta que se suelte el gatillo.
func cerrar_pausa() -> void:
	if not pausa_abierta():
		return
	if _panel_cogido == panel_pausa:
		soltar_panel()
	panel_pausa.visible = false
	_volver_a_enseñar_panel()
	GestorSesion.reanudar(PAUSA_MENU)
	pausa_cambiada.emit(false)


func _volver_a_enseñar_panel() -> void:
	if _panel_oculto_por_pausa:
		_panel_oculto_por_pausa = false
		panel.visible = true


func alternar_pausa() -> void:
	if pausa_abierta():
		cerrar_pausa()
	else:
		abrir_pausa()


func pausa_abierta() -> bool:
	return panel_pausa != null and panel_pausa.visible


# --- Menú de mano --------------------------------------------------------------------

## A qué nodo va pegado el menú de mano (el mando libre con gafas; la cámara sin ellas).
func establecer_ancla_menu_mano(ancla: Node3D, vr: bool) -> void:
	_ancla_mano = ancla
	_transform_ancla_mano = transform_menu_mano_vr if vr else transform_menu_mano_escritorio


func abrir_menu_mano() -> void:
	if menu_mano_abierto() or pausa_abierta():
		return
	if _ancla_mano == null or not is_instance_valid(_ancla_mano):
		establecer_ancla_menu_mano(_camara(), false)
	if _ancla_mano != null:
		panel_mano.global_transform = _ancla_mano.global_transform * _transform_ancla_mano
	menu_mano.refrescar()
	menu_mano.abierto = true
	panel_mano.visible = true
	menu_mano_cambiado.emit(true)


func cerrar_menu_mano() -> void:
	if not menu_mano_abierto():
		return
	panel_mano.visible = false
	menu_mano.abierto = false
	menu_mano_cambiado.emit(false)


func alternar_menu_mano() -> void:
	if menu_mano_abierto():
		cerrar_menu_mano()
	else:
		abrir_menu_mano()


func menu_mano_abierto() -> bool:
	return panel_mano != null and panel_mano.visible


# --- Anclaje de los paneles a la pared --------------------------------------------------

## Le dice a la interfaz dónde está la cabina y dónde empieza el alumno (lo hace core/principal con lo
## que da booth/): la caja interior, el sitio del alumno (suelo, −Z hacia la pieza) y hasta dónde sube la
## pared recta. Con eso los paneles se acoplan a su pared.
func establecer_cabina(interior: AABB, pie_alumno: Transform3D, altura_pared_m: float) -> void:
	_interior = interior
	_pie = pie_alumno
	_altura_pared_m = altura_pared_m
	_hay_cabina = interior.has_volume()
	for p: PanelMenu3D in [panel, panel_pausa]:
		p.anclaje.recolocar()


## Lo que el anclaje necesita saber ahora: la cabina, los ojos de referencia del alumno (su estatura) y
## su cabeza. null mientras no se sabe dónde está la cabina.
func contexto_anclaje() -> ContextoAnclaje:
	if not _hay_cabina:
		return null
	var contexto := ContextoAnclaje.new()
	contexto.interior = _interior
	contexto.pie = _pie
	contexto.altura_pared_m = _altura_pared_m
	var ajustes := AjustesJugador.compartidos()
	if ajustes != null:
		contexto.altura_ojos_m = ajustes.altura_ojos_m()
	contexto.con_gafas = es_vr()
	contexto.cabeza = _camara
	return contexto


## Qué panel del registro es el principal ahora: la feria, la práctica (pintando) o el menú.
func _perfil_del_panel_principal() -> StringName:
	if _feria:
		return RegistroPaneles.FERIA
	if GestorSesion.estado == GestorSesion.ESTADO_PINTANDO:
		return RegistroPaneles.PRACTICA
	return RegistroPaneles.MENU


## El modo feria usa el panel principal con sus pantallas (core/principal / feria/ lo avisan): el panel
## pasa a su sitio de la feria o vuelve al del menú.
func establecer_modo_feria(activo: bool) -> void:
	_feria = activo
	panel.anclaje.establecer_perfil(_perfil_del_panel_principal())


## Cada panel suelto vuelve a su sitio de la pared.
func acoplar_todos() -> void:
	for p: PanelMenu3D in [panel, panel_pausa]:
		p.anclaje.volver_a_la_pared()


## Entra un alumno nuevo: lo que el anterior dejó suelto vuelve a la pared (data/anclaje_paneles/).
func _al_cambiar_configuracion() -> void:
	var hay := not GestorSesion.alumno.is_empty()
	if _habia_alumno and not hay and configuracion_anclajes.acoplar_con_alumno_nuevo:
		acoplar_todos()
	_habia_alumno = hay


## Coge el panel al que apunta el rayo de ese mando (o, con mando null, el que está bajo
## el ratón); si no apunta a ninguno, el que apunte el rayo de mando_alternativo (el
## alumno suele apuntar con la mano de la pistola). El panel sigue a `mando`.
## Devuelve true si ha cogido alguno. Lo que pasa después (soltarse de la pared, imán, acoplarse)
## lo decide el componente AnclajePanel, igual con mando que con ratón.
func coger_panel(mando: Node3D = null, mando_alternativo: Node3D = null) -> bool:
	if llevando_panel():
		return true
	var objetivo := _panel_bajo(mando)
	if objetivo == null and mando_alternativo != null and is_instance_valid(mando_alternativo):
		objetivo = _panel_bajo(mando_alternativo)
	if objetivo == null or objetivo.anclaje == null:
		return false
	if not objetivo.anclaje.coger(_mano_de.bind(mando)):
		return false
	_panel_cogido = objetivo
	return true


## Suelta el panel cogido: cerca de su zona se acopla a la pared; si no, se queda donde está.
func soltar_panel() -> void:
	if _panel_cogido != null and is_instance_valid(_panel_cogido) and _panel_cogido.anclaje != null:
		_panel_cogido.anclaje.soltar()
	_panel_cogido = null


func llevando_panel() -> bool:
	return _panel_cogido != null and is_instance_valid(_panel_cogido) and _panel_cogido.anclaje != null \
			and _panel_cogido.anclaje.llevando()


# --- Navegación común de los menús (MarcoMenu) -------------------------------------------

## true si hay un menú abierto: pausa, menú de mano o una pantalla de menú en el panel
## principal (no la cuenta atrás, ni pintando, ni evaluando). Con un menú abierto los
## botones A/B y el joystick de la pistola son del menú (data/controles/, contexto "menu").
func hay_menu_abierto() -> bool:
	if pausa_abierta() or menu_mano_abierto():
		return true
	return menu != null and panel != null and panel.visible and menu.marco_activo() != null


## El marco del menú que manda ahora (pausa > menú de mano > panel principal), o null.
func marco_activo() -> MarcoMenu:
	if pausa_abierta():
		return menu_pausa.marco_activo()
	if menu_mano_abierto():
		return menu_mano.marco
	if menu != null and panel != null and panel.visible:
		return menu.marco_activo()
	return null


## Atrás (B del mando de la pistola, Esc). Devuelve true si algún menú lo ha usado.
func atras() -> bool:
	var marco := marco_activo()
	return marco != null and marco.atras()


## Aceptar (A del mando de la pistola, Intro). Devuelve true si algún menú lo ha usado.
func aceptar() -> bool:
	var marco := marco_activo()
	return marco != null and marco.aceptar()


## Joystick de cualquiera de los dos mandos (o flechas): paso_y > 0 = arriba.
## mando: el del joystick (null = ratón); mando_alternativo: el otro mando.
## - Con el menú de mano abierto: arriba/abajo elige fila e izquierda/derecha cambia su valor.
## - Si el rayo de ese mando (o, si no, el del otro) apunta a un panel: desplaza la lista
##   que hay bajo el rayo y ajusta el control deslizante que haya debajo.
## - Si ningún rayo apunta a un panel: desplaza la lista del menú que manda.
## Devuelve true si ha movido algo.
func desplazar(paso_x: int, paso_y: int, mando: Node3D = null, mando_alternativo: Node3D = null) -> bool:
	if menu_mano_abierto():
		var marco_mano := menu_mano.marco
		var usado := false
		if paso_y != 0:
			usado = marco_mano.desplazar(-paso_y) or usado
		if paso_x != 0:
			usado = marco_mano.ajustar(paso_x) or usado
		return usado
	var puntero := _puntero_con_panel([mando, mando_alternativo])
	if puntero == null:
		var activo := marco_activo()
		if activo == null:
			return false
		var movido := false
		if paso_y != 0:
			movido = activo.desplazar(-paso_y) or movido
		if paso_x != 0:
			movido = activo.ajustar(paso_x) or movido
		return movido
	var hecho := false
	var marco_bajo := MarcoMenu.activo_en(puntero.panel.viewport)
	if paso_y != 0:
		if marco_bajo != null:
			hecho = marco_bajo.desplazar_en(puntero.panel.pixel_a_maqueta(puntero.impacto["pixel"]), -paso_y)
		else:
			hecho = puntero.rueda(paso_y > 0)
	if paso_x != 0:
		var rango := puntero.panel.viewport.gui_get_hovered_control() as Range
		if rango != null and rango.editable:
			var paso := rango.step if rango.step > 0.0 else (rango.max_value - rango.min_value) / 20.0
			rango.value += paso * paso_x
			hecho = true
		elif marco_bajo != null:
			hecho = marco_bajo.ajustar(paso_x) or hecho
	return hecho


## El primer puntero (de esos mandos, en orden; null = ratón) que apunta a un panel.
func _puntero_con_panel(mandos: Array) -> PunteroMenu:
	for mando: Variant in mandos:
		if mando != null and not is_instance_valid(mando):
			continue
		var puntero := _puntero_de(mando as Node3D)
		if puntero != null and puntero.panel != null and is_instance_valid(puntero.panel) and not puntero.impacto.is_empty():
			return puntero
		if mando == null:
			break
	return null


func _al_cambiar_estado(estado: StringName) -> void:
	if estado != GestorSesion.ESTADO_PINTANDO:
		_volver_a_enseñar_panel()
	panel.anclaje.establecer_perfil(_perfil_del_panel_principal())


func _crear_menu_pausa() -> void:
	panel_pausa = _crear_panel_flotante("PanelPausa", tamano_pausa_m, resolucion_pausa_px)
	menu_pausa = MenuPausa.new(es_vr())
	menu_pausa.name = "MenuPausa"
	panel_pausa.establecer_contenido(menu_pausa)
	menu_pausa.continuar_pedido.connect(cerrar_pausa)
	menu_pausa.cambiar_pieza_pedido.connect(func() -> void: menu.ir_a_paso(MenuSesion.PASO_PIEZA))
	menu_pausa.medir_estatura_pedido.connect(func() -> void: medir_estatura_pedido.emit())
	AnclajePanel.instalar(panel_pausa, configuracion_anclajes, RegistroPaneles.PAUSA, contexto_anclaje)


func _crear_menu_mano() -> void:
	panel_mano = _crear_panel_flotante("PanelMano", tamano_menu_mano_m, resolucion_menu_mano_px)
	panel_mano.agarrable = false
	menu_mano = MenuMano.new()
	menu_mano.name = "MenuMano"
	panel_mano.establecer_contenido(menu_mano)
	menu_mano.pausa_pedida.connect(func() -> void: abrir_pausa())
	menu_mano.cerrar_pedido.connect(cerrar_menu_mano)
	menu_mano.ayudas_pedidas.connect(func() -> void: ayudas_pedidas.emit())


## Panel oculto, fuera de la jerarquía del caballete (va donde haga falta en el mundo),
## con la resolución reducida del preset de calidad.
func _crear_panel_flotante(nombre: String, tamano: Vector2, resolucion: Vector2i) -> PanelMenu3D:
	var nuevo := PanelMenu3D.new()
	nuevo.name = nombre
	nuevo.tamano_m = tamano
	nuevo.resolucion_logica_px = resolucion
	nuevo.resolucion_px = _resolucion_flotante(resolucion)
	nuevo.top_level = true
	nuevo.visible = false
	add_child(nuevo)
	return nuevo


func _resolucion_flotante(resolucion: Vector2i) -> Vector2i:
	var escala := 1.0
	var calidad := get_node_or_null(^"/root/Calidad")
	if calidad != null and calidad.get(&"preset_actual") is PresetCalidad:
		escala = (calidad.preset_actual as PresetCalidad).escala_paneles_flotantes
	return Vector2i(roundi(resolucion.x * escala), roundi(resolucion.y * escala))


func _camara() -> Camera3D:
	return get_viewport().get_camera_3d() if is_inside_tree() else null


## El puntero de un mando (su PunteroMando) o el del ratón (mando null).
func _puntero_de(mando: Node3D) -> PunteroMenu:
	if mando != null:
		var rayo := mando.get_node_or_null(^"PunteroMenu") as PunteroMando
		return rayo.puntero if rayo != null else null
	return puntero_raton.puntero if puntero_raton != null else null


func _panel_bajo(mando: Node3D) -> PanelMenu3D:
	var puntero := _puntero_de(mando)
	if puntero == null or puntero.panel == null or not is_instance_valid(puntero.panel):
		return null
	return puntero.panel if puntero.panel.agarrable else null


## La mano que lleva el panel: la del mando (con gafas) o el rayo del ratón (sin ellas).
func _mano_de(mando: Node3D) -> Transform3D:
	if mando != null and is_instance_valid(mando):
		return mando.global_transform
	var camara := _camara()
	if camara == null:
		return Transform3D.IDENTITY
	return AgarrePanel.mano_del_raton(camara, get_viewport().get_mouse_position())
