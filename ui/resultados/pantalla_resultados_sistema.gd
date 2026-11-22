class_name PantallaResultadosSistema
extends MarcoMenu
## Resultados de un sistema de pintado (varias capas): nota global, cada capa contra su
## espesor, el conjunto (espesor total) y los errores de orden y de tiempos con su causa.
## Cada fila tiene «Ver en la pieza»: el mapa de calor de esa capa (o del conjunto) sobre la
## propia pieza (GestorSesion.elegir_mapa_calor_sistema).
##
## Navegación (MarcoMenu): Atrás vuelve a la preparación (pieza, sistema y equipo siguen
## elegidos); Aceptar: Siguiente alumno; en el pie, «Repetir sistema». Arriba a la derecha,
## qué se ve en la pieza (Acabado / Espesor).

const MAX_DESCUENTOS := 6

var nota: Label = null
var boton_acabado: Button = null
var boton_espesor: Button = null
var boton_repetir: Button = null
var boton_siguiente_alumno: Button = null
## Índice de capa (-1 = conjunto) -> botón «Ver».
var botones_ver: Dictionary = {}
## Textos de los errores de orden y tiempos (para los tests).
var lineas_errores: PackedStringArray = PackedStringArray()

var _menu: MenuSesion = null
var _resultado: ResultadoSistema = null


func _init(menu: MenuSesion = null) -> void:
	super("Resultados del sistema")
	_menu = menu
	_resultado = GestorSesion.ultimo_resultado_sistema
	_crear_barra_vista()
	if _resultado == null:
		contenido.add_child(ComponentesUI.etiqueta("No hay nota para este sistema", "Titulo"))
		contenido.add_child(ComponentesUI.etiqueta(
			"El módulo de evaluación no ha respondido a tiempo. Queda en el historial sin nota.", "Subtitulo", true))
	else:
		_mostrar(_resultado)
	_crear_pie()
	GestorSesion.vista_pieza_cambiada.connect(_al_cambiar_vista)
	_al_cambiar_vista(GestorSesion.vista_pieza)


func _exit_tree() -> void:
	if GestorSesion.vista_pieza_cambiada.is_connected(_al_cambiar_vista):
		GestorSesion.vista_pieza_cambiada.disconnect(_al_cambiar_vista)


func _mostrar(r: ResultadoSistema) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	contenido.add_child(fila)

	var columna_nota := VBoxContainer.new()
	columna_nota.custom_minimum_size.x = 260.0
	columna_nota.add_theme_constant_override("separation", 4)
	columna_nota.add_child(ComponentesUI.etiqueta("NOTA · %s%s" % [r.modo.to_upper(),
		" · " + r.dificultad_nombre.to_upper() if not r.dificultad_nombre.is_empty() else ""], "Rotulo"))
	var fraccion := r.nota / r.nota_maxima if r.nota_maxima > 0.0 else 0.0
	nota = ComponentesUI.etiqueta(FormatoUI.decimal(r.nota, 1), "Enorme")
	nota.add_theme_font_size_override("font_size", 112)
	nota.add_theme_color_override("font_color", PantallaResultados.color_nota(fraccion))
	columna_nota.add_child(nota)
	columna_nota.add_child(ComponentesUI.etiqueta("%s · %s" % [r.sistema_nombre, r.nivel.to_upper()], "Subtitulo", true))
	var capas_barra := ComponentesUI.BarraParcial.new("Capas")
	capas_barra.mostrar(r.nota_capas / r.nota_maxima, PantallaResultados.color_nota(r.nota_capas / r.nota_maxima))
	columna_nota.add_child(capas_barra)
	var conjunto_barra := ComponentesUI.BarraParcial.new("Conjunto")
	conjunto_barra.mostrar(r.nota_conjunto / r.nota_maxima, PantallaResultados.color_nota(r.nota_conjunto / r.nota_maxima))
	columna_nota.add_child(conjunto_barra)
	if r.puntos_errores > 0.0:
		columna_nota.add_child(ComponentesUI.etiqueta("Orden y tiempos: −%s" % FormatoUI.decimal(r.puntos_errores, 1), "Secundario"))
	fila.add_child(ComponentesUI.tarjeta(columna_nota))

	var derecha := VBoxContainer.new()
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	derecha.add_theme_constant_override("separation", 8)
	fila.add_child(derecha)
	derecha.add_child(ComponentesUI.etiqueta("CADA CAPA CONTRA SU ESPESOR (SECO)", "Rotulo"))
	for c: Dictionary in r.capas:
		var texto := "%d. %s" % [int(c["indice"]) + 1, c["nombre"]]
		var detalle := ""
		if bool(c["aplicada"]):
			detalle = "nota %s · %s de media (%s–%s µm) · %s en tolerancia · %d de %d manos" % [
				FormatoUI.decimal(float(c["nota"]), 1), FormatoUI.micras(float(c["espesor_medio_um"])),
				FormatoUI.decimal(float(c["minimo_um"]), 0), FormatoUI.decimal(float(c["maximo_um"]), 0),
				FormatoUI.porcentaje(float(c["en_tolerancia_pct"])), int(c["manos_dadas"]), int(c["manos"])]
		else:
			detalle = "no aplicada · nota 0"
		derecha.add_child(_fila_capa(texto, detalle, int(c["indice"])))
	var t := r.conjunto
	derecha.add_child(_fila_capa("Conjunto (espesor total)", "%s de media (%s–%s µm) · %s en tolerancia · uniformidad %s · nota %s" % [
		FormatoUI.micras(float(t.get("medio_um", 0.0))), FormatoUI.decimal(float(t.get("minimo_um", 0.0)), 0),
		FormatoUI.decimal(float(t.get("maximo_um", 0.0)), 0), FormatoUI.porcentaje(float(t.get("en_tolerancia_pct", 0.0))),
		FormatoUI.porcentaje(100.0 * float(t.get("uniformidad", 0.0))), FormatoUI.decimal(r.nota_conjunto, 1)], -1))

	contenido.add_child(ComponentesUI.etiqueta("ORDEN Y TIEMPOS", "Rotulo"))
	if r.errores.is_empty():
		var bien := ComponentesUI.etiqueta("Capas en orden, con sus manos, oreos y esperas.", "Subtitulo", true)
		bien.add_theme_color_override("font_color", TemaIndustrial.BIEN)
		contenido.add_child(bien)
	for e: Dictionary in r.errores:
		var puntos := float(e.get("puntos", 0.0))
		var linea := "%s %s" % [("−%s" % FormatoUI.decimal(puntos, 1)) if puntos > 0.0 else "Aviso:",
			EvaluadorSistema.texto_error(e)]
		lineas_errores.append(linea)
		var etiqueta := ComponentesUI.etiqueta(linea, "Secundario", true)
		etiqueta.add_theme_color_override("font_color", TemaIndustrial.MAL if puntos > 0.0 else TemaIndustrial.AVISO)
		contenido.add_child(etiqueta)
	if not r.descuentos.is_empty():
		contenido.add_child(ComponentesUI.etiqueta("LO QUE MÁS NOTA HA COSTADO", "Rotulo"))
		var lineas := PackedStringArray()
		for d in r.descuentos.slice(0, MAX_DESCUENTOS):
			lineas.append("−%s  %s" % [FormatoUI.decimal(float(d["puntos"]), 1), d["motivo"]])
		contenido.add_child(ComponentesUI.etiqueta("\n".join(lineas), "Secundario", true))
	if r.rutas_informe.has("json"):
		contenido.add_child(ComponentesUI.etiqueta("Informe: %s" % ProjectSettings.globalize_path(str(r.rutas_informe["json"])),
			"Secundario", true))


