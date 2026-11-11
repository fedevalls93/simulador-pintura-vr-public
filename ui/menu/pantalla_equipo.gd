class_name PantallaEquipo
extends VBoxContainer
## Paso 4: preparar el equipo antes de pintar, como en el taller:
##   - BOQUILLA: las que se pueden montar en la pistola (data/pistolas/), marcando las que
##     pide la hoja técnica del producto (data/productos/). Más grande = más caudal; una
##     que no es del producto hace que chorree antes.
##   - PRESIÓN: el manómetro de la entrada de aire, con el rango del producto en verde.
##     Por debajo, piel de naranja; por encima, pulverizado seco.
##   - ABANICO: el regulador de abanico (% de la anchura de la ficha).
##   - COLOR: los de data/colores/ que valen para el producto.
##   - MANO: normal o capa fina (mano de niebla o capa abierta), cada una con su espesor
##     objetivo (FichaProducto); se evalúa contra el de la elegida.
## Son los mismos valores que el menú de mano (los de la pistola de gun/, por su interfaz
## pública): lo que se ajusta aquí es lo que hay al empezar y lo que se ve en el menú de mano.
## "Empezar" llama a GestorSesion.iniciar_sesion().

var boton_empezar: Button = null
## Diámetro (texto "1.3") -> botón de esa boquilla.
var botones_boquilla: Dictionary = {}
var manometro: Manometro = null
var etiqueta_presion: Label = null
var etiqueta_rango_presion: Label = null
var etiqueta_abanico: Label = null
var etiqueta_caudal: Label = null
var botones_presion: Array[Button] = []
var botones_abanico: Array[Button] = []
## Índice de la paleta -> botón de color (-1 = el del producto).
var botones_color: Dictionary = {}
var etiqueta_color: Label = null
## Tipo de mano (CriteriosEvaluacion.MANO_NORMAL / MANO_CAPA_FINA) -> botón.
var botones_mano: Dictionary = {}
var etiqueta_mano: Label = null

var _menu: MenuSesion = null
var _pistola: Object = null
var _grupo_boquilla := ButtonGroup.new()
var _grupo_mano := ButtonGroup.new()
var _aviso: Label = null
var _fila_colores: HFlowContainer = null


func _init(menu: MenuSesion) -> void:
	_menu = menu
	_pistola = menu.pistola if menu != null else null
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(ComponentesUI.etiqueta("Prepara el equipo", "Titulo"))

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 24)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cuerpo)
	cuerpo.add_child(_columna_boquilla())
	cuerpo.add_child(_columna_presion())
	cuerpo.add_child(_columna_abanico_color())

	var pie := HBoxContainer.new()
	var atras := ComponentesUI.boton("Atrás")
	atras.custom_minimum_size.x = 200.0
	atras.pressed.connect(_atras)
	pie.add_child(atras)
	_aviso = ComponentesUI.etiqueta("", "Secundario", true)
	_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pie.add_child(_aviso)
	boton_empezar = ComponentesUI.boton("Empezar", "BotonPrimario", 86.0)
	boton_empezar.custom_minimum_size.x = 300.0
	boton_empezar.pressed.connect(func() -> void: GestorSesion.iniciar_sesion())
	pie.add_child(boton_empezar)
	add_child(pie)

	if _pistola != null:
		for senal: StringName in [&"reguladores_cambiados", &"presion_cambiada", &"boquilla_cambiada"]:
			if _pistola.has_signal(senal):
				_pistola.connect(senal, _al_cambiar_pistola.unbind(_aridad(senal)))
	GestorSesion.color_cambiado.connect(func(_i: int) -> void: _refrescar_colores())
	GestorSesion.configuracion_cambiada.connect(_refrescar_mano)
	refrescar()


func _exit_tree() -> void:
	if _pistola == null or not is_instance_valid(_pistola):
		return
	for conexion: Dictionary in get_incoming_connections():
		var senal: Signal = conexion["signal"]
		if senal.get_object() == _pistola:
			senal.disconnect(conexion["callable"])


## Vuelve a poner todos los valores (pistola, producto, color).
func refrescar() -> void:
	_refrescar_boquillas()
	_refrescar_presion()
	_refrescar_abanico()
	_refrescar_colores()
	_refrescar_mano()
	_actualizar_aviso()


