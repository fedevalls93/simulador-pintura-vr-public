class_name PantallaTutorialResultado
extends MarcoMenu
## Al terminar un intento de un paso del tutorial: si se ha superado y por qué
## (con los números), y qué hacer ahora: repetir, pasar al siguiente, volver a la
## lista o salir. En el paso de la pieza entera, la pieza alterna sola entre el
## acabado y el mapa de espesor (lo hace GestorSesion en resultados).
## Navegación (MarcoMenu de ui/): Atrás = Ver los pasos; Aceptar = Siguiente paso (o
## Salir del tutorial al completarlo); si no hay siguiente, Aceptar = Repetir paso.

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
	super()
	_menu = menu
	_tutorial = tutorial
	var resultado := _tutorial.resultado_del_intento()
	var indice: int = resultado.get("indice", _tutorial.indice_paso)
	var paso := _tutorial.paso(indice)
	superado = bool(resultado.get("superado", false))
	lineas = resultado.get("lineas", PackedStringArray())
	var ultimo := indice >= _tutorial.numero_pasos() - 1
	var completado := superado and ultimo and _tutorial.todos_superados()

	contenido.add_child(ComponentesUI.etiqueta("TUTORIAL · PASO %d DE %d · %s" % [
		indice + 1, _tutorial.numero_pasos(), paso.titulo.to_upper() if paso != null else ""], "Rotulo"))
	var texto_titulo := "Todavía no"
	if completado:
		texto_titulo = "¡Tutorial completado!"
	elif superado:
		texto_titulo = "¡Paso superado!"
	titulo = ComponentesUI.etiqueta(texto_titulo, "Titulo")
	titulo.add_theme_font_size_override("font_size", 64)
	titulo.add_theme_color_override("font_color", TemaIndustrial.BIEN if superado else TemaIndustrial.AVISO)
	contenido.add_child(titulo)
	var explicacion := "Sigue con el paso siguiente o repítelo para afianzarlo."
	if completado:
		explicacion = "Has superado todos los pasos. Ya puedes hacer prácticas normales y, cuando te veas preparado, el examen."
	elif not superado:
		explicacion = "No pasa nada: repítelo fijándote en esto."
	elif ultimo:
		explicacion = "Te queda algún paso anterior por superar: vuelve a la lista."
	contenido.add_child(ComponentesUI.etiqueta(explicacion, "Subtitulo", true))

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	for linea in lineas:
		var etiqueta := ComponentesUI.etiqueta(linea, "Secundario", true)
		etiqueta.add_theme_color_override("font_color", TemaIndustrial.TEXTO)
		columna.add_child(etiqueta)
	if lineas.is_empty():
		columna.add_child(ComponentesUI.etiqueta("Sin datos de este intento.", "Secundario", true))
	var lista_lineas := ScrollContainer.new()
	lista_lineas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista_lineas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista_lineas.custom_minimum_size.y = 160.0
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_lineas.add_child(columna)
	var tarjeta := ComponentesUI.tarjeta(lista_lineas)
	tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(tarjeta)

	poner_atras(func() -> void: GestorSesion.volver_al_menu(), "Ver los pasos")
	boton_volver = boton_atras
	boton_volver.custom_minimum_size.x = 260.0
	var repetir := func() -> void: _tutorial.empezar_paso(indice)
	if completado:
		poner_aceptar(_salir, "Salir del tutorial")
		boton_siguiente = boton_aceptar
	elif superado and not ultimo:
		poner_aceptar(func() -> void: _tutorial.empezar_paso(indice + 1), "Siguiente paso")
		boton_siguiente = boton_aceptar
	if boton_siguiente != null:
		boton_siguiente.custom_minimum_size.x = 300.0
		boton_repetir = ComponentesUI.boton("Repetir paso", "", MarcoMenu.ALTO_PIE)
		boton_repetir.custom_minimum_size.x = 260.0
		boton_repetir.pressed.connect(repetir)
		pie_centro.add_child(boton_repetir)
	else:
		poner_aceptar(repetir, "Repetir paso")
		boton_repetir = boton_aceptar
		boton_repetir.custom_minimum_size.x = 280.0


func _salir() -> void:
	if _tutorial.salir():
		_menu.ir_a_paso(MenuSesion.PASO_ALUMNO)
