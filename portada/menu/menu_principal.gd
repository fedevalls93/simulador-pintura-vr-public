class_name MenuPrincipal
extends Control
## Menú principal: interfaz 2D que se dibuja en un panel 3D (PanelMenu3D de ui/), igual
## con el rayo del mando que con el ratón.
##
## Pantallas:
##   inicio  -> ocho opciones a la izquierda y, a la derecha, qué hace la que está
##              resaltada. Las que aún no existen salen apagadas con "Próximamente".
##   ajustes -> volumen, mano dominante y estatura (se guardan solos).
##   feria   -> confirmación «¿Activar el modo feria?» (Sí / No; sin contestar se cancela sola).
##   salir   -> confirmación.
## Cambia de pantalla con un deslizamiento; los botones entran escalonados.
## Cada pantalla es un MarcoMenu (ui/comun/marco_menu.gd), como todos los menús: inicio es
## la raíz (sin Atrás; Aceptar entra en la opción resaltada y el joystick la cambia);
## ajustes tiene Atrás; salir tiene Atrás (Cancelar) y Aceptar (Salir).
## No navega a ningún sitio: emite opcion_elegida(id) y quien lo monta decide (Portada /
## Arranque). Avisa al EventBus de cada resaltado, pulsación y cambio de pantalla (para
## el sonido).

## Se ha elegido una opción que sale del menú: practica, practica_rapida, tutorial,
## repeticion, feria (ya confirmada), profesor o salir (ya confirmado).
signal opcion_elegida(id: StringName)
## Con gafas: el alumno pide medir su estatura con la altura de las gafas.
signal medir_estatura_pedido

const PANTALLA_INICIO := &"inicio"
const PANTALLA_AJUSTES := &"ajustes"
const PANTALLA_SALIR := &"salir"
const PANTALLA_FERIA := &"feria"
const DESPLAZAMIENTO_TRANSICION := 70.0
const SEGUNDOS_AVISO := 3.5

var configuracion: ConfiguracionPortada = null
## Textos y tiempos del modo feria (data/feria/): la opción del menú y su confirmación.
var configuracion_feria: ConfiguracionFeria = null
var ajustes: AjustesJugador = null
var admite_ventanas: bool = true
var modo_vr: bool = false
var pantalla: StringName = PANTALLA_INICIO
var pantalla_actual: MarcoMenu = null
## Botones de la pantalla de inicio: id -> BotonMenuPrincipal.
var botones: Dictionary = {}
## Opción resaltada (la que explica el recuadro de la derecha).
var opcion_resaltada: StringName = OpcionesMenuPrincipal.PRACTICA

# Controles de la pantalla de ajustes y de salir (públicos para los tests).
var boton_volumen_menos: Button = null
var boton_volumen_mas: Button = null
var barra_volumen: BarraSegmentos = null
var botones_mano: Dictionary = {}
var boton_estatura_menos: Button = null
var boton_estatura_mas: Button = null
var etiqueta_estatura: Label = null
var etiqueta_volumen: Label = null
var boton_medir: Button = null
var boton_restablecer: Button = null
var boton_atras: Button = null
var boton_cancelar_salir: Button = null
var boton_confirmar_salir: Button = null
var boton_no_feria: Button = null
var boton_si_feria: Button = null
var etiqueta_cuenta_feria: Label = null
var aviso: Label = null

var _escenario: Control = null
var _cabecera: Control = null
var _detalle: Control = null
var _detalle_icono: IconoGrande = null
var _detalle_titulo: Label = null
var _detalle_estado: PanelContainer = null
var _detalle_texto: Label = null
var _caja_aviso: PanelContainer = null
var _animacion_aviso: Tween = null
var _opciones: Array[Dictionary] = []
var _boton_entrar: Button = null
var _espera_feria_s: float = 0.0


func _init(config: ConfiguracionPortada, ajustes_jugador: AjustesJugador, ventanas: bool, vr: bool) -> void:
	configuracion = config
	configuracion_feria = ConfiguracionFeria.por_defecto()
	ajustes = ajustes_jugador
	admite_ventanas = ventanas
	modo_vr = vr
	name = "MenuPrincipal"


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
	_cabecera = _crear_cabecera()
	columna.add_child(_cabecera)
	var margen := MarginContainer.new()
	margen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right"]:
		margen.add_theme_constant_override("margin_" + lado, 52)
	margen.add_theme_constant_override("margin_top", 30)
	margen.add_theme_constant_override("margin_bottom", 44)
	columna.add_child(margen)
	_escenario = Control.new()
	_escenario.name = "Escenario"
	_escenario.clip_contents = true
	margen.add_child(_escenario)
	_crear_aviso()
	if ajustes != null:
		ajustes.cambiado.connect(_refrescar_ajustes)
	ir_a(PANTALLA_INICIO, false, false)


