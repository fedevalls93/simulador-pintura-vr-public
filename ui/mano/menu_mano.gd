class_name MenuMano
extends Control
## Menú de mano: panel pequeño sobre la muñeca del mando libre (X lo abre y cierra;
## Tab en escritorio). Lo monta InterfazSesion en un PanelMenu3D pequeño.
##
##   Presión (manómetro que gira, bar), caudal y abanico: los pomos de la pistola, con
##   efecto real en la pintura (gun/ los aplica; la presión llega a paint/).
##   Lectura en vivo: espesor seco medio, cobertura, tiempo y pintura gastada.
##   Color: de la paleta de data/colores/, solo entre piezas (no a mitad de capa).
##   Ayudas visuales (cono e indicador de distancia) y Pausa.
## En examen solo quedan presión, caudal y abanico: ni lectura, ni color, ni ayudas.
## Pintando, arriba: «Dejar secar» (también en examen: no es una ayuda, es parte del trabajo).
## Joystick izquierda/derecha en esa fila elige el tiempo de la lista (data/secado/, sin teclear)
## y en la fila de debajo lo confirma: el tiempo salta de golpe y la pintura seca lo que toca. La
## ayuda depende del nivel (Fácil: ventana recomendada; Medio: botón de la hoja técnica; Difícil y
## examen: nada). Con un sistema de pintado, además, la capa y la mano actuales.
## La boquilla no está aquí: se elige antes de pintar (ficha de la pistola).
##
## Se maneja con el rayo del mando de la pistola o con cualquiera de los dos joysticks:
## arriba/abajo elige fila y izquierda/derecha cambia su valor (mover_seleccion() y
## ajustar_seleccion()). Va dentro de un MarcoMenu (ui/comun/marco_menu.gd) con Atrás =
## Cerrar (también B o Esc) y desplazamiento si no cabe.

## Pide encender o apagar las ayudas visuales (core/principal decide si se puede).
signal ayudas_pedidas
## Pide abrir el menú de pausa.
signal pausa_pedida
## Pide cerrar el menú de mano (Atrás).
signal cerrar_pedido

const FILA_PRESION := &"presion"
const FILA_CAUDAL := &"caudal"
const FILA_ABANICO := &"abanico"
const FILA_COLOR := &"color"
const FILA_AYUDAS := &"ayudas"
const FILA_PAUSA := &"pausa"
## «Dejar secar»: elegir el tiempo (izquierda/derecha) y confirmarlo.
const FILA_SECADO := &"secado"
const FILA_SECAR := &"secar"
const FILAS_EXAMEN: Array[StringName] = [FILA_PRESION, FILA_CAUDAL, FILA_ABANICO]
const FILAS_APRENDIZAJE: Array[StringName] = [FILA_PRESION, FILA_CAUDAL, FILA_ABANICO, FILA_COLOR,
		FILA_AYUDAS, FILA_PAUSA]

## Cada cuánto se pide una lectura del mapa mientras el menú está abierto (s).
const PERIODO_LECTURA_MAPA_S := 2.0
## Lado del mapa de la lectura en vivo (texels): pequeño, solo es una lectura.
const LADO_LECTURA_MAPA := 32
const PERIODO_TEXTO_S := 0.25

## La pistola (gun/), puesta por core/principal. Se usa por su interfaz pública:
## obtener_presion_bar(), rango_presion_bar(), presion_recomendada_bar(),
## obtener_regulacion_caudal(), obtener_regulacion_abanico(), ajustar(param, pasos)
## y las señales reguladores_cambiados y presion_cambiada.
var pistola: Object = null
## Fila elegida con el joystick.
var seleccion: StringName = FILA_PRESION
var ayudas_visibles: bool = true
## Lo pone InterfazSesion: el panel está abierto. (Un Control dentro de un SubViewport
## no sabe si su panel 3D está oculto: is_visible_in_tree() da true igualmente.)
var abierto: bool = false:
	set(valor):
		abierto = valor
		set_process(valor)
		if valor:
			_desde_lectura_s = PERIODO_LECTURA_MAPA_S

