class_name InterfazFeria
extends Control
## Las pantallas del modo feria, en el panel principal (mismo tamaño y sitio que el menú de la
## práctica, así que valen sus mínimos de legibilidad: data/legibilidad/): espera, mano,
## tutorial, reto, evaluando y resultado. Grandes, pocas palabras, sin desplazar y sin nada que
## lleve a un menú avanzado: solo los botones de cada fase.
##
## No decide nada: dibuja lo que dice el FlujoFeria y avisa con señales de lo que pulsa el
## visitante; el ControladorFeria las pasa al flujo. Los textos salen de data/feria/.

## Clic en la pantalla de espera (el visitante apunta y aprieta el gatillo).
signal disparo_pedido
signal mano_elegida(mano: StringName)
signal saltar_pedido
signal terminar_pedido
signal siguiente_pedido

## Se refresca lo que cambia (reloj, semáforos) como mucho estas veces por segundo.
const REFRESCOS_POR_SEGUNDO := 15.0
const TAM_TITULO_ESPERA := 100
const TAM_BOTON_MANO := 96
const ALTO_BOTON_MANO := 340.0
const TAM_NOTA := 230
const TAM_RELOJ := 110
const LADO_MAPA_RESULTADO_PX := 400.0
const MARGEN_ESQUINA_PX := 16.0

var config: ConfiguracionFeria = null
var estado: EstadoFeria = null
var flujo: FlujoFeria = null
var monitor: MonitorEnVivo = null

var pantalla_actual: Control = null
## Botones de la pantalla de ahora, por nombre: «izquierda», «derecha», «saltar», «terminar»,
## «siguiente» (para los tests).
var botones: Dictionary = {}
var reloj: Label = null
var cuenta_atras: Label = null
var etiqueta_nota: Label = null
var banner_celebracion: Control = null
var cobertura: PanelCobertura = null
var etiquetas_consejos: Array[Label] = []

var _contenedor: MarginContainer = null
var _aviso_salida: PanelContainer = null
var _texto_aviso_salida: Label = null
var _distancia: ComponentesUI.Indicador = null
var _velocidad: ComponentesUI.Indicador = null
var _angulo: ComponentesUI.Indicador = null
var _barra_paso: ProgressBar = null
var _rotulo_tiempo: Label = null
var _desde_refresco_s: float = 0.0


func _init(configuracion: ConfiguracionFeria, estado_feria: EstadoFeria, flujo_feria: FlujoFeria, monitor_vivo: MonitorEnVivo) -> void:
	config = configuracion
	estado = estado_feria
	flujo = flujo_feria
	monitor = monitor_vivo


func _ready() -> void:
	theme = TemaIndustrial.tema()
	var fondo := Panel.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	columna.add_theme_constant_override("separation", 0)
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(ComponentesUI.FranjaSeguridad.new(10.0))
	_contenedor = MarginContainer.new()
	_contenedor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_contenedor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["left", "right"]:
		_contenedor.add_theme_constant_override("margin_" + lado, 52)
	_contenedor.add_theme_constant_override("margin_top", 44)
	_contenedor.add_theme_constant_override("margin_bottom", 44)
	columna.add_child(_contenedor)
	add_child(columna)
	_crear_aviso_salida()
	flujo.fase_cambiada.connect(mostrar)
	flujo.paso_cambiado.connect(_al_cambiar_paso)
	mostrar(flujo.fase)


func _exit_tree() -> void:
	if flujo != null:
		if flujo.fase_cambiada.is_connected(mostrar):
			flujo.fase_cambiada.disconnect(mostrar)
		if flujo.paso_cambiado.is_connected(_al_cambiar_paso):
			flujo.paso_cambiado.disconnect(_al_cambiar_paso)


func _process(delta: float) -> void:
	_desde_refresco_s += delta
	if _desde_refresco_s < 1.0 / REFRESCOS_POR_SEGUNDO:
		return
	_desde_refresco_s = 0.0
	refrescar()