# --- Navegación dentro del menú -----------------------------------------------------------

## Cambia de pantalla. hacia_atras: el deslizamiento va al revés.
func ir_a(destino: StringName, hacia_atras: bool = false, animar: bool = true) -> void:
	var nueva: MarcoMenu
	match destino:
		PANTALLA_AJUSTES:
			nueva = _crear_ajustes()
		PANTALLA_SALIR:
			nueva = _crear_salir()
		PANTALLA_FERIA:
			nueva = _crear_feria()
		_:
			destino = PANTALLA_INICIO
			nueva = _crear_inicio()
	var anterior := pantalla_actual
	pantalla = destino
	pantalla_actual = nueva
	nueva.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_escenario.add_child(nueva)
	_refrescar_ajustes()
	var duracion := configuracion.duracion_transicion_menu_s if configuracion != null else 0.0
	if anterior != null:
		_bloquear_entrada(anterior)
		if animar and duracion > 0.0 and is_inside_tree():
			var sentido := 1.0 if hacia_atras else -1.0
			var salida := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			salida.tween_property(anterior, ^"position:x", DESPLAZAMIENTO_TRANSICION * sentido, duracion * 0.8)
			salida.tween_property(anterior, ^"modulate:a", 0.0, duracion * 0.8)
			salida.chain().tween_callback(anterior.queue_free)
			nueva.position.x = -DESPLAZAMIENTO_TRANSICION * sentido
			nueva.modulate.a = 0.0
			var entrada := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			entrada.tween_property(nueva, ^"position:x", 0.0, duracion).set_delay(duracion * 0.25)
			entrada.tween_property(nueva, ^"modulate:a", 1.0, duracion).set_delay(duracion * 0.25)
		else:
			_escenario.remove_child(anterior)
			anterior.queue_free()
		if pantalla == PANTALLA_INICIO and animar:
			_animar_botones(duracion * 0.4)
	_avisar_bus(&"menu_pantalla_cambiada", [pantalla])


## Atrás (botón Atrás, tecla Esc o botón B del mando): desde inicio (la raíz, sin botón
## Atrás) a la confirmación de salir; en las demás, su Atrás.
func atras() -> void:
	_pulsar_elemento(&"atras", true)
	if pantalla == PANTALLA_INICIO or pantalla_actual == null:
		ir_a(PANTALLA_SALIR)
	elif not pantalla_actual.atras():
		ir_a(PANTALLA_INICIO, true)


## Aceptar (botón Aceptar, Intro o A): en inicio entra en la opción resaltada.
func aceptar() -> bool:
	return pantalla_actual != null and pantalla_actual.aceptar()


## Joystick arriba/abajo (pasos > 0 = abajo) y izquierda/derecha.
func desplazar(pasos: int) -> bool:
	return pantalla_actual != null and pantalla_actual.desplazar(pasos)


func ajustar(pasos: int) -> bool:
	return pantalla_actual != null and pantalla_actual.ajustar(pasos)


## El marco de la pantalla que se ve.
func marco_activo() -> MarcoMenu:
	return pantalla_actual


## Joystick en inicio: resalta la opción anterior o siguiente.
func mover_resaltado(pasos: int) -> bool:
	var ids: Array = []
	for opcion: Dictionary in _opciones:
		ids.append(opcion["id"])
	if ids.is_empty():
		return false
	var k := clampi(maxi(ids.find(opcion_resaltada), 0) + pasos, 0, ids.size() - 1)
	var id: StringName = ids[k]
	if botones.has(id):
		(botones[id] as BotonMenuPrincipal).resaltar(true)
	_al_resaltar_opcion(id)
	return true


