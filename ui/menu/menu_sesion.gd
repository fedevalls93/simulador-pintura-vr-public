class_name MenuSesion
extends Control
## Interfaz 2D del panel principal: cabecera fija y la pantalla de cada fase.
##
## Se dibuja dentro de un PanelMenu3D (VR y escritorio). Sigue al autoload
## GestorSesion: en el menú enseña los pasos alumno → pieza → trabajo (un producto suelto o un
## sistema de capas, de data/trabajos/; con el modo y la dificultad en una franja) → equipo
## (boquilla, presión, abanico y color) (o, con práctica rápida,
## solo el nombre; o, si hay un intento interrumpido,
## la pantalla para recuperarlo); después cuenta atrás, pintando, evaluando,
## resultados y, al recuperar un intento, recuperando. Con un sistema de pintado, entre capa
## y capa, «Dejar secar» y la elección de capa (PantallaEntreCapas), y al
## final los resultados del sistema (PantallaResultadosSistema).
##
## Las pantallas que son menús (todas menos cuenta atrás, pintando, evaluando y
## recuperando) son un MarcoMenu (ui/comun/marco_menu.gd): Atrás, Aceptar y contenido que
## se desplaza. marco_activo() da el de la pantalla actual (null si no es un menú).

const PASO_ALUMNO := 0
const PASO_PIEZA := 1
const PASO_TRABAJO := 2
const PASO_EQUIPO := 3
## Aire de arriba del contenido (px de la maqueta): con la barra de la cabina encima basta poco;
## sin ella (pintando) es el 5 % del lado menor del panel (data/legibilidad/).
const MARGEN_ARRIBA := 20
const MARGEN_ARRIBA_SIN_CABECERA := 44
const NOMBRES_PASOS := ["Alumno", "Pieza", "Trabajo", "Equipo"]

var paso: int = PASO_ALUMNO
var pantalla_actual: Control = null
## La pistola (gun/), puesta por core/principal: la preparación del equipo la ajusta por
## su interfaz pública (los mismos valores que el menú de mano). null = sin pistola.
var pistola: Object = null
## Con práctica rápida, se está viendo la preparación del equipo (botón «Equipo»).
var en_equipo_rapido: bool = false
## Entre capas de un sistema, se está preparando el equipo de la capa `capa_equipo` («Preparar el
## equipo» de PantallaEntreCapas). Atrás y «Listo» vuelven a las capas, con la que se había elegido.
var en_equipo_entre_capas: bool = false
var capa_equipo: int = -1
## Aviso de pausa (gafas quitadas, mando sin señal…), encima de la pantalla de la
## fase. Oculto si no hay pausa.
var aviso_pausa: Label = null

## Botón para volver a la portada (solo en el menú y si hay portada que lo atienda).
var boton_menu_principal: Button = null
## Se ha entrado desde la opción Tutorial de la portada: tras el nombre, al tutorial.
var destino_tutorial: bool = false
## Se enseña la lista de "Repetir sesiones" (opción de la portada).
var en_repeticiones: bool = false
## Se enseña el editor de fichas (botón «Fichas» de la cabecera; nunca en examen).
var en_editor: bool = false
## Botón «Fichas» de la cabecera: abre el editor de productos, pistolas y sistemas.
var boton_editor: Button = null

## El modo feria (feria/) usa el panel para sus propias pantallas: mientras está suspendido, el
## menú no dibuja nada, no reacciona a la sesión y no tiene marco activo.
var suspendido: bool = false

var _contenedor: MarginContainer = null
var _pasos: HBoxContainer = null
var _barra_cabecera: Control = null


func _ready() -> void:
	theme = TemaIndustrial.tema()
	var fondo := Panel.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	columna.add_theme_constant_override("separation", 0)
	add_child(columna)
	columna.add_child(ComponentesUI.FranjaSeguridad.new(10.0))
	columna.add_child(_crear_cabecera())
	columna.add_child(_crear_aviso_pausa())
	_contenedor = MarginContainer.new()
	_contenedor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right"]:
		_contenedor.add_theme_constant_override("margin_" + lado, 52)
	_contenedor.add_theme_constant_override("margin_top", MARGEN_ARRIBA)
	_contenedor.add_theme_constant_override("margin_bottom", 52)
	columna.add_child(_contenedor)

	GestorSesion.estado_cambiado.connect(_al_cambiar_estado)
	GestorSesion.recuperacion_disponible_cambiada.connect(_al_cambiar_recuperacion)
	GestorSesion.pausa_cambiada.connect(_al_cambiar_pausa)
	# El botón «Fichas» depende del modo (no en examen).
	GestorSesion.configuracion_cambiada.connect(_actualizar_visibilidad_pasos)
	_al_cambiar_pausa(GestorSesion.en_pausa(), GestorSesion.motivo_pausa())
	paso = PASO_ALUMNO if GestorSesion.alumno.is_empty() else PASO_PIEZA
	_al_cambiar_estado(GestorSesion.estado)


