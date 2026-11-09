class_name PanelRepeticion
extends VBoxContainer
## Controles de la repetición: los mismos en el panel 3D de VR (pantalla de
## resultados) y en la ventana del profesor del PC. Manejan el nodo Repeticion
## (replay/repeticion.gd); si hay dos paneles abiertos a la vez, los dos se
## mantienen al día.
##
##   [REPETICIÓN  alumno · pieza · nota            00:42,3 / 01:30,0   CERRAR]
##   [línea de tiempo: tramos con pintura, defectos numerados, posición actual]
##   [INICIO] [« 5 s] [REPRODUCIR] [5 s »]        [0,25×][0,5×][1×][2×][4×]
##   Estado (en pausa, repintando…) y lo que hace la pistola en ese instante
##   DEFECTOS: un botón por defecto → va al momento en que se produjo.
##
## alto_boton: 76 en VR (se apunta con el rayo) y ~40 en la ventana del PC.

## Se ha pulsado el botón de cerrar. Quien enseña el panel decide qué hacer
## (normalmente repeticion.cerrar(); también lo puede llamar el panel solo).
signal cerrar_pedido

var repeticion: Repeticion = null
var linea_tiempo: LineaTiempoRepeticion = null
var boton_cerrar: Button = null
var boton_inicio: Button = null
var boton_atras: Button = null
var boton_reproducir: Button = null
var boton_adelante: Button = null
## Velocidad (float) -> Button.
var botones_velocidad: Dictionary = {}
## Un botón por defecto, en el orden del informe (el número es el mismo).
var botones_marca: Array[Button] = []
var etiqueta_titulo: Label = null
var etiqueta_tiempo: Label = null
var etiqueta_estado: Label = null
## Distancia, velocidad, ángulo y gatillo de la pistola en el instante que se ve.
var etiqueta_pistola: RichTextLabel = null

var _alto_boton: float = 76.0
var _lista_marcas: VBoxContainer = null
var _rotulo_marcas: Label = null
var _grupo_velocidad := ButtonGroup.new()
var _grupo_marcas := ButtonGroup.new()
var _grabacion_mostrada: GrabacionRepeticion = null
var _criterios: CriteriosEvaluacion = null


## repeticion: el nodo Repeticion de la escena (no puede ser null).
## texto_cerrar vacío = sin botón de cerrar.
func _init(repeticion_: Repeticion, texto_cerrar: String = "Cerrar repetición", alto_boton: float = 76.0) -> void:
	assert(repeticion_ != null, "PanelRepeticion necesita el nodo Repeticion.")
	repeticion = repeticion_
	_alto_boton = alto_boton
	name = "PanelRepeticion"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", roundi(alto_boton * 0.15))
	_construir(texto_cerrar)
	repeticion.abierta.connect(_al_abrir)
	repeticion.cerrada.connect(_refrescar)
	repeticion.reproductor.cambiado.connect(_refrescar)
	_refrescar()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_refrescar_tiempo()


## Texto del estado de la reproducción (en pausa, repintando, final…).
func texto_estado() -> String:
	if not repeticion.esta_abierta():
		return "No hay ninguna repetición abierta."
	var r := repeticion.reproductor
	if r.reconstruyendo():
		return "Repintando la pieza hasta este momento… %s" % FormatoUI.porcentaje(r.progreso_reconstruccion() * 100.0)
	var partes := PackedStringArray()
	var momento := r.grabacion.momento_marca(r.marca_seleccionada)
	if r.reproduciendo:
		partes.append("Reproduciendo a %s" % texto_velocidad(r.velocidad))
	elif r.marca_seleccionada >= 0 and momento >= 0.0 and is_equal_approx(r.tiempo_s, clampf(momento, r.inicio_s(), r.fin_s())):
		partes.append("Aquí se produjo el defecto %d" % (r.marca_seleccionada + 1))
	elif r.tiempo_s >= r.fin_s():
		partes.append("Final de la práctica")
	else:
		partes.append("En pausa")
	if not repeticion.aviso.is_empty():
		partes.append(repeticion.aviso)
	return " · ".join(partes)


## "0,25×", "1×"…
static func texto_velocidad(velocidad: float) -> String:
	var decimales := 0 if is_equal_approx(velocidad, roundf(velocidad)) else (1 if is_equal_approx(velocidad * 10.0, roundf(velocidad * 10.0)) else 2)
	return "%s×" % FormatoUI.decimal(velocidad, decimales)