## Lo mismo que pulsar la opción "id" en la pantalla de inicio.
func elegir(id: StringName) -> void:
	var estado := OpcionesMenuPrincipal.estado_de(configuracion, id, admite_ventanas)
	if estado != OpcionesMenuPrincipal.ESTADO_DISPONIBLE:
		_pulsar_elemento(id, false)
		return
	_pulsar_elemento(id, true)
	match id:
		OpcionesMenuPrincipal.AJUSTES:
			ir_a(PANTALLA_AJUSTES)
		OpcionesMenuPrincipal.SALIR:
			ir_a(PANTALLA_SALIR)
		OpcionesMenuPrincipal.FERIA:
			ir_a(PANTALLA_FERIA)
		_:
			opcion_elegida.emit(id)


## Entrada del panel: la cabecera y los botones aparecen escalonados.
func animar_entrada() -> void:
	if _cabecera != null and is_inside_tree():
		_cabecera.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(_cabecera, ^"modulate:a", 1.0, 0.35).set_delay(0.1)
	if pantalla == PANTALLA_INICIO:
		_animar_botones(0.18)


## Mensaje corto abajo del panel (p. ej. "Panel del profesor abierto en el monitor").
func mostrar_aviso(texto: String) -> void:
	aviso.text = texto
	_caja_aviso.visible = true
	_caja_aviso.modulate.a = 1.0
	if _animacion_aviso != null:
		_animacion_aviso.kill()
	if is_inside_tree():
		_animacion_aviso = create_tween()
		_animacion_aviso.tween_interval(SEGUNDOS_AVISO)
		_animacion_aviso.tween_property(_caja_aviso, ^"modulate:a", 0.0, 0.5)
		_animacion_aviso.tween_callback(func() -> void: _caja_aviso.visible = false)


# --- Pantalla de inicio -------------------------------------------------------------------

func _crear_inicio() -> MarcoMenu:
	botones.clear()
	_opciones = OpcionesMenuPrincipal.lista(configuracion, admite_ventanas, configuracion_feria)
	var marco := MarcoMenu.new()
	marco.name = "Inicio"
	var raiz := HBoxContainer.new()
	raiz.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_theme_constant_override("separation", 30)
	marco.contenido.add_child(raiz)
	var lista := VBoxContainer.new()
	lista.custom_minimum_size = Vector2(590.0, 0.0)
	lista.add_theme_constant_override("separation", 8)
	raiz.add_child(lista)
	for k in _opciones.size():
		var opcion := _opciones[k]
		var id: StringName = opcion["id"]
		var boton := BotonMenuPrincipal.new(id, opcion["titulo"], "%02d" % (k + 1), opcion["disponible"],
			opcion["estado"], id == OpcionesMenuPrincipal.SALIR)
		boton.resaltado.connect(_al_resaltar_opcion)
		boton.pressed.connect(elegir.bind(id))
		boton.pulsado_no_disponible.connect(elegir)
		lista.add_child(boton)
		botones[id] = boton
	raiz.add_child(_crear_detalle())
	# La raíz: sin Atrás (B o Esc llevan a la confirmación de salir). Aceptar entra en la
	# opción resaltada; el joystick cambia cuál.
	marco.poner_aceptar(func() -> void: elegir(opcion_resaltada), "Entrar")
	_boton_entrar = marco.boton_aceptar
	marco.al_mover_seleccion = mover_resaltado
	# Aceptar va dentro de la tarjeta de la opción (debajo de su explicación) y no hay fila
	# de pie: así caben las siete opciones sin desplazar.
	_boton_entrar.get_parent().remove_child(_boton_entrar)
	_boton_entrar.size_flags_vertical = Control.SIZE_SHRINK_END
	_boton_entrar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detalle.add_child(_boton_entrar)
	marco.pie.visible = false
	_mostrar_detalle(opcion_resaltada, false)
	if botones.has(opcion_resaltada):
		(botones[opcion_resaltada] as BotonMenuPrincipal).resaltar(true)
	return marco


