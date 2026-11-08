class_name PantallaRepeticiones
extends VBoxContainer
## "Repetir sesiones" (desde la portada): lista de las prácticas guardadas que tienen
## grabación, de la más reciente a la más antigua. Al elegir una se reproduce en la
## cabina (replay/) y esta pantalla enseña sus controles; al cerrarla vuelve la lista.

## Prácticas que se enseñan como mucho (las más recientes).
const MAXIMO := 30

## Intentos con grabación: cada uno {"intento": Dictionary, "ruta": String}.
var entradas: Array[Dictionary] = []
## Un botón por entrada, en el mismo orden.
var botones: Array[Button] = []
var boton_volver: Button = null
var panel_repeticion: PanelRepeticion = null
var lista: VBoxContainer = null

var _menu: MenuSesion = null
var _repeticion: Repeticion = null
var _contenedor_lista: Control = null


func _init(menu: MenuSesion) -> void:
	_menu = menu
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_repeticion = Repeticion.buscar(Engine.get_main_loop() as SceneTree)
	_contenedor_lista = VBoxContainer.new()
	_contenedor_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_contenedor_lista.add_theme_constant_override("separation", 12)
	add_child(_contenedor_lista)
	var cabecera := HBoxContainer.new()
	cabecera.add_child(ComponentesUI.etiqueta("Repetir sesiones", "Titulo"))
	cabecera.add_child(ComponentesUI.expansor())
	boton_volver = ComponentesUI.boton("Ir a la práctica", "", 70.0)
	boton_volver.custom_minimum_size.x = 260.0
	boton_volver.pressed.connect(_volver)
	cabecera.add_child(boton_volver)
	_contenedor_lista.add_child(cabecera)
	_contenedor_lista.add_child(ComponentesUI.etiqueta(
			"Elige una práctica: la pistola repite los movimientos y la pintura va apareciendo como se echó. "
			+ "Joystick del mando libre (o rueda): bajar por la lista.", "Secundario", true))
	var desplazable := ScrollContainer.new()
	desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 8)
	desplazable.add_child(lista)
	_contenedor_lista.add_child(desplazable)
	_rellenar()
	if _repeticion != null:
		panel_repeticion = PanelRepeticion.new(_repeticion, "Volver a la lista")
		panel_repeticion.visible = false
		add_child(panel_repeticion)
		_repeticion.abierta.connect(_al_abrir)
		_repeticion.cerrada.connect(_al_cerrar)


## Intentos del historial que tienen grabación (del más reciente al más antiguo).
static func intentos_con_grabacion(historial: Array[Dictionary], maximo: int = MAXIMO) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	for k in range(historial.size() - 1, -1, -1):
		var intento := historial[k]
		var ruta := GrabacionRepeticion.ruta_junto_a_informe(str(intento.get("informe", "")))
		if ruta.is_empty() or not FileAccess.file_exists(ruta):
			continue
		salida.append({"intento": intento, "ruta": ruta})
		if salida.size() >= maximo:
			break
	return salida


## Reproduce la práctica k de la lista. Devuelve false si no se puede.
func abrir(k: int) -> bool:
	if _repeticion == null or k < 0 or k >= entradas.size() or not _repeticion.puede_abrir():
		return false
	return _repeticion.abrir_fichero(str(entradas[k]["ruta"]))


func _rellenar() -> void:
	entradas = intentos_con_grabacion(GestorSesion.historial)
	if entradas.is_empty():
		lista.add_child(ComponentesUI.etiqueta(
				"Todavía no hay prácticas grabadas. Se graban solas al terminar cada práctica con nota.",
				"Subtitulo", true))
		return
	for k in entradas.size():
		var intento: Dictionary = entradas[k]["intento"]
		var nota := ""
		if intento.has("nota"):
			nota = " · nota %s" % FormatoUI.decimal(float(intento["nota"]), 1)
		var texto := "%s · %s · %s%s" % [str(intento.get("alumno", "")), str(intento.get("pieza_nombre", "")),
				FormatoUI.fecha_corta(str(intento.get("fecha_iso", ""))), nota]
		var boton := ComponentesUI.boton(texto, "", 66.0)
		boton.text = texto
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.clip_text = true
		boton.pressed.connect(abrir.bind(k))
		botones.append(boton)
		lista.add_child(boton)


func _al_abrir(_grabacion: GrabacionRepeticion) -> void:
	_contenedor_lista.visible = false
	panel_repeticion.visible = true


func _al_cerrar() -> void:
	_contenedor_lista.visible = true
	panel_repeticion.visible = false


func _volver() -> void:
	if _repeticion != null and _repeticion.esta_abierta():
		_repeticion.cerrar()
	_menu.salir_de_repeticiones()
