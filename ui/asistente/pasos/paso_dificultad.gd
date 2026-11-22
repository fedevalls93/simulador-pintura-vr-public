extends PasoAsistente
## Paso «Dificultad»: los niveles de data/dificultad/ (las tolerancias con que se evalúa), con la dificultad por
## defecto de data/sesion/ ya elegida. Debajo, en una fila pequeña, el modo: aprendizaje (con ayudas) o examen
## (sin ayudas), que también decide cómo se evalúa.

## Id del nivel -> botón.
var botones_nivel: Dictionary = {}
## Modo (&"aprendizaje" / &"examen") -> botón.
var botones_modo: Dictionary = {}
var _detalle_modo: Label = null
var _grupo_nivel := ButtonGroup.new()
var _grupo_modo := ButtonGroup.new()


func construir() -> void:
	var niveles := Fichas.dificultades()
	var rejilla := ComponentesUI.rejilla(maxi(niveles.size(), 1), 18)
	for perfil in niveles:
		var b := ComponentesUI.opcion(perfil.nombre, perfil.descripcion, _grupo_nivel)
		b.name = "Nivel_%s" % perfil.id
		b.pressed.connect(_elegir_nivel.bind(perfil.id))
		b.set_pressed_no_signal(perfil.id == eleccion.dificultad)
		botones_nivel[perfil.id] = b
		rejilla.add_child(b)
	add_child(rejilla)
	add_child(ComponentesUI.expansor())

	var linea := ColorRect.new()
	linea.color = TemaIndustrial.LINEA
	linea.custom_minimum_size = Vector2(0.0, 3.0)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(linea)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	var rotulo := ComponentesUI.etiqueta(texto("modo"), "Rotulo")
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(rotulo)
	for modo: StringName in [&"aprendizaje", &"examen"]:
		var b := ComponentesUI.boton(texto("modo_%s" % modo), "", TemaIndustrial.ALTO_MIN_BOTON)
		b.name = "Modo_%s" % modo
		b.toggle_mode = true
		b.button_group = _grupo_modo
		b.custom_minimum_size.x = 250.0
		b.pressed.connect(_elegir_modo.bind(modo))
		b.set_pressed_no_signal(modo == eleccion.modo)
		botones_modo[modo] = b
		fila.add_child(b)
	_detalle_modo = ComponentesUI.etiqueta("", "Secundario", true)
	_detalle_modo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detalle_modo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(_detalle_modo)
	add_child(fila)
	_refrescar_modo()


func listo() -> bool:
	return eleccion.dificultad_lista()


func _elegir_nivel(id: String) -> void:
	eleccion.elegir_dificultad(id)
	avisar_cambio()


func _elegir_modo(modo: StringName) -> void:
	eleccion.elegir_modo(modo)
	_refrescar_modo()
	avisar_cambio()


func _refrescar_modo() -> void:
	_detalle_modo.text = texto("modo_%s_detalle" % eleccion.modo)
