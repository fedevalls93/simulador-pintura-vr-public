class_name PantallaTutorialPasos
extends VBoxContainer
## Menú del tutorial: los pasos con su estado (superado, pendiente, bloqueado),
## las instrucciones del elegido y qué hay que conseguir para superarlo.
## Al elegir un paso se monta su pieza en el caballete. Se puede ajustar la
## altura de la pieza, empezar el paso o salir del tutorial.

var botones_paso: Array[Button] = []
var boton_empezar: Button = null
var boton_salir: Button = null
## Texto de "para superarlo" del paso elegido.
var objetivo: Label = null

var _menu: MenuSesion = null
var _tutorial: ControladorTutorial = null
var _grupo := ButtonGroup.new()
var _titulo_paso: Label = null
var _instrucciones: Label = null
var _estado_paso: Label = null
var _aviso: Label = null
var _altura: Label = null
var _resumen: PanelContainer = null


func _init(menu: MenuSesion, tutorial: ControladorTutorial) -> void:
	_menu = menu
	_tutorial = tutorial
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var cabecera := HBoxContainer.new()
	var titulos := VBoxContainer.new()
	titulos.add_theme_constant_override("separation", 0)
	titulos.add_child(ComponentesUI.etiqueta("TUTORIAL PARA PRINCIPIANTES · %s" % GestorSesion.alumno.to_upper(), "Rotulo"))
	titulos.add_child(ComponentesUI.etiqueta("Aprende paso a paso", "Titulo"))
	cabecera.add_child(titulos)
	cabecera.add_child(ComponentesUI.expansor())
	var superados := 0
	for k in _tutorial.numero_pasos():
		superados += 1 if _tutorial.esta_superado(k) else 0
	_resumen = ComponentesUI.chip("%d de %d superados" % [superados, _tutorial.numero_pasos()],
		TemaIndustrial.BIEN if _tutorial.todos_superados() else TemaIndustrial.ACENTO)
	_resumen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecera.add_child(_resumen)
	add_child(cabecera)

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 28)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cuerpo)
	var desplazable := ScrollContainer.new()
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 10)
	desplazable.add_child(lista)
	cuerpo.add_child(desplazable)
	for k in _tutorial.numero_pasos():
		var paso := _tutorial.paso(k)
		var b := ComponentesUI.opcion("%d · %s" % [k + 1, paso.titulo], "", _grupo)
		b.custom_minimum_size.y = 100.0
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_elegir.bind(k))
		botones_paso.append(b)
		lista.add_child(b)

	var detalle := VBoxContainer.new()
	detalle.add_theme_constant_override("separation", 6)
	detalle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo_paso = ComponentesUI.etiqueta("", "Subtitulo", true)
	_instrucciones = ComponentesUI.etiqueta("", "Secundario", true)
	_instrucciones.add_theme_color_override("font_color", TemaIndustrial.TEXTO)
	objetivo = ComponentesUI.etiqueta("", "Secundario", true)
	_estado_paso = ComponentesUI.etiqueta("", "Secundario", true)
	detalle.add_child(_titulo_paso)
	detalle.add_child(_instrucciones)
	detalle.add_child(ComponentesUI.separador_vertical(4.0))
	detalle.add_child(ComponentesUI.etiqueta("PARA SUPERARLO", "Rotulo"))
	detalle.add_child(objetivo)
	detalle.add_child(ComponentesUI.separador_vertical(4.0))
	detalle.add_child(_estado_paso)
	var desplazable_detalle := ScrollContainer.new()
	desplazable_detalle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable_detalle.add_child(detalle)
	var tarjeta := ComponentesUI.tarjeta(desplazable_detalle)
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tarjeta.size_flags_stretch_ratio = 1.25
	cuerpo.add_child(tarjeta)

	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 12)
	boton_salir = ComponentesUI.boton("Salir del tutorial")
	boton_salir.custom_minimum_size.x = 300.0
	boton_salir.pressed.connect(_salir)
	pie.add_child(boton_salir)
	pie.add_child(ComponentesUI.expansor())
	pie.add_child(_controles_altura())
	pie.add_child(ComponentesUI.expansor())
	_aviso = ComponentesUI.etiqueta("", "Secundario", true)
	_aviso.custom_minimum_size.x = 150.0
	_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aviso.add_theme_color_override("font_color", TemaIndustrial.AVISO)
	pie.add_child(_aviso)
	boton_empezar = ComponentesUI.boton("Empezar paso", "BotonPrimario", 86.0)
	boton_empezar.custom_minimum_size.x = 300.0
	boton_empezar.pressed.connect(_empezar)
	pie.add_child(boton_empezar)
	add_child(pie)

	GestorSesion.altura_soporte_cambiada.connect(_al_cambiar_altura)
	var elegido := _tutorial.indice_paso if _tutorial.paso(_tutorial.indice_paso) != null else _tutorial.paso_recomendado()
	if elegido >= 0 and elegido < botones_paso.size():
		botones_paso[elegido].button_pressed = true
	_actualizar()


