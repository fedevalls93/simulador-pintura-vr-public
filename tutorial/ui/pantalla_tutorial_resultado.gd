class_name PantallaTutorialResultado
extends VBoxContainer
## Al terminar un intento de un paso del tutorial: si se ha superado y por qué
## (con los números), y qué hacer ahora: repetir, pasar al siguiente, volver a la
## lista o salir. En el paso de la pieza entera, la pieza alterna sola entre el
## acabado y el mapa de espesor (lo hace GestorSesion en resultados).

var titulo: Label = null
var lineas: PackedStringArray = PackedStringArray()
var superado: bool = false
var boton_volver: Button = null
var boton_repetir: Button = null
## Siguiente paso, o "Salir del tutorial" si era el último y está todo superado.
var boton_siguiente: Button = null

var _menu: MenuSesion = null
var _tutorial: ControladorTutorial = null


func _init(menu: MenuSesion, tutorial: ControladorTutorial) -> void:
	_menu = menu
	_tutorial = tutorial
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var resultado := _tutorial.resultado_del_intento()
	var indice: int = resultado.get("indice", _tutorial.indice_paso)
	var paso := _tutorial.paso(indice)
	superado = bool(resultado.get("superado", false))
	lineas = resultado.get("lineas", PackedStringArray())
	var ultimo := indice >= _tutorial.numero_pasos() - 1
	var completado := superado and ultimo and _tutorial.todos_superados()

	add_child(ComponentesUI.etiqueta("TUTORIAL · PASO %d DE %d · %s" % [
		indice + 1, _tutorial.numero_pasos(), paso.titulo.to_upper() if paso != null else ""], "Rotulo"))
	var texto_titulo := "Todavía no"
	if completado:
		texto_titulo = "¡Tutorial completado!"
	elif superado:
		texto_titulo = "¡Paso superado!"
	titulo = ComponentesUI.etiqueta(texto_titulo, "Titulo")
	titulo.add_theme_font_size_override("font_size", 64)
	titulo.add_theme_color_override("font_color", TemaIndustrial.BIEN if superado else TemaIndustrial.AVISO)
	add_child(titulo)
	var explicacion := "Sigue con el paso siguiente o repítelo para afianzarlo."
	if completado:
		explicacion = "Has superado todos los pasos. Ya puedes hacer prácticas normales y, cuando te veas preparado, el examen."
	elif not superado:
		explicacion = "No pasa nada: repítelo fijándote en esto."
	elif ultimo:
		explicacion = "Te queda algún paso anterior por superar: vuelve a la lista."
	add_child(ComponentesUI.etiqueta(explicacion, "Subtitulo", true))

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	for linea in lineas:
		var etiqueta := ComponentesUI.etiqueta(linea, "Secundario", true)
		etiqueta.add_theme_color_override("font_color", TemaIndustrial.TEXTO)
		columna.add_child(etiqueta)
	if lineas.is_empty():
		columna.add_child(ComponentesUI.etiqueta("Sin datos de este intento.", "Secundario", true))
	var desplazable := ScrollContainer.new()
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazable.add_child(columna)
	var tarjeta := ComponentesUI.tarjeta(desplazable)
	tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(tarjeta)

	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 14)
	boton_volver = ComponentesUI.boton("Ver los pasos")
	boton_volver.custom_minimum_size.x = 280.0
	boton_volver.pressed.connect(func() -> void: GestorSesion.volver_al_menu())
	pie.add_child(boton_volver)
	pie.add_child(ComponentesUI.expansor())
	boton_repetir = ComponentesUI.boton("Repetir paso", "BotonPrimario" if not superado else "", 86.0)
	boton_repetir.custom_minimum_size.x = 280.0
	boton_repetir.pressed.connect(func() -> void: _tutorial.empezar_paso(indice))
	pie.add_child(boton_repetir)
	if completado:
		boton_siguiente = ComponentesUI.boton("Salir del tutorial", "BotonPrimario", 86.0)
		boton_siguiente.pressed.connect(_salir)
	elif superado and not ultimo:
		boton_siguiente = ComponentesUI.boton("Siguiente paso", "BotonPrimario", 86.0)
		boton_siguiente.pressed.connect(func() -> void: _tutorial.empezar_paso(indice + 1))
	if boton_siguiente != null:
		boton_siguiente.custom_minimum_size.x = 320.0
		pie.add_child(boton_siguiente)
	add_child(pie)


func _salir() -> void:
	if _tutorial.salir():
		_menu.ir_a_paso(MenuSesion.PASO_ALUMNO)