# --- Columnas ----------------------------------------------------------------------------

func _columna_boquilla() -> Control:
	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.add_theme_constant_override("separation", 8)
	columna.add_child(ComponentesUI.etiqueta("BOQUILLA", "Rotulo"))
	var producto := GestorSesion.producto
	if producto != null and not producto.texto_boquillas().is_empty():
		columna.add_child(ComponentesUI.etiqueta("%s: %s" % [producto.nombre, producto.texto_boquillas()], "Secundario", true))
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 6)
	var boquillas: PackedFloat32Array = _pistola.call(&"boquillas_disponibles") if _pistola != null else PackedFloat32Array()
	for diametro in boquillas:
		var adecuada := producto == null or producto.boquilla_adecuada(diametro)
		var detalle := "Adecuada para el producto" if adecuada else "No es la del producto: chorrea antes"
		var b := ComponentesUI.opcion("%s mm" % FormatoUI.decimal(diametro, 1), detalle, _grupo_boquilla)
		b.custom_minimum_size.y = 76.0
		b.name = "Boquilla_%s" % String.num(diametro, 1).replace(".", "_")
		b.pressed.connect(func() -> void: _pistola.call(&"establecer_boquilla", diametro))
		botones_boquilla[String.num(diametro, 1)] = b
		lista.add_child(b)
	if boquillas.is_empty():
		lista.add_child(ComponentesUI.etiqueta("Sin pistola: se usa la boquilla de su ficha.", "Secundario", true))
	var desplazable := ScrollContainer.new()
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazable.add_child(lista)
	columna.add_child(desplazable)
	etiqueta_caudal = ComponentesUI.etiqueta("", "Secundario", true)
	columna.add_child(etiqueta_caudal)
	return columna


func _columna_presion() -> Control:
	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.add_theme_constant_override("separation", 8)
	columna.add_child(ComponentesUI.etiqueta("PRESIÓN DE AIRE", "Rotulo"))
	manometro = Manometro.new()
	manometro.custom_minimum_size = Vector2(230.0, 230.0)
	manometro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	columna.add_child(manometro)
	etiqueta_presion = ComponentesUI.etiqueta("", "Dato")
	etiqueta_presion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(etiqueta_presion)
	columna.add_child(_menos_mas(Pistola.AJUSTE_PRESION, botones_presion))
	etiqueta_rango_presion = ComponentesUI.etiqueta("", "Secundario", true)
	etiqueta_rango_presion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(etiqueta_rango_presion)
	return columna


func _columna_abanico_color() -> Control:
	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.add_theme_constant_override("separation", 8)
	columna.add_child(ComponentesUI.etiqueta("ABANICO", "Rotulo"))
	etiqueta_abanico = ComponentesUI.etiqueta("", "Subtitulo")
	columna.add_child(etiqueta_abanico)
	columna.add_child(_menos_mas(Pistola.AJUSTE_ABANICO, botones_abanico))
	columna.add_child(ComponentesUI.separador_vertical(10.0))
	etiqueta_color = ComponentesUI.etiqueta("COLOR", "Rotulo")
	columna.add_child(etiqueta_color)
	_fila_colores = HFlowContainer.new()
	_fila_colores.add_theme_constant_override("h_separation", 8)
	_fila_colores.add_theme_constant_override("v_separation", 8)
	columna.add_child(_fila_colores)
	columna.add_child(ComponentesUI.separador_vertical(10.0))
	columna.add_child(ComponentesUI.etiqueta("MANO", "Rotulo"))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	for tipo: String in [CriteriosEvaluacion.MANO_NORMAL, CriteriosEvaluacion.MANO_CAPA_FINA]:
		var b := ComponentesUI.boton("Normal" if tipo == CriteriosEvaluacion.MANO_NORMAL else "Capa fina", "", 64.0)
		b.toggle_mode = true
		b.button_group = _grupo_mano
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.name = "Mano_%s" % tipo
		b.pressed.connect(func() -> void: GestorSesion.establecer_tipo_mano(tipo))
		botones_mano[tipo] = b
		fila.add_child(b)
	columna.add_child(fila)
	etiqueta_mano = ComponentesUI.etiqueta("", "Secundario", true)
	columna.add_child(etiqueta_mano)
	return columna


