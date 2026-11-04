class_name PantallaAlumno
extends VBoxContainer
## Paso 1: nombre del alumno (teclado en pantalla o teclado físico) o uno reciente.

const MAX_RECIENTES := 6

var campo: LineEdit = null
var boton_siguiente: Button = null
var _menu: MenuSesion = null


func _init(menu: MenuSesion) -> void:
	_menu = menu
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(ComponentesUI.etiqueta("¿Quién va a pintar?", "Titulo"))

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 28)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cuerpo)

	var izquierda := VBoxContainer.new()
	izquierda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izquierda.size_flags_stretch_ratio = 2.2
	izquierda.add_theme_constant_override("separation", 16)
	campo = LineEdit.new()
	campo.placeholder_text = "Nombre y apellidos"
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
	boton_siguiente = ComponentesUI.boton("Siguiente", "BotonPrimario", 86.0)
	boton_siguiente.pressed.connect(_siguiente)
	derecha.add_child(boton_siguiente)
	cuerpo.add_child(derecha)
	_al_cambiar_texto(campo.text)


func _ready() -> void:
	campo.grab_focus()


func _al_cambiar_texto(texto: String) -> void:
	boton_siguiente.disabled = texto.strip_edges().is_empty()


func _elegir_reciente(nombre: String) -> void:
	campo.text = nombre
	_siguiente()


func _siguiente() -> void:
	if GestorSesion.establecer_alumno(campo.text):
		_menu.ir_a_paso(MenuSesion.PASO_PIEZA)
