class_name BotonMenuPrincipal
extends Button
## Botón grande del menú principal, dibujado a mano con el estilo de TemaIndustrial.
##
## Con el rayo o el ratón encima: se aclara, crece una barra amarilla a la izquierda, el
## número se pone amarillo y el texto se desplaza un poco. Al pulsarlo da un destello
## amarillo. Si la opción no está disponible ("Próximamente") se ve apagado, con su
## etiqueta a la derecha, y al pulsarlo se sacude en vez de hacer nada.

## El rayo o el ratón entra en el botón.
signal resaltado(id: StringName)
## Se ha pulsado estando deshabilitado.
signal pulsado_no_disponible(id: StringName)

const ALTO := 74.0
const VELOCIDAD_FOCO := 9.0
const DURACION_ENTRADA_S := 0.32

var id: StringName = &""
var titulo: String = ""
var numero: String = ""
var disponible: bool = true
## Texto de la etiqueta de la derecha si no está disponible ("Próximamente", "Solo en el PC").
var estado_texto: String = ""
## Rojo al resaltar (Salir).
var peligro: bool = false
## 0 = reposo, 1 = resaltado (animado).
var foco: float = 0.0

var _foco_objetivo: float = 0.0
var _destello: float = 0.0
var _sacudida: float = 0.0
var _entrada: float = 1.0
var _espera_entrada: float = 0.0

static var _fuente_titulo: Font = null
static var _fuente_rotulo: Font = null


func _init(id_opcion: StringName, texto: String, numero_opcion: String, esta_disponible: bool,
		texto_estado: String = "", es_peligro: bool = false) -> void:
	id = id_opcion
	titulo = texto
	numero = numero_opcion
	disponible = esta_disponible
	estado_texto = texto_estado
	peligro = es_peligro
	name = "Boton_" + String(id_opcion)
	text = ""
	flat = true
	disabled = not disponible
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0.0, ALTO)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = ""
	mouse_entered.connect(_al_entrar)
	mouse_exited.connect(func() -> void: _foco_objetivo = 0.0)
	pressed.connect(func() -> void: _destello = 1.0)
	gui_input.connect(_al_recibir_entrada)
	if _fuente_titulo == null:
		_fuente_titulo = TemaIndustrial.fuente_condensada()
		_fuente_rotulo = TemaIndustrial.fuente_condensada()


## Animación de entrada (aparece desde la izquierda) tras "retraso" segundos.
func animar_entrada(retraso: float) -> void:
	_entrada = 0.0
	_espera_entrada = retraso
	set_process(true)


## Marca el botón como resaltado sin pasar el ratón (p. ej. la opción por defecto).
func resaltar(activo: bool) -> void:
	_foco_objetivo = 1.0 if activo else 0.0
	set_process(true)


func _process(delta: float) -> void:
	var cambiado := false
	if _espera_entrada > 0.0:
		_espera_entrada -= delta
	elif _entrada < 1.0:
		_entrada = minf(1.0, _entrada + delta / DURACION_ENTRADA_S)
		cambiado = true
	if not is_equal_approx(foco, _foco_objetivo):
		foco = move_toward(foco, _foco_objetivo, delta * VELOCIDAD_FOCO)
		cambiado = true
	if _destello > 0.0:
		_destello = maxf(0.0, _destello - delta * 3.5)
		cambiado = true
	if _sacudida > 0.0:
		_sacudida = maxf(0.0, _sacudida - delta * 2.8)
		cambiado = true
	if cambiado:
		queue_redraw()
	elif _espera_entrada <= 0.0:
		set_process(false)


func _al_entrar() -> void:
	_foco_objetivo = 1.0
	set_process(true)
	resaltado.emit(id)


func _al_recibir_entrada(evento: InputEvent) -> void:
	var clic := evento as InputEventMouseButton
	if disabled and clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT:
		_sacudida = 1.0
		set_process(true)
		pulsado_no_disponible.emit(id)