## Tiempo con décimas: 83.27 -> "01:23,2".
static func reloj_decimas(segundos: float) -> String:
	var s := maxf(segundos, 0.0)
	var decimas := floori(s * 10.0) % 10
	return "%s,%d" % [FormatoUI.reloj(s), decimas]


# --- Construcción --------------------------------------------------------------------

func _construir(texto_cerrar: String) -> void:
	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation", 14)
	var rotulo := ComponentesUI.etiqueta("REPETICIÓN", "Rotulo")
	rotulo.add_theme_color_override("font_color", TemaIndustrial.ACENTO)
	cabecera.add_child(rotulo)
	etiqueta_titulo = ComponentesUI.etiqueta("", "Secundario")
	etiqueta_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiqueta_titulo.clip_text = true
	etiqueta_titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cabecera.add_child(etiqueta_titulo)
	etiqueta_tiempo = ComponentesUI.etiqueta("00:00,0 / 00:00,0", "Subtitulo")
	etiqueta_tiempo.add_theme_font_override("font", TemaIndustrial.fuente_titulo())
	cabecera.add_child(etiqueta_tiempo)
	if not texto_cerrar.is_empty():
		boton_cerrar = ComponentesUI.boton(texto_cerrar, "", _alto_boton * 0.8)
		boton_cerrar.pressed.connect(_al_pulsar_cerrar)
		cabecera.add_child(boton_cerrar)
	add_child(cabecera)

	linea_tiempo = LineaTiempoRepeticion.new(repeticion.reproductor, maxf(_alto_boton * 0.85, 40.0))
	linea_tiempo.tiempo_elegido.connect(func(t: float) -> void: repeticion.saltar_a(t))
	add_child(linea_tiempo)

	var mandos := HBoxContainer.new()
	mandos.add_theme_constant_override("separation", roundi(_alto_boton * 0.14))
	var salto := repeticion.ajustes.salto_s
	boton_inicio = ComponentesUI.boton("Inicio", "", _alto_boton)
	boton_inicio.pressed.connect(func() -> void: repeticion.saltar_a(repeticion.reproductor.inicio_s()))
	boton_atras = _boton_sin_mayusculas("« %s s" % FormatoUI.decimal(salto, 0))
	boton_atras.pressed.connect(func() -> void: repeticion.saltar(-salto))
	boton_reproducir = ComponentesUI.boton("Reproducir", "BotonPrimario", _alto_boton)
	boton_reproducir.custom_minimum_size.x = _alto_boton * 2.9
	boton_reproducir.pressed.connect(func() -> void: repeticion.alternar())
	boton_adelante = _boton_sin_mayusculas("%s s »" % FormatoUI.decimal(salto, 0))
	boton_adelante.pressed.connect(func() -> void: repeticion.saltar(salto))
	for boton in [boton_inicio, boton_atras, boton_reproducir, boton_adelante]:
		mandos.add_child(boton)
	mandos.add_child(ComponentesUI.expansor())
	for v: float in repeticion.ajustes.velocidades:
		var boton := _boton_sin_mayusculas(texto_velocidad(v), "Opcion")
		boton.toggle_mode = true
		boton.button_group = _grupo_velocidad
		boton.pressed.connect(func() -> void: repeticion.establecer_velocidad(v))
		botones_velocidad[v] = boton
		mandos.add_child(boton)
	add_child(mandos)

	etiqueta_estado = ComponentesUI.etiqueta("", "Secundario")
	etiqueta_estado.clip_text = true
	etiqueta_estado.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(etiqueta_estado)
	etiqueta_pistola = RichTextLabel.new()
	etiqueta_pistola.bbcode_enabled = true
	etiqueta_pistola.fit_content = true
	etiqueta_pistola.scroll_active = false
	etiqueta_pistola.autowrap_mode = TextServer.AUTOWRAP_OFF
	etiqueta_pistola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(etiqueta_pistola)

	_rotulo_marcas = ComponentesUI.etiqueta("DEFECTOS · PULSA UNO PARA IR AL MOMENTO EN QUE SE PRODUJO", "Rotulo")
	_rotulo_marcas.clip_text = true
	_rotulo_marcas.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_rotulo_marcas)
	var desplazable := ScrollContainer.new()
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lista_marcas = VBoxContainer.new()
	_lista_marcas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_marcas.add_theme_constant_override("separation", roundi(_alto_boton * 0.1))
	desplazable.add_child(_lista_marcas)
	add_child(desplazable)


