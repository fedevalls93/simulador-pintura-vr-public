class_name PantallaEntreCapas
extends MarcoMenu
## Sistema de pintado, entre una capa y la siguiente (GestorSesion.ESTADO_ENTRE_CAPAS):
##
##   izquierda: las capas del sistema en orden; las aplicadas (con su nota en aprendizaje) y,
##              para elegir, las que faltan. En aprendizaje se marca la que toca.
##   derecha:   el RELOJ DE ESPERA (lo que falta para poder repintar encima de la última
##              capa) y, en aprendizaje, el botón para acelerarlo y los avisos hasta ahora.
##   pie:       Atrás = abandonar el sistema (pide confirmación), «Terminar y evaluar» (con
##              capas sin aplicar) y Aceptar = «Empezar capa».
## Elegir una capa fuera de orden o empezarla antes de que acabe la espera se puede: el
## simulador lo anota como error con su causa (es lo que se evalúa).

const PERIODO_RELOJ_S := 0.25

## Índice de capa -> botón (solo las que faltan por aplicar).
var botones_capa: Dictionary = {}
var boton_empezar: Button = null
var boton_terminar: Button = null
var boton_acelerar: Button = null
var etiqueta_reloj: Label = null
var etiqueta_espera: Label = null
var etiqueta_avisos: Label = null
## Capa elegida para empezar (-1 = ninguna).
var capa_elegida: int = -1

var _menu: MenuSesion = null
var _grupo := ButtonGroup.new()
var _desde_reloj_s: float = PERIODO_RELOJ_S


func _init(menu: MenuSesion = null) -> void:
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
			var detalle := "%d mano%s · %s (%s) · oreo %s" % [capa.manos, "" if capa.manos == 1 else "s",
				FormatoUI.micras(capa.espesor_seco_objetivo_um),
				FormatoUI.rango(capa.espesor_seco_min_um, capa.espesor_seco_max_um, 0, "µm"),
				PracticaSistema.texto_tiempo(capa.tiempo_oreo_entre_manos_s)]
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
	cuerpo.add_child(capas)

	var derecha := VBoxContainer.new()
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	derecha.add_theme_constant_override("separation", 10)
	var reloj := VBoxContainer.new()
	reloj.add_theme_constant_override("separation", 2)
	reloj.add_child(ComponentesUI.etiqueta("RELOJ DE ESPERA", "Rotulo"))
	etiqueta_reloj = ComponentesUI.etiqueta("--:--", "Enorme")
	etiqueta_reloj.add_theme_font_size_override("font_size", 88)
	reloj.add_child(etiqueta_reloj)
	etiqueta_espera = ComponentesUI.etiqueta("", "Secundario", true)
	reloj.add_child(etiqueta_espera)
	boton_acelerar = ComponentesUI.boton("", "", 60.0)
	boton_acelerar.pressed.connect(func() -> void:
		GestorSesion.cambiar_aceleracion()
		_refrescar_reloj())
	reloj.add_child(boton_acelerar)
	derecha.add_child(ComponentesUI.tarjeta(reloj))
	etiqueta_avisos = ComponentesUI.etiqueta("", "Secundario", true)
	etiqueta_avisos.add_theme_color_override("font_color", TemaIndustrial.AVISO)
	derecha.add_child(etiqueta_avisos)
	cuerpo.add_child(derecha)

	boton_terminar = ComponentesUI.boton("Terminar y evaluar", "", MarcoMenu.ALTO_PIE)
	boton_terminar.custom_minimum_size.x = 280.0
	boton_terminar.pressed.connect(func() -> void: GestorSesion.terminar_sistema())
	boton_terminar.visible = practica != null and practica.ultima_aplicada() >= 0
	pie_centro.add_child(boton_terminar)
	poner_atras(_abandonar, "Abandonar")
	# El primer Atrás avisa: abandonar pierde las capas pintadas.
	vigilar_cambios(func() -> bool: return true)
	poner_aceptar(_empezar, "Empezar capa")
	boton_empezar = boton_aceptar
	boton_empezar.custom_minimum_size.x = 300.0
	GestorSesion.sistema_cambiado.connect(_refrescar_reloj)
	if botones_capa.has(recomendada) and aprendizaje:
		(botones_capa[recomendada] as Button).button_pressed = true
		capa_elegida = recomendada
	_refrescar_avisos()
	_refrescar_reloj()


