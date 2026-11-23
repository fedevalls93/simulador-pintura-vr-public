extends PasoAsistente
## Paso «Nombre»: arriba, los nombres usados antes en orden alfabético (ListaJugadores de GestorSesion), en botones
## grandes; tocar uno lo elige. Debajo, «Nombre nuevo» abre el teclado en pantalla (TecladoVirtual; en el PC, el
## físico). Mantener pulsado un nombre (FichaAsistente.segundos_pulsacion_larga) pregunta qué borrar: «Solo de la
## lista», «Todos sus datos» (GestorSesion.borrar_jugador) o «Cancelar».
## Al pasar al siguiente con un nombre distinto del que había, se preselecciona lo que eligió la última vez.

const COLUMNAS := 3
const VISTA_LISTA := &"lista"
const VISTA_TECLADO := &"teclado"
const VISTA_BORRAR := &"borrar"

var vista: StringName = VISTA_LISTA
## Nombre -> botón de la lista.
var botones_nombre: Dictionary = {}
var boton_nuevo: Button = null
var campo: LineEdit = null
var boton_volver_lista: Button = null
## Pregunta de borrado: el nombre y sus tres botones.
var nombre_a_borrar: String = ""
var boton_borrar_lista: Button = null
var boton_borrar_todo: Button = null
var boton_cancelar: Button = null

var _cuerpo: VBoxContainer = null
var _grupo := ButtonGroup.new()
## Pulsación en curso sobre un nombre: cuál y cuánto tiempo lleva.
var _pulsado: String = ""
var _tiempo_pulsado_s: float = 0.0
## La pulsación ya se ha convertido en «¿borrar?»: al soltar no se elige el nombre.
var _largo_disparado: bool = false


func construir() -> void:
	_cuerpo = VBoxContainer.new()
	_cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cuerpo.add_theme_constant_override("separation", 14)
	add_child(_cuerpo)
	# Sin nombres guardados, directamente el teclado.
	mostrar(VISTA_LISTA if not nombres().is_empty() else VISTA_TECLADO)


func _process(delta: float) -> void:
	avanzar(delta)


## Los nombres de la lista, en orden alfabético.
func nombres() -> PackedStringArray:
	return GestorSesion.jugadores.listar() if GestorSesion.jugadores != null else PackedStringArray()


func listo() -> bool:
	return vista != VISTA_BORRAR and eleccion.nombre_listo()


func pista() -> String:
	return "" if vista == VISTA_BORRAR else texto("falta_nombre")


func mostrar(nueva: StringName) -> void:
	vista = nueva
	_pulsado = ""
	for hijo in _cuerpo.get_children():
		_cuerpo.remove_child(hijo)
		hijo.queue_free()
	botones_nombre.clear()
	boton_nuevo = null
	campo = null
	match vista:
		VISTA_LISTA:
			_construir_lista()
		VISTA_TECLADO:
			_construir_teclado()
		VISTA_BORRAR:
			_construir_borrar()
	avisar_cambio()


func _construir_lista() -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	fila.add_child(ComponentesUI.etiqueta(texto("nombres_usados"), "Rotulo"))
	var mantener := ComponentesUI.etiqueta(texto("pista_mantener"), "Secundario")
	mantener.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mantener.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila.add_child(mantener)
	_cuerpo.add_child(fila)
	var lista := ListaCompleta.new()
	lista.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rejilla := ComponentesUI.rejilla(COLUMNAS, 10)
	lista.add_child(rejilla)
	_cuerpo.add_child(lista)
	var todos := nombres()
	if todos.is_empty():
		rejilla.add_child(ComponentesUI.etiqueta(texto("sin_nombres"), "Secundario", true))
	for nombre in todos:
		var b := ComponentesUI.boton(nombre, "Opcion", TemaIndustrial.ALTO_MIN_BOTON)
		b.text = nombre
		b.toggle_mode = true
		b.button_group = _grupo
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", TemaIndustrial.TAM_CUERPO)
		b.button_down.connect(_al_apretar.bind(nombre))
		b.button_up.connect(_al_soltar)
		b.pressed.connect(_al_pulsar_nombre.bind(nombre))
		b.set_pressed_no_signal(ListaJugadores.clave(nombre) == ListaJugadores.clave(eleccion.nombre))
		botones_nombre[nombre] = b
		rejilla.add_child(b)
	boton_nuevo = ComponentesUI.boton(texto("nombre_nuevo"), "", TemaIndustrial.ALTO_MIN_BOTON)
	boton_nuevo.name = "NombreNuevo"
	boton_nuevo.pressed.connect(mostrar.bind(VISTA_TECLADO))
	_cuerpo.add_child(boton_nuevo)


