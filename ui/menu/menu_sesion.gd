class_name MenuSesion
extends Control
## Interfaz 2D del panel principal: cabecera fija y la pantalla de cada fase.
##
## Se dibuja dentro de un PanelMenu3D (VR y escritorio). Sigue al autoload
## GestorSesion: en el menú enseña el ASISTENTE DE LA PRÁCTICA (ui/asistente/, pasos de
## data/asistente/practica.tres: nombre → dificultad → pieza → pintura → producto → equipo → preparación → resumen);
## al pulsar «Empezar», «Antes de pintar» (PantallaEquipo), como antes. Con práctica rápida, el MISMO asistente con
## data/asistente/practica_rapida.tres (nombre → preparación → resumen, la misma práctica que el anterior): con la
## pintura «ya preparada» pinta ya y, con la mesa, pasa por «Antes de pintar». Si hay un intento interrumpido, la
## pantalla para recuperarlo; después cuenta atrás, pintando, evaluando,
## resultados y, al recuperar un intento, recuperando. Con un sistema de pintado, entre capa
## y capa, «Dejar secar» y la elección de capa (PantallaEntreCapas), y al
## final los resultados del sistema (PantallaResultadosSistema).
##
## Las pantallas que son menús (todas menos cuenta atrás, pintando, evaluando y
## recuperando) son un MarcoMenu (ui/comun/marco_menu.gd): Atrás, Aceptar y contenido que
## se desplaza. marco_activo() da el de la pantalla actual (null si no es un menú).

## Ids de los pasos del asistente (data/asistente/practica.tres).
const PASO_ALUMNO := "nombre"
const PASO_DIFICULTAD := "dificultad"
const PASO_PIEZA := "pieza"
const PASO_PINTURA := "pintura"
const PASO_PRODUCTO := "producto"
const PASO_EQUIPO := "equipo"
const PASO_PREPARACION := "preparacion"
const PASO_RESUMEN := "resumen"
## Fichas del asistente de la práctica y de la práctica rápida (data/asistente/).
const ASISTENTE_PRACTICA := "practica"
const ASISTENTE_PRACTICA_RAPIDA := "practica_rapida"
## Aire de arriba del contenido (px de la maqueta): con la barra de la cabina encima basta poco;
## sin ella (pintando) es el 5 % del lado menor del panel (data/legibilidad/).
const MARGEN_ARRIBA := 20
const MARGEN_ARRIBA_SIN_CABECERA := 44

## El paso del asistente que se ve (o al que se vuelve).
var paso: String = PASO_ALUMNO
var pantalla_actual: Control = null
## La pistola (gun/), puesta por core/principal: el asistente (paso «Equipo») y la preparación del equipo la
## ajustan por su interfaz pública (los mismos valores que el menú de mano). null = sin pistola.
var pistola: Object = null
## Se está viendo «Antes de pintar» (PantallaEquipo): tras «Empezar» del asistente (si el intento pide la rutina)
## o con el botón «Equipo» de la práctica rápida.
var en_antes_de_pintar: bool = false
## Asistente de la práctica: su ficha, lo que va eligiendo el alumno y la pantalla (si se ve).
var ficha_asistente: FichaAsistente = null
var eleccion: EleccionPractica = null
var asistente: AsistentePasos = null
## Lo elegido ya se ha pasado a GestorSesion («Empezar»): con el siguiente alumno se empieza una elección nueva.
var _eleccion_aplicada: bool = false
## Práctica rápida: su ficha, lo que elige el alumno (nombre y preparación), el paso que se ve y si ya se ha aplicado.
var ficha_rapida: FichaAsistente = null
var eleccion_rapida: EleccionPractica = null
var paso_rapida: String = PASO_ALUMNO
var _eleccion_rapida_aplicada: bool = false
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
	GestorSesion.configuracion_cambiada.connect(_actualizar_cabecera)
	_al_cambiar_pausa(GestorSesion.en_pausa(), GestorSesion.motivo_pausa())
	ficha_asistente = FichaAsistente.cargar(ASISTENTE_PRACTICA)
	for error in ficha_asistente.validar(RegistroPasosAsistente.ids()):
		push_error("MenuSesion: data/asistente/%s.tres incorrecto: %s" % [ASISTENTE_PRACTICA, error])
	ficha_rapida = FichaAsistente.cargar(ASISTENTE_PRACTICA_RAPIDA)
	for error in ficha_rapida.validar(RegistroPasosAsistente.ids()):
		push_error("MenuSesion: data/asistente/%s.tres incorrecto: %s" % [ASISTENTE_PRACTICA_RAPIDA, error])
	# Al entrar en la práctica se recorren los pasos desde el primero (con lo recordado ya elegido).
	paso = PASO_ALUMNO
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


