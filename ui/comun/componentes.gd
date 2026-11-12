class_name ComponentesUI
extends RefCounted
## Piezas de interfaz reutilizables con el estilo de TemaIndustrial.
##
## Todos los botones de la interfaz (también los de tutorial/ y replay/) avisan al
## pulsarse con EventBus.boton_pulsado (ver avisar_al_pulsar). Así audio/ hace el clic
## sin tener que buscar los botones. Un botón con el metadato META_SIN_CLIC no avisa.

## Metadato que silencia un botón concreto.
const META_SIN_CLIC := &"sin_clic"
## Marca interna: el botón ya avisa al pulsarse (para no conectarlo dos veces).
const _META_AVISA := &"avisa_pulsacion"
## Alto mínimo de un botón de opción (título + detalle) y aire de arriba y abajo (px de la maqueta).
const ALTO_MIN_OPCION := 96.0
const PADDING_OPCION_PX := 14.0


## Hace que el botón emita EventBus.boton_pulsado cada vez que se pulse. Lo usan
## todos los botones creados aquí; un botón creado a mano debe llamarlo.
static func avisar_al_pulsar(boton: BaseButton) -> BaseButton:
	if boton.has_meta(_META_AVISA):
		return boton
	boton.set_meta(_META_AVISA, true)
	boton.pressed.connect(Callable(ComponentesUI, &"notificar_pulsacion").bind(boton))
	return boton


## Emite EventBus.boton_pulsado por este botón (salvo si lleva META_SIN_CLIC).
static func notificar_pulsacion(boton: BaseButton) -> void:
	if not is_instance_valid(boton) or boton.has_meta(META_SIN_CLIC):
		return
	var texto: String = boton.get(&"text") if boton.get(&"text") != null else ""
	var de_profesor := boton.is_inside_tree() and boton.get_window() != boton.get_tree().root
	EventBus.boton_pulsado.emit(texto, de_profesor)


## Campo de texto de una línea. Nunca abre el teclado del sistema (el de Android en
## las Pico tapa la escena y deja el simulador bloqueado): en VR se escribe con el
## teclado propio (TecladoVirtual) y en el PC con el teclado físico.
static func campo_texto(texto_vacio: String = "") -> LineEdit:
	var campo := LineEdit.new()
	campo.placeholder_text = texto_vacio
	campo.virtual_keyboard_enabled = false
	return campo


## Quita el teclado del sistema a `raiz` y a todos los LineEdit y TextEdit que tenga
## dentro. Red de seguridad para campos creados sin campo_texto() (lo usa PanelMenu3D).
static func sin_teclado_del_sistema(raiz: Node) -> void:
	for nodo: Node in [raiz] + raiz.find_children("*", "", true, false):
		if nodo is LineEdit:
			(nodo as LineEdit).virtual_keyboard_enabled = false
		elif nodo is TextEdit:
			(nodo as TextEdit).virtual_keyboard_enabled = false


static func etiqueta(texto: String, variacion: String = "", ajustar: bool = false) -> Label:
	var label := Label.new()
	label.text = texto
	if not variacion.is_empty():
		label.theme_type_variation = variacion
	if ajustar:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func boton(texto: String, variacion: String = "", alto_minimo: float = 84.0) -> Button:
	var b := Button.new()
	b.text = texto.to_upper()
	if not variacion.is_empty():
		b.theme_type_variation = variacion
	b.custom_minimum_size = Vector2(0.0, maxf(alto_minimo, TemaIndustrial.ALTO_MIN_BOTON))
	b.focus_mode = Control.FOCUS_NONE
	avisar_al_pulsar(b)
	return b


## Botón grande seleccionable con título y texto debajo (piezas, productos, modos).
static func opcion(titulo: String, detalle: String, grupo: ButtonGroup = null) -> Button:
	var b := Button.new()
	b.theme_type_variation = "Opcion"
	b.toggle_mode = true
	b.button_group = grupo
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Reparte el ancho también dentro de una rejilla (en una columna ya lo llenaba).
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	avisar_al_pulsar(b)
	var caja := VBoxContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caja.offset_left = 22
	caja.offset_right = -22
	caja.offset_top = PADDING_OPCION_PX
	caja.offset_bottom = -PADDING_OPCION_PX
	caja.add_theme_constant_override("separation", 0)
	var t := etiqueta(titulo, "Subtitulo", true)
	t.name = "Titulo"
	caja.add_child(t)
	var d := etiqueta(detalle, "Secundario", true)
	d.name = "Detalle"
	caja.add_child(d)
	b.add_child(caja)
	b.custom_minimum_size = Vector2(0.0, ALTO_MIN_OPCION)
	# El botón no mide a sus hijos: crece si el texto ocupa más líneas.
	caja.minimum_size_changed.connect(func() -> void:
		b.custom_minimum_size.y = maxf(ALTO_MIN_OPCION, caja.get_combined_minimum_size().y + 2.0 * PADDING_OPCION_PX))
	return b


## Rejilla de `columnas` columnas iguales para listas de opciones: así una lista larga
## ocupa el ancho del panel en lugar de pedir un alto que no cabe.
static func rejilla(columnas: int, separacion: int = 12) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columnas
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", separacion)
	g.add_theme_constant_override("v_separation", separacion)
	return g


