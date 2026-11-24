extends PasoAsistente
## Paso «Resumen»: una línea corta por cada paso anterior (nombre · dificultad · pieza · pintura y colores ·
## productos · equipo · preparación). Tocar una línea lleva a su paso; Siguiente o Atrás allí vuelven aquí. «Empezar»
## (el botón amarillo del asistente) entra al flujo de juego de siempre. Si el asistente trae "extra_resumen" en su
## contexto (la práctica rápida: la práctica del alumno anterior, la altura…), va debajo de las líneas.

## Id del paso -> botón de su línea.
var lineas: Dictionary = {}


func construir() -> void:
	var pista_linea := ComponentesUI.etiqueta(texto("resumen_pista"), "Secundario")
	add_child(pista_linea)
	var fila: HBoxContainer = null
	for k in ficha.numero_pasos():
		var datos := ficha.paso(k)
		if datos.id == ficha_paso.id:
			continue
		var b := ComponentesUI.boton("", "Opcion", TemaIndustrial.ALTO_MIN_BOTON)
		b.name = "Linea_%s" % datos.id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text = "%s:  %s" % [datos.nombre.to_upper(), linea(datos.id)]
		b.add_theme_font_size_override("font_size", TemaIndustrial.TAM_CUERPO)
		b.pressed.connect(asistente.ir_desde_resumen.bind(k))
		lineas[datos.id] = b
		# Las líneas cortas de ficha.resumen_misma_fila van en la fila de la anterior (con 8 pasos, el resumen cabe sin desplazar).
		if fila != null and ficha.resumen_misma_fila.has(datos.id):
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fila.add_child(b)
			continue
		fila = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(b)
		add_child(fila)
	var extra: Variant = asistente.contexto.get("extra_resumen")
	if extra is Callable and (extra as Callable).is_valid():
		var control: Variant = (extra as Callable).call()
		if control is Control:
			add_child(control)


func listo() -> bool:
	return asistente.primer_paso_sin_completar() < 0


## El texto de la línea de un paso con lo elegido.
func linea(id: String) -> String:
	match id:
		"nombre":
			return eleccion.nombre
		"dificultad":
			var nivel := Fichas.dificultad(eleccion.dificultad) if eleccion.dificultad_lista() else null
			return "%s · %s" % [nivel.nombre if nivel != null else "—", texto("modo_%s" % eleccion.modo)]
		"pieza":
			var pieza := eleccion.pieza()
			return pieza.nombre if pieza != null else "—"
		"pintura":
			return _texto_pintura()
		"producto":
			return _texto_productos()
		"preparacion":
			return texto("preparacion_%s" % eleccion.preparacion)
		"equipo":
			var pistola := eleccion.pistola()
			return "%s · %s mm · %s bar" % [pistola.nombre if pistola != null else "—", FormatoUI.decimal(eleccion.boquilla_mm, 1),
					FormatoUI.decimal(eleccion.presion_bar, 1)]
	return ""


func _texto_pintura() -> String:
	var sistema := eleccion.sistema()
	if sistema == null:
		return "—"
	var colores := PackedStringArray()
	for k in sistema.numero_capas():
		var c := eleccion.color_de(k)
		if c >= 0:
			colores.append(eleccion.paleta.nombres[c].to_lower())
	return sistema.nombre if colores.is_empty() else "%s · %s" % [sistema.nombre, ", ".join(colores)]


func _texto_productos() -> String:
	var nombres := PackedStringArray()
	for k in eleccion.numero_capas():
		var id := eleccion.producto_de(k)
		nombres.append(Fichas.producto(id).nombre if not id.is_empty() else "—")
	return " + ".join(nombres) if not nombres.is_empty() else "—"