## Pone la pantalla de una fase del flujo.
func mostrar(fase: StringName) -> void:
	if pantalla_actual != null:
		_contenedor.remove_child(pantalla_actual)
		pantalla_actual.queue_free()
		pantalla_actual = null
	botones.clear()
	etiquetas_consejos.clear()
	reloj = null
	cuenta_atras = null
	etiqueta_nota = null
	banner_celebracion = null
	cobertura = null
	_distancia = null
	_velocidad = null
	_angulo = null
	_barra_paso = null
	_rotulo_tiempo = null
	match fase:
		FlujoFeria.ESPERA:
			pantalla_actual = _crear_espera()
		FlujoFeria.MANO:
			pantalla_actual = _crear_mano()
		FlujoFeria.TUTORIAL:
			pantalla_actual = _crear_tutorial()
		FlujoFeria.RETO:
			pantalla_actual = _crear_reto()
		FlujoFeria.EVALUANDO:
			pantalla_actual = _crear_evaluando()
		_:
			pantalla_actual = _crear_resultado()
	_contenedor.add_child(pantalla_actual)
	refrescar()


## Lo que cambia con el tiempo: reloj, cuenta atrás y semáforos.
func refrescar() -> void:
	if cuenta_atras != null:
		var restante := GestorSesion.segundos_restantes_cuenta_atras()
		cuenta_atras.visible = GestorSesion.estado == GestorSesion.ESTADO_CUENTA_ATRAS
		cuenta_atras.text = str(maxi(1, ceili(restante)))
	if reloj != null:
		reloj.text = FormatoUI.reloj(flujo.segundos_reto_restantes())
	if _rotulo_tiempo != null:
		_rotulo_tiempo.text = FormatoUI.reloj(flujo.segundos_tutorial_restantes())
	if _barra_paso != null:
		_barra_paso.value = flujo.progreso_paso()
	if monitor != null and (_distancia != null or _velocidad != null or _angulo != null):
		_actualizar_indicadores()


## Barra de «saliendo del modo feria» para el profesor (progreso 0-1 de la combinación).
func mostrar_salida(progreso: float) -> void:
	_aviso_salida.visible = progreso > 0.05
	_texto_aviso_salida.text = "%s  %d %%" % [config.texto("salida"), roundi(progreso * 100.0)]


# --- Pantallas -----------------------------------------------------------------------------

func _crear_espera() -> Control:
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	raiz.gui_input.connect(func(evento: InputEvent) -> void:
		var clic := evento as InputEventMouseButton
		if clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT:
			disparo_pedido.emit())
	var centro := VBoxContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_theme_constant_override("separation", 36)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var titulo := ComponentesUI.etiqueta(config.texto("espera_titulo").to_upper(), "Enorme", true)
	titulo.add_theme_font_size_override("font_size", TAM_TITULO_ESPERA)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centro.add_child(titulo)
	var ayuda := ComponentesUI.etiqueta(config.texto("espera_ayuda"), "Subtitulo", true)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.add_theme_color_override("font_color", TemaIndustrial.ACENTO)
	centro.add_child(ayuda)
	# Un latido suave en la ayuda llama la atención sin mover nada importante.
	var latido := ayuda.create_tween().set_loops()
	latido.tween_property(ayuda, "modulate:a", 0.55, 0.9)
	latido.tween_property(ayuda, "modulate:a", 1.0, 0.9)
	raiz.add_child(centro)
	# Para el profesor, discreto y en una esquina: visitantes de hoy y mejor nota (sin nombres).
	var mejor := estado.mejor_nota_hoy()
	var esquina := ComponentesUI.etiqueta("Hoy: %d %s · Mejor nota: %s" % [estado.visitantes_hoy(),
			"visitante" if estado.visitantes_hoy() == 1 else "visitantes", str(mejor) if mejor != EstadoFeria.SIN_NOTA else "—"], "Secundario")
	esquina.add_theme_color_override("font_color", TemaIndustrial.TEXTO_APAGADO)
	esquina.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	esquina.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	esquina.grow_vertical = Control.GROW_DIRECTION_BEGIN
	raiz.add_child(esquina)
	# Más aire hasta el borde del panel (data/legibilidad/: 5 % del lado menor).
	esquina.offset_right = -MARGEN_ESQUINA_PX
	esquina.offset_bottom = -MARGEN_ESQUINA_PX
	return raiz


