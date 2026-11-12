class_name TemaIndustrial
extends RefCounted
## Estilo visual de todos los menús (VR y escritorio).
##
## Dirección: panel de mando de una cabina de pintura profesional. Fondo grafito
## oscuro (no deslumbra en las gafas y hace resaltar el texto), texto casi blanco,
## un único color de acento amarillo de seguridad para la acción principal y
## colores de semáforo solo para indicar estado (bien / aviso / mal).
## Tipografía Barlow (inspirada en la rotulación de carreteras: muy legible a
## distancia) y Barlow Condensed en mayúsculas para títulos y botones.
## Tamaños pensados para leer un panel de 0,8 m a 1–1,5 m de distancia en VR.

# --- Paleta ---------------------------------------------------------------------
const FONDO := Color("101316")
const SUPERFICIE := Color("1a1f23")
const SUPERFICIE_ALTA := Color("252b31")
const LINEA := Color("3a434b")
const TEXTO := Color("f1f3f4")
const TEXTO_SECUNDARIO := Color("a7b0b8")
const TEXTO_APAGADO := Color("6c7680")
const ACENTO := Color("f2b705")
const ACENTO_OSCURO := Color("b88a00")
const SOBRE_ACENTO := Color("111111")
const BIEN := Color("3fb950")
const AVISO := Color("f2b705")
const MAL := Color("ef5350")
const INFO := Color("58a6ff")

# --- Tamaños de letra (px del panel) ------------------------------------------------
## Agrandados el 12 nov 2026 (pruebas con gafas: texto apretado). Los mínimos de legibilidad
## (grados visuales a la distancia real de cada panel) están en data/legibilidad/ y los comprueba
## tools/comprobar_menus.sh.
const TAM_CUERPO := 30
const TAM_PEQUENO := 26
const TAM_TITULO := 50
const TAM_SUBTITULO := 34
const TAM_BOTON := 32
const TAM_DATO := 44
const TAM_ENORME := 150
## Alto mínimo de cualquier botón (px de la maqueta): ComponentesUI.boton() no baja de aquí.
## Con los paneles de 1,0 m de ancho y 1280 px (0,78 mm por píxel) a ~1 m son 2,5° o más.
const ALTO_MIN_BOTON := 64.0
## Aire dentro de los botones (px de la maqueta); las teclas del teclado en pantalla, más justas.
const MARGEN_H_BOTON := 24.0
const MARGEN_V_BOTON := 20.0
const MARGEN_H_TECLA := 6.0
## Ancho de las barras de desplazamiento (px de la maqueta del panel).
const ANCHO_BARRA_DESPLAZAMIENTO := 24.0

const RUTA_FUENTES := "res://ui/estilo/fuentes/"

## Escala de letra de las ventanas de escritorio (monitor a 60 cm, no panel a 1,2 m).
const ESCALA_ESCRITORIO := 0.62

static var _tema_cache: Theme = null
static var _tema_escritorio_cache: Theme = null


## Tema compartido (se crea una vez).
static func tema() -> Theme:
	if _tema_cache == null:
		_tema_cache = _crear()
	return _tema_cache


## Mismo estilo con letra más pequeña, para ventanas del PC (panel del profesor).
static func tema_escritorio() -> Theme:
	if _tema_escritorio_cache == null:
		var t := _crear()
		t.default_font_size = roundi(TAM_CUERPO * ESCALA_ESCRITORIO)
		for tipo in t.get_font_size_type_list():
			for nombre in t.get_font_size_list(tipo):
				t.set_font_size(nombre, tipo, roundi(t.get_font_size(nombre, tipo) * ESCALA_ESCRITORIO))
		for tipo in t.get_stylebox_type_list():
			for nombre in t.get_stylebox_list(tipo):
				var caja_estilo := t.get_stylebox(nombre, tipo)
				if caja_estilo is StyleBoxFlat:
					var copia := (caja_estilo as StyleBoxFlat).duplicate() as StyleBoxFlat
					for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
						copia.set_content_margin(lado, copia.get_content_margin(lado) * ESCALA_ESCRITORIO)
					t.set_stylebox(nombre, tipo, copia)
		_tema_escritorio_cache = t
	return _tema_escritorio_cache