func _crear_detalle() -> Control:
	var tarjeta := ComponentesUI.tarjeta()
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tarjeta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tarjeta.add_child(columna)
	_detalle = columna
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detalle_icono = IconoGrande.new()
	_detalle_icono.custom_minimum_size = Vector2(92.0, 92.0)
	fila.add_child(_detalle_icono)
	var titulos := VBoxContainer.new()
	titulos.add_theme_constant_override("separation", 6)
	titulos.alignment = BoxContainer.ALIGNMENT_CENTER
	titulos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detalle_titulo = ComponentesUI.etiqueta("", "Titulo")
	titulos.add_child(_detalle_titulo)
	_detalle_estado = ComponentesUI.chip("")
	_detalle_estado.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	titulos.add_child(_detalle_estado)
	fila.add_child(titulos)
	columna.add_child(fila)
	var linea := ColorRect.new()
	linea.color = TemaIndustrial.LINEA
	linea.custom_minimum_size = Vector2(0.0, 2.0)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(linea)
	_detalle_texto = ComponentesUI.etiqueta("", "", true)
	_detalle_texto.add_theme_color_override("font_color", TemaIndustrial.TEXTO_SECUNDARIO)
	columna.add_child(_detalle_texto)
	columna.add_child(ComponentesUI.expansor())
	var pista := ComponentesUI.etiqueta(
		"APUNTA Y APRIETA EL GATILLO  ·  JOYSTICK Y A: ELEGIR" if modo_vr
		else "HAZ CLIC EN UNA OPCIÓN  ·  ↑↓ E INTRO  ·  ESC: SALIR", "Rotulo", true)
	pista.add_theme_color_override("font_color", TemaIndustrial.TEXTO_APAGADO)
	columna.add_child(pista)
	return tarjeta


func _al_resaltar_opcion(id: StringName) -> void:
	for otro: StringName in botones:
		if otro != id:
			(botones[otro] as BotonMenuPrincipal).resaltar(false)
	_avisar_bus(&"menu_elemento_resaltado", [id])
	if id != opcion_resaltada:
		_mostrar_detalle(id, true)


func _mostrar_detalle(id: StringName, animar: bool) -> void:
	opcion_resaltada = id
	if _detalle_titulo == null:
		return
	var opcion: Dictionary = {}
	for candidata: Dictionary in _opciones:
		if candidata["id"] == id:
			opcion = candidata
	if opcion.is_empty():
		return
	var disponible: bool = opcion["disponible"]
	if _boton_entrar != null and is_instance_valid(_boton_entrar):
		_boton_entrar.text = ("Entrar: %s" % String(opcion["titulo"])).to_upper()
		_boton_entrar.disabled = not disponible
	_detalle_titulo.text = String(opcion["titulo"])
	_detalle_texto.text = String(opcion["descripcion"])
	_detalle_icono.id = id
	_detalle_icono.color = TemaIndustrial.ACENTO if disponible else TemaIndustrial.TEXTO_APAGADO
	_detalle_icono.queue_redraw()
	var texto_estado: Label = _detalle_estado.get_node("Texto")
	texto_estado.text = ("DISPONIBLE" if disponible else String(opcion["estado"])).to_upper()
	texto_estado.add_theme_color_override("font_color", TemaIndustrial.BIEN if disponible else TemaIndustrial.ACENTO)
	if animar and is_inside_tree():
		_detalle.modulate.a = 0.35
		_detalle.position.y = 10.0
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(_detalle, ^"modulate:a", 1.0, 0.22)
		t.tween_property(_detalle, ^"position:y", 0.0, 0.22)


func _animar_botones(retraso: float) -> void:
	var k := 0
	for id: StringName in OpcionesMenuPrincipal.ORDEN:
		if botones.has(id):
			(botones[id] as BotonMenuPrincipal).animar_entrada(retraso + k * 0.045)
			k += 1


# --- Pantalla de ajustes --------------------------------------------------------------------