## Suspende (true) o devuelve (false) el menú. Suspendido se esconde y se quita su pantalla.
func suspender(si: bool) -> void:
	if suspendido == si:
		return
	suspendido = si
	visible = not si
	if si:
		if pantalla_actual != null:
			_contenedor.remove_child(pantalla_actual)
			pantalla_actual.queue_free()
			pantalla_actual = null
	elif is_inside_tree():
		_al_cambiar_estado(GestorSesion.estado)


## Cambia de paso dentro del menú (alumno, pieza, trabajo y equipo).
func ir_a_paso(nuevo_paso: int) -> void:
	paso = clampi(nuevo_paso, PASO_ALUMNO, PASO_EQUIPO)
	if GestorSesion.estado == GestorSesion.ESTADO_MENU:
		_al_cambiar_estado(GestorSesion.estado)


## Con práctica rápida: enseña la preparación del equipo (y Atrás vuelve al nombre).
func mostrar_equipo() -> void:
	if GestorSesion.estado != GestorSesion.ESTADO_MENU:
		return
	en_equipo_rapido = true
	_mostrar_menu()


func salir_de_equipo() -> void:
	en_equipo_rapido = false
	if GestorSesion.estado == GestorSesion.ESTADO_MENU:
		_mostrar_menu()


## Entre capas: enseña «Antes de pintar» para el producto de la capa `capa` del sistema (cambiar de
## boquilla, la presión, el abanico o el color antes de empezarla). Devuelve false si no se puede.
func mostrar_equipo_entre_capas(capa: int) -> bool:
	if GestorSesion.estado != GestorSesion.ESTADO_ENTRE_CAPAS or GestorSesion.sistema == null \
			or GestorSesion.sistema.capa(capa) == null:
		return false
	en_equipo_entre_capas = true
	capa_equipo = capa
	_poner(PantallaEquipo.new(self, capa))
	return true


## Vuelve de «Preparar el equipo» a las capas, con la misma capa elegida.
func salir_de_equipo_entre_capas() -> void:
	en_equipo_entre_capas = false
	if GestorSesion.estado == GestorSesion.ESTADO_ENTRE_CAPAS:
		_poner(PantallaEntreCapas.new(self, capa_equipo))


## true si la escena tiene el tutorial para principiantes (tutorial/).
func tutorial_disponible() -> bool:
	return is_inside_tree() and ControladorTutorial.buscar(get_tree()) != null


## Entra en el tutorial con este alumno. Devuelve false si no se puede.
func abrir_tutorial(nombre_alumno: String) -> bool:
	var tutorial: ControladorTutorial = ControladorTutorial.buscar(get_tree()) if is_inside_tree() else null
	if tutorial == null or not GestorSesion.establecer_alumno(nombre_alumno) or not tutorial.entrar():
		return false
	destino_tutorial = false
	_al_cambiar_estado(GestorSesion.estado)
	return true


## Desde la portada (Tutorial): pide el nombre y entra en el tutorial. Si ya hay
## alumno, entra directamente. Devuelve false si la escena no tiene tutorial.
func preparar_tutorial() -> bool:
	if not tutorial_disponible():
		return false
	en_repeticiones = false
	if not GestorSesion.alumno.is_empty() and abrir_tutorial(GestorSesion.alumno):
		return true
	destino_tutorial = true
	paso = PASO_ALUMNO
	if GestorSesion.estado == GestorSesion.ESTADO_MENU:
		_mostrar_menu()
	return true


## Desde la portada (Repetir sesiones): lista de prácticas grabadas.
func mostrar_repeticiones() -> void:
	if GestorSesion.estado != GestorSesion.ESTADO_MENU:
		return
	en_repeticiones = true
	_mostrar_menu()


## Sale de la lista de repeticiones al menú normal de la práctica.
func salir_de_repeticiones() -> void:
	en_repeticiones = false
	if GestorSesion.estado == GestorSesion.ESTADO_MENU:
		_mostrar_menu()


