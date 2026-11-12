class_name PantallaRepeticiones
extends MarcoMenu
## "Repetir sesiones" (desde la portada): lista de las prácticas guardadas que tienen
## grabación, de la más reciente a la más antigua. Al elegir una se reproduce en la
## cabina (replay/) y esta pantalla enseña sus controles; al cerrarla vuelve la lista.
## Atrás: con una repetición abierta, la cierra (vuelve a la lista); si no, a la portada
## (o, sin portada, al menú de la práctica). No hay Aceptar: se elige de la lista.

## Prácticas que se enseñan como mucho (las más recientes), en dos columnas: las que caben
## en el panel a la vez, sin desplazar (las demás siguen en el historial y en los informes).
const MAXIMO := 8

## Intentos con grabación: cada uno {"intento": Dictionary, "ruta": String}.
var entradas: Array[Dictionary] = []
## Un botón por entrada, en el mismo orden.
var botones: Array[Button] = []
var boton_volver: Button = null
var panel_repeticion: PanelRepeticion = null
var lista: GridContainer = null

var _menu: MenuSesion = null
var _repeticion: Repeticion = null
var _contenedor_lista: Control = null


func _init(menu: MenuSesion) -> void:
	super("Repetir sesiones")
	_menu = menu
	_repeticion = Repeticion.buscar(Engine.get_main_loop() as SceneTree)
	_contenedor_lista = VBoxContainer.new()
	_contenedor_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_contenedor_lista.add_theme_constant_override("separation", 12)
	contenido.add_child(_contenedor_lista)
	boton_volver = ComponentesUI.boton("Ir a la práctica", "", MarcoMenu.ALTO_PIE)
	boton_volver.custom_minimum_size.x = 260.0
	boton_volver.pressed.connect(_volver)
	pie_centro.add_child(boton_volver)
	_contenedor_lista.add_child(ComponentesUI.etiqueta(
			"Elige una práctica: la pistola repite los movimientos y la pintura va apareciendo como se echó.",
			"Secundario", true))
	var lista_desplazable := ListaCompleta.new()
	lista_desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista_desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista_desplazable.custom_minimum_size.y = 220.0
	lista = ComponentesUI.rejilla(2, 8)
	lista_desplazable.add_child(lista)
	_contenedor_lista.add_child(lista_desplazable)
	_rellenar()
	poner_atras(_atras, "Portada" if MenuSesion.hay_portada() else "Práctica")
	if _repeticion != null:
		panel_repeticion = PanelRepeticion.new(_repeticion, "Volver a la lista")
		panel_repeticion.visible = false
		contenido.add_child(panel_repeticion)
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
		lista.columns = 1
		lista.add_child(ComponentesUI.etiqueta(
				"Todavía no hay prácticas grabadas. Se graban solas al terminar cada práctica con nota.",
				"Subtitulo", true))
		return
	for k in entradas.size():
		var intento: Dictionary = entradas[k]["intento"]
		var nota := ""
		if intento.has("nota"):
			nota = " · nota %s" % FormatoUI.decimal(float(intento["nota"]), 1)
		# Dos líneas: quién y cuándo (con la nota) y, debajo, la pieza: así el texto cabe entero.
		var texto := "%s · %s%s\n%s" % [str(intento.get("alumno", "")),
				FormatoUI.fecha_corta(str(intento.get("fecha_iso", ""))), nota, str(intento.get("pieza_nombre", ""))]
		var boton := ComponentesUI.boton(texto, "", 92.0)
		boton.text = texto
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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


func _atras() -> void:
	if _repeticion != null and _repeticion.esta_abierta():
		_repeticion.cerrar()
	elif MenuSesion.hay_portada():
		_menu.salir_a_portada()
	else:
		_volver()


func _volver() -> void:
	if _repeticion != null and _repeticion.esta_abierta():
		_repeticion.cerrar()
	_menu.salir_de_repeticiones()
