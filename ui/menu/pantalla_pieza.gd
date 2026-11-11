class_name PantallaPieza
extends MarcoMenu
## Paso 2: elegir la pieza (se monta en el caballete al momento) y su altura.
## Al elegir emite EventBus.pieza_seleccionada. Atrás: al alumno. Aceptar: Siguiente.

var boton_siguiente: Button = null
var botones_pieza: Dictionary = {}
## Lista de piezas (se desplaza con los dos joysticks y la rueda).
var lista_piezas: ScrollContainer = null
var _menu: MenuSesion = null
var _detalle: VBoxContainer = null
var _altura: Label = null
var _grupo := ButtonGroup.new()


func _init(menu: MenuSesion) -> void:
	super("Elige la pieza")
	_menu = menu

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 28)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(cuerpo)

	lista_piezas = ScrollContainer.new()
	lista_piezas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista_piezas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_piezas.size_flags_stretch_ratio = 1.15
	# Nunca se encoge del todo: al menos dos piezas a la vista.
	lista_piezas.custom_minimum_size.y = 250.0
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 12)
	lista_piezas.add_child(lista)
	cuerpo.add_child(lista_piezas)
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var ficha := Fichas.pieza(id)
		if ficha == null:
			continue
		var b := ComponentesUI.opcion(ficha.nombre, _resumen(ficha), _grupo)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_elegir.bind(ficha))
		botones_pieza[id] = b
		lista.add_child(b)

	_detalle = VBoxContainer.new()
	_detalle.add_theme_constant_override("separation", 6)
	# Con desplazamiento por si una ficha trae una descripción muy larga.
	var desplazable_detalle := ScrollContainer.new()
	desplazable_detalle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detalle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazable_detalle.add_child(_detalle)
	var tarjeta := ComponentesUI.tarjeta(desplazable_detalle)
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(tarjeta)

	pie_centro.add_child(_controles_altura())
	poner_atras(_menu.ir_a_paso.bind(MenuSesion.PASO_ALUMNO))
	poner_aceptar(_menu.ir_a_paso.bind(MenuSesion.PASO_PRODUCTO), "Siguiente")
	boton_siguiente = boton_aceptar

	GestorSesion.altura_soporte_cambiada.connect(_al_cambiar_altura)
	if GestorSesion.pieza != null and botones_pieza.has(GestorSesion.pieza.id):
		(botones_pieza[GestorSesion.pieza.id] as Button).button_pressed = true
	_actualizar()


func _elegir(ficha: FichaPieza) -> void:
	EventBus.pieza_seleccionada.emit(ficha)
	_actualizar()


func _actualizar() -> void:
	var pieza := GestorSesion.pieza
	boton_siguiente.disabled = pieza == null
	_al_cambiar_altura(GestorSesion.altura_soporte_m)
	for hijo in _detalle.get_children():
		hijo.queue_free()
	if pieza == null:
		_detalle.add_child(ComponentesUI.etiqueta("Selecciona una pieza de la lista. Aparecerá montada en el caballete.", "Secundario", true))
		return
	var descripcion := ComponentesUI.etiqueta(pieza.descripcion, "Secundario", true)
	descripcion.add_theme_color_override("font_color", TemaIndustrial.TEXTO)
	_detalle.add_child(descripcion)
	var producto := Fichas.producto(pieza.producto_id)
	if producto != null:
		_detalle.add_child(ComponentesUI.separador_vertical(4.0))
		_detalle.add_child(ComponentesUI.etiqueta("ESPECIFICACIÓN", "Rotulo"))
		_detalle.add_child(ComponentesUI.etiqueta("%s · %s seco (%s)" % [
			producto.nombre, FormatoUI.micras(pieza.objetivo_seco_um(producto)),
			FormatoUI.rango(pieza.minimo_seco_um(producto), pieza.maximo_seco_um(producto), 0, "µm")], "Secundario", true))
	var criticas := pieza.zonas_criticas()
	if not criticas.is_empty():
		_detalle.add_child(ComponentesUI.separador_vertical(4.0))
		_detalle.add_child(ComponentesUI.etiqueta("ZONAS CRÍTICAS", "Rotulo"))
		for zona in criticas:
			var fila := HBoxContainer.new()
			fila.add_theme_constant_override("separation", 12)
			fila.add_child(ComponentesUI.muestra_color(VisualizacionZonas.color_de(zona.tipo)))
			fila.add_child(ComponentesUI.etiqueta(zona.nombre, "Secundario"))
			_detalle.add_child(fila)


func _controles_altura() -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	var bajar := ComponentesUI.boton("−")
	bajar.custom_minimum_size.x = 80.0
	bajar.pressed.connect(func() -> void: GestorSesion.ajustar_altura_soporte(-1))
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 0)
	var rotulo := ComponentesUI.etiqueta("ALTURA PIEZA", "Rotulo")
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_altura = ComponentesUI.etiqueta("—", "Dato")
	_altura.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_altura.custom_minimum_size.x = 170.0
	columna.add_child(rotulo)
	columna.add_child(_altura)
	var subir := ComponentesUI.boton("+")
	subir.custom_minimum_size.x = 80.0
	subir.pressed.connect(func() -> void: GestorSesion.ajustar_altura_soporte(1))
	fila.add_child(bajar)
	fila.add_child(columna)
	fila.add_child(subir)
	return fila


func _al_cambiar_altura(altura_m: float) -> void:
	_altura.text = "%s m" % FormatoUI.decimal(altura_m, 2)


static func _resumen(ficha: FichaPieza) -> String:
	var medidas := "%s × %s cm" % [FormatoUI.decimal(ficha.dimensiones_m.x * 100.0, 0), FormatoUI.decimal(ficha.dimensiones_m.y * 100.0, 0)]
	var criticas := ficha.zonas_criticas().size()
	var zonas := "%d %s" % [criticas, "zona crítica" if criticas == 1 else "zonas críticas"]
	return "%s · %s" % [medidas, zonas]