func _construir_teclado() -> void:
	campo = ComponentesUI.campo_texto(texto("campo_nombre"))
	campo.max_length = GestorSesion.LONGITUD_MAXIMA_NOMBRE
	campo.custom_minimum_size = Vector2(0.0, 74.0)
	# Si el nombre elegido no está en la lista, se sigue escribiendo; si está, se empieza de cero.
	campo.text = eleccion.nombre if not _en_lista(eleccion.nombre) else ""
	campo.text_changed.connect(_al_escribir)
	campo.text_submitted.connect(func(_t: String) -> void: asistente.aceptar())
	campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	fila.add_child(campo)
	# Junto al campo (no debajo): así el teclado entero cabe sin desplazar.
	if not nombres().is_empty():
		boton_volver_lista = ComponentesUI.boton(texto("volver_a_la_lista"), "", 74.0)
		boton_volver_lista.name = "VolverLista"
		boton_volver_lista.pressed.connect(mostrar.bind(VISTA_LISTA))
		fila.add_child(boton_volver_lista)
	_cuerpo.add_child(fila)
	var teclado := TecladoVirtual.new(campo)
	teclado.texto_cambiado.connect(_al_escribir)
	_cuerpo.add_child(teclado)
	_al_escribir(campo.text)
	if campo.is_inside_tree():
		campo.grab_focus()
	else:
		campo.ready.connect(campo.grab_focus, CONNECT_ONE_SHOT)


func _construir_borrar() -> void:
	var pregunta := ComponentesUI.etiqueta(texto("borrar_pregunta") % nombre_a_borrar, "Subtitulo", true)
	_cuerpo.add_child(pregunta)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	boton_borrar_lista = ComponentesUI.opcion(texto("borrar_lista"), texto("borrar_lista_detalle"))
	boton_borrar_lista.name = "BorrarLista"
	boton_borrar_lista.toggle_mode = false
	boton_borrar_lista.pressed.connect(borrar.bind(false))
	fila.add_child(boton_borrar_lista)
	boton_borrar_todo = ComponentesUI.opcion(texto("borrar_todo"), texto("borrar_todo_detalle"))
	boton_borrar_todo.name = "BorrarTodo"
	boton_borrar_todo.toggle_mode = false
	(boton_borrar_todo.find_child("Titulo", true, false) as Label).add_theme_color_override("font_color", TemaIndustrial.MAL)
	boton_borrar_todo.pressed.connect(borrar.bind(true))
	fila.add_child(boton_borrar_todo)
	boton_cancelar = ComponentesUI.opcion(texto("cancelar"), "")
	boton_cancelar.name = "Cancelar"
	boton_cancelar.toggle_mode = false
	boton_cancelar.pressed.connect(mostrar.bind(VISTA_LISTA))
	fila.add_child(boton_cancelar)
	for b in [boton_borrar_lista, boton_borrar_todo, boton_cancelar]:
		(b as Button).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_cuerpo.add_child(fila)


# --- Pulsación larga ----------------------------------------------------------------------

func _al_apretar(nombre: String) -> void:
	_pulsado = nombre
	_tiempo_pulsado_s = 0.0
	_largo_disparado = false


func _al_soltar() -> void:
	_pulsado = ""


## Cuenta el tiempo de la pulsación; al llegar a la de data/asistente/, pregunta qué borrar.
func avanzar(delta: float) -> void:
	if _pulsado.is_empty() or vista != VISTA_LISTA:
		return
	_tiempo_pulsado_s += delta
	if _tiempo_pulsado_s >= ficha.segundos_pulsacion_larga:
		_largo_disparado = true
		preguntar_borrar(_pulsado)


## Abre la pregunta de borrado de ese nombre (lo hace la pulsación larga).
func preguntar_borrar(nombre: String) -> void:
	nombre_a_borrar = nombre
	mostrar(VISTA_BORRAR)


## Borra el nombre de la pregunta: solo de la lista o con todos sus datos. Vuelve a la lista.
func borrar(todos_los_datos: bool) -> void:
	if nombre_a_borrar.is_empty():
		return
	GestorSesion.borrar_jugador(nombre_a_borrar, todos_los_datos)
	if ListaJugadores.clave(eleccion.nombre) == ListaJugadores.clave(nombre_a_borrar):
		eleccion.elegir_nombre("")
	nombre_a_borrar = ""
	mostrar(VISTA_LISTA if not nombres().is_empty() else VISTA_TECLADO)


func _al_pulsar_nombre(nombre: String) -> void:
	if _largo_disparado:
		_largo_disparado = false
		return
	elegir(nombre)


## Elige un nombre de la lista.
func elegir(nombre: String) -> void:
	eleccion.elegir_nombre(nombre)
	for clave: String in botones_nombre:
		(botones_nombre[clave] as Button).set_pressed_no_signal(clave == nombre)
	avisar_cambio()


func _al_escribir(texto_campo: String) -> void:
	eleccion.elegir_nombre(texto_campo)
	avisar_cambio()


func _en_lista(nombre: String) -> bool:
	return GestorSesion.jugadores != null and not nombre.is_empty() and GestorSesion.jugadores.contiene(nombre)


## Con otro alumno, lo que eligió la última vez (o lo de partida si es nuevo).
func confirmar() -> void:
	if ListaJugadores.clave(eleccion.nombre) != ListaJugadores.clave(eleccion.nombre_preparado):
		var recuerdo := GestorSesion.jugadores.recuerdo(eleccion.nombre) if GestorSesion.jugadores != null else {}
		eleccion.preparar_para(eleccion.nombre, recuerdo)
