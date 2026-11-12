class_name MenuPausa
extends Control
## Menú de pausa: se abre con el botón de menú del mando izquierdo (Esc en escritorio)
## y solo cuando el alumno se quita las gafas. Lo monta InterfazSesion en su propio
## panel flotante, delante del alumno.
##
##   Continuar ......... cierra el menú; la pistola no pinta hasta soltar el gatillo.
##   Reiniciar pieza ... anula el intento (cancelado) y empieza otro con la pieza limpia.
##   Cambiar de pieza .. anula el intento y vuelve al menú, en el paso de la pieza.
##   Ajustes ........... volumen, mano dominante y estatura (los mismos de la portada).
##   Terminar práctica . termina el intento y lo evalúa (como el botón Terminar).
##   Volver a la portada (solo si se entró desde la portada).
## Las opciones que borran o terminan el intento piden confirmación.
## Mientras está abierto la práctica está en pausa (GestorSesion): el reloj no corre,
## tampoco en examen.
## Cada pantalla (inicio, ajustes, confirmar) es un MarcoMenu (ui/comun/marco_menu.gd):
## en inicio Atrás = Continuar; en ajustes Atrás vuelve a inicio; al confirmar, Atrás =
## "No, volver" y Aceptar = "Sí". marco_activo() da el de la pantalla que se ve.

## Pide cerrar el menú (Continuar).
signal continuar_pedido
## Pide volver al menú en el paso de la pieza (tras anular el intento).
signal cambiar_pieza_pedido
## Pide medir la estatura con las gafas (pantalla de ajustes).
signal medir_estatura_pedido

const PANTALLA_INICIO := &"inicio"
const PANTALLA_AJUSTES := &"ajustes"
const PANTALLA_CONFIRMAR := &"confirmar"

const OPCION_CONTINUAR := &"continuar"
const OPCION_REINICIAR := &"reiniciar"
const OPCION_CAMBIAR_PIEZA := &"cambiar_pieza"
const OPCION_AJUSTES := &"ajustes"
const OPCION_TERMINAR := &"terminar"
const OPCION_PORTADA := &"portada"

const TEXTOS := {
	OPCION_CONTINUAR: "Continuar",
	OPCION_REINICIAR: "Reiniciar pieza",
	OPCION_CAMBIAR_PIEZA: "Cambiar de pieza",
	OPCION_AJUSTES: "Ajustes",
	OPCION_TERMINAR: "Terminar práctica",
	OPCION_PORTADA: "Volver a la portada",
}
const CONFIRMACIONES := {
	OPCION_REINICIAR: "Se borra lo pintado y empiezas otra vez la misma pieza. El intento queda como cancelado.",
	OPCION_CAMBIAR_PIEZA: "Se anula este intento (queda como cancelado) y vuelves a elegir pieza.",
	OPCION_TERMINAR: "Se termina el intento y se evalúa tal como está.",
	OPCION_PORTADA: "Se anula el intento en curso (queda como cancelado) y vuelves a la portada.",
}

var pantalla: StringName = PANTALLA_INICIO
## Id de opción -> Button (pantalla de inicio).
var botones: Dictionary = {}
var etiqueta_motivo: Label = null
var etiqueta_reloj: Label = null
var panel_ajustes: PanelAjustesJugador = null
var boton_confirmar: Button = null
var boton_cancelar: Button = null
var etiqueta_confirmacion: Label = null
## Opción pendiente de confirmar.
var opcion_pendiente: StringName = &""
## Con gafas: botón "Medir" en ajustes.
var con_gafas: bool = false

var _contenido: MarginContainer = null
var _inicio: MarcoMenu = null
var _ajustes: MarcoMenu = null
var _confirmar: MarcoMenu = null


func _init(vr: bool = false) -> void:
	con_gafas = vr


func _ready() -> void:
	theme = TemaIndustrial.tema()
	var fondo := Panel.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	columna.add_theme_constant_override("separation", 0)
	add_child(columna)
	columna.add_child(ComponentesUI.FranjaSeguridad.new(10.0))
	_contenido = MarginContainer.new()
	_contenido.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right", "top", "bottom"]:
		_contenido.add_theme_constant_override("margin_" + lado, 48)
	columna.add_child(_contenido)
	_inicio = _crear_inicio()
	_ajustes = _crear_ajustes()
	_confirmar = _crear_confirmar()
	for p in [_inicio, _ajustes, _confirmar]:
		_contenido.add_child(p)
	GestorSesion.estado_cambiado.connect(func(_e: StringName) -> void: refrescar())
	mostrar_pantalla(PANTALLA_INICIO)


## Al abrir: motivo de la pausa automática ("" si la ha abierto el alumno).
func preparar(motivo: String) -> void:
	etiqueta_motivo.text = motivo
	etiqueta_motivo.visible = not motivo.is_empty()
	mostrar_pantalla(PANTALLA_INICIO)


## El marco de la pantalla que se ve (para Atrás, Aceptar y los joysticks).
func marco_activo() -> MarcoMenu:
	match pantalla:
		PANTALLA_AJUSTES:
			return _ajustes
		PANTALLA_CONFIRMAR:
			return _confirmar
	return _inicio


func mostrar_pantalla(nueva: StringName) -> void:
	pantalla = nueva
	if _inicio == null:
		return
	_inicio.visible = nueva == PANTALLA_INICIO
	_ajustes.visible = nueva == PANTALLA_AJUSTES
	_confirmar.visible = nueva == PANTALLA_CONFIRMAR
	refrescar()


