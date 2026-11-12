class_name PantallaProductoModo
extends MarcoMenu
## Paso 3: producto (de los permitidos por la pieza) o sistema de pintado (varias capas,
## data/sistemas/), modo (aprendizaje / examen) y nivel de dificultad (data/dificultad/: las
## tolerancias con que se evalúa). Arriba de la primera columna se elige «Producto suelto» o
## «Sistema de capas»; la lista de debajo cambia.
## Atrás: a la pieza. Aceptar ("Siguiente: equipo"): a la preparación del equipo (PantallaEquipo).

var boton_siguiente: Button = null
var botones_producto: Dictionary = {}
## Id del sistema (data/sistemas/) -> botón.
var botones_sistema: Dictionary = {}
## «Producto suelto» y «Sistema de capas».
var boton_ver_productos: Button = null
var boton_ver_sistemas: Button = null
var botones_modo: Dictionary = {}
## Id del nivel (data/dificultad/) -> botón.
var botones_dificultad: Dictionary = {}
var _menu: MenuSesion = null
var _aviso: Label = null
var _grupo_producto := ButtonGroup.new()
var _grupo_modo := ButtonGroup.new()
var _grupo_dificultad := ButtonGroup.new()
var _grupo_tipo := ButtonGroup.new()
var _lista_productos: GridContainer = null
var _lista_sistemas: GridContainer = null


func _init(menu: MenuSesion) -> void:
	super("¿Qué y cómo se pinta?")
	_menu = menu

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 28)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(cuerpo)

	var productos := VBoxContainer.new()
	productos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	productos.size_flags_stretch_ratio = 1.5
	productos.add_theme_constant_override("separation", 12)
	var tipo := HBoxContainer.new()
	tipo.add_theme_constant_override("separation", 8)
	boton_ver_productos = _boton_tipo("Producto suelto")
	boton_ver_sistemas = _boton_tipo("Sistema de capas")
	boton_ver_productos.pressed.connect(_ver_productos)
	boton_ver_sistemas.pressed.connect(_ver_sistemas)
	tipo.add_child(boton_ver_productos)
	tipo.add_child(boton_ver_sistemas)
	productos.add_child(tipo)
	# Productos y sistemas en dos columnas: todos a la vez, sin desplazar.
	_lista_productos = ComponentesUI.rejilla(2)
	productos.add_child(_lista_productos)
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
		_lista_productos.add_child(b)
	_lista_sistemas = ComponentesUI.rejilla(2)
	productos.add_child(_lista_sistemas)
	for sistema in Fichas.sistemas():
		var b := ComponentesUI.opcion(sistema.nombre, _detalle_sistema(sistema), _grupo_producto)
		b.pressed.connect(_elegir_sistema.bind(sistema.id))
		botones_sistema[sistema.id] = b
		_lista_sistemas.add_child(b)
	cuerpo.add_child(productos)

	var modos := VBoxContainer.new()
	modos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modos.size_flags_stretch_ratio = 1.0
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
	niveles.size_flags_stretch_ratio = 1.25
	niveles.add_theme_constant_override("separation", 8)
	niveles.add_child(ComponentesUI.etiqueta("DIFICULTAD", "Rotulo"))
	for perfil in Fichas.dificultades():
		var b := ComponentesUI.opcion(perfil.nombre, perfil.descripcion, _grupo_dificultad)
		b.pressed.connect(_elegir_dificultad.bind(perfil.id))
		botones_dificultad[perfil.id] = b
		niveles.add_child(b)
	cuerpo.add_child(niveles)

	_aviso = ComponentesUI.etiqueta("", "Secundario", true)
	_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pie_centro.add_child(_aviso)
	poner_atras(_menu.ir_a_paso.bind(MenuSesion.PASO_PIEZA))
	poner_aceptar(_menu.ir_a_paso.bind(MenuSesion.PASO_EQUIPO), "Siguiente: equipo")
	boton_siguiente = boton_aceptar
	boton_siguiente.custom_minimum_size.x = 320.0

	if GestorSesion.sistema != null and botones_sistema.has(GestorSesion.sistema.id):
		(botones_sistema[GestorSesion.sistema.id] as Button).button_pressed = true
	elif GestorSesion.producto != null and botones_producto.has(GestorSesion.producto.id):
		(botones_producto[GestorSesion.producto.id] as Button).button_pressed = true
	_mostrar_lista(GestorSesion.sistema != null)
	if botones_modo.has(GestorSesion.modo):
		(botones_modo[GestorSesion.modo] as Button).button_pressed = true
	if botones_dificultad.has(GestorSesion.dificultad):
		(botones_dificultad[GestorSesion.dificultad] as Button).button_pressed = true
	_actualizar()


func _elegir_producto(id: String) -> void:
	GestorSesion.seleccionar_producto(id)
	_actualizar()


func _elegir_sistema(id: String) -> void:
	GestorSesion.seleccionar_sistema(id)
	_actualizar()


func _ver_productos() -> void:
	if GestorSesion.sistema != null:
		GestorSesion.quitar_sistema()
		if GestorSesion.producto != null and botones_producto.has(GestorSesion.producto.id):
			(botones_producto[GestorSesion.producto.id] as Button).button_pressed = true
	_mostrar_lista(false)
	_actualizar()


func _ver_sistemas() -> void:
	_mostrar_lista(true)
	_actualizar()


func _mostrar_lista(sistemas: bool) -> void:
	_lista_productos.visible = not sistemas
	_lista_sistemas.visible = sistemas
	boton_ver_productos.set_pressed_no_signal(not sistemas)
	boton_ver_sistemas.set_pressed_no_signal(sistemas)


func _boton_tipo(texto: String) -> Button:
	var b := ComponentesUI.boton(texto, "", 56.0)
	b.toggle_mode = true
	b.button_group = _grupo_tipo
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _elegir_modo(modo: StringName) -> void:
	GestorSesion.establecer_modo(modo)
	_actualizar()


func _elegir_dificultad(id: String) -> void:
	GestorSesion.establecer_dificultad(id)
	_actualizar()


func _actualizar() -> void:
	var pendientes := GestorSesion.requisitos_pendientes()
	if _lista_sistemas.visible and GestorSesion.sistema == null:
		pendientes.append("Elige un sistema de pintado (o vuelve a «Producto suelto»).")
	boton_siguiente.disabled = not pendientes.is_empty()
	if pendientes.is_empty():
		_aviso.text = "%s · %s" % [GestorSesion.alumno, GestorSesion.pieza.nombre]
		_aviso.add_theme_color_override("font_color", TemaIndustrial.TEXTO_SECUNDARIO)
	else:
		_aviso.text = " ".join(pendientes)
		_aviso.add_theme_color_override("font_color", TemaIndustrial.AVISO)


## «3 capas: Imprimación epoxi 2K → Esmalte monocapa 2K · 80 µm en total».
static func _detalle_sistema(sistema: SistemaPintado) -> String:
	return "%d capas: %s · %s en total" % [sistema.numero_capas(), sistema.texto_capas(),
		FormatoUI.micras(sistema.espesor_total_objetivo())]


static func _detalle_producto(pieza: FichaPieza, producto: FichaProducto) -> String:
	if pieza == null:
		return FormatoUI.micras(producto.espesor_seco_objetivo_um)
	var texto := "Espesor seco %s (%s)" % [FormatoUI.micras(pieza.objetivo_seco_um(producto)),
		FormatoUI.rango(pieza.minimo_seco_um(producto), pieza.maximo_seco_um(producto), 0, "µm")]
	if producto.id == pieza.producto_id:
		texto += " · recomendado"
	return texto