func _process(delta: float) -> void:
	_desde_reloj_s += delta
	if _desde_reloj_s >= PERIODO_RELOJ_S:
		_desde_reloj_s = 0.0
		_refrescar_reloj()


func _exit_tree() -> void:
	if GestorSesion.sistema_cambiado.is_connected(_refrescar_reloj):
		GestorSesion.sistema_cambiado.disconnect(_refrescar_reloj)


## Elige la capa que se va a pintar (también sirve en los tests).
func elegir(indice: int) -> void:
	if botones_capa.has(indice):
		(botones_capa[indice] as Button).button_pressed = true
	_elegir(indice)


func _elegir(indice: int) -> void:
	capa_elegida = indice
	_refrescar_reloj()


func _empezar() -> void:
	if capa_elegida >= 0:
		GestorSesion.empezar_capa(capa_elegida)


func _abandonar() -> void:
	if _menu != null:
		_menu.paso = MenuSesion.PASO_PRODUCTO
	GestorSesion.volver_al_menu()


func _refrescar_reloj() -> void:
	var espera := GestorSesion.espera_sistema()
	var restante := float(espera.get("restante_s", 0.0))
	var sistema := GestorSesion.sistema
	if str(espera.get("tipo", "")) == "capa" and sistema != null:
		var capa := sistema.capa(int(espera["capa"]))
		etiqueta_reloj.text = FormatoUI.reloj(restante) if restante > 0.0 else "LISTO"
		etiqueta_reloj.add_theme_color_override("font_color", TemaIndustrial.AVISO if restante > 0.0 else TemaIndustrial.BIEN)
		etiqueta_espera.text = "«%s» necesita %s antes de pintar encima; han pasado %s." % [capa.nombre_mostrado(),
			PracticaSistema.texto_tiempo(float(espera["exigido_s"])), PracticaSistema.texto_tiempo(float(espera["transcurrido_s"]))]
	else:
		etiqueta_reloj.text = "LISTO"
		etiqueta_reloj.add_theme_color_override("font_color", TemaIndustrial.BIEN)
		etiqueta_espera.text = "Nada que esperar: la pieza está limpia."
	if GestorSesion.puede_acelerar_reloj():
		boton_acelerar.visible = true
		boton_acelerar.text = "Reloj ×%s (pulsa para cambiar)" % FormatoUI.decimal(GestorSesion.factor_reloj(), 0)
	else:
		boton_acelerar.visible = GestorSesion.modo == GestorSesion.MODO_EXAMEN
		boton_acelerar.text = "Examen: el reloj va a tiempo real"
		boton_acelerar.disabled = true
	boton_empezar.disabled = capa_elegida < 0
	if capa_elegida >= 0 and sistema != null:
		boton_empezar.text = ("Empezar: %s" % sistema.capa(capa_elegida).nombre_mostrado()).to_upper()


## En aprendizaje, los errores de orden y de tiempos hasta ahora (en examen salen al final).
func _refrescar_avisos() -> void:
	var practica := GestorSesion.practica_sistema
	if practica == null or GestorSesion.modo == GestorSesion.MODO_EXAMEN or practica.errores.is_empty():
		etiqueta_avisos.text = ""
		return
	var lineas := PackedStringArray()
	for e in practica.errores:
		lineas.append("⚠ %s" % EvaluadorSistema.texto_error(e))
	etiqueta_avisos.text = "\n".join(lineas)