func _al_cambiar_estado(estado: StringName) -> void:
	if suspendido:
		return
	var inicio := Time.get_ticks_usec()
	if estado != GestorSesion.ESTADO_MENU:
		en_repeticiones = false
		en_equipo_rapido = false
		en_editor = false
	if estado != GestorSesion.ESTADO_ENTRE_CAPAS:
		en_equipo_entre_capas = false
		capa_equipo = -1
	# En el tutorial, sus pantallas sustituyen a las del menú, pintando y resultados
	# (salvo si hay un intento interrumpido que recuperar: eso va antes).
	var recuperar := estado == GestorSesion.ESTADO_MENU and not GestorSesion.intento_recuperable.is_empty()
	var pantalla_tutorial: Control = null if recuperar else PantallasTutorial.para_estado(estado, self)
	if pantalla_tutorial != null:
		_poner(pantalla_tutorial)
		_pasos.visible = false
		_barra_cabecera.visible = estado != GestorSesion.ESTADO_PINTANDO
		_contenedor.add_theme_constant_override("margin_top", MARGEN_ARRIBA_SIN_CABECERA if not _barra_cabecera.visible else MARGEN_ARRIBA)
		Rendimiento.anotar("menú: cambiar de pantalla", inicio)
		return
	match estado:
		GestorSesion.ESTADO_CUENTA_ATRAS:
			_poner(PantallaCuentaAtras.new())
		GestorSesion.ESTADO_PINTANDO:
			_poner(PantallaPintando.new())
		GestorSesion.ESTADO_EVALUANDO:
			_poner(PantallaEvaluando.new())
		GestorSesion.ESTADO_RESULTADOS:
			if GestorSesion.ultimo_resultado_sistema != null:
				_poner(PantallaResultadosSistema.new(self))
			else:
				_poner(PantallaResultados.new(self))
		GestorSesion.ESTADO_ENTRE_CAPAS:
			_poner(PantallaEquipo.new(self, capa_equipo) if en_equipo_entre_capas else PantallaEntreCapas.new(self))
		GestorSesion.ESTADO_RECUPERANDO:
			_poner(PantallaRecuperando.new())
		_:
			if GestorSesion.alumno.is_empty():
				paso = PASO_ALUMNO
			elif GestorSesion.repitiendo_con_rutina:
				# «Repetir» con la rutina pedida: otro intento pide otra mezcla, en «Antes de pintar».
				paso = PASO_EQUIPO
				en_equipo_rapido = true
			_mostrar_menu()
	_actualizar_visibilidad_pasos()
	Rendimiento.anotar("menú: cambiar de pantalla", inicio)


func _al_cambiar_recuperacion(_disponible: bool) -> void:
	if GestorSesion.estado == GestorSesion.ESTADO_MENU:
		_mostrar_menu()


## El marco de menú de la pantalla actual (null en cuenta atrás, pintando, evaluando…).
func marco_activo() -> MarcoMenu:
	return MarcoMenu.activo_en(pantalla_actual) if pantalla_actual != null else null


## Vuelve a la portada (Atrás desde la primera pantalla). Sin portada no hace nada.
func salir_a_portada() -> void:
	if hay_portada():
		EventBus.menu_principal_pedido.emit()


## true si alguien atiende EventBus.menu_principal_pedido (la escena de arranque,
## portada/arranque.gd). Abriendo core/principal.tscn sola, no hay portada.
static func hay_portada() -> bool:
	return not EventBus.menu_principal_pedido.get_connections().is_empty()


## Abre el editor de fichas en el panel (solo en el menú y fuera del modo examen).
func mostrar_editor() -> bool:
	if GestorSesion.estado != GestorSesion.ESTADO_MENU or not GestorSesion.puede_editar_fichas():
		return false
	en_editor = true
	_mostrar_menu()
	return true


func salir_de_editor() -> void:
	en_editor = false
	if GestorSesion.estado == GestorSesion.ESTADO_MENU:
		_mostrar_menu()


func _mostrar_menu() -> void:
	if suspendido:
		return
	if en_editor and not GestorSesion.puede_editar_fichas():
		en_editor = false
	if not GestorSesion.intento_recuperable.is_empty():
		_poner(PantallaRecuperar.new())
	elif en_editor:
		# En las gafas no hay teclado: los valores se cambian con − / +.
		_poner(PantallaEditorFichas.new(salir_de_editor, false, false))
	elif en_repeticiones:
		_poner(PantallaRepeticiones.new(self))
	elif destino_tutorial:
		paso = PASO_ALUMNO
		_poner(PantallaAlumno.new(self))
		_actualizar_pasos()
	elif GestorSesion.practica_rapida_lista():
		_poner(PantallaEquipo.new(self) if en_equipo_rapido else PantallaPracticaRapida.new(self))
	else:
		match paso:
			PASO_ALUMNO:
				_poner(PantallaAlumno.new(self))
			PASO_PIEZA:
				_poner(PantallaPieza.new(self))
			PASO_TRABAJO:
				_poner(PantallaTrabajo.new(self))
			_:
				_poner(PantallaEquipo.new(self))
		_actualizar_pasos()
	_actualizar_visibilidad_pasos()


