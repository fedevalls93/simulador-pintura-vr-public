class_name MarcoMenu
extends VBoxContainer
## Marco común de TODOS los menús del simulador (portada, pasos del menú, resultados,
## tutorial, pausa, menú de mano, Repetir sesiones…), igual en VR y en escritorio:
##
##   ┌──────────────────────────────────────────────┐
##   │ Título                          [barra_titulo]│
##   │ ┌──────────────────────────────────────────┐ │
##   │ │ contenido (se desplaza si no cabe:       │ │
##   │ │ nunca se corta)                 ▼ MÁS    │ │
##   │ └──────────────────────────────────────────┘ │
##   │ (aviso de cambios sin aceptar)               │
##   │ [‹ ATRÁS]      [pie_centro]        [ACEPTAR] │
##   └──────────────────────────────────────────────┘
##
## Cada pantalla pone su contenido en `contenido` (o en `barra_titulo` / `pie_centro`) y
## dice qué hacen Atrás y Aceptar con poner_atras() / poner_aceptar(). Los mandos y el
## teclado llegan aquí por InterfazSesion (o la portada): atras(), aceptar(),
## desplazar() y ajustar(), con los botones de data/controles/ (A = Aceptar, B = Atrás,
## los dos joysticks desplazan; Esc, Intro, flechas y rueda en el PC).
##
## Atrás no borra lo elegido (los pasos guardan sus valores en GestorSesion). Si la
## pantalla dice que hay cambios sin aceptar (vigilar_cambios()), el primer Atrás lo avisa
## y el segundo vuelve.

const GRUPO := &"marcos_menu"
## Alto por defecto de los botones del pie (px de la maqueta; ≥ 64 para el rayo).
const ALTO_PIE := 84.0
## Cuánto baja la lista con cada paso del joystick (px de la maqueta).
const PASO_DESPLAZAMIENTO_PX := 90.0
const TEXTO_ATRAS := "‹  Atrás"
const AVISO_CAMBIOS := "Tienes cambios sin aceptar. Pulsa Atrás otra vez para salir sin guardarlos, o Aceptar para guardarlos."

var etiqueta_titulo: Label = null
## Fila del título: aquí se pueden añadir controles a la derecha del título.
var barra_titulo: HBoxContainer = null
var desplazable: ScrollContainer = null
## Donde va el contenido de la pantalla.
var contenido: VBoxContainer = null
## "▼ MÁS ABAJO": se ve cuando hay contenido por debajo de lo que se ve.
var indicador_mas: Label = null
var pie: HBoxContainer = null
## Entre Atrás y Aceptar: botones y avisos propios de la pantalla.
var pie_centro: HBoxContainer = null
var boton_atras: Button = null
var boton_aceptar: Button = null
var aviso_cambios: Label = null
## Joystick arriba/abajo (pasos: +1 = siguiente/abajo) y izquierda/derecha (+1 = más) en
## pantallas con una fila elegida (menú de mano, opciones de la portada). Devuelven true
## si lo han usado; si no, arriba/abajo desplaza la lista.
var al_mover_seleccion: Callable = Callable()
var al_ajustar_seleccion: Callable = Callable()
## La pantalla está saliendo (animación): ya no recibe mandos ni teclas.
var retirado: bool = false

var _al_atras: Callable = Callable()
var _al_aceptar: Callable = Callable()
var _hay_cambios: Callable = Callable()
var _aviso_mostrado: bool = false
var _zona: Control = null