func _boton_sin_mayusculas(texto: String, variacion: String = "") -> Button:
	var boton := ComponentesUI.boton(texto, variacion, _alto_boton)
	boton.text = texto
	return boton


## Botón de un defecto: número, tipo y momento; debajo, la descripción con la causa.
func _crear_boton_marca(k: int, marca: Dictionary) -> Button:
	var momento := float(marca.get("momento_s", -1.0))
	var boton := Button.new()
	boton.theme_type_variation = "Opcion"
	boton.toggle_mode = true
	boton.button_group = _grupo_marcas
	boton.focus_mode = Control.FOCUS_NONE
	boton.name = "Defecto%d" % (k + 1)
	ComponentesUI.avisar_al_pulsar(boton)
	var caja := VBoxContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margen_h := _alto_boton * 0.3
	var margen_v := _alto_boton * 0.15
	caja.offset_left = margen_h
	caja.offset_right = -margen_h
	caja.offset_top = margen_v
	caja.offset_bottom = -margen_v
	caja.add_theme_constant_override("separation", 2)
	var cuando := reloj_decimas(momento) if momento >= 0.0 else "momento desconocido"
	var titulo := ComponentesUI.etiqueta("%d · %s · %s" % [k + 1, str(marca.get("titulo", "")), cuando], "Subtitulo")
	titulo.name = "Titulo"
	caja.add_child(titulo)
	var detalle := ComponentesUI.etiqueta(str(marca.get("descripcion", "")), "Secundario", true)
	detalle.name = "Detalle"
	caja.add_child(detalle)
	boton.add_child(caja)
	boton.custom_minimum_size = Vector2(0.0, _alto_boton)
	caja.minimum_size_changed.connect(func() -> void:
		boton.custom_minimum_size.y = maxf(_alto_boton, caja.get_combined_minimum_size().y + 2.0 * margen_v))
	boton.disabled = momento < 0.0
	boton.pressed.connect(func() -> void: repeticion.ir_a_marca(k))
	return boton


# --- Actualización -----------------------------------------------------------------

func _al_abrir(_grabacion: GrabacionRepeticion) -> void:
	_refrescar()


func _al_pulsar_cerrar() -> void:
	cerrar_pedido.emit()
	repeticion.cerrar()


func _reconstruir_marcas() -> void:
	_grabacion_mostrada = repeticion.grabacion
	for boton in botones_marca:
		_lista_marcas.remove_child(boton)
		boton.queue_free()
	botones_marca.clear()
	_criterios = null
	var g := _grabacion_mostrada
	if g == null:
		etiqueta_titulo.text = ""
		_rotulo_marcas.text = "DEFECTOS"
		return
	var pieza := Repeticion.cargar_ficha(Fichas.CARPETA_PIEZAS, g.pieza_id) as FichaPieza
	if pieza != null:
		_criterios = Repeticion.cargar_ficha(Fichas.CARPETA_EVALUACION, pieza.criterios_evaluacion_id) as CriteriosEvaluacion
		if _criterios != null:
			# La ventana de velocidad de la práctica grabada (con su equipo), no una fija.
			_criterios = _criterios.duplicate(true) as CriteriosEvaluacion
			_criterios.velocidad_correcta_m_s = g.velocidad_correcta_m_s
			if g.velocidad_tolerancia_pct > 0.0:
				_criterios.velocidad_tolerancia_pct = g.velocidad_tolerancia_pct
	var partes := PackedStringArray()
	if not g.alumno.is_empty():
		partes.append(g.alumno)
	partes.append(pieza.nombre if pieza != null else g.pieza_id)
	if g.intento > 0:
		partes.append("intento %d" % g.intento)
	if g.nota >= 0.0:
		partes.append("nota %s / %s" % [FormatoUI.decimal(g.nota, 1), FormatoUI.decimal(g.nota_maxima, 0)])
	if not g.fecha_iso.is_empty():
		partes.append(FormatoUI.fecha_corta(g.fecha_iso))
	etiqueta_titulo.text = " · ".join(partes)
	if g.marcas.is_empty():
		_rotulo_marcas.text = "SIN DEFECTOS DETECTADOS" if g.nota >= 0.0 else "DEFECTOS: SIN EVALUACIÓN"
	else:
		_rotulo_marcas.text = "DEFECTOS · PULSA UNO PARA IR AL MOMENTO EN QUE SE PRODUJO"
	for k in g.marcas.size():
		var boton := _crear_boton_marca(k, g.marcas[k])
		botones_marca.append(boton)
		_lista_marcas.add_child(boton)


