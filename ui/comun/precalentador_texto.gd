class_name PrecalentadorTexto
extends RefCounted
## Prepara por adelantado los glifos (las letras ya dibujadas) de las fuentes del tema en
## cada tamaño que usan los menús, un tamaño por frame mientras se está en el menú.
##
## La primera vez que sale una letra en un tamaño, Godot la dibuja en ese momento; una
## pantalla nueva (resultados, con la nota en letra enorme) dibujaba de golpe decenas de
## letras en el mismo frame que se construía: parte del tirón al cambiar de pantalla y
## al salir los resultados (docs/rendimiento.md). Con esto ya están dibujadas.
## Solo usa el servidor de texto (TextLine): no crea nodos ni toca la GPU.

## Letras, números y signos que salen en los menús.
const LETRAS := "0123456789,.:;%/·–—−+-()[]«»¿?¡!µ°² ABCDEFGHIJKLMNÑOPQRSTUVWXYZÁÉÍÓÚÜ" \
		+ "abcdefghijklmnñopqrstuvwxyzáéíóúü"
## Tamaños que se ponen a mano en las pantallas (además de los del tema).
const TAMANOS_EXTRA := [112, 30, 26]

static var _hecho: Dictionary = {}
static var _trabajo: TrabajoRepartido = null


## Empieza a precalentar las fuentes del tema (una vez por tema y programa).
static func lanzar(tema: Theme) -> TrabajoRepartido:
	if tema == null or _hecho.has(tema.get_instance_id()) or (_trabajo != null and not _trabajo.esta_terminado()):
		return _trabajo
	_hecho[tema.get_instance_id()] = true
	var pares := combinaciones(tema)
	_trabajo = TrabajoRepartido.new("menú: precalentar letras", pares.size(),
			func(i: int) -> void: precalentar(pares[i][0], pares[i][1]), 2.0)
	# Uno por frame: cada tamaño nuevo puede costar unos ms en las gafas.
	_trabajo.maximo_pasos_por_frame = 1
	# Al acabar se suelta (si no, se quedaría hasta el cierre con las fuentes dentro).
	_trabajo.terminado.connect(func() -> void: _trabajo = null)
	var trabajo := _trabajo
	_trabajo.iniciar()
	return trabajo


## Pares [fuente, tamaño] distintos que usa el tema (y los tamaños extra con su fuente
## por defecto y la de títulos).
static func combinaciones(tema: Theme) -> Array:
	var vistos := {}
	var pares: Array = []
	var base: Font = tema.default_font if tema.default_font != null else ThemeDB.fallback_font
	for tipo in tema.get_font_size_type_list():
		for nombre in tema.get_font_size_list(tipo):
			var fuente: Font = tema.get_font("font", tipo) if tema.has_font("font", tipo) else base
			_anadir(pares, vistos, fuente, tema.get_font_size(nombre, tipo))
	_anadir(pares, vistos, base, tema.default_font_size)
	for tamano: int in TAMANOS_EXTRA:
		_anadir(pares, vistos, base, tamano)
		for tipo in tema.get_font_type_list():
			_anadir(pares, vistos, tema.get_font("font", tipo), tamano)
	return pares


## Da forma al texto con esa fuente y tamaño (dibuja sus glifos en la caché de la fuente).
static func precalentar(fuente: Font, tamano: int) -> void:
	if fuente == null or tamano <= 0:
		return
	var linea := TextLine.new()
	linea.add_string(LETRAS, fuente, tamano)
	linea.get_size()


static func _anadir(pares: Array, vistos: Dictionary, fuente: Font, tamano: int) -> void:
	if fuente == null or tamano <= 0:
		return
	var clave := "%d|%d" % [fuente.get_instance_id(), tamano]
	if vistos.has(clave):
		return
	vistos[clave] = true
	pares.append([fuente, tamano])