func _menos_mas(parametro: StringName, guardar: Array[Button]) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	for pasos in [-1, 1]:
		var b := ComponentesUI.boton("−" if pasos < 0 else "+", "", 64.0)
		b.custom_minimum_size.x = 96.0
		b.pressed.connect(func() -> void:
			if _pistola != null:
				_pistola.call(&"ajustar", parametro, pasos))
		guardar.append(b)
		fila.add_child(b)
	return fila


# --- Valores -----------------------------------------------------------------------------

func _refrescar_boquillas() -> void:
	if _pistola == null:
		return
	var actual := float(_pistola.call(&"obtener_boquilla_mm"))
	for clave: String in botones_boquilla:
		(botones_boquilla[clave] as Button).set_pressed_no_signal(absf(float(clave) - actual) < 0.05)
	var ficha: FichaPistola = _pistola.get(&"ficha_pistola") as FichaPistola
	if ficha != null:
		etiqueta_caudal.text = "Caudal a fondo con %s mm: %s ml/min (con la de serie, %s mm: %s ml/min)." % [
			FormatoUI.decimal(actual, 1), FormatoUI.decimal(ficha.caudal_maximo_ml_min * ficha.factor_caudal_boquilla(actual), 0),
			FormatoUI.decimal(ficha.diametro_boquilla_mm, 1), FormatoUI.decimal(ficha.caudal_maximo_ml_min, 0)]


func _refrescar_presion() -> void:
	if _pistola == null:
		return
	var presion := float(_pistola.call(&"obtener_presion_bar"))
	var rango: Vector2 = _pistola.call(&"rango_presion_bar")
	manometro.minimo_bar = rango.x
	manometro.maximo_bar = rango.y
	manometro.recomendada_bar = float(_pistola.call(&"presion_recomendada_bar"))
	var producto := GestorSesion.producto
	if producto != null and producto.presion_maxima_bar > 0.0:
		manometro.minimo_producto_bar = producto.presion_minima_bar
		manometro.maximo_producto_bar = producto.presion_maxima_bar
		manometro.recomendada_bar = producto.presion_recomendada_bar
		etiqueta_rango_presion.text = "%s pide %s–%s bar." % [producto.nombre, FormatoUI.decimal(producto.presion_minima_bar, 1),
				FormatoUI.decimal(producto.presion_maxima_bar, 1)]
		if not producto.presion_en_rango(presion):
			etiqueta_rango_presion.text += " Fuera de rango: %s." % ("piel de naranja" if presion < producto.presion_minima_bar
					else "pulverizado seco")
	manometro.valor_bar = presion
	etiqueta_presion.text = "%s bar" % FormatoUI.decimal(presion, 1)
	botones_presion[0].disabled = presion <= rango.x + 0.001
	botones_presion[1].disabled = presion >= rango.y - 0.001


func _refrescar_abanico() -> void:
	if _pistola == null:
		return
	var abanico := float(_pistola.call(&"obtener_regulacion_abanico"))
	var ficha: FichaPistola = _pistola.get(&"ficha_pistola") as FichaPistola
	etiqueta_abanico.text = FormatoUI.porcentaje(abanico * 100.0)
	if ficha != null:
		etiqueta_abanico.text += " · %s a %s" % [FormatoUI.centimetros(ficha.anchura_abanico_m * abanico, 0),
				FormatoUI.centimetros(ficha.distancia_referencia_m, 0)]