func _refrescar() -> void:
	if repeticion.grabacion != _grabacion_mostrada:
		_reconstruir_marcas()
	var abierta := repeticion.esta_abierta()
	for boton: Button in [boton_inicio, boton_atras, boton_reproducir, boton_adelante]:
		boton.disabled = not abierta
	for v: float in botones_velocidad:
		var boton: Button = botones_velocidad[v]
		boton.disabled = not abierta
		boton.set_pressed_no_signal(abierta and is_equal_approx(v, repeticion.reproductor.velocidad))
	var r := repeticion.reproductor
	boton_reproducir.text = "PAUSA" if r.reproduciendo else "REPRODUCIR"
	for k in botones_marca.size():
		botones_marca[k].set_pressed_no_signal(k == r.marca_seleccionada)
	_refrescar_tiempo()


func _refrescar_tiempo() -> void:
	var r := repeticion.reproductor
	if r.esta_cargada():
		etiqueta_tiempo.text = "%s / %s" % [reloj_decimas(r.tiempo_s), reloj_decimas(r.fin_s())]
	else:
		etiqueta_tiempo.text = "--:--,- / --:--,-"
	etiqueta_estado.text = texto_estado()
	etiqueta_pistola.text = _texto_pistola(r.muestra_actual())
	linea_tiempo.queue_redraw()


## Lo que hace la pistola en el instante que se ve, con el color del semáforo.
func _texto_pistola(m: TelemetriaPistola) -> String:
	if m == null:
		return ""
	var c := _criterios
	var partes := PackedStringArray()
	if m.apunta_a_pieza:
		var estado_d := MonitorEnVivo.clasificar(m.distancia_superficie_m, c.distancia_optima_min_m, c.distancia_optima_max_m,
				c.distancia_aceptable_min_m, c.distancia_aceptable_max_m) if c != null else MonitorEnVivo.SIN_DATO
		partes.append("Distancia %s" % _coloreado(FormatoUI.centimetros(m.distancia_superficie_m), estado_d))
	else:
		partes.append("Distancia %s" % _coloreado("fuera de la pieza", MonitorEnVivo.SIN_DATO))
	var rapidez := m.rapidez_m_s()
	var estado_v := MonitorEnVivo.clasificar(rapidez, c.velocidad_optima_min_m_s, c.velocidad_optima_max_m_s,
			c.velocidad_optima_min_m_s, c.velocidad_optima_max_m_s) if c != null and c.velocidad_correcta_m_s > 0.0 \
			else MonitorEnVivo.SIN_DATO
	partes.append("Velocidad %s" % _coloreado(FormatoUI.velocidad(rapidez), estado_v))
	if m.apunta_a_pieza:
		var angulo := absf(m.angulo_normal_grados)
		var estado_a := MonitorEnVivo.clasificar(angulo, 0.0, c.angulo_maximo_grados, 0.0, c.angulo_maximo_grados) \
				if c != null else MonitorEnVivo.SIN_DATO
		partes.append("Ángulo %s" % _coloreado(FormatoUI.grados(angulo), estado_a))
	partes.append("Gatillo %s" % _coloreado("ABIERTO" if m.gatillo_pulsado else "cerrado",
			MonitorEnVivo.OPTIMO if m.gatillo_pulsado else MonitorEnVivo.SIN_DATO))
	return "    ".join(partes)


static func _coloreado(texto: String, estado: StringName) -> String:
	var color := TemaIndustrial.TEXTO if estado == MonitorEnVivo.SIN_DATO else TemaIndustrial.color_estado(estado)
	return "[color=#%s]%s[/color]" % [color.to_html(false), texto]