func _elegir(indice: int) -> void:
	_tutorial.seleccionar_paso(indice)
	_actualizar()


func _empezar() -> void:
	_tutorial.empezar_paso(_tutorial.indice_paso)


func _salir() -> void:
	if _tutorial.salir():
		_menu.ir_a_paso(MenuSesion.PASO_ALUMNO)


func _actualizar() -> void:
	for k in botones_paso.size():
		var detalle := botones_paso[k].find_child("Detalle", true, false) as Label
		if detalle == null:
			continue
		var texto := ""
		var color := TemaIndustrial.TEXTO_SECUNDARIO
		if _tutorial.esta_superado(k):
			texto = "Superado"
			color = TemaIndustrial.BIEN
		elif _tutorial.esta_desbloqueado(k):
			texto = "Pendiente" if _tutorial.intentos(k) == 0 else "Pendiente · %d %s" % [
				_tutorial.intentos(k), "intento" if _tutorial.intentos(k) == 1 else "intentos"]
		else:
			texto = "Bloqueado: supera antes el paso %d" % k
			color = TemaIndustrial.TEXTO_APAGADO
		detalle.text = texto
		detalle.add_theme_color_override("font_color", color)
	_al_cambiar_altura(GestorSesion.altura_soporte_m)
	var indice := _tutorial.indice_paso
	var paso := _tutorial.paso(indice)
	if paso == null:
		boton_empezar.disabled = true
		return
	_titulo_paso.text = "Paso %d · %s" % [indice + 1, paso.titulo]
	_instrucciones.text = paso.instrucciones
	objetivo.text = PantallasTutorial.texto_objetivo(paso)
	var intentos := _tutorial.intentos(indice)
	if _tutorial.esta_superado(indice):
		_estado_paso.text = "Ya lo has superado (%d %s). Puedes repetirlo para practicar." % [intentos, "intento" if intentos == 1 else "intentos"]
		_estado_paso.add_theme_color_override("font_color", TemaIndustrial.BIEN)
	elif intentos > 0:
		_estado_paso.text = "Llevas %d %s." % [intentos, "intento" if intentos == 1 else "intentos"]
		_estado_paso.add_theme_color_override("font_color", TemaIndustrial.TEXTO_SECUNDARIO)
	else:
		_estado_paso.text = ""
	var desbloqueado := _tutorial.esta_desbloqueado(indice)
	boton_empezar.disabled = not desbloqueado or not GestorSesion.requisitos_pendientes().is_empty()
	_aviso.text = "" if desbloqueado else "Supera antes el paso %d." % indice
	boton_empezar.text = ("Repetir paso" if _tutorial.esta_superado(indice) else "Empezar paso").to_upper()


func _controles_altura() -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	var bajar := ComponentesUI.boton("−")
	bajar.custom_minimum_size.x = 76.0
	bajar.pressed.connect(func() -> void: GestorSesion.ajustar_altura_soporte(-1))
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 0)
	var rotulo := ComponentesUI.etiqueta("ALTURA PIEZA", "Rotulo")
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_altura = ComponentesUI.etiqueta("—", "Dato")
	_altura.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_altura.custom_minimum_size.x = 150.0
	columna.add_child(rotulo)
	columna.add_child(_altura)
	var subir := ComponentesUI.boton("+")
	subir.custom_minimum_size.x = 76.0
	subir.pressed.connect(func() -> void: GestorSesion.ajustar_altura_soporte(1))
	fila.add_child(bajar)
	fila.add_child(columna)
	fila.add_child(subir)
	return fila


func _al_cambiar_altura(altura_m: float) -> void:
	_altura.text = "%s m" % FormatoUI.decimal(altura_m, 2)
