class_name TecladoVirtual
extends VBoxContainer
## Teclado en pantalla para escribir con el rayo del mando (en VR no hay teclado).
## Escribe en el LineEdit `destino`. Pone mayúscula al empezar cada palabra.

signal texto_cambiado(texto: String)

const FILAS := [
	["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
	["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"],
	["A", "S", "D", "F", "G", "H", "J", "K", "L", "Ñ"],
	["Z", "X", "C", "V", "B", "N", "M", "Á", "É", "Í"],
]
const EXTRA := ["Ó", "Ú", "Ü", "-", "."]

var destino: LineEdit = null


func _init(campo: LineEdit = null) -> void:
	destino = campo
	add_theme_constant_override("separation", 8)
	for fila: Array in FILAS:
		add_child(_fila(fila))
	var ultima := HBoxContainer.new()
	ultima.add_theme_constant_override("separation", 8)
	for letra: String in EXTRA:
		ultima.add_child(_tecla(letra))
	var espacio := _tecla_especial("ESPACIO", _pulsar.bind(" "))
	espacio.size_flags_stretch_ratio = 3.0
	ultima.add_child(espacio)
	var borrar := _tecla_especial("BORRAR", _borrar)
	borrar.size_flags_stretch_ratio = 2.0
	ultima.add_child(borrar)
	add_child(ultima)


func _fila(letras: Array) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	for letra: String in letras:
		fila.add_child(_tecla(letra))
	return fila


func _tecla(letra: String) -> Button:
	return _boton(letra, _pulsar.bind(letra))


func _tecla_especial(texto: String, accion: Callable) -> Button:
	var b := _boton(texto, accion)
	b.add_theme_font_override("font", TemaIndustrial.fuente_condensada())
	return b


func _boton(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.theme_type_variation = "Tecla"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, TemaIndustrial.ALTO_MIN_BOTON)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ComponentesUI.avisar_al_pulsar(b)
	b.pressed.connect(accion)
	return b


## Escribe una letra (minúscula salvo al empezar palabra).
func _pulsar(letra: String) -> void:
	if destino == null:
		return
	var texto := destino.text
	if destino.max_length > 0 and texto.length() >= destino.max_length:
		return
	if letra != " " and letra.length() == 1:
		var empieza_palabra := texto.is_empty() or texto.ends_with(" ") or texto.ends_with("-")
		letra = letra.to_upper() if empieza_palabra else letra.to_lower()
	if letra == " " and (texto.is_empty() or texto.ends_with(" ")):
		return
	destino.text = texto + letra
	destino.caret_column = destino.text.length()
	texto_cambiado.emit(destino.text)


func _borrar() -> void:
	if destino == null or destino.text.is_empty():
		return
	destino.text = destino.text.left(destino.text.length() - 1)
	destino.caret_column = destino.text.length()
	texto_cambiado.emit(destino.text)
