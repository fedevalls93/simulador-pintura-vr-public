extends PasoAsistente
## Paso «Equipo»: la pistola (data/pistolas/), la boquilla que se le monta (las de su ficha; la de serie lo dice) y
## la presión de aire de partida (− / +, con el paso y el rango de data/ajustes_pistola/ y data/ajustes_pintura/).
## Es lo que hoy se elige como equipo; la mezcla y la viscosidad siguen en «Antes de pintar» (rutina/). Lo elegido
## se pone ya en la pistola de la escena (contexto "pistola", gun/), para que lo que se ve sea lo que se usará, y
## al empezar se vuelve a poner (EleccionPractica.aplicar_a_pistola).

## Id de la pistola -> botón.
var botones_pistola: Dictionary = {}
## Diámetro ("1.3") -> botón.
var botones_boquilla: Dictionary = {}
var etiqueta_presion: Label = null
var boton_menos: Button = null
var boton_mas: Button = null
var _boquillas: GridContainer = null
var _grupo_pistola := ButtonGroup.new()
var _grupo_boquilla := ButtonGroup.new()


func construir() -> void:
	add_child(ComponentesUI.etiqueta(texto("pistola"), "Rotulo"))
	var pistolas := ComponentesUI.rejilla(2, 12)
	for id in Fichas.listar(Fichas.CARPETA_PISTOLAS):
		var ficha_pistola := Fichas.pistola(id)
		if ficha_pistola == null:
			continue
		var detalle := texto("de_serie") if id == GestorSesion.configuracion.pistola_id else ""
		var b := ComponentesUI.opcion(ficha_pistola.nombre, detalle, _grupo_pistola)
		b.name = "Pistola_%s" % id
		b.pressed.connect(_elegir_pistola.bind(id))
		b.set_pressed_no_signal(id == eleccion.pistola_id)
		botones_pistola[id] = b
		pistolas.add_child(b)
	add_child(pistolas)
	add_child(ComponentesUI.etiqueta(texto("boquilla"), "Rotulo"))
	_boquillas = ComponentesUI.rejilla(6, 10)
	add_child(_boquillas)
	add_child(ComponentesUI.etiqueta(texto("presion"), "Rotulo"))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	boton_menos = ComponentesUI.boton("−", "", TemaIndustrial.ALTO_MIN_BOTON)
	boton_menos.name = "PresionMenos"
	boton_menos.custom_minimum_size.x = 96.0
	boton_menos.pressed.connect(_ajustar_presion.bind(-1))
	etiqueta_presion = ComponentesUI.etiqueta("", "Dato")
	etiqueta_presion.custom_minimum_size.x = 220.0
	etiqueta_presion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boton_mas = ComponentesUI.boton("+", "", TemaIndustrial.ALTO_MIN_BOTON)
	boton_mas.name = "PresionMas"
	boton_mas.custom_minimum_size.x = 96.0
	boton_mas.pressed.connect(_ajustar_presion.bind(1))
	fila.add_child(boton_menos)
	fila.add_child(etiqueta_presion)
	fila.add_child(boton_mas)
	add_child(fila)
	_construir_boquillas()
	_refrescar_presion()
	_poner_en_la_pistola()


func listo() -> bool:
	return eleccion.equipo_listo()


func pista() -> String:
	return texto("falta_equipo")


func _construir_boquillas() -> void:
	for hijo in _boquillas.get_children():
		_boquillas.remove_child(hijo)
		hijo.queue_free()
	botones_boquilla.clear()
	var ficha_pistola := eleccion.pistola()
	if ficha_pistola == null:
		return
	for diametro in ficha_pistola.boquillas():
		var de_serie := absf(diametro - ficha_pistola.diametro_boquilla_mm) < 0.001
		var b := ComponentesUI.opcion("%s mm" % FormatoUI.decimal(diametro, 1), texto("de_serie") if de_serie else "", _grupo_boquilla)
		b.name = "Boquilla_%s" % String.num(diametro, 1).replace(".", "_")
		b.pressed.connect(_elegir_boquilla.bind(diametro))
		b.set_pressed_no_signal(absf(diametro - eleccion.boquilla_mm) < 0.001)
		botones_boquilla[String.num(diametro, 1)] = b
		_boquillas.add_child(b)


func _elegir_pistola(id: String) -> void:
	eleccion.elegir_pistola(id)
	_construir_boquillas()
	_poner_en_la_pistola()
	avisar_cambio()


func _elegir_boquilla(diametro: float) -> void:
	eleccion.elegir_boquilla(diametro)
	_poner_en_la_pistola()
	avisar_cambio()


func _ajustar_presion(pasos: int) -> void:
	var ajustes := AjustesPintura.por_defecto()
	var paso := AjustesPistola.por_defecto().paso_presion_bar
	eleccion.elegir_presion(snappedf(ajustes.presion_admitida(eleccion.presion_bar + pasos * paso), 0.01))
	_refrescar_presion()
	_poner_en_la_pistola()
	avisar_cambio()


func _refrescar_presion() -> void:
	var ajustes := AjustesPintura.por_defecto()
	etiqueta_presion.text = "%s bar" % FormatoUI.decimal(eleccion.presion_bar, 1)
	boton_menos.disabled = eleccion.presion_bar <= ajustes.presion_minima_bar + 0.001
	boton_mas.disabled = eleccion.presion_bar >= ajustes.presion_maxima_bar - 0.001


func _poner_en_la_pistola() -> void:
	eleccion.aplicar_a_pistola(asistente.contexto.get("pistola"))