func _fila_capa(titulo: String, detalle: String, indice: int) -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 0)
	textos.add_child(ComponentesUI.etiqueta(titulo, "Subtitulo", true))
	textos.add_child(ComponentesUI.etiqueta(detalle, "Secundario", true))
	fila.add_child(textos)
	var ver := ComponentesUI.boton("Ver", "Opcion", 60.0)
	ver.custom_minimum_size.x = 110.0
	ver.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ver.disabled = _resultado.mapa_calor_de(indice) == null
	ver.pressed.connect(func() -> void: GestorSesion.elegir_mapa_calor_sistema(indice))
	botones_ver[indice] = ver
	fila.add_child(ver)
	return ComponentesUI.tarjeta(fila)


func _crear_barra_vista() -> void:
	var grupo := ButtonGroup.new()
	var rotulo := ComponentesUI.etiqueta("EN LA PIEZA", "Rotulo")
	rotulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra_titulo.add_child(rotulo)
	boton_acabado = ComponentesUI.boton("Acabado", "Opcion", 60.0)
	boton_acabado.toggle_mode = true
	boton_acabado.button_group = grupo
	boton_acabado.custom_minimum_size.x = 150.0
	boton_acabado.pressed.connect(func() -> void: GestorSesion.establecer_vista_pieza(GestorSesion.VISTA_ACABADO, true))
	boton_espesor = ComponentesUI.boton("Espesor", "Opcion", 60.0)
	boton_espesor.toggle_mode = true
	boton_espesor.button_group = grupo
	boton_espesor.custom_minimum_size.x = 150.0
	boton_espesor.disabled = _resultado == null or _resultado.mapa_calor == null
	boton_espesor.pressed.connect(func() -> void: GestorSesion.elegir_mapa_calor_sistema(-1))
	barra_titulo.add_child(boton_acabado)
	barra_titulo.add_child(boton_espesor)


func _crear_pie() -> void:
	boton_repetir = ComponentesUI.boton("Repetir sistema", "", MarcoMenu.ALTO_PIE)
	boton_repetir.custom_minimum_size.x = 240.0
	boton_repetir.pressed.connect(func() -> void: GestorSesion.repetir())
	pie_centro.add_child(boton_repetir)
	poner_atras(_atras)
	poner_aceptar(func() -> void: GestorSesion.siguiente_alumno(), "Siguiente alumno")
	boton_siguiente_alumno = boton_aceptar
	boton_siguiente_alumno.custom_minimum_size.x = 280.0


func _atras() -> void:
	if _menu != null:
		_menu.paso = MenuSesion.PASO_RESUMEN
	GestorSesion.volver_al_menu()


func _al_cambiar_vista(vista: StringName) -> void:
	boton_acabado.set_pressed_no_signal(vista == GestorSesion.VISTA_ACABADO)
	boton_espesor.set_pressed_no_signal(vista == GestorSesion.VISTA_ESPESOR)