static func fuente_texto() -> Font:
	return _fuente("barlow-latin-500-normal.woff2", false)


static func fuente_seminegrita() -> Font:
	return _fuente("barlow-latin-600-normal.woff2", false)


## Barlow Condensed negrita con cifras tabulares (los números no "bailan").
static func fuente_titulo() -> Font:
	return _fuente("barlow-condensed-latin-700-normal.woff2", true)


static func fuente_condensada() -> Font:
	return _fuente("barlow-condensed-latin-600-normal.woff2", true)


## Color de semáforo para un estado de MonitorEnVivo / evaluación.
static func color_estado(estado: StringName) -> Color:
	match estado:
		&"optimo":
			return BIEN
		&"aceptable":
			return AVISO
		&"fuera":
			return MAL
		_:
			return TEXTO_APAGADO


static func _fuente(fichero: String, cifras_tabulares: bool) -> Font:
	var base := load(RUTA_FUENTES + fichero) as Font
	if base == null:
		return ThemeDB.fallback_font
	var variacion := FontVariation.new()
	variacion.base_font = base
	variacion.fallbacks = [ThemeDB.fallback_font]
	if cifras_tabulares:
		var servidor := TextServerManager.get_primary_interface()
		variacion.opentype_features = {servidor.name_to_tag("tnum"): 1}
	return variacion


static func caja(fondo: Color, borde: Color = Color.TRANSPARENT, grosor: int = 0, radio: int = 4,
		margen_h: float = 0.0, margen_v: float = 0.0) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(grosor)
	estilo.set_corner_radius_all(radio)
	estilo.content_margin_left = margen_h
	estilo.content_margin_right = margen_h
	estilo.content_margin_top = margen_v
	estilo.content_margin_bottom = margen_v
	estilo.anti_aliasing = true
	return estilo


