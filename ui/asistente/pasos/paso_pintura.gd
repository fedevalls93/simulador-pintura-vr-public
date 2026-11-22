extends PasoAsistente
## Paso «Pintura»: arriba, el sistema de pintura (los de data/asistente/ que admite la pieza: monocapa, bicapa,
## tricapa, cuatricapa…; hasta 4 capas); debajo, una fila por capa que lleva color con los colores de data/colores/
## que valen para ella. REGLA DE CONTRASTE (Fede): un color sin contraste con la superficie sobre la que se pinta
## (la pieza o la capa de debajo) sale apagado, nunca oculto, y la fila dice por qué (OpcionesPintura). Una capa
## transparente (el barniz) no lleva color: lo dice en una línea.

const ANCHO_ROTULO := 260.0
const ANCHO_COLOR := 150.0
## Alto de los botones de color: caben dos líneas («Amarillo / seguridad»).
const ALTO_COLOR := 82.0
const ALTO_SISTEMA := 72.0
## Atenuación de un color que no se puede elegir.
const ALFA_APAGADO := 0.28

## Id del sistema -> botón.
var botones_sistema: Dictionary = {}
## Capa -> {índice de data/colores/ -> botón}.
var botones_color: Dictionary = {}
## Capa -> etiqueta con la nota de los colores apagados.
var notas: Dictionary = {}
var _capas: VBoxContainer = null
var _grupo_sistema := ButtonGroup.new()


func construir() -> void:
	var sistemas := eleccion.sistemas_disponibles()
	var fila := ComponentesUI.rejilla(maxi(sistemas.size(), 1), 12)
	for sistema in sistemas:
		var n := sistema.numero_capas()
		var detalle := texto("capas_1") if n == 1 else texto("capas_n") % n
		var b := ComponentesUI.boton("%s · %s" % [sistema.nombre, detalle], "Opcion", ALTO_SISTEMA)
		b.name = "Sistema_%s" % sistema.id
		b.toggle_mode = true
		b.button_group = _grupo_sistema
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_elegir_sistema.bind(sistema.id))
		b.set_pressed_no_signal(sistema.id == eleccion.sistema_id)
		botones_sistema[sistema.id] = b
		fila.add_child(b)
	add_child(fila)
	_capas = VBoxContainer.new()
	_capas.name = "Colores"
	_capas.add_theme_constant_override("separation", 6)
	add_child(_capas)
	_construir_colores()


func listo() -> bool:
	return eleccion.pintura_lista()


func pista() -> String:
	return texto("falta_sistema") if eleccion.sistema() == null else texto("falta_color")


func _elegir_sistema(id: String) -> void:
	eleccion.elegir_sistema(id)
	_construir_colores()
	avisar_cambio()


func _elegir_color(k: int, indice: int) -> void:
	if eleccion.elegir_color(k, indice):
		# Un color nuevo puede dejar sin contraste los de las capas de encima: se vuelven a pintar todas.
		_refrescar_colores()
		avisar_cambio()


func _construir_colores() -> void:
	for hijo in _capas.get_children():
		_capas.remove_child(hijo)
		hijo.queue_free()
	botones_color.clear()
	notas.clear()
	var sistema := eleccion.sistema()
	if sistema == null:
		return
	var n := sistema.numero_capas()
	for k in n:
		if not eleccion.lleva_color(k):
			_capas.add_child(ComponentesUI.etiqueta(texto("sin_color") % (k + 1), "Secundario", true))
			continue
		var fila := HBoxContainer.new()
		fila.name = "Capa_%d" % k
		fila.add_theme_constant_override("separation", 8)
		var titulo := texto("color_capa_unica") if n == 1 else texto("color_capa") % [k + 1, sistema.capa(k).nombre_mostrado()]
		var rotulo := ComponentesUI.etiqueta(titulo, "Rotulo", true)
		rotulo.custom_minimum_size.x = ANCHO_ROTULO
		rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fila.add_child(rotulo)
		# Los colores en una o más filas (con una sola capa salen los de imprimación y los de acabado).
		var muestras := HFlowContainer.new()
		muestras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		muestras.add_theme_constant_override("h_separation", 8)
		muestras.add_theme_constant_override("v_separation", 8)
		fila.add_child(muestras)
		var de_capa := {}
		for indice in eleccion.colores_de_capa(k):
			var b := _boton_color(k, indice)
			de_capa[indice] = b
			muestras.add_child(b)
		botones_color[k] = de_capa
		_capas.add_child(fila)
		var nota := ComponentesUI.etiqueta("", "Secundario", true)
		nota.name = "Nota_%d" % k
		nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nota.add_theme_color_override("font_color", TemaIndustrial.TEXTO_SECUNDARIO)
		notas[k] = nota
		var con_sangria := MarginContainer.new()
		con_sangria.add_theme_constant_override("margin_left", int(ANCHO_ROTULO) + 8)
		con_sangria.add_child(nota)
		_capas.add_child(con_sangria)
	_refrescar_colores()


func _boton_color(k: int, indice: int) -> Button:
	var color: Color = eleccion.paleta.colores[indice]
	var b := ComponentesUI.boton(eleccion.paleta.nombres[indice], "", ALTO_COLOR)
	b.text = eleccion.paleta.nombres[indice]
	b.name = "Color_%d_%d" % [k, indice]
	b.custom_minimum_size.x = ANCHO_COLOR
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", TemaIndustrial.TAM_PEQUENO)
	var letra := Color.BLACK if ContrasteColores.luminancia(color) > 0.3 else Color.WHITE
	for clave: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(clave, letra)
	b.pressed.connect(_elegir_color.bind(k, indice))
	return b


## Marca el color elegido de cada capa y apaga (con su nota) los que no tienen contraste.
func _refrescar_colores() -> void:
	for k: int in botones_color:
		# Motivo -> nombres de los colores apagados por él.
		var apagados := {}
		for indice: int in botones_color[k]:
			var b: Button = botones_color[k][indice]
			var estado := eleccion.estado_color(k, indice)
			var elegible := bool(estado["elegible"])
			var elegido := eleccion.color_de(k) == indice
			var color: Color = eleccion.paleta.colores[indice]
			b.disabled = not elegible
			b.modulate.a = 1.0 if elegible else ALFA_APAGADO
			b.tooltip_text = "" if elegible else texto(String(estado["motivo"]))
			var borde := TemaIndustrial.ACENTO if elegido else TemaIndustrial.LINEA
			for caja: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
				b.add_theme_stylebox_override(caja, TemaIndustrial.caja(color, TemaIndustrial.TEXTO if caja.begins_with("hover") and not elegido else borde,
						6 if elegido else 2, 4))
			if not elegible:
				var motivo := String(estado["motivo"])
				var nombres: PackedStringArray = apagados.get(motivo, PackedStringArray())
				nombres.append(eleccion.paleta.nombres[indice].to_lower())
				apagados[motivo] = nombres
		var partes := PackedStringArray()
		for motivo: String in apagados:
			partes.append("%s: %s." % [texto(motivo), ", ".join(apagados[motivo])])
		var nota: Label = notas[k]
		nota.text = " ".join(partes)
		nota.get_parent().visible = not apagados.is_empty()