var manometro: Manometro = null
var etiqueta_presion: Label = null
var etiqueta_caudal: Label = null
var etiqueta_abanico: Label = null
var etiqueta_espesor: Label = null
var etiqueta_cobertura: Label = null
var etiqueta_tiempo: Label = null
var etiqueta_gastada: Label = null
var etiqueta_color: Label = null
## «Dejar secar»: capa y mano (en un sistema), tiempo elegido, botones y ayuda del nivel.
var etiqueta_capa: Label = null
var etiqueta_tiempo_secado: Label = null
var etiqueta_ayuda_secado: Label = null
var boton_secar: Button = null
var boton_hoja: Button = null
## Tiempo elegido (índice en GestorSesion.tiempos_secado()).
var indice_secado: int = 0
var boton_ayudas: Button = null
var boton_pausa: Button = null
## Índice de la paleta -> botón de muestra.
var botones_color: Dictionary = {}
## Id de fila -> PanelContainer (para resaltar la elegida).
var filas: Dictionary = {}
## Id de fila -> [botón −, botón +].
var botones_fila: Dictionary = {}
var columna_derecha: Control = null
var aviso_examen: Label = null
## Marco común (Atrás = cerrar, desplazamiento, joysticks).
var marco: MarcoMenu = null

var _pintura_gastada_ml: float = 0.0
var _lectura: Dictionary = {}
var _desde_lectura_s: float = PERIODO_LECTURA_MAPA_S
var _desde_texto_s: float = 0.0
var _fila_colores: HFlowContainer = null
var _cabecera_pomos: HBoxContainer = null
var _caja_secado: VBoxContainer = null


func _ready() -> void:
	theme = TemaIndustrial.tema()
	var fondo := Panel.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 34)
	add_child(margen)
	marco = MarcoMenu.new("", TemaIndustrial.ALTO_MIN_BOTON)
	marco.add_theme_constant_override("separation", 6)
	margen.add_child(marco)
	marco.poner_atras(func() -> void: cerrar_pedido.emit(), "Cerrar")
	marco.al_mover_seleccion = func(pasos: int) -> bool:
		mover_seleccion(pasos)
		return true
	marco.al_ajustar_seleccion = func(pasos: int) -> bool:
		ajustar_seleccion(pasos)
		return true
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 18)
	marco.contenido.add_child(columnas)
	columnas.add_child(_crear_pomos())
	columna_derecha = _crear_derecha()
	columnas.add_child(columna_derecha)
	# El panel es pequeño: Atrás (Cerrar) va arriba, junto a «PISTOLA», y no hay fila de pie.
	var cerrar := marco.boton_atras
	cerrar.get_parent().remove_child(cerrar)
	cerrar.custom_minimum_size = Vector2(170.0, TemaIndustrial.ALTO_MIN_BOTON)
	cerrar.add_theme_font_size_override("font_size", TemaIndustrial.TAM_PEQUENO + 1)
	_cabecera_pomos.add_child(cerrar)
	marco.pie.visible = false

	EventBus.pintura_aplicada.connect(_al_aplicar_pintura)
	EventBus.sesion_iniciada.connect(_al_iniciar_sesion)
	EventBus.lectura_mapa_lista.connect(_al_recibir_lectura)
	GestorSesion.estado_cambiado.connect(func(_e: StringName) -> void: refrescar())
	GestorSesion.configuracion_cambiada.connect(refrescar)
	GestorSesion.color_cambiado.connect(func(_i: int) -> void: refrescar())
	GestorSesion.sistema_cambiado.connect(_refrescar_capa)
	set_process(abierto)
	refrescar()


func _process(delta: float) -> void:
	if not abierto:
		return
	_desde_texto_s += delta
	if _desde_texto_s >= PERIODO_TEXTO_S:
		_desde_texto_s = 0.0
		_refrescar_lectura()
		_refrescar_capa()
	if not es_examen() and GestorSesion.estado == GestorSesion.ESTADO_PINTANDO:
		_desde_lectura_s += delta
		if _desde_lectura_s >= PERIODO_LECTURA_MAPA_S:
			_desde_lectura_s = 0.0
			EventBus.lectura_mapa_pedida.emit(LADO_LECTURA_MAPA)


## Engancha la pistola (gun/) cuyos pomos se enseñan y se mueven.
func establecer_pistola(nueva: Object) -> void:
	pistola = nueva
	if pistola != null:
		if pistola.has_signal(&"reguladores_cambiados"):
			pistola.connect(&"reguladores_cambiados", func(_c: float, _a: float) -> void: _refrescar_pomos())
		if pistola.has_signal(&"presion_cambiada"):
			pistola.connect(&"presion_cambiada", func(_p: float) -> void: _refrescar_pomos())
	_refrescar_pomos()


func es_examen() -> bool:
	return GestorSesion.modo == GestorSesion.MODO_EXAMEN


