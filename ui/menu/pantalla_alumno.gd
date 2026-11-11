class_name PantallaAlumno
extends MarcoMenu
## Paso 1: nombre del alumno (teclado en pantalla o teclado físico) o uno reciente.
## Atrás: a la portada (si se ha entrado desde ella). Aceptar: Siguiente (o, desde la
## opción Tutorial de la portada, Empezar tutorial). Si se ha escrito un nombre y no se
## ha aceptado, Atrás lo avisa antes de salir.

const MAX_RECIENTES := 6

var campo: LineEdit = null
var boton_siguiente: Button = null
## Entra en el tutorial para principiantes (solo se ve si la escena lo tiene).
var boton_tutorial: Button = null
var _menu: MenuSesion = null


func _init(menu: MenuSesion) -> void:
	super("¿Quién va a pintar?")
	_menu = menu

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 28)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(cuerpo)

	var izquierda := VBoxContainer.new()
	izquierda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izquierda.size_flags_stretch_ratio = 2.2
	izquierda.add_theme_constant_override("separation", 16)
	campo = ComponentesUI.campo_texto("Nombre y apellidos")
	campo.max_length = GestorSesion.LONGITUD_MAXIMA_NOMBRE
	campo.text = GestorSesion.alumno
	campo.custom_minimum_size = Vector2(0.0, 74.0)
	campo.text_changed.connect(_al_cambiar_texto)
	campo.text_submitted.connect(func(_t: String) -> void: _siguiente())
	izquierda.add_child(campo)
	var teclado := TecladoVirtual.new(campo)
	teclado.texto_cambiado.connect(_al_cambiar_texto)
	izquierda.add_child(teclado)
	cuerpo.add_child(izquierda)

	var recientes := VBoxContainer.new()
	recientes.add_theme_constant_override("separation", 10)
	recientes.add_child(ComponentesUI.etiqueta("RECIENTES", "Rotulo"))
	var nombres := GestorSesion.alumnos_recientes(MAX_RECIENTES)
	if nombres.is_empty():
		recientes.add_child(ComponentesUI.etiqueta("Todavía no hay intentos guardados.", "Secundario", true))
	for nombre in nombres:
		var b := ComponentesUI.boton(nombre, "", 62.0)
		b.text = nombre
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.add_theme_font_override("font", TemaIndustrial.fuente_seminegrita())
		b.add_theme_font_size_override("font_size", TemaIndustrial.TAM_CUERPO)
		b.pressed.connect(_elegir_reciente.bind(nombre))
		recientes.add_child(b)
	var derecha := VBoxContainer.new()
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	derecha.add_theme_constant_override("separation", 16)
	var tarjeta := ComponentesUI.tarjeta(recientes)
	tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	derecha.add_child(tarjeta)
	cuerpo.add_child(derecha)

	boton_tutorial = ComponentesUI.boton("Tutorial", "", MarcoMenu.ALTO_PIE)
	boton_tutorial.custom_minimum_size.x = 220.0
	boton_tutorial.pressed.connect(func() -> void: _menu.abrir_tutorial(campo.text))
	pie_centro.add_child(boton_tutorial)
	poner_atras(_atras, "Portada", MenuSesion.hay_portada())
	poner_aceptar(_siguiente, "Siguiente")
	boton_siguiente = boton_aceptar
	vigilar_cambios(_nombre_sin_aceptar)
	_al_cambiar_texto(campo.text)


func _ready() -> void:
	super()
	boton_tutorial.visible = _menu.tutorial_disponible() and not _menu.destino_tutorial
	if _menu.destino_tutorial:
		# Se ha venido desde la opción Tutorial de la portada: el botón principal entra en él.
		boton_siguiente.text = "EMPEZAR TUTORIAL"
	campo.grab_focus()


func _al_cambiar_texto(texto: String) -> void:
	boton_siguiente.disabled = texto.strip_edges().is_empty()
	boton_tutorial.disabled = boton_siguiente.disabled


func _elegir_reciente(nombre: String) -> void:
	campo.text = nombre
	_siguiente()


## Se ha escrito un nombre distinto del aceptado.
func _nombre_sin_aceptar() -> bool:
	var escrito := campo.text.strip_edges()
	return not escrito.is_empty() and escrito != GestorSesion.alumno


func _atras() -> void:
	_menu.salir_a_portada()


func _siguiente() -> void:
	if _menu.destino_tutorial:
		_menu.abrir_tutorial(campo.text)
		return
	if GestorSesion.establecer_alumno(campo.text):
		_menu.ir_a_paso(MenuSesion.PASO_PIEZA)