## Qué opciones se pueden usar ahora (según la fase de la práctica).
func refrescar() -> void:
	if botones.is_empty():
		return
	var en_marcha := GestorSesion.practica_en_marcha()
	var estado := GestorSesion.estado
	(botones[OPCION_REINICIAR] as Button).disabled = not en_marcha
	(botones[OPCION_TERMINAR] as Button).disabled = GestorSesion.estado != GestorSesion.ESTADO_PINTANDO
	(botones[OPCION_CAMBIAR_PIEZA] as Button).disabled = estado == GestorSesion.ESTADO_EVALUANDO \
			or estado == GestorSesion.ESTADO_RECUPERANDO
	(botones[OPCION_PORTADA] as Button).visible = MenuSesion.hay_portada()
	(botones[OPCION_PORTADA] as Button).disabled = estado == GestorSesion.ESTADO_EVALUANDO \
			or estado == GestorSesion.ESTADO_RECUPERANDO
	if not en_marcha:
		etiqueta_reloj.text = "No hay ningún intento en marcha."
	elif GestorSesion.modo == GestorSesion.MODO_EXAMEN:
		etiqueta_reloj.text = "Modo examen: el reloj está parado; el tiempo en pausa no cuenta."
	else:
		etiqueta_reloj.text = "El reloj está parado mientras estás en pausa."


## Pulsa una opción (lo mismo que el botón). Las que borran o terminan, piden confirmar.
func elegir(opcion: StringName) -> void:
	var boton: Button = botones.get(opcion)
	if boton != null and (boton.disabled or not boton.visible):
		return
	match opcion:
		OPCION_CONTINUAR:
			continuar_pedido.emit()
		OPCION_AJUSTES:
			mostrar_pantalla(PANTALLA_AJUSTES)
		_:
			if CONFIRMACIONES.has(opcion):
				opcion_pendiente = opcion
				etiqueta_confirmacion.text = CONFIRMACIONES[opcion]
				boton_confirmar.text = String(TEXTOS[opcion]).to_upper()
				mostrar_pantalla(PANTALLA_CONFIRMAR)


## Hace la opción pendiente de confirmar.
func confirmar() -> void:
	var opcion := opcion_pendiente
	opcion_pendiente = &""
	mostrar_pantalla(PANTALLA_INICIO)
	match opcion:
		OPCION_REINICIAR:
			if GestorSesion.reiniciar_pieza():
				continuar_pedido.emit()
		OPCION_CAMBIAR_PIEZA:
			if GestorSesion.cambiar_de_pieza():
				cambiar_pieza_pedido.emit()
				continuar_pedido.emit()
		OPCION_TERMINAR:
			if GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA):
				continuar_pedido.emit()
		OPCION_PORTADA:
			continuar_pedido.emit()
			EventBus.menu_principal_pedido.emit()


func cancelar_confirmacion() -> void:
	opcion_pendiente = &""
	mostrar_pantalla(PANTALLA_INICIO)


func _crear_inicio() -> MarcoMenu:
	var marco := MarcoMenu.new("Pausa")
	marco.name = "Inicio"
	etiqueta_motivo = ComponentesUI.etiqueta("", "Subtitulo", true)
	etiqueta_motivo.add_theme_color_override("font_color", TemaIndustrial.AVISO)
	etiqueta_motivo.visible = false
	marco.contenido.add_child(etiqueta_motivo)
	etiqueta_reloj = ComponentesUI.etiqueta("", "Secundario", true)
	marco.contenido.add_child(etiqueta_reloj)
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 16)
	rejilla.add_theme_constant_override("v_separation", 14)
	rejilla.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for opcion: StringName in [OPCION_CONTINUAR, OPCION_AJUSTES, OPCION_REINICIAR, OPCION_CAMBIAR_PIEZA,
			OPCION_TERMINAR, OPCION_PORTADA]:
		var variacion := "BotonPrimario" if opcion == OPCION_CONTINUAR else ""
		var boton := ComponentesUI.boton(TEXTOS[opcion], variacion, 92.0)
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.pressed.connect(elegir.bind(opcion))
		botones[opcion] = boton
		rejilla.add_child(boton)
	marco.contenido.add_child(rejilla)
	marco.contenido.add_child(ComponentesUI.etiqueta(
			"Botón de menú del mando izquierdo o B (Esc en el PC): continuar. Al volver, la pistola no pinta hasta que sueltes el gatillo.",
			"Secundario", true))
	marco.poner_atras(elegir.bind(OPCION_CONTINUAR), "Continuar")
	return marco


func _crear_ajustes() -> MarcoMenu:
	var marco := MarcoMenu.new("Ajustes")
	marco.name = "Ajustes"
	panel_ajustes = PanelAjustesJugador.new(null, con_gafas)
	panel_ajustes.medir_estatura_pedido.connect(func() -> void: medir_estatura_pedido.emit())
	marco.contenido.add_child(panel_ajustes)
	# Se guardan solos: no hay nada que aceptar.
	marco.pie_centro.add_child(ComponentesUI.etiqueta("SE GUARDAN SOLOS", "Rotulo"))
	marco.poner_atras(mostrar_pantalla.bind(PANTALLA_INICIO))
	return marco


func _crear_confirmar() -> MarcoMenu:
	var marco := MarcoMenu.new("¿Seguro?", 92.0)
	marco.name = "Confirmar"
	etiqueta_confirmacion = ComponentesUI.etiqueta("", "Subtitulo", true)
	etiqueta_confirmacion.size_flags_vertical = Control.SIZE_EXPAND_FILL
	marco.contenido.add_child(etiqueta_confirmacion)
	marco.poner_atras(cancelar_confirmacion, "No, volver")
	boton_cancelar = marco.boton_atras
	boton_cancelar.custom_minimum_size.x = 300.0
	marco.poner_aceptar(confirmar, "Sí", "BotonPeligro")
	boton_confirmar = marco.boton_aceptar
	boton_confirmar.custom_minimum_size.x = 380.0
	return marco