## Filas que se pueden elegir ahora (en examen, solo los pomos).
func filas_disponibles() -> Array[StringName]:
	var lista: Array[StringName] = FILAS_EXAMEN if es_examen() else FILAS_APRENDIZAJE
	if _con_secado():
		var con_secado: Array[StringName] = [FILA_SECADO, FILA_SECAR]
		con_secado.append_array(lista)
		return con_secado
	return lista


## true si se está pintando (se enseña «Dejar secar»).
func _con_secado() -> bool:
	return GestorSesion.estado == GestorSesion.ESTADO_PINTANDO


## Joystick arriba (−1) / abajo (+1): cambia la fila elegida.
func mover_seleccion(pasos: int) -> void:
	var lista := filas_disponibles()
	var k := maxi(lista.find(seleccion), 0)
	seleccion = lista[clampi(k + pasos, 0, lista.size() - 1)]
	_resaltar()
	# Si el menú no cabe entero (se desplaza), la fila elegida siempre a la vista.
	if marco != null and filas.has(seleccion):
		marco.desplazable.ensure_control_visible(filas[seleccion])


## Joystick izquierda (−1) / derecha (+1): cambia el valor de la fila elegida.
func ajustar_seleccion(pasos: int) -> void:
	if not filas_disponibles().has(seleccion):
		return
	match seleccion:
		FILA_PRESION, FILA_CAUDAL, FILA_ABANICO:
			if pistola != null:
				pistola.call(&"ajustar", seleccion, pasos)
		FILA_COLOR:
			_cambiar_color(pasos)
		FILA_AYUDAS:
			ayudas_pedidas.emit()
		FILA_SECADO:
			var n := GestorSesion.tiempos_secado().size()
			if n > 0:
				indice_secado = clampi(indice_secado + pasos, 0, n - 1)
			_refrescar_capa()
		FILA_SECAR:
			var lista := GestorSesion.tiempos_secado()
			if indice_secado >= 0 and indice_secado < lista.size():
				GestorSesion.dejar_secar(lista[indice_secado])
		FILA_PAUSA:
			pausa_pedida.emit()


## Lo pone core/principal: si las ayudas visuales están encendidas.
func establecer_ayudas_visibles(visibles: bool) -> void:
	ayudas_visibles = visibles
	refrescar()


## Qué se ve según el modo y la fase.
func refrescar() -> void:
	if columna_derecha == null:
		return
	var examen := es_examen()
	columna_derecha.visible = not examen
	aviso_examen.visible = examen
	_refrescar_capa()
	if not filas_disponibles().has(seleccion):
		seleccion = FILA_PRESION
	boton_ayudas.text = "AYUDAS: %s" % ("SÍ" if ayudas_visibles else "NO")
	_refrescar_colores()
	_refrescar_pomos()
	_refrescar_lectura()
	_resaltar()


# --- Interno ---------------------------------------------------------------------

func _crear_pomos() -> Control:
	var caja := VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_theme_constant_override("separation", 8)
	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation", 10)
	var rotulo := ComponentesUI.etiqueta("PISTOLA", "Rotulo")
	rotulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecera.add_child(rotulo)
	cabecera.add_child(ComponentesUI.expansor())
	aviso_examen = ComponentesUI.etiqueta("EXAMEN: SOLO POMOS", "Rotulo")
	aviso_examen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	aviso_examen.add_theme_color_override("font_color", TemaIndustrial.INFO)
	cabecera.add_child(aviso_examen)
	caja.add_child(cabecera)
	_cabecera_pomos = cabecera
	caja.add_child(_crear_fila_capa())

	var presion := HBoxContainer.new()
	presion.add_theme_constant_override("separation", 10)
	manometro = Manometro.new()
	presion.add_child(manometro)
	var datos_presion := VBoxContainer.new()
	datos_presion.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	datos_presion.alignment = BoxContainer.ALIGNMENT_CENTER
	datos_presion.add_child(ComponentesUI.etiqueta("PRESIÓN", "Rotulo"))
	etiqueta_presion = ComponentesUI.etiqueta("", "Dato")
	datos_presion.add_child(etiqueta_presion)
	datos_presion.add_child(_botones_menos_mas(FILA_PRESION))
	presion.add_child(datos_presion)
	caja.add_child(_fila(FILA_PRESION, presion))

	etiqueta_caudal = ComponentesUI.etiqueta("", "Subtitulo")
	caja.add_child(_fila(FILA_CAUDAL, _pomo("CAUDAL", etiqueta_caudal, FILA_CAUDAL)))
	etiqueta_abanico = ComponentesUI.etiqueta("", "Subtitulo")
	caja.add_child(_fila(FILA_ABANICO, _pomo("ABANICO", etiqueta_abanico, FILA_ABANICO)))
	return caja