func _crear_ajustes() -> MarcoMenu:
	var marco := MarcoMenu.new("Ajustes")
	marco.name = "Ajustes"
	var raiz := marco.contenido
	var guardado := ComponentesUI.etiqueta("SE GUARDAN SOLOS", "Rotulo")
	guardado.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	marco.barra_titulo.add_child(guardado)

	# Volumen.
	var controles_volumen := HBoxContainer.new()
	controles_volumen.add_theme_constant_override("separation", 14)
	boton_volumen_menos = _boton_pequeno("−", &"volumen_menos")
	boton_volumen_menos.pressed.connect(func() -> void: ajustes.ajustar_volumen(-1))
	controles_volumen.add_child(boton_volumen_menos)
	barra_volumen = BarraSegmentos.new()
	barra_volumen.custom_minimum_size = Vector2(300.0, 64.0)
	barra_volumen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra_volumen.valor_elegido.connect(func(valor: float) -> void:
		_pulsar_elemento(&"volumen_barra", true)
		ajustes.establecer_volumen(valor))
	barra_volumen.mouse_entered.connect(_avisar_bus.bind(&"menu_elemento_resaltado", [&"volumen_barra"]))
	controles_volumen.add_child(barra_volumen)
	boton_volumen_mas = _boton_pequeno("+", &"volumen_mas")
	boton_volumen_mas.pressed.connect(func() -> void: ajustes.ajustar_volumen(1))
	controles_volumen.add_child(boton_volumen_mas)
	etiqueta_volumen = ComponentesUI.etiqueta("", "Dato")
	etiqueta_volumen.custom_minimum_size = Vector2(110.0, 0.0)
	etiqueta_volumen.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controles_volumen.add_child(etiqueta_volumen)
	raiz.add_child(_fila_ajuste(IconosMenu.VOLUMEN, "Volumen", "Música y efectos de todo el simulador.", controles_volumen))

	# Mano dominante.
	var controles_mano := HBoxContainer.new()
	controles_mano.add_theme_constant_override("separation", 14)
	var grupo := ButtonGroup.new()
	botones_mano.clear()
	for mano: StringName in [AjustesJugador.MANO_IZQUIERDA, AjustesJugador.MANO_DERECHA]:
		var boton := Button.new()
		boton.text = String(mano).to_upper()
		boton.theme_type_variation = "Opcion"
		boton.toggle_mode = true
		boton.button_group = grupo
		boton.focus_mode = Control.FOCUS_NONE
		boton.custom_minimum_size = Vector2(200.0, 84.0)
		boton.pressed.connect(func() -> void: ajustes.establecer_mano(mano))
		_conectar_sonido(boton, StringName("mano_" + String(mano)))
		controles_mano.add_child(boton)
		botones_mano[mano] = boton
	raiz.add_child(_fila_ajuste(IconosMenu.MANO, "Mano dominante", "La que lleva la pistola. El rayo del menú sale de las dos.", controles_mano))

	# Estatura.
	var controles_estatura := HBoxContainer.new()
	controles_estatura.add_theme_constant_override("separation", 14)
	boton_estatura_menos = _boton_pequeno("−", &"estatura_menos")
	boton_estatura_menos.pressed.connect(func() -> void: ajustes.ajustar_estatura(-1))
	controles_estatura.add_child(boton_estatura_menos)
	etiqueta_estatura = ComponentesUI.etiqueta("", "Dato")
	etiqueta_estatura.custom_minimum_size = Vector2(130.0, 0.0)
	etiqueta_estatura.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controles_estatura.add_child(etiqueta_estatura)
	boton_estatura_mas = _boton_pequeno("+", &"estatura_mas")
	boton_estatura_mas.pressed.connect(func() -> void: ajustes.ajustar_estatura(1))
	controles_estatura.add_child(boton_estatura_mas)
	boton_medir = ComponentesUI.boton("Medir", "", 76.0)
	boton_medir.custom_minimum_size.x = 140.0
	boton_medir.visible = modo_vr
	boton_medir.pressed.connect(func() -> void: medir_estatura_pedido.emit())
	_conectar_sonido(boton_medir, &"estatura_medir")
	controles_estatura.add_child(boton_medir)
	var explicacion := "La pieza empieza a una altura cómoda para ti; luego se puede subir o bajar."
	if modo_vr:
		explicacion += " «Medir»: ponte recto con las gafas."
	raiz.add_child(_fila_ajuste(IconosMenu.ESTATURA, "Estatura", explicacion, controles_estatura))

	marco.poner_atras(func() -> void:
		_pulsar_elemento(&"atras", true)
		ir_a(PANTALLA_INICIO, true))
	boton_atras = marco.boton_atras
	boton_atras.custom_minimum_size.x = 220.0
	boton_atras.mouse_entered.connect(_avisar_bus.bind(&"menu_elemento_resaltado", [&"atras"]))
	boton_restablecer = ComponentesUI.boton("Restablecer", "", 76.0)
	boton_restablecer.custom_minimum_size.x = 260.0
	boton_restablecer.pressed.connect(func() -> void: ajustes.restablecer())
	_conectar_sonido(boton_restablecer, &"restablecer")
	marco.pie_centro.alignment = BoxContainer.ALIGNMENT_END
	marco.pie_centro.add_child(boton_restablecer)
	return marco