func _crear_mano() -> Control:
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 40)
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	var titulo := ComponentesUI.etiqueta(config.texto("mano_titulo").to_upper(), "Titulo", true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(titulo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 40)
	for mano: StringName in [&"izquierda", &"derecha"]:
		var boton := ComponentesUI.boton(config.texto("mano_" + String(mano)), "BotonPrimario", ALTO_BOTON_MANO)
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.add_theme_font_size_override("font_size", TAM_BOTON_MANO)
		boton.pressed.connect(func() -> void: mano_elegida.emit(mano))
		botones[String(mano)] = boton
		fila.add_child(boton)
	columna.add_child(fila)
	return columna


func _crear_tutorial() -> Control:
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 22)
	var paso := flujo.paso_actual()
	var cabecera := HBoxContainer.new()
	cabecera.add_child(ComponentesUI.etiqueta("PASO %d DE %d" % [flujo.paso + 1, config.pasos_tutorial.size()], "Rotulo"))
	cabecera.add_child(ComponentesUI.expansor())
	_rotulo_tiempo = ComponentesUI.etiqueta("", "Rotulo")
	cabecera.add_child(_rotulo_tiempo)
	columna.add_child(cabecera)
	var titulo := ComponentesUI.etiqueta(paso.titulo.to_upper() if paso != null else "", "Enorme", true)
	titulo.add_theme_font_size_override("font_size", 96)
	columna.add_child(titulo)
	var texto := ComponentesUI.etiqueta(paso.texto if paso != null else "", "Subtitulo", true)
	texto.add_theme_font_size_override("font_size", 40)
	columna.add_child(texto)
	_barra_paso = ProgressBar.new()
	_barra_paso.custom_minimum_size = Vector2(0.0, 34.0)
	_barra_paso.min_value = 0.0
	_barra_paso.max_value = 1.0
	_barra_paso.show_percentage = false
	_barra_paso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(_barra_paso)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	_distancia = ComponentesUI.Indicador.new("Distancia", 64, true)
	_velocidad = ComponentesUI.Indicador.new("Velocidad", 64, true)
	for indicador in [_distancia, _velocidad]:
		indicador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(indicador)
	columna.add_child(fila)
	cuenta_atras = _crear_cuenta_atras()
	columna.add_child(cuenta_atras)
	columna.add_child(ComponentesUI.expansor())
	var pie := HBoxContainer.new()
	pie.add_child(ComponentesUI.expansor())
	var saltar := ComponentesUI.boton(config.texto("tutorial_saltar"), "", 84.0)
	saltar.custom_minimum_size.x = 420.0
	saltar.pressed.connect(func() -> void: saltar_pedido.emit())
	botones["saltar"] = saltar
	pie.add_child(saltar)
	columna.add_child(pie)
	return columna


func _crear_reto() -> Control:
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	var cabecera := HBoxContainer.new()
	cabecera.add_child(ComponentesUI.etiqueta(config.texto("reto_titulo").to_upper(), "Titulo"))
	cabecera.add_child(ComponentesUI.expansor())
	reloj = ComponentesUI.etiqueta("00:00", "Enorme")
	reloj.add_theme_font_size_override("font_size", TAM_RELOJ)
	cabecera.add_child(reloj)
	columna.add_child(cabecera)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	_distancia = ComponentesUI.Indicador.new("Distancia", 56, true)
	_velocidad = ComponentesUI.Indicador.new("Velocidad", 56, true)
	_angulo = ComponentesUI.Indicador.new("Ángulo", 56, true)
	for indicador in [_distancia, _velocidad, _angulo]:
		indicador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(indicador)
	columna.add_child(fila)
	if PanelCobertura.se_muestra():
		cobertura = PanelCobertura.new()
		var tarjeta := ComponentesUI.tarjeta(cobertura)
		tarjeta.theme_type_variation = "TarjetaCompacta"
		tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
		columna.add_child(tarjeta)
	else:
		columna.add_child(ComponentesUI.expansor())
	cuenta_atras = _crear_cuenta_atras()
	columna.add_child(cuenta_atras)
	var pie := HBoxContainer.new()
	pie.add_child(ComponentesUI.expansor())
	var terminar := ComponentesUI.boton(config.texto("reto_terminar"), "BotonPrimario", 96.0)
	terminar.custom_minimum_size.x = 460.0
	terminar.pressed.connect(func() -> void: terminar_pedido.emit())
	botones["terminar"] = terminar
	pie.add_child(terminar)
	columna.add_child(pie)
	return columna