func _draw() -> void:
	var e := 1.0 - pow(1.0 - _entrada, 3.0)
	var desplazamiento := -46.0 * (1.0 - e) + sin(_sacudida * 26.0) * 9.0 * _sacudida
	draw_set_transform(Vector2(desplazamiento, 0.0))
	var opacidad := e
	var f := foco * foco * (3.0 - 2.0 * foco)
	var acento := TemaIndustrial.MAL if peligro else TemaIndustrial.ACENTO
	if not disponible:
		acento = TemaIndustrial.TEXTO_APAGADO
	var caja := Rect2(Vector2.ZERO, size)

	var fondo := TemaIndustrial.SUPERFICIE.lerp(TemaIndustrial.SUPERFICIE_ALTA, f * (1.0 if disponible else 0.6))
	fondo = fondo.lerp(acento, _destello * 0.85)
	fondo.a = opacidad
	var borde := TemaIndustrial.LINEA.lerp(acento, f * 0.7)
	borde.a = opacidad
	draw_style_box(TemaIndustrial.caja(fondo, borde, 2, 6), caja)
	var barra := acento
	barra.a = opacidad
	if f > 0.01:
		draw_rect(Rect2(0.0, 0.0, 8.0 * f, size.y), barra)

	var x := 26.0 + 10.0 * f
	var base := size.y * 0.5 + 11.0
	var color_numero := TemaIndustrial.TEXTO_APAGADO.lerp(acento, f if disponible else 0.0)
	color_numero.a = opacidad
	draw_string(_fuente_rotulo, Vector2(x, base - 2.0), numero, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color_numero)
	x += 44.0
	var color_texto := TemaIndustrial.TEXTO if disponible else TemaIndustrial.TEXTO_APAGADO
	color_texto = color_texto.lerp(TemaIndustrial.SOBRE_ACENTO, _destello * 0.9)
	color_texto.a = opacidad
	var color_icono := TemaIndustrial.TEXTO_SECUNDARIO.lerp(TemaIndustrial.TEXTO, f) if disponible else TemaIndustrial.TEXTO_APAGADO
	color_icono = color_icono.lerp(TemaIndustrial.SOBRE_ACENTO, _destello * 0.9)
	color_icono.a = opacidad
	IconosMenu.dibujar(self, id, Rect2(x, size.y * 0.5 - 17.0, 34.0, 34.0), color_icono, 2.6)
	x += 54.0
	draw_string(_fuente_titulo, Vector2(x, base), titulo.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, color_texto)

	if not disponible and not estado_texto.is_empty():
		var etiqueta := estado_texto.to_upper()
		var ancho := _fuente_rotulo.get_string_size(etiqueta, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var chip := Rect2(size.x - ancho - 52.0, size.y * 0.5 - 16.0, ancho + 28.0, 32.0)
		var fondo_chip := TemaIndustrial.SUPERFICIE_ALTA.lerp(Color("2a2510"), f)
		fondo_chip.a = opacidad
		var borde_chip := TemaIndustrial.LINEA.lerp(TemaIndustrial.ACENTO_OSCURO, f)
		borde_chip.a = opacidad
		draw_style_box(TemaIndustrial.caja(fondo_chip, borde_chip, 1, 4), chip)
		var color_chip := TemaIndustrial.TEXTO_SECUNDARIO.lerp(TemaIndustrial.ACENTO, f)
		color_chip.a = opacidad
		draw_string(_fuente_rotulo, Vector2(chip.position.x + 14.0, chip.position.y + 23.0), etiqueta,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 19, color_chip)
	elif disponible:
		# Flecha que entra al resaltar.
		var color_flecha := acento.lerp(TemaIndustrial.SOBRE_ACENTO, _destello)
		color_flecha.a = opacidad * f
		var punta := Vector2(size.x - 30.0 + 8.0 * f, size.y * 0.5)
		draw_polyline(PackedVector2Array([punta + Vector2(-11.0, -13.0), punta, punta + Vector2(-11.0, 13.0)]),
			color_flecha, 4.0, true)
	draw_set_transform(Vector2.ZERO)