## texto_titulo: "" = sin fila de título. alto_pie: alto de los botones Atrás y Aceptar.
func _init(texto_titulo: String = "", alto_pie: float = ALTO_PIE) -> void:
	add_to_group(GRUPO)
	add_theme_constant_override("separation", 10)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	barra_titulo = HBoxContainer.new()
	barra_titulo.name = "BarraTitulo"
	barra_titulo.add_theme_constant_override("separation", 14)
	etiqueta_titulo = ComponentesUI.etiqueta(texto_titulo, "Titulo")
	etiqueta_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiqueta_titulo.clip_text = true
	etiqueta_titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	barra_titulo.add_child(etiqueta_titulo)
	barra_titulo.visible = not texto_titulo.is_empty()
	add_child(barra_titulo)

	_zona = Control.new()
	_zona.name = "Zona"
	_zona.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_zona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_zona)
	desplazable = ScrollContainer.new()
	desplazable.name = "Desplazable"
	desplazable.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.follow_focus = true
	_zona.add_child(desplazable)
	contenido = VBoxContainer.new()
	contenido.name = "Contenido"
	contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenido.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_theme_constant_override("separation", 14)
	desplazable.add_child(contenido)
	indicador_mas = ComponentesUI.etiqueta("▼  MÁS ABAJO", "Rotulo")
	indicador_mas.name = "IndicadorMas"
	indicador_mas.add_theme_color_override("font_color", TemaIndustrial.SOBRE_ACENTO)
	indicador_mas.add_theme_stylebox_override("normal", TemaIndustrial.caja(TemaIndustrial.ACENTO, Color.TRANSPARENT, 0, 4, 12, 2))
	indicador_mas.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	indicador_mas.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	indicador_mas.grow_vertical = Control.GROW_DIRECTION_BEGIN
	indicador_mas.offset_right = -TemaIndustrial.ANCHO_BARRA_DESPLAZAMIENTO - 8.0
	indicador_mas.visible = false
	_zona.add_child(indicador_mas)
	var barra := desplazable.get_v_scroll_bar()
	barra.changed.connect(_actualizar_indicador)
	barra.value_changed.connect(func(_v: float) -> void: _actualizar_indicador())
	_zona.resized.connect(_actualizar_indicador)
	# La zona mide lo que quede: el contenido nunca empuja al pie fuera del panel.
	_zona.custom_minimum_size = Vector2(0.0, 0.0)

	aviso_cambios = ComponentesUI.etiqueta("", "Secundario", true)
	aviso_cambios.name = "AvisoCambios"
	aviso_cambios.add_theme_color_override("font_color", TemaIndustrial.AVISO)
	aviso_cambios.visible = false
	add_child(aviso_cambios)

	pie = HBoxContainer.new()
	pie.name = "Pie"
	pie.add_theme_constant_override("separation", 12)
	boton_atras = ComponentesUI.boton(TEXTO_ATRAS, "", alto_pie)
	boton_atras.name = "Atras"
	boton_atras.custom_minimum_size.x = 170.0
	boton_atras.size_flags_vertical = Control.SIZE_SHRINK_END
	boton_atras.pressed.connect(atras)
	boton_atras.visible = false
	pie.add_child(boton_atras)
	pie_centro = HBoxContainer.new()
	pie_centro.name = "PieCentro"
	pie_centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie_centro.add_theme_constant_override("separation", 10)
	pie_centro.alignment = BoxContainer.ALIGNMENT_CENTER
	pie.add_child(pie_centro)
	boton_aceptar = ComponentesUI.boton("Aceptar", "BotonPrimario", alto_pie)
	boton_aceptar.name = "Aceptar"
	boton_aceptar.custom_minimum_size.x = 240.0
	boton_aceptar.size_flags_vertical = Control.SIZE_SHRINK_END
	boton_aceptar.pressed.connect(aceptar)
	boton_aceptar.visible = false
	pie.add_child(boton_aceptar)
	add_child(pie)


func _ready() -> void:
	_actualizar_indicador.call_deferred()


# --- Configuración (la llama cada pantalla) ----------------------------------------------

## Qué hace Atrás. texto: el del botón (siempre empieza por "‹"). Sin acción posible (p. ej.
## sin portada a la que volver) se deja el botón apagado con habilitado = false.
func poner_atras(accion: Callable, texto: String = "Atrás", habilitado: bool = true) -> void:
	_al_atras = accion
	boton_atras.text = ("‹  " + texto).to_upper()
	boton_atras.visible = true
	boton_atras.disabled = not habilitado or not accion.is_valid()


## Pantalla sin Atrás (la primera de un asistente): el botón no se ve y B / Esc no hacen nada.
func quitar_atras() -> void:
	_al_atras = Callable()
	boton_atras.visible = false


## Qué hace Aceptar (la decisión de la pantalla: Siguiente, Empezar, Confirmar…).
func poner_aceptar(accion: Callable, texto: String = "Aceptar", variacion: String = "BotonPrimario") -> void:
	_al_aceptar = accion
	boton_aceptar.text = texto.to_upper()
	boton_aceptar.theme_type_variation = variacion
	boton_aceptar.visible = true


## Pantalla sin decisión que aceptar (solo se elige de una lista, o se cambia en el momento).
func quitar_aceptar() -> void:
	_al_aceptar = Callable()
	boton_aceptar.visible = false


## consulta() -> bool: true si hay algo elegido que todavía no se ha aceptado.
func vigilar_cambios(consulta: Callable) -> void:
	_hay_cambios = consulta


func poner_titulo(texto: String) -> void:
	etiqueta_titulo.text = texto
	barra_titulo.visible = not texto.is_empty() or barra_titulo.get_child_count() > 1