func _fila_ajuste(icono: StringName, titulo: String, detalle: String, controles: Control) -> Control:
	var tarjeta := ComponentesUI.tarjeta()
	tarjeta.theme_type_variation = "TarjetaCompacta"
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	tarjeta.add_child(fila)
	var dibujo := IconoGrande.new()
	dibujo.id = icono
	dibujo.color = TemaIndustrial.ACENTO
	dibujo.custom_minimum_size = Vector2(54.0, 54.0)
	dibujo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(dibujo)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 2)
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_child(ComponentesUI.etiqueta(titulo, "Subtitulo"))
	textos.add_child(ComponentesUI.etiqueta(detalle, "Secundario", true))
	fila.add_child(textos)
	controles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(controles)
	return tarjeta


func _boton_pequeno(texto: String, id: StringName) -> Button:
	var boton := ComponentesUI.boton(texto, "", 76.0)
	boton.text = texto
	boton.custom_minimum_size.x = 84.0
	boton.add_theme_font_size_override("font_size", 40)
	_conectar_sonido(boton, id)
	return boton


func _refrescar_ajustes() -> void:
	if ajustes == null or pantalla != PANTALLA_AJUSTES or etiqueta_volumen == null:
		return
	etiqueta_volumen.text = FormatoUI.porcentaje(ajustes.volumen * 100.0)
	barra_volumen.valor = ajustes.volumen
	boton_volumen_menos.disabled = ajustes.volumen <= 0.0
	boton_volumen_mas.disabled = ajustes.volumen >= 1.0
	for mano: StringName in botones_mano:
		(botones_mano[mano] as Button).set_pressed_no_signal(mano == ajustes.mano_dominante)
	etiqueta_estatura.text = "%s m" % FormatoUI.decimal(ajustes.estatura_m, 2)
	# Los límites de estatura son de data/jugador/ (antes se leían, mal, de la configuración
	# de la portada: la pantalla de ajustes daba un error de script al abrirse).
	var limites := ajustes.configuracion()
	boton_estatura_menos.disabled = ajustes.estatura_m <= limites.estatura_min_m + 0.0001
	boton_estatura_mas.disabled = ajustes.estatura_m >= limites.estatura_max_m - 0.0001


# --- Pantalla de salir ----------------------------------------------------------------------

func _crear_salir() -> MarcoMenu:
	var marco := MarcoMenu.new("", 86.0)
	marco.name = "Salir"
	var raiz := CenterContainer.new()
	raiz.size_flags_vertical = Control.SIZE_EXPAND_FILL
	marco.contenido.add_child(raiz)
	var tarjeta := ComponentesUI.tarjeta()
	tarjeta.custom_minimum_size = Vector2(760.0, 0.0)
	raiz.add_child(tarjeta)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 18)
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	tarjeta.add_child(columna)
	var dibujo := IconoGrande.new()
	dibujo.id = IconosMenu.SALIR
	dibujo.color = TemaIndustrial.MAL
	dibujo.custom_minimum_size = Vector2(84.0, 84.0)
	dibujo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	columna.add_child(dibujo)
	var pregunta := ComponentesUI.etiqueta("¿Salir del simulador?", "Titulo")
	pregunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(pregunta)
	var nota := ComponentesUI.etiqueta("Los ajustes y el historial de prácticas ya están guardados.", "Secundario", true)
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(nota)
	marco.poner_atras(func() -> void:
		_pulsar_elemento(&"cancelar", true)
		ir_a(PANTALLA_INICIO, true), "Cancelar")
	boton_cancelar_salir = marco.boton_atras
	boton_cancelar_salir.custom_minimum_size.x = 300.0
	boton_cancelar_salir.mouse_entered.connect(_avisar_bus.bind(&"menu_elemento_resaltado", [&"cancelar"]))
	marco.poner_aceptar(func() -> void:
		_pulsar_elemento(&"salir_confirmado", true)
		opcion_elegida.emit(OpcionesMenuPrincipal.SALIR), "Salir", "BotonPeligro")
	boton_confirmar_salir = marco.boton_aceptar
	boton_confirmar_salir.custom_minimum_size.x = 300.0
	boton_confirmar_salir.mouse_entered.connect(_avisar_bus.bind(&"menu_elemento_resaltado", [&"salir_confirmado"]))
	return marco