func _refrescar_colores() -> void:
	if _fila_colores == null:
		return
	for hijo in _fila_colores.get_children():
		_fila_colores.remove_child(hijo)
		hijo.queue_free()
	botones_color.clear()
	var paleta := GestorSesion.paleta
	var nombre := GestorSesion.nombre_color()
	etiqueta_color.text = "COLOR: %s" % (nombre if not nombre.is_empty() else "el del producto").to_upper()
	var producto := GestorSesion.producto
	var indices := PackedInt32Array([-1])
	if paleta != null:
		indices.append_array(paleta.indices_para(producto))
	for k in indices:
		var color := producto.color if k < 0 and producto != null else (paleta.colores[k] if k >= 0 else Color.WHITE)
		var b := Button.new()
		b.custom_minimum_size = Vector2(64.0, 64.0)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "Del producto" if k < 0 else paleta.nombres[k]
		var elegido := k == GestorSesion.color_indice
		b.add_theme_stylebox_override("normal", TemaIndustrial.caja(color,
				TemaIndustrial.ACENTO if elegido else TemaIndustrial.LINEA, 5 if elegido else 2, 4))
		b.add_theme_stylebox_override("hover", TemaIndustrial.caja(color, TemaIndustrial.TEXTO, 3, 4))
		b.pressed.connect(func() -> void: GestorSesion.establecer_color(k))
		ComponentesUI.avisar_al_pulsar(b)
		botones_color[k] = b
		_fila_colores.add_child(b)


## Botones de normal / capa fina y el espesor que se pide con la elegida.
func _refrescar_mano() -> void:
	if etiqueta_mano == null:
		return
	var producto := GestorSesion.producto
	var admite := producto != null and producto.admite_capa_fina()
	var tipo := GestorSesion.tipo_mano_efectivo()
	(botones_mano[CriteriosEvaluacion.MANO_CAPA_FINA] as Button).disabled = not admite
	for clave: String in botones_mano:
		(botones_mano[clave] as Button).set_pressed_no_signal(clave == tipo)
	if producto == null or GestorSesion.pieza == null:
		etiqueta_mano.text = ""
	elif tipo == CriteriosEvaluacion.MANO_CAPA_FINA:
		etiqueta_mano.text = "Capa fina: %s secas (%s), una mano ligera." % [FormatoUI.micras(producto.capa_fina_objetivo_um),
				FormatoUI.rango(producto.capa_fina_min_um, producto.capa_fina_max_um, 0, "µm")]
	else:
		var pieza := GestorSesion.pieza
		etiqueta_mano.text = "Normal: %s secas (%s) en %d %s.%s" % [FormatoUI.micras(pieza.objetivo_seco_um(producto)),
				FormatoUI.rango(pieza.minimo_seco_um(producto), pieza.maximo_seco_um(producto), 0, "µm"),
				producto.manos_recomendadas, "mano" if producto.manos_recomendadas == 1 else "manos",
				"" if admite else " Este producto no se da en capa fina."]


func _actualizar_aviso() -> void:
	var pendientes := GestorSesion.requisitos_pendientes()
	boton_empezar.disabled = not pendientes.is_empty()
	if not pendientes.is_empty():
		_aviso.text = " ".join(pendientes)
		_aviso.add_theme_color_override("font_color", TemaIndustrial.AVISO)
		return
	var avisos := PackedStringArray()
	var producto := GestorSesion.producto
	if _pistola != null and producto != null:
		var boquilla := float(_pistola.call(&"obtener_boquilla_mm"))
		if not producto.boquilla_adecuada(boquilla):
			avisos.append("Boquilla no adecuada")
		if not producto.presion_en_rango(float(_pistola.call(&"obtener_presion_bar"))):
			avisos.append("presión fuera de rango")
	if avisos.is_empty():
		_aviso.text = "%s · %s" % [GestorSesion.alumno, GestorSesion.pieza.nombre]
		_aviso.add_theme_color_override("font_color", TemaIndustrial.TEXTO_SECUNDARIO)
	else:
		_aviso.text = "%s (se puede pintar igual)" % ", ".join(avisos)
		_aviso.add_theme_color_override("font_color", TemaIndustrial.AVISO)


func _al_cambiar_pistola() -> void:
	_refrescar_boquillas()
	_refrescar_presion()
	_refrescar_abanico()
	_actualizar_aviso()


func _atras() -> void:
	if GestorSesion.practica_rapida_lista():
		_menu.salir_de_equipo()
	else:
		_menu.ir_a_paso(MenuSesion.PASO_PRODUCTO)


func _aridad(senal: StringName) -> int:
	for info: Dictionary in _pistola.get_signal_list():
		if info["name"] == senal:
			return (info["args"] as Array).size()
	return 0