static func tarjeta(contenido: Control = null) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "Tarjeta"
	if contenido != null:
		panel.add_child(contenido)
	return panel


static func separador_vertical(alto: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0.0, alto)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func expansor() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Cuadrado de color (leyendas, zonas).
static func muestra_color(color: Color, lado: float = 22.0) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.custom_minimum_size = Vector2(lado, lado)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return rect


## Etiqueta corta sobre fondo (modo, producto…).
static func chip(texto: String, color_texto: Color = TemaIndustrial.TEXTO) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "Chip"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := etiqueta(texto.to_upper(), "Rotulo")
	label.add_theme_color_override("font_color", color_texto)
	label.name = "Texto"
	panel.add_child(label)
	return panel


## Rótulo pequeño en mayúsculas encima de un valor grande, con barra de estado a la izquierda.
class Indicador:
	extends PanelContainer

	var rotulo: Label
	var valor: Label
	var detalle: Label
	var _barra: ColorRect

	## compacto: menos márgenes. El rótulo y el detalle se parten en dos líneas si no caben
	## (nunca se recortan con «…»: lo comprueba tools/comprobar_menus.sh).
	func _init(texto_rotulo: String, tamano_valor: int = TemaIndustrial.TAM_DATO, compacto: bool = false) -> void:
		theme_type_variation = "TarjetaCompacta" if compacto else "Tarjeta"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 14)
		fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_barra = ColorRect.new()
		_barra.custom_minimum_size = Vector2(6.0, 0.0)
		_barra.color = TemaIndustrial.TEXTO_APAGADO
		_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(_barra)
		var columna := VBoxContainer.new()
		columna.add_theme_constant_override("separation", 0)
		columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
		columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rotulo = ComponentesUI.etiqueta(texto_rotulo.to_upper(), "Rotulo")
		valor = ComponentesUI.etiqueta("—", "Dato")
		valor.add_theme_font_size_override("font_size", tamano_valor)
		detalle = ComponentesUI.etiqueta("", "Secundario")
		if compacto:
			for texto in [rotulo, detalle]:
				texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		columna.add_child(rotulo)
		columna.add_child(valor)
		columna.add_child(detalle)
		fila.add_child(columna)
		add_child(fila)

	func mostrar(texto_valor: String, estado: StringName = &"sin_dato", texto_detalle: String = "") -> void:
		valor.text = texto_valor
		detalle.text = texto_detalle
		detalle.visible = not texto_detalle.is_empty()
		_barra.color = TemaIndustrial.color_estado(estado)
		valor.add_theme_color_override("font_color", TemaIndustrial.TEXTO if estado == &"sin_dato" else TemaIndustrial.color_estado(estado))


## Franja de seguridad amarilla y negra (seña de identidad de la cabecera).
class FranjaSeguridad:
	extends Control

	var ancho_banda: float = 18.0

	func _init(alto: float = 8.0) -> void:
		custom_minimum_size = Vector2(0.0, alto)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("15181a"))
		var x := -size.y
		while x < size.x + size.y:
			var puntos := PackedVector2Array([
				Vector2(x, size.y), Vector2(x + size.y, 0.0),
				Vector2(x + size.y + ancho_banda, 0.0), Vector2(x + ancho_banda, size.y)])
			draw_colored_polygon(puntos, TemaIndustrial.ACENTO)
			x += ancho_banda * 2.0

	func _notification(que: int) -> void:
		if que == NOTIFICATION_RESIZED:
			queue_redraw()


## Barra horizontal de 0 a 1 con rótulo y porcentaje (puntuaciones parciales).
class BarraParcial:
	extends VBoxContainer

	var _rotulo: Label
	var _valor: Label
	var _fondo: ColorRect
	var _relleno: ColorRect
	var _fraccion: float = 0.0
	var _color: Color = TemaIndustrial.ACENTO

	func _init(texto: String) -> void:
		add_theme_constant_override("separation", 4)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fila := HBoxContainer.new()
		fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rotulo = ComponentesUI.etiqueta(texto.to_upper(), "Rotulo")
		_rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_valor = ComponentesUI.etiqueta("—", "Rotulo")
		_valor.add_theme_color_override("font_color", TemaIndustrial.TEXTO)
		fila.add_child(_rotulo)
		fila.add_child(_valor)
		add_child(fila)
		_fondo = ColorRect.new()
		_fondo.color = Color("0b0d0f")
		_fondo.custom_minimum_size = Vector2(0.0, 12.0)
		_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_relleno = ColorRect.new()
		_relleno.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fondo.add_child(_relleno)
		_fondo.resized.connect(_colocar)
		add_child(_fondo)

	func mostrar(fraccion: float, color: Color) -> void:
		_fraccion = clampf(fraccion, 0.0, 1.0)
		_color = color
		_valor.text = FormatoUI.porcentaje(_fraccion * 100.0)
		_colocar()

	func _colocar() -> void:
		_relleno.color = _color
		_relleno.position = Vector2.ZERO
		_relleno.size = Vector2(_fondo.size.x * _fraccion, _fondo.size.y)
