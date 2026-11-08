class_name PanelAjustesJugador
extends VBoxContainer
## Volumen, mano dominante y estatura del alumno, para el menú de pausa. Cambia la
## misma instancia que la portada (AjustesJugador.compartidos()): un solo sitio donde
## se guardan. Cada cambio se guarda y se aplica en el momento (core/principal pasa la
## mano a la pistola y la estatura a la altura de la pieza cuando se puede).

## Con gafas: el alumno pide medir su estatura con la altura de las gafas.
signal medir_estatura_pedido

var ajustes: AjustesJugador = null
var etiqueta_volumen: Label = null
var boton_volumen_menos: Button = null
var boton_volumen_mas: Button = null
var boton_mano_izquierda: Button = null
var boton_mano_derecha: Button = null
var etiqueta_estatura: Label = null
var boton_estatura_menos: Button = null
var boton_estatura_mas: Button = null
var boton_medir: Button = null


func _init(ajustes_jugador: AjustesJugador = null, con_medir: bool = false) -> void:
	ajustes = ajustes_jugador if ajustes_jugador != null else AjustesJugador.compartidos()
	add_theme_constant_override("separation", 18)
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var fila_volumen := _fila("VOLUMEN")
	boton_volumen_menos = _boton_pequeno("−", func() -> void: ajustes.ajustar_volumen(-1))
	fila_volumen.add_child(boton_volumen_menos)
	etiqueta_volumen = _valor()
	fila_volumen.add_child(etiqueta_volumen)
	boton_volumen_mas = _boton_pequeno("+", func() -> void: ajustes.ajustar_volumen(1))
	fila_volumen.add_child(boton_volumen_mas)

	var fila_mano := _fila("MANO DE LA PISTOLA")
	var grupo := ButtonGroup.new()
	boton_mano_izquierda = _boton_opcion("Izquierda", grupo,
			func() -> void: ajustes.establecer_mano(AjustesJugador.MANO_IZQUIERDA))
	fila_mano.add_child(boton_mano_izquierda)
	boton_mano_derecha = _boton_opcion("Derecha", grupo,
			func() -> void: ajustes.establecer_mano(AjustesJugador.MANO_DERECHA))
	fila_mano.add_child(boton_mano_derecha)

	var fila_estatura := _fila("ESTATURA")
	boton_estatura_menos = _boton_pequeno("−", func() -> void: ajustes.ajustar_estatura(-1))
	fila_estatura.add_child(boton_estatura_menos)
	etiqueta_estatura = _valor()
	fila_estatura.add_child(etiqueta_estatura)
	boton_estatura_mas = _boton_pequeno("+", func() -> void: ajustes.ajustar_estatura(1))
	fila_estatura.add_child(boton_estatura_mas)
	if con_medir:
		boton_medir = ComponentesUI.boton("Medir", "", 64.0)
		boton_medir.custom_minimum_size.x = 150.0
		boton_medir.pressed.connect(func() -> void: medir_estatura_pedido.emit())
		fila_estatura.add_child(boton_medir)
	add_child(ComponentesUI.etiqueta(
			"La mano cambia la pistola de mando (los botones se espejan). La estatura sube o baja la pieza al empezar otra.",
			"Secundario", true))
	ajustes.cambiado.connect(refrescar)
	refrescar()


func refrescar() -> void:
	etiqueta_volumen.text = "%d %%" % roundi(ajustes.volumen * 100.0)
	boton_volumen_menos.disabled = ajustes.volumen <= 0.0
	boton_volumen_mas.disabled = ajustes.volumen >= 1.0
	for par: Array in [[boton_mano_izquierda, AjustesJugador.MANO_IZQUIERDA], [boton_mano_derecha, AjustesJugador.MANO_DERECHA]]:
		var boton: Button = par[0]
		var elegida: bool = ajustes.mano_dominante == par[1]
		boton.set_pressed_no_signal(elegida)
		# La elegida, en amarillo: se ve de un vistazo con las gafas.
		boton.theme_type_variation = "BotonPrimario" if elegida else ""
	etiqueta_estatura.text = "%s m" % FormatoUI.decimal(ajustes.estatura_m, 2)


func _fila(rotulo: String) -> HBoxContainer:
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	caja.add_child(ComponentesUI.etiqueta(rotulo, "Rotulo"))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	caja.add_child(fila)
	add_child(caja)
	return fila


func _valor() -> Label:
	var etiqueta := ComponentesUI.etiqueta("", "Dato")
	etiqueta.custom_minimum_size = Vector2(150.0, 0.0)
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return etiqueta


func _boton_pequeno(texto: String, al_pulsar: Callable) -> Button:
	var boton := ComponentesUI.boton(texto, "", 64.0)
	boton.custom_minimum_size.x = 96.0
	boton.pressed.connect(al_pulsar)
	return boton


func _boton_opcion(texto: String, grupo: ButtonGroup, al_pulsar: Callable) -> Button:
	var boton := ComponentesUI.boton(texto, "", 64.0)
	boton.custom_minimum_size.x = 200.0
	boton.toggle_mode = true
	boton.button_group = grupo
	boton.pressed.connect(al_pulsar)
	return boton