## Los pasos de la cabecera solo tienen sentido en el menú completo.
func _actualizar_visibilidad_pasos() -> void:
	_pasos.visible = GestorSesion.estado == GestorSesion.ESTADO_MENU and not en_repeticiones and not en_editor \
			and GestorSesion.intento_recuperable.is_empty() and not GestorSesion.practica_rapida_lista()
	# Pintando, el panel va a un lado y cada píxel cuenta: sin la barra con el nombre de la cabina.
	_barra_cabecera.visible = GestorSesion.estado != GestorSesion.ESTADO_PINTANDO
	_contenedor.add_theme_constant_override("margin_top", MARGEN_ARRIBA_SIN_CABECERA if not _barra_cabecera.visible else MARGEN_ARRIBA)
	boton_menu_principal.visible = GestorSesion.estado == GestorSesion.ESTADO_MENU and hay_portada()
	boton_editor.visible = GestorSesion.estado == GestorSesion.ESTADO_MENU and not en_editor \
			and GestorSesion.puede_editar_fichas()


func _poner(pantalla: Control) -> void:
	if pantalla_actual != null:
		_contenedor.remove_child(pantalla_actual)
		pantalla_actual.queue_free()
	pantalla_actual = pantalla
	_contenedor.add_child(pantalla)


func _crear_aviso_pausa() -> Control:
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", TemaIndustrial.caja(TemaIndustrial.AVISO, Color.TRANSPARENT, 0, 0, 24.0, 10.0))
	aviso_pausa = ComponentesUI.etiqueta("", "Subtitulo", true)
	aviso_pausa.add_theme_color_override("font_color", TemaIndustrial.SOBRE_ACENTO)
	aviso_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(aviso_pausa)
	caja.visible = false
	return caja


func _al_cambiar_pausa(en_pausa: bool, motivo: String) -> void:
	aviso_pausa.get_parent().visible = en_pausa
	aviso_pausa.text = "EN PAUSA · %s\nSigue sola cuando se arregle; la pistola no pinta hasta que sueltes el gatillo." % motivo if en_pausa else ""


func _crear_cabecera() -> Control:
	var barra := PanelContainer.new()
	_barra_cabecera = barra
	barra.theme_type_variation = "Barra"
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	barra.add_child(fila)
	boton_menu_principal = ComponentesUI.boton("Menú", "", 56.0)
	boton_menu_principal.custom_minimum_size.x = 150.0
	boton_menu_principal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boton_menu_principal.visible = false
	boton_menu_principal.pressed.connect(func() -> void: EventBus.menu_principal_pedido.emit())
	fila.add_child(boton_menu_principal)
	var marca := ColorRect.new()
	marca.color = TemaIndustrial.ACENTO
	marca.custom_minimum_size = Vector2(14.0, 44.0)
	marca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(marca)
	var titulos := VBoxContainer.new()
	titulos.add_theme_constant_override("separation", -4)
	var titulo := ComponentesUI.etiqueta("CABINA DE PINTURA", "Subtitulo")
	titulo.add_theme_font_override("font", TemaIndustrial.fuente_titulo())
	titulos.add_child(titulo)
	fila.add_child(titulos)
	fila.add_child(ComponentesUI.expansor())
	boton_editor = ComponentesUI.boton("Fichas", "", 56.0)
	boton_editor.custom_minimum_size.x = 150.0
	boton_editor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boton_editor.visible = false
	boton_editor.pressed.connect(func() -> void: mostrar_editor())
	fila.add_child(boton_editor)
	_pasos = HBoxContainer.new()
	_pasos.add_theme_constant_override("separation", 26)
	fila.add_child(_pasos)
	return barra


func _actualizar_pasos() -> void:
	for hijo in _pasos.get_children():
		hijo.queue_free()
	for k in NOMBRES_PASOS.size():
		var activo := k == paso
		var hecho := k < paso
		var caja := VBoxContainer.new()
		caja.add_theme_constant_override("separation", 4)
		var texto := ComponentesUI.etiqueta("%d  %s" % [k + 1, String(NOMBRES_PASOS[k]).to_upper()], "Rotulo")
		var color := TemaIndustrial.TEXTO if activo else (TemaIndustrial.TEXTO_SECUNDARIO if hecho else TemaIndustrial.TEXTO_APAGADO)
		texto.add_theme_color_override("font_color", color)
		caja.add_child(texto)
		var subrayado := ColorRect.new()
		subrayado.custom_minimum_size = Vector2(0.0, 4.0)
		subrayado.color = TemaIndustrial.ACENTO if activo else (TemaIndustrial.LINEA if not hecho else TemaIndustrial.TEXTO_APAGADO)
		caja.add_child(subrayado)
		_pasos.add_child(caja)
