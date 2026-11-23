class_name PantallaEntreCapas
extends MarcoMenu
## Sistema de pintado, entre una capa y la siguiente (GestorSesion.ESTADO_ENTRE_CAPAS):
##
##   izquierda: las capas del sistema en orden; las aplicadas (con su nota en aprendizaje) y,
##              para elegir, las que faltan. En aprendizaje se marca la que toca.
##   derecha:   «Dejar secar» (PanelDejarSecar): cuánto se deja secar la última capa antes de
##              pintar encima, de una lista de tiempos; el tiempo salta de golpe (no hay esperas
##              reales). La ayuda depende del nivel. En aprendizaje, los avisos hasta ahora.
##   pie:       Atrás = abandonar el sistema (pide confirmación), «Terminar y evaluar» (con
##              capas sin aplicar) y Aceptar = «Empezar capa».
## «Preparar el equipo» (bajo la lista de capas): abre «Antes de pintar» (PantallaEquipo) con el
## producto de la capa elegida, para cambiar de boquilla, de presión, de abanico o de color entre una capa y
## la siguiente; al volver, la capa sigue elegida. Hace falta haber elegido capa (en examen no se elige sola).
## Elegir una capa fuera de orden o pintar encima sin dejar secar lo que pide la ficha (o de
## más) se puede: el simulador lo anota como error con su causa (es lo que se evalúa).

## Índice de capa -> botón (solo las que faltan por aplicar).
var botones_capa: Dictionary = {}
var boton_empezar: Button = null
var boton_terminar: Button = null
var boton_equipo: Button = null
var panel_secado: PanelDejarSecar = null
var etiqueta_avisos: Label = null
## Capa elegida para empezar (-1 = ninguna).
var capa_elegida: int = -1

var _menu: MenuSesion = null
var _grupo := ButtonGroup.new()


func _init(menu: MenuSesion = null, capa_inicial: int = -1) -> void:
	var sistema := GestorSesion.sistema
	var practica := GestorSesion.practica_sistema
	var primera := practica == null or practica.ultima_aplicada() < 0
	super(("%s · elige la primera capa" if primera else "%s · siguiente capa") % (sistema.nombre if sistema != null else "Sistema"))
	_menu = menu
	var aprendizaje := GestorSesion.modo != GestorSesion.MODO_EXAMEN
	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 24)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(cuerpo)

	var capas := VBoxContainer.new()
	capas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	capas.add_theme_constant_override("separation", 10)
	capas.add_child(ComponentesUI.etiqueta("CAPAS DEL SISTEMA (DE ABAJO ARRIBA)", "Rotulo"))
	var recomendada := practica.siguiente_recomendada() if practica != null else -1
	if sistema != null and practica != null:
		for k in sistema.numero_capas():
			var capa := sistema.capa(k)
			var detalle := "%d mano%s · %s (%s)" % [capa.manos, "" if capa.manos == 1 else "s",
				FormatoUI.micras(capa.espesor_seco_objetivo_um),
				FormatoUI.rango(capa.espesor_seco_min_um, capa.espesor_seco_max_um, 0, "µm")]
			if practica.capa_aplicada(k):
				var hecho := "✓  %d. %s" % [k + 1, capa.nombre_mostrado()]
				var resultado := practica.resultado(k)
				if aprendizaje and resultado != null:
					hecho += " · nota %s · %s de media" % [FormatoUI.decimal(resultado.nota, 1), FormatoUI.micras(resultado.espesor_medio_um)]
				var etiqueta := ComponentesUI.etiqueta(hecho, "Subtitulo", true)
				etiqueta.add_theme_color_override("font_color", TemaIndustrial.TEXTO_SECUNDARIO)
				capas.add_child(etiqueta)
				continue
			var titulo := "%d. %s" % [k + 1, capa.nombre_mostrado()]
			if aprendizaje and k == recomendada:
				titulo += "  · LA SIGUIENTE"
			var b := ComponentesUI.opcion(titulo, detalle, _grupo)
			b.pressed.connect(_elegir.bind(k))
			botones_capa[k] = b
			capas.add_child(b)
	boton_equipo = ComponentesUI.boton("Preparar el equipo", "", 64.0)
	boton_equipo.pressed.connect(_preparar_equipo)
	capas.add_child(boton_equipo)
	cuerpo.add_child(capas)

	var derecha := VBoxContainer.new()
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	derecha.add_theme_constant_override("separation", 10)
	panel_secado = PanelDejarSecar.new()
	derecha.add_child(ComponentesUI.tarjeta(panel_secado))
	etiqueta_avisos = ComponentesUI.etiqueta("", "Secundario", true)
	etiqueta_avisos.add_theme_color_override("font_color", TemaIndustrial.AVISO)
	derecha.add_child(etiqueta_avisos)
	cuerpo.add_child(derecha)

	boton_terminar = ComponentesUI.boton("Terminar y evaluar", "", MarcoMenu.ALTO_PIE)
	boton_terminar.custom_minimum_size.x = 280.0
	boton_terminar.pressed.connect(func() -> void: GestorSesion.terminar_sistema())
	boton_terminar.visible = not primera
	pie_centro.add_child(boton_terminar)

	poner_atras(_abandonar, "Abandonar")
	# El primer Atrás avisa: abandonar pierde las capas pintadas.
	vigilar_cambios(func() -> bool: return true)
	poner_aceptar(_empezar, "Empezar capa")
	boton_empezar = boton_aceptar
	boton_empezar.custom_minimum_size.x = 300.0
	# Al volver de preparar el equipo sigue la capa que se había elegido; si no, en aprendizaje, la que toca.
	var inicial := capa_inicial if botones_capa.has(capa_inicial) else (recomendada if aprendizaje else -1)
	if botones_capa.has(inicial):
		(botones_capa[inicial] as Button).button_pressed = true
		capa_elegida = inicial
	_refrescar_avisos()
	_refrescar_empezar()


## Elige la capa que se va a pintar (también sirve en los tests).
func elegir(indice: int) -> void:
	if botones_capa.has(indice):
		(botones_capa[indice] as Button).button_pressed = true
	_elegir(indice)


func _elegir(indice: int) -> void:
	capa_elegida = indice
	_refrescar_empezar()


func _preparar_equipo() -> void:
	if _menu != null and capa_elegida >= 0:
		_menu.mostrar_equipo_entre_capas(capa_elegida)


func _empezar() -> void:
	if capa_elegida >= 0:
		GestorSesion.empezar_capa(capa_elegida)


func _abandonar() -> void:
	if _menu != null:
		_menu.paso = MenuSesion.PASO_PINTURA
	GestorSesion.volver_al_menu()


func _refrescar_empezar() -> void:
	var sistema := GestorSesion.sistema
	boton_empezar.disabled = capa_elegida < 0
	boton_equipo.disabled = capa_elegida < 0 or _menu == null
	if capa_elegida >= 0 and sistema != null:
		boton_empezar.text = ("Empezar: %s" % sistema.capa(capa_elegida).nombre_mostrado()).to_upper()


## En aprendizaje, los errores de orden y de secado hasta ahora (en examen salen al final).
func _refrescar_avisos() -> void:
	var practica := GestorSesion.practica_sistema
	if practica == null or GestorSesion.modo == GestorSesion.MODO_EXAMEN or practica.errores.is_empty():
		etiqueta_avisos.text = ""
		return
	var lineas := PackedStringArray()
	for e in practica.errores:
		lineas.append("⚠ %s" % EvaluadorSistema.texto_error(e))
	etiqueta_avisos.text = "\n".join(lineas)