func _crear_evaluando() -> Control:
	var centro := VBoxContainer.new()
	centro.alignment = BoxContainer.ALIGNMENT_CENTER
	var texto := ComponentesUI.etiqueta(config.texto("evaluando").to_upper(), "Titulo", true)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centro.add_child(texto)
	return centro


func _crear_resultado() -> Control:
	var resultado := GestorSesion.ultimo_resultado
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 22)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 40)
	# Izquierda: la nota, enorme.
	var izquierda := VBoxContainer.new()
	izquierda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izquierda.alignment = BoxContainer.ALIGNMENT_CENTER
	izquierda.add_theme_constant_override("separation", 6)
	if flujo.celebrar:
		banner_celebracion = _crear_celebracion()
		izquierda.add_child(banner_celebracion)
	izquierda.add_child(ComponentesUI.etiqueta(config.texto("resultado_titulo").to_upper(), "Subtitulo"))
	etiqueta_nota = ComponentesUI.etiqueta(str(flujo.nota), "Enorme")
	etiqueta_nota.add_theme_font_size_override("font_size", TAM_NOTA)
	etiqueta_nota.add_theme_color_override("font_color", TemaIndustrial.ACENTO)
	izquierda.add_child(etiqueta_nota)
	izquierda.add_child(ComponentesUI.etiqueta("DE 100  ·  MEJOR DEL DÍA: %s" % (str(estado.mejor_nota_hoy()) \
			if estado.mejor_nota_hoy() != EstadoFeria.SIN_NOTA else "—"), "Rotulo"))
	fila.add_child(izquierda)
	# Derecha: el mapa de calor con su leyenda.
	var derecha := VBoxContainer.new()
	derecha.add_theme_constant_override("separation", 8)
	var mapa := TextureRect.new()
	mapa.custom_minimum_size = Vector2(LADO_MAPA_RESULTADO_PX, LADO_MAPA_RESULTADO_PX * 0.75)
	mapa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mapa.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if resultado != null and resultado.mapa_calor != null:
		mapa.texture = ImageTexture.create_from_image(resultado.mapa_calor)
	derecha.add_child(mapa)
	var leyenda := HBoxContainer.new()
	leyenda.add_theme_constant_override("separation", 8)
	for par: Array in [[PantallaResultados.COLOR_LEYENDA_FALTA, "falta"], [PantallaResultados.COLOR_LEYENDA_BIEN, "bien"],
			[PantallaResultados.COLOR_LEYENDA_SOBRA, "sobra"]]:
		leyenda.add_child(ComponentesUI.muestra_color(par[0], 18.0))
		leyenda.add_child(ComponentesUI.etiqueta(par[1], "Secundario"))
	derecha.add_child(leyenda)
	fila.add_child(derecha)
	columna.add_child(fila)
	# Los consejos, cortos y concretos.
	var consejos := VBoxContainer.new()
	consejos.add_theme_constant_override("separation", 10)
	consejos.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for consejo in flujo.consejos:
		var linea := ComponentesUI.tarjeta(null)
		linea.theme_type_variation = "TarjetaCompacta"
		var etiqueta := ComponentesUI.etiqueta(consejo, "Subtitulo", true)
		etiquetas_consejos.append(etiqueta)
		linea.add_child(etiqueta)
		consejos.add_child(linea)
	columna.add_child(consejos)
	var pie := HBoxContainer.new()
	pie.add_child(ComponentesUI.expansor())
	var siguiente := ComponentesUI.boton(config.texto("resultado_siguiente"), "BotonPrimario", 110.0)
	siguiente.custom_minimum_size.x = 620.0
	siguiente.pressed.connect(func() -> void: siguiente_pedido.emit())
	botones["siguiente"] = siguiente
	pie.add_child(siguiente)
	pie.add_child(ComponentesUI.expansor())
	columna.add_child(pie)
	return columna