## Va a un paso del asistente (id de data/asistente/). Si falta algo de un paso anterior, al primero que falte.
func ir_a_paso(nuevo_paso: String) -> void:
	paso = nuevo_paso
	en_antes_de_pintar = false
	if GestorSesion.estado == GestorSesion.ESTADO_MENU:
		_al_cambiar_estado(GestorSesion.estado)


## «Antes de pintar»: tras «Empezar» del asistente o, con práctica rápida, con el botón «Equipo» (Atrás vuelve al
## resumen o al nombre).
func mostrar_equipo() -> void:
	if GestorSesion.estado != GestorSesion.ESTADO_MENU:
		return
	en_antes_de_pintar = true
	_mostrar_menu()


func salir_de_equipo() -> void:
	en_antes_de_pintar = false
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
		en_antes_de_pintar = false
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
				paso_rapida = PASO_ALUMNO
				en_antes_de_pintar = false
				# Otro alumno (Siguiente alumno): una elección nueva, con lo suyo cuando diga su nombre.
				if _eleccion_aplicada:
					eleccion = null
					_eleccion_aplicada = false
				if _eleccion_rapida_aplicada:
					eleccion_rapida = null
					_eleccion_rapida_aplicada = false
			elif GestorSesion.repitiendo_con_rutina:
				# «Repetir» con la rutina pedida: otro intento pide otra mezcla, en «Antes de pintar».
				paso = PASO_RESUMEN
				en_antes_de_pintar = true
			_mostrar_menu()
	_actualizar_cabecera()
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
		# Desde la opción Tutorial de la portada: el nombre y al tutorial (su propia pantalla, como siempre).
		_poner(PantallaAlumno.new(self))
	elif GestorSesion.practica_rapida_lista():
		if en_antes_de_pintar:
			_poner(PantallaEquipo.new(self))
		else:
			_mostrar_asistente_rapido()
	elif en_antes_de_pintar:
		_poner(PantallaEquipo.new(self))
	else:
		_mostrar_asistente()
	_actualizar_cabecera()


## El asistente de la práctica en el paso `paso` (o en el primero que falte por completar antes de él).
func _mostrar_asistente() -> void:
	_preparar_eleccion()
	var k := maxi(ficha_asistente.indice(paso), 0)
	var pendiente := AsistentePasos.primero_sin_completar(ficha_asistente, eleccion)
	if pendiente >= 0:
		k = mini(k, pendiente)
	asistente = AsistentePasos.new(ficha_asistente, eleccion, {"pistola": pistola}, k)
	asistente.paso_cambiado.connect(func(id: String) -> void: paso = id)
	asistente.terminado.connect(empezar_practica)
	asistente.salida_pedida.connect(salir_del_asistente)
	paso = asistente.id_actual()
	_poner(asistente)


## Una elección para el asistente si no la hay; si ya hay alumno (volver de resultados, de la práctica rápida o del
## tutorial), con su nombre y lo que eligió la última vez.
func _preparar_eleccion() -> void:
	if eleccion == null:
		eleccion = EleccionPractica.para_practica(ficha_asistente, GestorSesion)
	# Un alumno puesto desde fuera del asistente (práctica rápida, tutorial): su nombre y lo suyo.
	if not GestorSesion.alumno.is_empty() and not _eleccion_aplicada \
			and ListaJugadores.clave(GestorSesion.alumno) != ListaJugadores.clave(eleccion.nombre_preparado):
		var recuerdo := GestorSesion.jugadores.recuerdo(GestorSesion.alumno) if GestorSesion.jugadores != null else {}
		eleccion.preparar_para(GestorSesion.alumno, recuerdo)