static func _crear() -> Theme:
	var t := Theme.new()
	t.default_font = fuente_texto()
	t.default_font_size = TAM_CUERPO

	# Textos.
	t.set_color("font_color", "Label", TEXTO)
	t.set_constant("line_spacing", "Label", 2)
	_variacion_label(t, "Titulo", fuente_titulo(), TAM_TITULO, TEXTO)
	_variacion_label(t, "Subtitulo", fuente_condensada(), TAM_SUBTITULO, TEXTO)
	_variacion_label(t, "Secundario", fuente_texto(), TAM_PEQUENO, TEXTO_SECUNDARIO)
	_variacion_label(t, "Rotulo", fuente_condensada(), TAM_PEQUENO, TEXTO_SECUNDARIO)
	_variacion_label(t, "Dato", fuente_titulo(), TAM_DATO, TEXTO)
	_variacion_label(t, "Enorme", fuente_titulo(), TAM_ENORME, TEXTO)
	t.set_color("default_color", "RichTextLabel", TEXTO)
	t.set_font("normal_font", "RichTextLabel", fuente_texto())
	t.set_font("bold_font", "RichTextLabel", fuente_seminegrita())
	t.set_font_size("normal_font_size", "RichTextLabel", TAM_CUERPO)
	t.set_font_size("bold_font_size", "RichTextLabel", TAM_CUERPO)

	# Contenedores.
	t.set_stylebox("panel", "Panel", caja(FONDO))
	t.set_stylebox("panel", "PanelContainer", caja(FONDO))
	t.set_type_variation("Tarjeta", "PanelContainer")
	t.set_stylebox("panel", "Tarjeta", caja(SUPERFICIE, LINEA, 1, 6, 42, 40))
	t.set_type_variation("Barra", "PanelContainer")
	t.set_stylebox("panel", "Barra", caja(SUPERFICIE, LINEA, 0, 0, 34, 14))
	t.set_type_variation("TarjetaCompacta", "PanelContainer")
	t.set_stylebox("panel", "TarjetaCompacta", caja(SUPERFICIE, LINEA, 1, 6, 28, 24))
	t.set_type_variation("Chip", "PanelContainer")
	t.set_stylebox("panel", "Chip", caja(SUPERFICIE_ALTA, LINEA, 1, 4, 18, 6))
	t.set_constant("separation", "HBoxContainer", 20)
	t.set_constant("separation", "VBoxContainer", 14)
	t.set_constant("h_separation", "GridContainer", 20)
	t.set_constant("v_separation", "GridContainer", 14)

	# Botones: secundario por defecto, primario (amarillo) y peligro.
	_estilo_boton(t, "Button", SUPERFICIE_ALTA, LINEA, TEXTO, SUPERFICIE_ALTA.lightened(0.12))
	t.set_type_variation("BotonPrimario", "Button")
	_estilo_boton(t, "BotonPrimario", ACENTO, ACENTO, SOBRE_ACENTO, ACENTO.lightened(0.15))
	t.set_type_variation("BotonPeligro", "Button")
	_estilo_boton(t, "BotonPeligro", Color("3a1b1b"), MAL, Color("ffd9d6"), Color("4d2222"))
	t.set_type_variation("Opcion", "Button")
	_estilo_boton(t, "Opcion", SUPERFICIE, LINEA, TEXTO, SUPERFICIE_ALTA)
	var opcion_marcada := caja(Color("2a2510"), ACENTO, 3, 6, MARGEN_H_BOTON, MARGEN_V_BOTON)
	t.set_stylebox("pressed", "Opcion", opcion_marcada)
	t.set_stylebox("hover_pressed", "Opcion", opcion_marcada)
	t.set_color("font_pressed_color", "Opcion", TEXTO)
	t.set_color("font_hover_pressed_color", "Opcion", TEXTO)
	t.set_type_variation("Tecla", "Button")
	_estilo_boton(t, "Tecla", SUPERFICIE_ALTA, LINEA, TEXTO, SUPERFICIE_ALTA.lightened(0.12))
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var caja_tecla := (t.get_stylebox(estado, "Tecla") as StyleBoxFlat).duplicate() as StyleBoxFlat
		caja_tecla.content_margin_left = MARGEN_H_TECLA
		caja_tecla.content_margin_right = MARGEN_H_TECLA
		t.set_stylebox(estado, "Tecla", caja_tecla)
	t.set_font("font", "Tecla", fuente_seminegrita())
	t.set_font_size("font_size", "Tecla", TAM_CUERPO)

	# Campo de texto.
	t.set_stylebox("normal", "LineEdit", caja(Color("0b0d0f"), LINEA, 2, 4, 26, 16))
	t.set_stylebox("focus", "LineEdit", caja(Color("0b0d0f"), ACENTO, 3, 4, 26, 16))
	t.set_color("font_color", "LineEdit", TEXTO)
	t.set_color("font_placeholder_color", "LineEdit", TEXTO_APAGADO)
	t.set_color("caret_color", "LineEdit", ACENTO)
	t.set_color("selection_color", "LineEdit", ACENTO_OSCURO)
	t.set_font("font", "LineEdit", fuente_seminegrita())
	t.set_font_size("font_size", "LineEdit", TAM_SUBTITULO)
	t.set_constant("caret_width", "LineEdit", 3)

	# Barras de progreso.
	t.set_stylebox("background", "ProgressBar", caja(Color("0b0d0f"), LINEA, 1, 3))
	t.set_stylebox("fill", "ProgressBar", caja(ACENTO, Color.TRANSPARENT, 0, 3))
	t.set_font_size("font_size", "ProgressBar", TAM_PEQUENO)
	t.set_color("font_color", "ProgressBar", TEXTO)

	# Tabla del historial (panel del profesor).
	t.set_stylebox("panel", "Tree", caja(Color("0b0d0f"), LINEA, 1, 4, 6, 6))
	t.set_stylebox("selected", "Tree", caja(Color("2a2510"), ACENTO, 1, 2))
	t.set_stylebox("selected_focus", "Tree", caja(Color("2a2510"), ACENTO, 2, 2))
	t.set_stylebox("title_button_normal", "Tree", caja(SUPERFICIE_ALTA, LINEA, 0, 0, 8, 6))
	t.set_stylebox("title_button_hover", "Tree", caja(SUPERFICIE_ALTA, LINEA, 0, 0, 8, 6))
	t.set_stylebox("title_button_pressed", "Tree", caja(SUPERFICIE_ALTA, LINEA, 0, 0, 8, 6))
	t.set_color("font_color", "Tree", TEXTO)
	t.set_color("font_selected_color", "Tree", TEXTO)
	t.set_color("title_button_color", "Tree", TEXTO_SECUNDARIO)
	t.set_color("guide_color", "Tree", LINEA)
	t.set_font("title_button_font", "Tree", fuente_condensada())
	t.set_font_size("font_size", "Tree", TAM_PEQUENO + 3)
	t.set_font_size("title_button_font_size", "Tree", TAM_PEQUENO)

	# Barras de desplazamiento: 24 px, para cogerlas con el rayo del mando (con las gafas
	# una de 12 px se escapaba). También se mueven con los joysticks (ui/comun/marco_menu.gd).
	t.set_stylebox("scroll", "VScrollBar", caja(Color("0b0d0f"), Color.TRANSPARENT, 0, 6, ANCHO_BARRA_DESPLAZAMIENTO * 0.5, 0))
	t.set_stylebox("grabber", "VScrollBar", caja(LINEA, Color.TRANSPARENT, 0, 6, ANCHO_BARRA_DESPLAZAMIENTO * 0.5, 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", caja(TEXTO_APAGADO, Color.TRANSPARENT, 0, 6, ANCHO_BARRA_DESPLAZAMIENTO * 0.5, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", caja(ACENTO, Color.TRANSPARENT, 0, 6, ANCHO_BARRA_DESPLAZAMIENTO * 0.5, 0))
	return t


static func _variacion_label(t: Theme, nombre: String, fuente: Font, tamano: int, color: Color) -> void:
	t.set_type_variation(nombre, "Label")
	t.set_font("font", nombre, fuente)
	t.set_font_size("font_size", nombre, tamano)
	t.set_color("font_color", nombre, color)


static func _estilo_boton(t: Theme, tipo: String, fondo: Color, borde: Color, texto: Color, fondo_hover: Color) -> void:
	t.set_stylebox("normal", tipo, caja(fondo, borde, 2, 6, MARGEN_H_BOTON, MARGEN_V_BOTON))
	t.set_stylebox("hover", tipo, caja(fondo_hover, borde.lightened(0.2), 2, 6, MARGEN_H_BOTON, MARGEN_V_BOTON))
	t.set_stylebox("pressed", tipo, caja(fondo.darkened(0.2), borde, 2, 6, MARGEN_H_BOTON, MARGEN_V_BOTON))
	t.set_stylebox("disabled", tipo, caja(fondo.darkened(0.45), LINEA, 1, 6, MARGEN_H_BOTON, MARGEN_V_BOTON))
	t.set_stylebox("focus", tipo, StyleBoxEmpty.new())
	t.set_color("font_color", tipo, texto)
	t.set_color("font_hover_color", tipo, texto)
	t.set_color("font_pressed_color", tipo, texto)
	t.set_color("font_focus_color", tipo, texto)
	t.set_color("font_disabled_color", tipo, TEXTO_APAGADO)
	t.set_font("font", tipo, fuente_condensada())
	t.set_font_size("font_size", tipo, TAM_BOTON)