func _crear_fila_capa() -> Control:
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	etiqueta_capa = ComponentesUI.etiqueta("", "Rotulo", true)
	etiqueta_capa.add_theme_color_override("font_color", TemaIndustrial.ACENTO)
	caja.add_child(etiqueta_capa)
	etiqueta_tiempo_secado = ComponentesUI.etiqueta("", "Subtitulo")
	caja.add_child(_fila(FILA_SECADO, _pomo("DEJAR SECAR", etiqueta_tiempo_secado, FILA_SECADO)))
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 8)
	boton_secar = ComponentesUI.boton("Secar", "BotonPrimario", 56.0)
	boton_secar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton_secar.pressed.connect(func() -> void:
		seleccion = FILA_SECAR
		ajustar_seleccion(1))
	botones.add_child(boton_secar)
	boton_hoja = ComponentesUI.boton("Hoja técnica", "", 56.0)
	boton_hoja.toggle_mode = true
	boton_hoja.toggled.connect(func(_a: bool) -> void: _refrescar_capa())
	botones.add_child(boton_hoja)
	caja.add_child(_fila(FILA_SECAR, botones))
	etiqueta_ayuda_secado = ComponentesUI.etiqueta("", "Secundario", true)
	etiqueta_ayuda_secado.add_theme_color_override("font_color", TemaIndustrial.INFO)
	caja.add_child(etiqueta_ayuda_secado)
	caja.visible = false
	caja.name = "Secado"
	_caja_secado = caja
	return caja


## «Dejar secar»: visible pintando; el tiempo elegido, si se puede secar y la ayuda del nivel.
func _refrescar_capa() -> void:
	if etiqueta_capa == null:
		return
	var visible_ := _con_secado()
	_caja_secado.visible = visible_
	if not visible_:
		return
	etiqueta_capa.text = GestorSesion.texto_capa_y_mano().to_upper()
	etiqueta_capa.visible = not etiqueta_capa.text.is_empty()
	var lista := GestorSesion.tiempos_secado()
	indice_secado = clampi(indice_secado, 0, maxi(lista.size() - 1, 0))
	var tiempo := VentanaRepintado.texto_tiempo(lista[indice_secado]) if not lista.is_empty() else "—"
	etiqueta_tiempo_secado.text = tiempo
	var puede := GestorSesion.puede_dejar_secar()
	boton_secar.text = ("Secar %s" % tiempo).to_upper()
	boton_secar.disabled = not puede
	(botones_fila[FILA_SECADO][0] as Button).disabled = indice_secado <= 0
	(botones_fila[FILA_SECADO][1] as Button).disabled = indice_secado >= lista.size() - 1
	var ayuda := GestorSesion.ayuda_secado()
	boton_hoja.visible = ayuda == ConfiguracionSecado.AYUDA_HOJA_TECNICA
	var texto := ""
	if ayuda == ConfiguracionSecado.AYUDA_VENTANA:
		texto = GestorSesion.texto_ayuda_secado()
	elif boton_hoja.visible and boton_hoja.button_pressed:
		texto = GestorSesion.hoja_tecnica_secado()
	if not puede:
		texto = "Pinta primero: no hay nada que secar."
	etiqueta_ayuda_secado.text = texto
	etiqueta_ayuda_secado.visible = not texto.is_empty()