## «Empezar» del resumen: lo elegido pasa a GestorSesion y a la pistola, se recuerda para la próxima vez y se entra
## al flujo de juego de siempre, que sigue en «Antes de pintar» (la rutina con la mesa, el abanico, la mano…) y su
## «Empezar». La mezcla y la mesa no cambian en esta pantalla (docs/menus.md).
func empezar_practica() -> bool:
	if eleccion == null or not eleccion.aplicar(GestorSesion):
		push_warning("MenuSesion: no se puede empezar: %s" % ", ".join(GestorSesion.requisitos_pendientes()))
		return false
	eleccion.aplicar_a_pistola(pistola)
	if GestorSesion.jugadores != null:
		GestorSesion.jugadores.recordar(eleccion.nombre, eleccion.a_diccionario())
	_eleccion_aplicada = true
	mostrar_equipo()
	return true


## La práctica rápida: el mismo asistente con data/asistente/practica_rapida.tres (nombre → preparación → resumen). Si el profesor ya ha
## escrito el nombre en su ventana, sale puesto.
func _mostrar_asistente_rapido() -> void:
	if eleccion_rapida == null:
		eleccion_rapida = EleccionPractica.para_practica(ficha_rapida, GestorSesion)
	if not GestorSesion.alumno.is_empty() and not _eleccion_rapida_aplicada \
			and ListaJugadores.clave(GestorSesion.alumno) != ListaJugadores.clave(eleccion_rapida.nombre_preparado):
		var recuerdo := GestorSesion.jugadores.recuerdo(GestorSesion.alumno) if GestorSesion.jugadores != null else {}
		eleccion_rapida.preparar_para(GestorSesion.alumno, recuerdo)
	var k := maxi(ficha_rapida.indice(paso_rapida), 0)
	var pendiente := AsistentePasos.primero_sin_completar(ficha_rapida, eleccion_rapida)
	if pendiente >= 0:
		k = mini(k, pendiente)
	asistente = AsistentePasos.new(ficha_rapida, eleccion_rapida, {"pistola": pistola,
			"extra_resumen": func() -> Control: return ResumenPracticaRapida.new(self, ficha_rapida, eleccion_rapida)}, k)
	asistente.paso_cambiado.connect(func(id: String) -> void: paso_rapida = id)
	asistente.terminado.connect(empezar_practica_rapida)
	asistente.salida_pedida.connect(salir_del_asistente)
	paso_rapida = asistente.id_actual()
	_poner(asistente)


## «Empezar» de la práctica rápida: el nombre y la preparación pasan a GestorSesion (lo demás es la práctica del anterior) y la
## preparación se recuerda para la próxima vez. «Ya preparada»: a pintar ya. «Mezclar en la mesa»: a «Antes de pintar», con la mesa.
func empezar_practica_rapida() -> bool:
	if eleccion_rapida == null or not eleccion_rapida.nombre_listo() or not GestorSesion.establecer_alumno(eleccion_rapida.nombre) \
			or not eleccion_rapida.aplicar_preparacion(GestorSesion):
		return false
	if GestorSesion.jugadores != null:
		var recuerdo := GestorSesion.jugadores.recuerdo(eleccion_rapida.nombre)
		recuerdo["preparacion"] = eleccion_rapida.preparacion
		GestorSesion.jugadores.recordar(eleccion_rapida.nombre, recuerdo)
	_eleccion_rapida_aplicada = true
	if GestorSesion.mesa_pedida():
		mostrar_equipo()
		return true
	return GestorSesion.iniciar_sesion()


## «Sí, salir» del asistente: se olvida lo elegido y se vuelve a la portada.
func salir_del_asistente() -> void:
	eleccion = null
	_eleccion_aplicada = false
	paso = PASO_ALUMNO
	eleccion_rapida = null
	_eleccion_rapida_aplicada = false
	paso_rapida = PASO_ALUMNO
	if hay_portada():
		EventBus.menu_principal_pedido.emit()
	else:
		_mostrar_menu()


## Botones de la cabecera según la pantalla.
func _actualizar_cabecera() -> void:
	# Pintando, el panel va a un lado y cada píxel cuenta: sin la barra con el nombre de la cabina.
	_barra_cabecera.visible = GestorSesion.estado != GestorSesion.ESTADO_PINTANDO
	_contenedor.add_theme_constant_override("margin_top", MARGEN_ARRIBA_SIN_CABECERA if not _barra_cabecera.visible else MARGEN_ARRIBA)
	# El asistente lleva su propio «Menú principal» (con confirmación).
	boton_menu_principal.visible = GestorSesion.estado == GestorSesion.ESTADO_MENU and hay_portada() \
			and not (pantalla_actual is AsistentePasos)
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
	return barra