# --- Pantalla del modo feria ------------------------------------------------------------------

## Confirmación de «Modo feria»: Sí lo activa (opcion_elegida(feria)) y No (o Atrás, o el tiempo
## de configuracion_feria.segundos_confirmar_entrada sin contestar) vuelve a la lista.
func _crear_feria() -> MarcoMenu:
	var marco := MarcoMenu.new("", 86.0)
	marco.name = "Feria"
	var raiz := CenterContainer.new()
	raiz.size_flags_vertical = Control.SIZE_EXPAND_FILL
	marco.contenido.add_child(raiz)
	var tarjeta := ComponentesUI.tarjeta()
	tarjeta.custom_minimum_size = Vector2(900.0, 0.0)
	raiz.add_child(tarjeta)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 18)
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	tarjeta.add_child(columna)
	var dibujo := IconoGrande.new()
	dibujo.id = IconosMenu.FERIA
	dibujo.color = TemaIndustrial.ACENTO
	dibujo.custom_minimum_size = Vector2(84.0, 84.0)
	dibujo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	columna.add_child(dibujo)
	var pregunta := ComponentesUI.etiqueta(configuracion_feria.texto("menu_confirmar_pregunta"), "Titulo")
	pregunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(pregunta)
	var nota := ComponentesUI.etiqueta(configuracion_feria.texto("menu_confirmar_nota"), "Secundario", true)
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(nota)
	etiqueta_cuenta_feria = ComponentesUI.etiqueta("", "Rotulo")
	etiqueta_cuenta_feria.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_cuenta_feria.visible = configuracion_feria.segundos_confirmar_entrada > 0.0
	columna.add_child(etiqueta_cuenta_feria)
	marco.poner_atras(func() -> void:
		_pulsar_elemento(&"cancelar", true)
		ir_a(PANTALLA_INICIO, true), configuracion_feria.texto("menu_confirmar_no"))
	boton_no_feria = marco.boton_atras
	boton_no_feria.custom_minimum_size.x = 300.0
	boton_no_feria.mouse_entered.connect(_avisar_bus.bind(&"menu_elemento_resaltado", [&"feria_no"]))
	marco.poner_aceptar(func() -> void:
		_pulsar_elemento(&"feria_si", true)
		opcion_elegida.emit(OpcionesMenuPrincipal.FERIA), configuracion_feria.texto("menu_confirmar_si"))
	boton_si_feria = marco.boton_aceptar
	boton_si_feria.custom_minimum_size.x = 300.0
	boton_si_feria.mouse_entered.connect(_avisar_bus.bind(&"menu_elemento_resaltado", [&"feria_si"]))
	_espera_feria_s = configuracion_feria.segundos_confirmar_entrada
	_refrescar_cuenta_feria()
	return marco


## Sin contestar a «¿Activar el modo feria?», se cancela sola (no se queda abierta delante de un visitante).
func _process(delta: float) -> void:
	if pantalla != PANTALLA_FERIA or configuracion_feria.segundos_confirmar_entrada <= 0.0:
		return
	_espera_feria_s -= delta
	if _espera_feria_s <= 0.0:
		ir_a(PANTALLA_INICIO, true)
		return
	_refrescar_cuenta_feria()


func _refrescar_cuenta_feria() -> void:
	if etiqueta_cuenta_feria != null and is_instance_valid(etiqueta_cuenta_feria):
		etiqueta_cuenta_feria.text = configuracion_feria.texto("menu_confirmar_cuenta") % ceili(maxf(_espera_feria_s, 0.0))


# --- Cabecera y aviso -------------------------------------------------------------------------