# --- Mandos y teclado --------------------------------------------------------------------

func tiene_atras() -> bool:
	return boton_atras.visible and not boton_atras.disabled and _al_atras.is_valid()


func tiene_aceptar() -> bool:
	return boton_aceptar.visible and not boton_aceptar.disabled and _al_aceptar.is_valid()


## Atrás (botón, B del mando, Esc). Devuelve true si ha hecho algo.
func atras() -> bool:
	if not tiene_atras():
		return false
	if _hay_cambios.is_valid() and bool(_hay_cambios.call()) and not _aviso_mostrado:
		_aviso_mostrado = true
		aviso_cambios.text = AVISO_CAMBIOS
		aviso_cambios.visible = true
		return true
	_ocultar_aviso()
	_al_atras.call()
	return true


## Aceptar (botón, A del mando, Intro). Devuelve true si ha hecho algo.
func aceptar() -> bool:
	if not tiene_aceptar():
		return false
	_ocultar_aviso()
	_al_aceptar.call()
	return true


## Joystick arriba/abajo o rueda sin rayo: pasos > 0 = hacia abajo (como la lista).
## Con una fila elegida (al_mover_seleccion) la mueve; si no, desplaza la lista que
## pueda moverse (primero las de dentro, luego la de todo el marco).
func desplazar(pasos: int) -> bool:
	if pasos == 0:
		return false
	if al_mover_seleccion.is_valid() and bool(al_mover_seleccion.call(pasos)):
		return true
	for lista in desplazables():
		if mover_desplazable(lista, pasos):
			return true
	return false


## Joystick sobre un punto del panel (px de la maqueta): desplaza la lista que haya bajo
## ese punto (la más interior que pueda moverse); si no hay ninguna, como desplazar().
func desplazar_en(punto: Vector2, pasos: int) -> bool:
	if pasos == 0:
		return false
	var candidatas := desplazables().filter(
			func(lista: ScrollContainer) -> bool: return lista.get_global_rect().has_point(punto))
	for lista: ScrollContainer in candidatas:
		if mover_desplazable(lista, pasos):
			return true
	return desplazar(pasos)


## Joystick izquierda/derecha: ajusta el valor de la fila elegida (si la pantalla tiene).
func ajustar(pasos: int) -> bool:
	return pasos != 0 and al_ajustar_seleccion.is_valid() and bool(al_ajustar_seleccion.call(pasos))


## Contenedores desplazables visibles del marco: primero los de dentro (del más interior al
## más exterior) y al final el del marco.
func desplazables() -> Array[ScrollContainer]:
	var salida: Array[ScrollContainer] = []
	var interiores := contenido.find_children("*", "ScrollContainer", true, false)
	interiores.reverse()
	for nodo in interiores:
		var lista := nodo as ScrollContainer
		if lista != null and lista.is_visible_in_tree():
			salida.append(lista)
	salida.append(desplazable)
	return salida


## Mueve una lista pasos × PASO_DESPLAZAMIENTO_PX. Devuelve true si se ha movido.
static func mover_desplazable(lista: ScrollContainer, pasos: int) -> bool:
	var barra := lista.get_v_scroll_bar()
	var antes := barra.value
	barra.value = clampf(antes + pasos * PASO_DESPLAZAMIENTO_PX, barra.min_value, maxf(barra.max_value - barra.page, barra.min_value))
	return not is_equal_approx(barra.value, antes)


## true si el contenido no cabe y hay que desplazarse para verlo todo.
func hay_desplazamiento() -> bool:
	var barra := desplazable.get_v_scroll_bar()
	return barra.max_value - barra.page > 1.0


# --- Búsqueda ------------------------------------------------------------------------------

## El marco que manda ahora dentro de `raiz` (la pantalla visible de un panel), o null.
static func activo_en(raiz: Node) -> MarcoMenu:
	if raiz == null or not raiz.is_inside_tree():
		return null
	var elegido: MarcoMenu = null
	for nodo in raiz.get_tree().get_nodes_in_group(GRUPO):
		var marco := nodo as MarcoMenu
		if marco == null or marco.retirado or not marco.is_visible_in_tree():
			continue
		if marco == raiz or raiz.is_ancestor_of(marco):
			elegido = marco
	return elegido


func _ocultar_aviso() -> void:
	_aviso_mostrado = false
	aviso_cambios.visible = false


func _actualizar_indicador() -> void:
	if indicador_mas == null or desplazable == null:
		return
	var barra := desplazable.get_v_scroll_bar()
	indicador_mas.visible = barra.max_value - barra.page - barra.value > 4.0