## Banner amarillo que late, con confeti, para la mejor nota del día.
func _crear_celebracion() -> Control:
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", TemaIndustrial.caja(TemaIndustrial.ACENTO, Color.TRANSPARENT, 0, 0, 24.0, 10.0))
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var texto := ComponentesUI.etiqueta(config.texto("celebracion").to_upper(), "Subtitulo", true)
	texto.add_theme_color_override("font_color", TemaIndustrial.SOBRE_ACENTO)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(texto)
	var latido := caja.create_tween().set_loops()
	latido.tween_property(caja, "modulate", Color(1.0, 1.0, 1.0, 0.7), 0.5)
	latido.tween_property(caja, "modulate", Color.WHITE, 0.5)
	var confeti := CPUParticles2D.new()
	confeti.amount = 60
	confeti.lifetime = 2.2
	confeti.one_shot = true
	confeti.explosiveness = 0.9
	confeti.emitting = true
	confeti.direction = Vector2(0.0, 1.0)
	confeti.spread = 60.0
	confeti.gravity = Vector2(0.0, 420.0)
	confeti.initial_velocity_min = 120.0
	confeti.initial_velocity_max = 380.0
	confeti.scale_amount_min = 6.0
	confeti.scale_amount_max = 12.0
	confeti.color_ramp = _rampa_confeti()
	confeti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	confeti.emission_rect_extents = Vector2(500.0, 4.0)
	confeti.position = Vector2(500.0, -10.0)
	caja.add_child(confeti)
	return caja


static func _rampa_confeti() -> Gradient:
	var rampa := Gradient.new()
	rampa.colors = PackedColorArray([TemaIndustrial.ACENTO, TemaIndustrial.INFO, TemaIndustrial.BIEN, TemaIndustrial.MAL])
	rampa.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	return rampa


func _crear_cuenta_atras() -> Label:
	var etiqueta := ComponentesUI.etiqueta("3", "Enorme")
	etiqueta.add_theme_font_size_override("font_size", 120)
	etiqueta.add_theme_color_override("font_color", TemaIndustrial.ACENTO)
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.visible = false
	return etiqueta


func _crear_aviso_salida() -> void:
	_aviso_salida = PanelContainer.new()
	_aviso_salida.add_theme_stylebox_override("panel", TemaIndustrial.caja(TemaIndustrial.AVISO, Color.TRANSPARENT, 0, 0, 24.0, 10.0))
	_aviso_salida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso_salida.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_aviso_salida.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso_salida.position.y = 24.0
	_texto_aviso_salida = ComponentesUI.etiqueta(config.texto("salida"), "Subtitulo")
	_texto_aviso_salida.add_theme_color_override("font_color", TemaIndustrial.SOBRE_ACENTO)
	_aviso_salida.add_child(_texto_aviso_salida)
	_aviso_salida.visible = false
	add_child(_aviso_salida)


func _actualizar_indicadores() -> void:
	if not monitor.hay_lectura():
		for indicador: ComponentesUI.Indicador in [_distancia, _velocidad, _angulo]:
			if indicador != null:
				indicador.mostrar("—", MonitorEnVivo.SIN_DATO)
		return
	var c := monitor.criterios
	if _distancia != null:
		if monitor.apunta_a_pieza:
			_distancia.mostrar(FormatoUI.centimetros(monitor.distancia_m, 0), monitor.estado_distancia(),
					"buena %s" % FormatoUI.rango(c.distancia_optima_min_m * 100.0, c.distancia_optima_max_m * 100.0, 0, "cm") if c != null else "")
		else:
			_distancia.mostrar("—", MonitorEnVivo.SIN_DATO, "apunta a la pieza")
	if _angulo != null:
		_angulo.mostrar(FormatoUI.grados(monitor.angulo_grados) if monitor.apunta_a_pieza else "—",
				monitor.estado_angulo(), "máximo %s" % FormatoUI.grados(monitor.angulo_maximo_vigente_grados()) if c != null else "")
	if _velocidad != null:
		_velocidad.mostrar(FormatoUI.velocidad(monitor.velocidad_m_s), monitor.estado_velocidad(),
				"buena %s" % FormatoUI.velocidad(c.velocidad_correcta_m_s) if c != null and c.velocidad_correcta_m_s > 0.0 else "")


func _al_cambiar_paso(_indice: int) -> void:
	if flujo.fase == FlujoFeria.TUTORIAL:
		mostrar(FlujoFeria.TUTORIAL)