func _crear_cabecera() -> Control:
	var barra := PanelContainer.new()
	barra.theme_type_variation = "Barra"
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	barra.add_child(fila)
	var logo := TextureRect.new()
	logo.texture = preload("res://portada/logotipo/logotipo.svg")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(60.0, 60.0)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(logo)
	var titulos := VBoxContainer.new()
	titulos.add_theme_constant_override("separation", -4)
	titulos.alignment = BoxContainer.ALIGNMENT_CENTER
	var nombre := configuracion.titulo
	if not configuracion.distintivo.is_empty():
		nombre += " " + configuracion.distintivo
	var titulo := ComponentesUI.etiqueta(nombre.to_upper(), "Subtitulo")
	titulo.add_theme_font_override("font", TemaIndustrial.fuente_titulo())
	titulos.add_child(titulo)
	titulos.add_child(ComponentesUI.etiqueta("%s · MENÚ PRINCIPAL" % configuracion.centro.to_upper(), "Rotulo"))
	fila.add_child(titulos)
	fila.add_child(ComponentesUI.expansor())
	var modo := ComponentesUI.chip("Modo VR" if modo_vr else "Modo escritorio", TemaIndustrial.TEXTO_SECUNDARIO)
	modo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(modo)
	return barra


func _crear_aviso() -> void:
	_caja_aviso = PanelContainer.new()
	_caja_aviso.theme_type_variation = "Tarjeta"
	_caja_aviso.add_theme_stylebox_override("panel", TemaIndustrial.caja(Color("2a2510"), TemaIndustrial.ACENTO, 2, 6, 26, 14))
	_caja_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_caja_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caja_aviso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caja_aviso.offset_bottom = -34.0
	_caja_aviso.visible = false
	aviso = ComponentesUI.etiqueta("", "")
	aviso.add_theme_font_override("font", TemaIndustrial.fuente_seminegrita())
	_caja_aviso.add_child(aviso)
	add_child(_caja_aviso)


# --- Utilidades --------------------------------------------------------------------------------

func _conectar_sonido(boton: BaseButton, id: StringName) -> void:
	boton.mouse_entered.connect(_avisar_bus.bind(&"menu_elemento_resaltado", [id]))
	boton.pressed.connect(_pulsar_elemento.bind(id, true))


func _pulsar_elemento(id: StringName, disponible: bool) -> void:
	_avisar_bus(&"menu_elemento_pulsado", [id, disponible])


## Emite una señal del EventBus (si está: en algunos tests no hay árbol).
func _avisar_bus(senal: StringName, argumentos: Array) -> void:
	var arbol := Engine.get_main_loop() as SceneTree
	var bus := arbol.root.get_node_or_null(^"EventBus") if arbol != null else null
	if bus != null:
		bus.callv(&"emit_signal", [senal] + argumentos)


## Mientras sale con su animación, una pantalla ya no responde al rayo ni al ratón.
static func _bloquear_entrada(nodo: Node) -> void:
	if nodo is MarcoMenu:
		(nodo as MarcoMenu).retirado = true
	if nodo is Control:
		(nodo as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for hijo: Node in nodo.get_children():
		_bloquear_entrada(hijo)


## Icono grande dibujado (IconosMenu).
class IconoGrande:
	extends Control

	var id: StringName = &""
	var color: Color = TemaIndustrial.ACENTO

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var lado := minf(size.x, size.y)
		IconosMenu.dibujar(self, id, Rect2((size - Vector2(lado, lado)) * 0.5, Vector2(lado, lado)), color,
			maxf(3.0, lado / 18.0))


## Barra de volumen de 10 segmentos; se puede pulsar en cualquier segmento.
class BarraSegmentos:
	extends Control

	signal valor_elegido(valor: float)

	const SEGMENTOS := 10

	var valor: float = 0.0:
		set(nuevo):
			valor = clampf(nuevo, 0.0, 1.0)
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(evento: InputEvent) -> void:
		var clic := evento as InputEventMouseButton
		if clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT and size.x > 0.0:
			valor_elegido.emit(ceilf(clamp(clic.position.x / size.x, 0.0, 1.0) * SEGMENTOS) / SEGMENTOS)
			accept_event()

	func _draw() -> void:
		var hueco := 6.0
		var ancho := (size.x - hueco * (SEGMENTOS - 1)) / SEGMENTOS
		var llenos := roundi(valor * SEGMENTOS)
		for k in SEGMENTOS:
			var alto := size.y * (0.45 + 0.55 * float(k + 1) / SEGMENTOS)
			var caja := Rect2(k * (ancho + hueco), size.y - alto, ancho, alto)
			var color := TemaIndustrial.ACENTO if k < llenos else TemaIndustrial.SUPERFICIE_ALTA
			draw_style_box(TemaIndustrial.caja(color, TemaIndustrial.LINEA if k >= llenos else color, 1, 3), caja)
