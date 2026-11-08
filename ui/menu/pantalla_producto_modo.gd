class_name PantallaProductoModo
extends VBoxContainer
## Paso 3: producto (de los permitidos por la pieza), modo (aprendizaje / examen) y
## nivel de dificultad (data/dificultad/: las tolerancias con que se evalúa).
## "Siguiente" lleva a la preparación del equipo (PantallaEquipo).

var boton_siguiente: Button = null
var botones_producto: Dictionary = {}
var botones_modo: Dictionary = {}
## Id del nivel (data/dificultad/) -> botón.
var botones_dificultad: Dictionary = {}
var _menu: MenuSesion = null
var _aviso: Label = null
var _grupo_producto := ButtonGroup.new()
var _grupo_modo := ButtonGroup.new()
var _grupo_dificultad := ButtonGroup.new()


func _init(menu: MenuSesion) -> void:
	_menu = menu
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(ComponentesUI.etiqueta("¿Qué y cómo se pinta?", "Titulo"))

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 28)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cuerpo)

	var productos := VBoxContainer.new()
	productos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	productos.add_theme_constant_override("separation", 12)
	productos.add_child(ComponentesUI.etiqueta("PRODUCTO", "Rotulo"))
	var pieza := GestorSesion.pieza
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		if pieza != null and not pieza.admite_producto(id):
			continue
		var producto := Fichas.producto(id)
		if producto == null:
			continue
		var b := ComponentesUI.opcion(producto.nombre, _detalle_producto(pieza, producto), _grupo_producto)
		b.pressed.connect(_elegir_producto.bind(id))
		botones_producto[id] = b
		productos.add_child(b)
	cuerpo.add_child(productos)

	var modos := VBoxContainer.new()
	modos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modos.add_theme_constant_override("separation", 12)
	modos.add_child(ComponentesUI.etiqueta("MODO", "Rotulo"))
	var aprendizaje := ComponentesUI.opcion("Aprendizaje",
		"Con ayudas: zonas críticas marcadas en la pieza y distancia, velocidad y ángulo en directo.", _grupo_modo)
	var examen := ComponentesUI.opcion("Examen",
		"Sin ayudas visuales. El resultado queda en el historial del profesor.", _grupo_modo)
	botones_modo[GestorSesion.MODO_APRENDIZAJE] = aprendizaje
	botones_modo[GestorSesion.MODO_EXAMEN] = examen
	aprendizaje.pressed.connect(_elegir_modo.bind(GestorSesion.MODO_APRENDIZAJE))
	examen.pressed.connect(_elegir_modo.bind(GestorSesion.MODO_EXAMEN))
	modos.add_child(aprendizaje)
	modos.add_child(examen)
	cuerpo.add_child(modos)

	var niveles := VBoxContainer.new()
	niveles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	niveles.add_theme_constant_override("separation", 8)
	niveles.add_child(ComponentesUI.etiqueta("DIFICULTAD", "Rotulo"))
	for perfil in Fichas.dificultades():
		var b := ComponentesUI.opcion(perfil.nombre, perfil.descripcion, _grupo_dificultad)
		b.pressed.connect(_elegir_dificultad.bind(perfil.id))
		botones_dificultad[perfil.id] = b
		niveles.add_child(b)
	cuerpo.add_child(niveles)

	var pie := HBoxContainer.new()
	var atras := ComponentesUI.boton("Atrás")
	atras.custom_minimum_size.x = 200.0
	atras.pressed.connect(_menu.ir_a_paso.bind(MenuSesion.PASO_PIEZA))
	pie.add_child(atras)
	_aviso = ComponentesUI.etiqueta("", "Secundario", true)
	_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pie.add_child(_aviso)
	boton_siguiente = ComponentesUI.boton("Siguiente: equipo", "BotonPrimario", 86.0)
	boton_siguiente.custom_minimum_size.x = 340.0
	boton_siguiente.pressed.connect(_menu.ir_a_paso.bind(MenuSesion.PASO_EQUIPO))
	pie.add_child(boton_siguiente)
	add_child(pie)

	if GestorSesion.producto != null and botones_producto.has(GestorSesion.producto.id):
		(botones_producto[GestorSesion.producto.id] as Button).button_pressed = true
	if botones_modo.has(GestorSesion.modo):
		(botones_modo[GestorSesion.modo] as Button).button_pressed = true
	if botones_dificultad.has(GestorSesion.dificultad):
		(botones_dificultad[GestorSesion.dificultad] as Button).button_pressed = true
	_actualizar()


func _elegir_producto(id: String) -> void:
	GestorSesion.seleccionar_producto(id)
	_actualizar()


func _elegir_modo(modo: StringName) -> void:
	GestorSesion.establecer_modo(modo)
	_actualizar()


func _elegir_dificultad(id: String) -> void:
	GestorSesion.establecer_dificultad(id)
	_actualizar()


func _actualizar() -> void:
	var pendientes := GestorSesion.requisitos_pendientes()
	boton_siguiente.disabled = not pendientes.is_empty()
	if pendientes.is_empty():
		_aviso.text = "%s · %s" % [GestorSesion.alumno, GestorSesion.pieza.nombre]
		_aviso.add_theme_color_override("font_color", TemaIndustrial.TEXTO_SECUNDARIO)
	else:
		_aviso.text = " ".join(pendientes)
		_aviso.add_theme_color_override("font_color", TemaIndustrial.AVISO)


static func _detalle_producto(pieza: FichaPieza, producto: FichaProducto) -> String:
	if pieza == null:
		return FormatoUI.micras(producto.espesor_seco_objetivo_um)
	var texto := "Espesor seco %s (%s)" % [FormatoUI.micras(pieza.objetivo_seco_um(producto)),
		FormatoUI.rango(pieza.minimo_seco_um(producto), pieza.maximo_seco_um(producto), 0, "µm")]
	if producto.id == pieza.producto_id:
		texto += " · recomendado"
	return texto
