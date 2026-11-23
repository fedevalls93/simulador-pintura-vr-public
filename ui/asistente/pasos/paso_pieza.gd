extends PasoAsistente
## Paso «Pieza»: las piezas de data/piezas/, cada una con su nombre y un icono sencillo (su silueta a escala:
## largo × alto de la ficha). Al elegirla se monta en el caballete (EventBus.pieza_seleccionada), como antes. En
## el pie, la altura de la pieza con − / + (GestorSesion).

const COLUMNAS := 3

## Id de la pieza -> botón.
var botones_pieza: Dictionary = {}
var etiqueta_altura: Label = null
var _grupo := ButtonGroup.new()


func construir() -> void:
	var rejilla := ComponentesUI.rejilla(COLUMNAS, 12)
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var ficha_pieza := Fichas.pieza(id)
		if ficha_pieza == null:
			continue
		var b := _boton_pieza(ficha_pieza)
		rejilla.add_child(b)
	add_child(rejilla)
	# La recordada (o la elegida antes) se ve ya en el caballete.
	var elegida := eleccion.pieza()
	if elegida != null and (GestorSesion.pieza == null or GestorSesion.pieza.id != elegida.id):
		EventBus.pieza_seleccionada.emit(elegida)
	if not GestorSesion.altura_soporte_cambiada.is_connected(_al_cambiar_altura):
		GestorSesion.altura_soporte_cambiada.connect(_al_cambiar_altura)


func _exit_tree() -> void:
	if GestorSesion.altura_soporte_cambiada.is_connected(_al_cambiar_altura):
		GestorSesion.altura_soporte_cambiada.disconnect(_al_cambiar_altura)


func listo() -> bool:
	return eleccion.pieza_lista()


func pista() -> String:
	return texto("falta_pieza")


## Altura de la pieza (la que ya había en el paso de la pieza): − / + en el pie.
func controles_pie() -> Control:
	var fila := HBoxContainer.new()
	fila.name = "Altura"
	fila.add_theme_constant_override("separation", 12)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	var bajar := ComponentesUI.boton("−", "", TemaIndustrial.ALTO_MIN_BOTON)
	bajar.name = "Bajar"
	bajar.custom_minimum_size.x = 80.0
	bajar.pressed.connect(func() -> void: GestorSesion.ajustar_altura_soporte(-1))
	etiqueta_altura = ComponentesUI.etiqueta("", "Dato")
	etiqueta_altura.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_altura.custom_minimum_size.x = 170.0
	var subir := ComponentesUI.boton("+", "", TemaIndustrial.ALTO_MIN_BOTON)
	subir.name = "Subir"
	subir.custom_minimum_size.x = 80.0
	subir.pressed.connect(func() -> void: GestorSesion.ajustar_altura_soporte(1))
	fila.add_child(bajar)
	fila.add_child(etiqueta_altura)
	fila.add_child(subir)
	_al_cambiar_altura(GestorSesion.altura_soporte_m)
	return fila


func _boton_pieza(ficha_pieza: FichaPieza) -> Button:
	var b := Button.new()
	b.name = "Pieza_%s" % ficha_pieza.id
	b.theme_type_variation = "Opcion"
	b.toggle_mode = true
	b.button_group = _grupo
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0.0, 96.0)
	ComponentesUI.avisar_al_pulsar(b)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fila.offset_left = 18
	fila.offset_right = -18
	fila.offset_top = ComponentesUI.PADDING_OPCION_PX
	fila.offset_bottom = -ComponentesUI.PADDING_OPCION_PX
	fila.add_theme_constant_override("separation", 16)
	# El botón no mide a sus hijos: crece si el nombre ocupa más líneas (como ComponentesUI.opcion).
	fila.minimum_size_changed.connect(func() -> void:
		b.custom_minimum_size.y = maxf(ComponentesUI.ALTO_MIN_OPCION, fila.get_combined_minimum_size().y + 2.0 * ComponentesUI.PADDING_OPCION_PX))
	var icono := IconoPieza.new(ficha_pieza.dimensiones_m)
	fila.add_child(icono)
	var nombre := ComponentesUI.etiqueta(ficha_pieza.nombre, "Subtitulo", true)
	nombre.name = "Titulo"
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(nombre)
	b.add_child(fila)
	b.tooltip_text = ficha_pieza.nombre
	b.set_pressed_no_signal(ficha_pieza.id == eleccion.pieza_id)
	b.pressed.connect(_elegir.bind(ficha_pieza))
	botones_pieza[ficha_pieza.id] = b
	return b


func _elegir(ficha_pieza: FichaPieza) -> void:
	eleccion.elegir_pieza(ficha_pieza.id)
	EventBus.pieza_seleccionada.emit(ficha_pieza)
	avisar_cambio()


func _al_cambiar_altura(altura_m: float) -> void:
	if etiqueta_altura != null:
		etiqueta_altura.text = "%s m" % FormatoUI.decimal(altura_m, 2)


## Silueta de la pieza a escala (largo × alto de la ficha) dentro de un cuadro fijo.
class IconoPieza:
	extends Control

	const LADO := Vector2(84.0, 64.0)
	var _proporcion: Vector2 = Vector2.ONE

	func _init(dimensiones_m: Vector3) -> void:
		custom_minimum_size = LADO
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_proporcion = Vector2(maxf(dimensiones_m.x, 0.01), maxf(dimensiones_m.y, 0.01))

	func _draw() -> void:
		var escala := minf(LADO.x / _proporcion.x, LADO.y / _proporcion.y)
		var tamano := (_proporcion * escala).max(Vector2(6.0, 6.0))
		draw_rect(Rect2((LADO - tamano) * 0.5, tamano), TemaIndustrial.TEXTO_SECUNDARIO)
