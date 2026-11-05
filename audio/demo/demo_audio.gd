extends Node3D
## Demostración de audio/ en el Mac, sin gafas: para escuchar los sonidos y ajustar
## los volúmenes de data/audio/por_defecto.tres.
##
## Con el ratón, en el simulador, el gatillo pasa por el tramo de "solo aire" en
## unos 25 ms y no da tiempo a oírlo; aquí el gatillo es un deslizador.
##
##   Deslizador "Gatillo"      0 = suelto, 1 = a fondo. El primer tramo es solo aire.
##   Deslizador "Caudal"       regulador de caudal de la pistola (aguja).
##   Deslizador "Distancia"    de la boquilla al oído (el sonido es 3D).
##   Deslizador "Lado"         la boquilla a la izquierda o a la derecha de la cabeza.
##   Espacio (mantener)        gatillo a fondo.
##   Botón "Vaciar calderín"   el compresor arranca ya.
##   Cualquier botón           hace el clic de los menús.
##
## Simula la pistola con los mismos cálculos que gun/ (CalculosPistola y las
## fichas de data/) y lo publica por EventBus, como la pistola de verdad.

const ID_PISTOLA := "hvlp_gravedad_1_3"
const RUTA_AJUSTES_PISTOLA := "res://data/ajustes_pistola/por_defecto.tres"

@onready var _camara: Camera3D = $Camara
@onready var _audio: AudioCabina = $AudioCabina

var _ficha: FichaPistola
var _ajustes_pistola: AjustesPistola
var _gatillo: HSlider
var _caudal: HSlider
var _distancia: HSlider
var _lado: HSlider
var _estado: Label
var _tiempo_s: float = 0.0
var _pulsado_anterior: bool = false


func _ready() -> void:
	_ficha = Fichas.pistola(ID_PISTOLA)
	_ajustes_pistola = load(RUTA_AJUSTES_PISTOLA) as AjustesPistola
	_crear_interfaz()
	# Como al empezar una práctica: el audio toma el caudal máximo de la ficha.
	EventBus.sesion_iniciada.emit("demo_audio", Fichas.pieza("panel_plano"),
			Fichas.producto("imprimacion_epoxi"), _ficha)


func _physics_process(delta: float) -> void:
	_tiempo_s += delta
	var apertura := 1.0 if Input.is_physical_key_pressed(KEY_SPACE) else _gatillo.value
	var t := TelemetriaPistola.new()
	t.tiempo_s = _tiempo_s
	t.apertura_gatillo = apertura
	t.gatillo_pulsado = CalculosPistola.sale_pintura(_ajustes_pistola, apertura)
	t.caudal_ml_min = CalculosPistola.caudal_ml_min(_ficha, _ajustes_pistola, apertura, _caudal.value)
	t.regulacion_caudal = _caudal.value
	# Boquilla delante de la cámara, a la distancia y hacia el lado elegidos.
	var angulo := deg_to_rad(_lado.value)
	var local := Vector3(sin(angulo), -0.2, -cos(angulo)).normalized() * _distancia.value
	t.posicion_boquilla_m = _camara.global_transform * local
	t.direccion = -_camara.global_basis.z
	if t.gatillo_pulsado != _pulsado_anterior:
		_pulsado_anterior = t.gatillo_pulsado
		EventBus.gatillo_cambiado.emit(t.gatillo_pulsado, t)
	EventBus.telemetria_pistola_actualizada.emit(t)
	_mostrar_estado(t)


func _mostrar_estado(t: TelemetriaPistola) -> void:
	var modelo := _audio.obtener_modelo_pistola()
	var compresor := _audio.obtener_compresor()
	var fase := "suelto"
	if t.gatillo_pulsado:
		fase = "aire + pintura"
	elif t.apertura_gatillo > 0.0:
		fase = "solo aire"
	_estado.text = "\n".join([
		"Gatillo: %d %% (%s)   Caudal: %d ml/min" % [roundi(t.apertura_gatillo * 100.0), fase, roundi(t.caudal_ml_min)],
		"Aire: volumen %.2f, tono %.2f   Pintura: volumen %.2f, tono %.2f" % [
				modelo.volumen_aire, modelo.tono_aire, modelo.volumen_pintura, modelo.tono_pintura],
		"Compresor: %s, calderín %d %%" % ["en marcha" if compresor.en_marcha else "parado", roundi(compresor.calderin * 100.0)],
		"Sonidos: %s" % ("listos" if _audio.sonidos_listos() else "generando…"),
	])


func _crear_interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 24)
	panel.custom_minimum_size = Vector2(620, 0)
	capa.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	panel.add_child(caja)
	var titulo := Label.new()
	titulo.text = "Sonido del simulador (data/audio/por_defecto.tres)"
	caja.add_child(titulo)
	_gatillo = _deslizador(caja, "Gatillo (espacio = a fondo)", 0.0, 1.0, 0.0, 0.01)
	_caudal = _deslizador(caja, "Caudal (regulador)", _ajustes_pistola.regulacion_caudal_minima,
			_ajustes_pistola.regulacion_caudal_maxima, _ajustes_pistola.regulacion_caudal_inicial, 0.05)
	_distancia = _deslizador(caja, "Distancia boquilla–oído (m)", 0.2, 3.0, 0.5, 0.05)
	_lado = _deslizador(caja, "Lado (°, − izquierda, + derecha)", -90.0, 90.0, 20.0, 5.0)
	var botones := HBoxContainer.new()
	caja.add_child(botones)
	var solo_aire := Button.new()
	solo_aire.text = "Solo aire (5 %)"
	solo_aire.pressed.connect(func() -> void: _gatillo.value = 0.05)
	botones.add_child(solo_aire)
	var soltar := Button.new()
	soltar.text = "Soltar"
	soltar.pressed.connect(func() -> void: _gatillo.value = 0.0)
	botones.add_child(soltar)
	var vaciar := Button.new()
	vaciar.text = "Vaciar calderín"
	vaciar.pressed.connect(func() -> void: _audio.obtener_compresor().calderin = 0.0)
	botones.add_child(vaciar)
	_estado = Label.new()
	caja.add_child(_estado)


func _deslizador(caja: VBoxContainer, texto: String, minimo: float, maximo: float, valor: float, paso: float) -> HSlider:
	var fila := HBoxContainer.new()
	caja.add_child(fila)
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.custom_minimum_size = Vector2(300, 0)
	fila.add_child(etiqueta)
	var deslizador := HSlider.new()
	deslizador.min_value = minimo
	deslizador.max_value = maximo
	deslizador.step = paso
	deslizador.value = valor
	deslizador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(deslizador)
	return deslizador