func _crear_derecha() -> Control:
	var caja := VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_theme_constant_override("separation", 8)
	caja.add_child(ComponentesUI.etiqueta("EN VIVO", "Rotulo"))
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 14)
	rejilla.add_theme_constant_override("v_separation", 2)
	etiqueta_espesor = _dato(rejilla, "ESPESOR SECO")
	etiqueta_cobertura = _dato(rejilla, "COBERTURA")
	etiqueta_tiempo = _dato(rejilla, "TIEMPO")
	etiqueta_gastada = _dato(rejilla, "PINTURA")
	caja.add_child(rejilla)

	var color := VBoxContainer.new()
	color.add_theme_constant_override("separation", 4)
	# Con letra partida y muestras que bajan de línea: antes, pintando («· SOLO ENTRE
	# PIEZAS») o con muchos colores, el menú se salía del panel por la derecha.
	etiqueta_color = ComponentesUI.etiqueta("", "Rotulo", true)
	color.add_child(etiqueta_color)
	_fila_colores = HFlowContainer.new()
	_fila_colores.add_theme_constant_override("h_separation", 6)
	_fila_colores.add_theme_constant_override("v_separation", 6)
	color.add_child(_fila_colores)
	caja.add_child(_fila(FILA_COLOR, color))

	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 10)
	boton_ayudas = ComponentesUI.boton("Ayudas", "", 60.0)
	boton_ayudas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton_ayudas.pressed.connect(func() -> void: ayudas_pedidas.emit())
	var fila_ayudas := _fila(FILA_AYUDAS, boton_ayudas)
	fila_ayudas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botones.add_child(fila_ayudas)
	boton_pausa = ComponentesUI.boton("Pausa", "", 60.0)
	boton_pausa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton_pausa.pressed.connect(func() -> void: pausa_pedida.emit())
	var fila_pausa := _fila(FILA_PAUSA, boton_pausa)
	fila_pausa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botones.add_child(fila_pausa)
	caja.add_child(botones)
	return caja


func _fila(id: StringName, contenido: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_child(contenido)
	filas[id] = panel
	return panel


func _pomo(rotulo: String, etiqueta: Label, id: StringName) -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", -2)
	textos.add_child(ComponentesUI.etiqueta(rotulo, "Rotulo"))
	textos.add_child(etiqueta)
	fila.add_child(textos)
	fila.add_child(_botones_menos_mas(id))
	return fila


func _botones_menos_mas(id: StringName) -> HBoxContainer:
	var caja := HBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	var menos := ComponentesUI.boton("−", "", 56.0)
	menos.custom_minimum_size.x = 64.0
	menos.pressed.connect(_pulsar_pomo.bind(id, -1))
	caja.add_child(menos)
	var mas := ComponentesUI.boton("+", "", 56.0)
	mas.custom_minimum_size.x = 64.0
	mas.pressed.connect(_pulsar_pomo.bind(id, 1))
	caja.add_child(mas)
	botones_fila[id] = [menos, mas]
	return caja


func _pulsar_pomo(id: StringName, pasos: int) -> void:
	seleccion = id
	ajustar_seleccion(pasos)


func _dato(rejilla: GridContainer, rotulo: String) -> Label:
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", -4)
	caja.add_child(ComponentesUI.etiqueta(rotulo, "Rotulo"))
	var valor := ComponentesUI.etiqueta("—", "Subtitulo")
	caja.add_child(valor)
	rejilla.add_child(caja)
	return valor


func _resaltar() -> void:
	for id: StringName in filas:
		var panel: PanelContainer = filas[id]
		var elegida := id == seleccion
		panel.add_theme_stylebox_override("panel", TemaIndustrial.caja(
				TemaIndustrial.SUPERFICIE_ALTA if elegida else Color.TRANSPARENT,
				TemaIndustrial.ACENTO if elegida else Color.TRANSPARENT, 3 if elegida else 0, 6, 16.0, 12.0))


func _refrescar_pomos() -> void:
	if etiqueta_presion == null or pistola == null:
		return
	var presion := float(pistola.call(&"obtener_presion_bar"))
	var rango: Vector2 = pistola.call(&"rango_presion_bar")
	manometro.minimo_bar = rango.x
	manometro.maximo_bar = rango.y
	manometro.recomendada_bar = float(pistola.call(&"presion_recomendada_bar"))
	var producto := GestorSesion.producto
	if producto != null and producto.presion_maxima_bar > 0.0:
		# Lo mismo que en la preparación del equipo: el rango de la hoja técnica en verde.
		manometro.minimo_producto_bar = producto.presion_minima_bar
		manometro.maximo_producto_bar = producto.presion_maxima_bar
		manometro.recomendada_bar = producto.presion_recomendada_bar
	manometro.valor_bar = presion
	etiqueta_presion.text = "%s bar" % FormatoUI.decimal(presion, 1)
	var caudal := float(pistola.call(&"obtener_regulacion_caudal"))
	var abanico := float(pistola.call(&"obtener_regulacion_abanico"))
	var ficha: FichaPistola = pistola.get(&"ficha_pistola") as FichaPistola
	etiqueta_caudal.text = FormatoUI.porcentaje(caudal * 100.0)
	etiqueta_abanico.text = FormatoUI.porcentaje(abanico * 100.0)
	if ficha != null:
		etiqueta_caudal.text += " · %s ml/min" % FormatoUI.decimal(ficha.caudal_maximo_ml_min * caudal, 0)
		etiqueta_abanico.text += " · %s" % FormatoUI.centimetros(ficha.anchura_abanico_m * abanico, 0)
	(botones_fila[FILA_PRESION][0] as Button).disabled = presion <= rango.x + 0.001
	(botones_fila[FILA_PRESION][1] as Button).disabled = presion >= rango.y - 0.001


func _refrescar_lectura() -> void:
	if etiqueta_tiempo == null:
		return
	etiqueta_tiempo.text = FormatoUI.reloj(GestorSesion.tiempo_pintando_s)
	etiqueta_gastada.text = FormatoUI.mililitros(_pintura_gastada_ml)
	if _lectura.is_empty():
		etiqueta_espesor.text = "—"
		etiqueta_cobertura.text = "—"
	else:
		etiqueta_espesor.text = FormatoUI.micras(float(_lectura["espesor_seco_medio_um"]))
		etiqueta_cobertura.text = FormatoUI.porcentaje(float(_lectura["cobertura_pct"]))


func _refrescar_colores() -> void:
	if _fila_colores == null:
		return
	for hijo in _fila_colores.get_children():
		_fila_colores.remove_child(hijo)
		hijo.queue_free()
	botones_color.clear()
	var paleta := GestorSesion.paleta
	var se_puede := GestorSesion.puede_cambiar_color()
	var nombre := GestorSesion.nombre_color()
	etiqueta_color.text = "COLOR: %s%s" % [(nombre if not nombre.is_empty() else "el del producto").to_upper(),
			"" if se_puede else " · SOLO ENTRE PIEZAS"]
	if paleta == null:
		return
	for k in paleta.indices_para(GestorSesion.producto):
		var boton := Button.new()
		boton.custom_minimum_size = Vector2(56.0, 56.0)
		boton.focus_mode = Control.FOCUS_NONE
		boton.tooltip_text = paleta.nombres[k]
		var elegido := k == GestorSesion.color_indice
		boton.add_theme_stylebox_override("normal", TemaIndustrial.caja(paleta.colores[k],
				TemaIndustrial.ACENTO if elegido else TemaIndustrial.LINEA, 4 if elegido else 2, 4))
		boton.add_theme_stylebox_override("hover", TemaIndustrial.caja(paleta.colores[k], TemaIndustrial.TEXTO, 3, 4))
		boton.add_theme_stylebox_override("disabled", TemaIndustrial.caja(paleta.colores[k].darkened(0.5),
				TemaIndustrial.LINEA, 2, 4))
		boton.disabled = not se_puede
		boton.pressed.connect(func() -> void:
			seleccion = FILA_COLOR
			GestorSesion.establecer_color(-1 if GestorSesion.color_indice == k else k))
		ComponentesUI.avisar_al_pulsar(boton)
		botones_color[k] = boton
		_fila_colores.add_child(boton)


## Joystick sobre la fila de color: el siguiente o el anterior de la paleta.
func _cambiar_color(pasos: int) -> void:
	var paleta := GestorSesion.paleta
	if paleta == null or not GestorSesion.puede_cambiar_color():
		return
	var lista := paleta.indices_para(GestorSesion.producto)
	if lista.is_empty():
		return
	var k := lista.find(GestorSesion.color_indice)
	# -1 (el del producto) va antes del primero.
	var posicion := clampi(k + pasos, -1, lista.size() - 1)
	GestorSesion.establecer_color(-1 if posicion < 0 else lista[posicion])


func _al_aplicar_pintura(_t: TelemetriaPistola, emitido_ml: float, _depositado_ml: float) -> void:
	_pintura_gastada_ml += emitido_ml


func _al_iniciar_sesion(_id: String, _pieza: FichaPieza, _producto: FichaProducto, _pistola: FichaPistola) -> void:
	_pintura_gastada_ml = 0.0
	_lectura = {}
	_desde_lectura_s = PERIODO_LECTURA_MAPA_S


func _al_recibir_lectura(mapa: MapaEspesor) -> void:
	var pieza := GestorSesion.pieza
	var criterios := GestorSesion.criterios_practica(pieza) if pieza != null else null
	var lectura := LecturaEnVivo.calcular(mapa, pieza, GestorSesion.producto, criterios)
	if not lectura.is_empty():
		_lectura = lectura
		_refrescar_lectura()
