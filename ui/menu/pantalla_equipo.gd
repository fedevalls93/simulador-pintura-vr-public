class_name PantallaEquipo
extends MarcoMenu
## «Antes de pintar», el equipo como rutina guiada (apartado 6.2 de docs/docente/base-libro.md).
## A la izquierda, los pasos numerados, cada uno con su marca (✓ cumple la ficha, ⚠ no la cumple,
## · nada que comprobar); a la derecha, el paso elegido con lo que pide la ficha del producto
## (data/productos/) y su ajuste:
##   1 LEE LA FICHA     espesor, manos, oreo, repintado, boquillas, presión y viscosidad.
##   2 BOQUILLA         las de data/pistolas/, con las de la ficha marcadas. Más grande = más caudal;
##                      una que no es de la ficha hace que descuelgue antes.
##   3 MEZCLA           (fase 3d) mezclar con las manos en la mesa de preparación: lo que pide la ficha y, con la
##                      ayuda de Fácil, lo que llevas en el vaso. Sin la rutina (práctica rápida, feria, tutorial) el
##                      producto sale ya mezclado.
##   4 VISCOSIDAD       medirla con la copa en la mesa (la última medida); sin la rutina, la de la ficha.
##   5 PRESIÓN          el manómetro de la entrada de aire, con el rango del producto en verde. Por
##                      debajo, piel de naranja; por encima, pulverizado seco.
##   6 ABANICO          el regulador de abanico (% de la anchura de la ficha de la pistola).
##   7 MANO Y COLOR     normal o capa fina (cada una con su espesor, FichaProducto) y los colores de
##                      data/colores/ que valen para el producto.
## Los pasos de MEZCLA y VISCOSIDAD son gestos con los mandos (o el ratón): la marca ✓ sale cuando el simulador VE el paso hecho
## (GestorSesion.paso_de_rutina_hecho), no si está bien; en examen, sin marcas. La mesa se ve mientras esta pantalla está abierta
## (GestorSesion.pedir_mesa) y se oculta al empezar la cuenta atrás.
## Abajo, «Limpiar la pistola» y «Drenar el filtro de aire»: lo que el simulador no puede comprobar,
## como lista de «hecho» (GestorSesion.marcar_hecho). No cuentan para la nota; la fase 3d los
## sustituirá por acciones físicas.
##
## Los ajustes son los mismos que los del menú de mano (la pistola de gun/, por su interfaz pública):
## lo que se ajusta aquí es lo que hay al empezar. Se aplican en el momento (no hay nada pendiente de
## aceptar al volver). Empezar nunca se bloquea por la rutina: con el equipo mal se puede pintar igual
## y se evalúa. En aprendizaje, el pie avisa de lo que no cumple la ficha y de lo que falta marcar; en
## examen no hay pistas: los datos de la ficha se ven, las marcas y los avisos no.
##
## Quién la abre: «Empezar» del asistente de la práctica, el botón «Equipo» de la práctica rápida (opcional: esa práctica
## no pide la rutina) y «Preparar el equipo» de PantallaEntreCapas (capa >= 0: el producto de esa capa
## del sistema; Atrás y «Listo» vuelven a las capas). El modo feria y el tutorial no pasan por aquí.
## Atrás: al resumen del asistente (o, con práctica rápida, al nombre). Aceptar («Empezar»):
## GestorSesion.iniciar_sesion().

const TITULOS := {
	RutinaPrevia.PASO_FICHA: "Lee la ficha",
	RutinaPrevia.PASO_BOQUILLA: "Boquilla",
	RutinaPrevia.PASO_MEZCLA: "Mezcla",
	RutinaPrevia.PASO_VISCOSIDAD: "Viscosidad",
	RutinaPrevia.PASO_PRESION: "Presión de aire",
	RutinaPrevia.PASO_ABANICO: "Abanico",
	RutinaPrevia.PASO_MANO_COLOR: "Mano y color",
}
const NOMBRES_HECHO := {
	RutinaPrevia.HECHO_LIMPIAR_PISTOLA: "Limpiar la pistola",
	RutinaPrevia.HECHO_DRENAR_FILTRO: "Drenar el filtro de aire",
	RutinaPrevia.HECHO_ANTIESTATICO: "Trapo antiestático",
}
const MARCAS := {
	RutinaPrevia.Estado.INFO: "·",
	RutinaPrevia.Estado.BIEN: "✓",
	RutinaPrevia.Estado.AVISO: "⚠",
}
const ANCHO_LISTA_PASOS := 450.0

var boton_empezar: Button = null
## Id del paso (RutinaPrevia.PASO_*) -> botón de la lista de pasos.
var botones_paso: Dictionary = {}
## Id del paso de «hecho» (RutinaPrevia.HECHO_*) -> botón.
var botones_hecho: Dictionary = {}
## El paso que se ve a la derecha.
var paso_actual: StringName = RutinaPrevia.PASO_FICHA
## Capa del sistema que se prepara (entre capas); -1 = la del menú (o un producto suelto).
var capa: int = -1
## Diámetro (texto "1.3") -> botón de esa boquilla.
var botones_boquilla: Dictionary = {}
var manometro: Manometro = null
var etiqueta_presion: Label = null
var etiqueta_rango_presion: Label = null
var etiqueta_abanico: Label = null
## Texto del paso del abanico: cómo es el correcto y, con la rutina (fase 3d-2), la prueba en la probeta de la mesa.
var etiqueta_abanico_gesto: Label = null
var etiqueta_caudal: Label = null
var etiqueta_ficha_boquilla: Label = null
var etiqueta_estado_boquilla: Label = null
var boton_siguiente_paso: Button = null
var etiqueta_viscosidad: Label = null
var etiqueta_estado_viscosidad: Label = null
## Paso de la mezcla (fase 3d): lo que pide la ficha, la instrucción y, con ayuda visual, lo que llevas en el vaso.
var etiqueta_mezcla_ficha: Label = null
var etiqueta_mezcla_gesto: Label = null
var etiqueta_mezcla_vaso: Label = null
var etiqueta_viscosidad_gesto: Label = null
var botones_presion: Array[Button] = []
var botones_abanico: Array[Button] = []
## Índice de la paleta -> botón de color (-1 = el del producto).
var botones_color: Dictionary = {}
var etiqueta_color: Label = null
## Tipo de mano (CriteriosEvaluacion.MANO_NORMAL / MANO_CAPA_FINA) -> botón.
var botones_mano: Dictionary = {}
var etiqueta_mano: Label = null

var _menu: MenuSesion = null
var _pistola: Object = null
var _producto_capa: FichaProducto = null
var _grupo_boquilla := ButtonGroup.new()
var _grupo_mano := ButtonGroup.new()
var _grupo_pasos := ButtonGroup.new()
var _aviso: Label = null
var _fila_colores: HFlowContainer = null
var _paginas: Dictionary = {}
## Lo que enseñaban los botones de «hecho» la última vez (_refrescar_hechos).
var _clave_hechos: String = ""
## Hay un refresco de la rutina pedido para el final del fotograma (_pedir_refresco_rutina).
var _refresco_pendiente: bool = false


func _init(menu: MenuSesion, capa_: int = -1) -> void:
	_menu = menu
	_pistola = menu.pistola if menu != null else null
	capa = capa_
	var sistema := GestorSesion.sistema
	if capa >= 0 and sistema != null and sistema.capa(capa) != null:
		_producto_capa = sistema.capa(capa).producto_efectivo()
	else:
		capa = -1
	super("Antes de pintar")
	etiqueta_titulo.text = _texto_titulo()

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 24)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(cuerpo)
	cuerpo.add_child(_columna_pasos())
	var tarjeta := ComponentesUI.tarjeta()
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var paginas := VBoxContainer.new()
	paginas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tarjeta.add_child(paginas)
	for paso: StringName in RutinaPrevia.PASOS:
		var pagina: VBoxContainer = call("_pagina_%s" % paso)
		pagina.name = "Pagina_%s" % paso
		pagina.visible = false
		_paginas[paso] = pagina
		paginas.add_child(pagina)
	cuerpo.add_child(tarjeta)
	_crear_franja_hecho()

	_aviso = ComponentesUI.etiqueta("", "Secundario", true)
	_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pie_centro.add_child(_aviso)
	poner_atras(_atras)
	if capa >= 0:
		poner_aceptar(_menu.salir_de_equipo_entre_capas, "Listo")
	else:
		poner_aceptar(func() -> void: GestorSesion.iniciar_sesion(), "Empezar")
	boton_empezar = boton_aceptar

	if _pistola != null:
		for senal: StringName in [&"reguladores_cambiados", &"presion_cambiada", &"boquilla_cambiada"]:
			if _pistola.has_signal(senal):
				_pistola.connect(senal, _al_cambiar_pistola.unbind(_aridad(senal)))
	GestorSesion.color_cambiado.connect(func(_i: int) -> void: _refrescar_colores())
	GestorSesion.configuracion_cambiada.connect(_al_cambiar_configuracion)
	GestorSesion.rutina_cambiada.connect(_pedir_refresco_rutina)
	refrescar()
	mostrar_paso(RutinaPrevia.PASO_FICHA)


func _enter_tree() -> void:
	# La mesa de preparación se ve mientras esta pantalla está abierta (si este intento pide la rutina).
	GestorSesion.pedir_mesa(true, capa)


func _exit_tree() -> void:
	GestorSesion.pedir_mesa(false)
	if GestorSesion.rutina_cambiada.is_connected(_pedir_refresco_rutina):
		GestorSesion.rutina_cambiada.disconnect(_pedir_refresco_rutina)
	if GestorSesion.configuracion_cambiada.is_connected(_al_cambiar_configuracion):
		GestorSesion.configuracion_cambiada.disconnect(_al_cambiar_configuracion)
	if _pistola == null or not is_instance_valid(_pistola):
		return
	for conexion: Dictionary in get_incoming_connections():
		var senal: Signal = conexion["signal"]
		if senal.get_object() == _pistola:
			senal.disconnect(conexion["callable"])


## El producto para el que se prepara el equipo: el de la capa (entre capas) o el de la sesión.
func producto() -> FichaProducto:
	return _producto_capa if _producto_capa != null else GestorSesion.producto


## Vuelve a poner todos los valores (pistola, producto, color).
func refrescar() -> void:
	_refrescar_ficha()
	_refrescar_boquillas()
	_refrescar_mezcla()
	_refrescar_viscosidad()
	_refrescar_presion()
	_refrescar_abanico()
	_refrescar_colores()
	_refrescar_mano()
	_refrescar_hechos()
	_refrescar_pasos()
	_actualizar_aviso()


## Enseña a la derecha el paso (RutinaPrevia.PASO_*) y lo marca en la lista.
func mostrar_paso(paso: StringName) -> void:
	if not _paginas.has(paso):
		return
	paso_actual = paso
	for id: StringName in _paginas:
		(_paginas[id] as Control).visible = id == paso
	for id: StringName in botones_paso:
		(botones_paso[id] as Button).set_pressed_no_signal(id == paso)
	var siguiente := RutinaPrevia.PASOS.find(paso) + 1
	boton_siguiente_paso.disabled = siguiente >= RutinaPrevia.PASOS.size()
	# Lo que depende de la mesa, al día al enseñarlo (mientras está oculto no se reescribe: _refrescar_rutina).
	match paso:
		RutinaPrevia.PASO_ABANICO:
			_refrescar_abanico_gesto()
		RutinaPrevia.PASO_MEZCLA:
			_refrescar_mezcla()
		RutinaPrevia.PASO_VISCOSIDAD:
			_refrescar_viscosidad()


## El estado de un paso con el equipo montado. En examen no hay pistas: todo INFO.
func estado_paso(paso: StringName) -> RutinaPrevia.Estado:
	if not GestorSesion.ayudas_visuales_activas():
		return RutinaPrevia.Estado.INFO
	# Mezclar y medir con las manos: ✓ cuando el simulador lo ve hecho (no si está bien). Sin rutina, la viscosidad es la de la ficha.
	if paso == RutinaPrevia.PASO_MEZCLA or (paso == RutinaPrevia.PASO_VISCOSIDAD and GestorSesion.rutina_pedida()) \
			or (paso == RutinaPrevia.PASO_ABANICO and GestorSesion.rutina_pedida()):
		if not GestorSesion.rutina_pedida():
			return RutinaPrevia.Estado.INFO
		return RutinaPrevia.Estado.BIEN if GestorSesion.paso_de_rutina_hecho(paso, capa) else RutinaPrevia.Estado.INFO
	return RutinaPrevia.estado(paso, producto(), _boquilla(), _presion())


# --- Pasos y «hecho» ---------------------------------------------------------------------

func _texto_titulo() -> String:
	var texto := "Antes de pintar"
	if _producto_capa != null and GestorSesion.sistema != null:
		texto += " · %s (capa %d de %d)" % [GestorSesion.sistema.capa(capa).nombre_mostrado(), capa + 1,
				GestorSesion.sistema.numero_capas()]
	elif GestorSesion.producto != null:
		texto += " · %s" % GestorSesion.producto.nombre
	return texto


func _columna_pasos() -> Control:
	var columna := VBoxContainer.new()
	columna.name = "Pasos"
	columna.custom_minimum_size.x = ANCHO_LISTA_PASOS
	columna.add_theme_constant_override("separation", 6)
	for k in RutinaPrevia.PASOS.size():
		var paso: StringName = RutinaPrevia.PASOS[k]
		var b := ComponentesUI.boton("", "Opcion", 64.0)
		b.toggle_mode = true
		b.button_group = _grupo_pasos
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.name = "Paso_%s" % paso
		_compactar(b, "Opcion")
		b.pressed.connect(mostrar_paso.bind(paso))
		botones_paso[paso] = b
		columna.add_child(b)
	boton_siguiente_paso = ComponentesUI.boton("Siguiente paso ›", "", 64.0)
	_compactar(boton_siguiente_paso)
	boton_siguiente_paso.pressed.connect(func() -> void:
		var k := RutinaPrevia.PASOS.find(paso_actual) + 1
		if k < RutinaPrevia.PASOS.size():
			mostrar_paso(RutinaPrevia.PASOS[k]))
	columna.add_child(boton_siguiente_paso)
	return columna


## Abajo: lo que el simulador no puede comprobar, para marcar a mano.
func _crear_franja_hecho() -> void:
	var franja := VBoxContainer.new()
	franja.name = "Hecho"
	franja.add_theme_constant_override("separation", 6)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	# Con siete pasos y «Siguiente paso» no queda alto para la nota de debajo: lo que decía («márcalos tú cuando los hagas: el
	# simulador no los comprueba y no cuentan para la nota») va en el rótulo y en el tooltip de cada botón.
	var rotulo := ComponentesUI.etiqueta("ANTES DE EMPEZAR · MÁRCALOS TÚ", "Rotulo")
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(rotulo)
	for id: StringName in RutinaPrevia.HECHOS:
		var b := ComponentesUI.boton(String(NOMBRES_HECHO[id]), "Opcion", 64.0)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.name = "Hecho_%s" % id
		b.tooltip_text = "El simulador no lo comprueba y no cuenta para la nota: márcalo cuando lo hagas."

		_compactar(b, "Opcion")
		b.toggled.connect(func(marcado: bool) -> void: GestorSesion.marcar_hecho(id, marcado))
		botones_hecho[id] = b
		fila.add_child(b)
	franja.add_child(fila)
	contenido.add_child(franja)


func _refrescar_pasos() -> void:
	for k in RutinaPrevia.PASOS.size():
		var paso: StringName = RutinaPrevia.PASOS[k]
		var estado := estado_paso(paso)
		var b: Button = botones_paso[paso]
		b.text = ("%s  %d  %s" % [MARCAS[estado], k + 1, TITULOS[paso]]).to_upper()
		_colorear(b, TemaIndustrial.BIEN if estado == RutinaPrevia.Estado.BIEN
				else (TemaIndustrial.AVISO if estado == RutinaPrevia.Estado.AVISO else null))


## Lo que cuenta la mesa (mezcla, medida) o que cambia la rutina: se vuelve a poner lo que depende de ella.
## La rutina ha cambiado (lo que cuenta la mesa, un «hecho»…): se refresca UNA vez, al final del fotograma. Con la mesa abierta llega 10 veces por
## segundo mientras se vierte, y desde dentro del paso de la mesa: así su fotograma no carga con la pantalla.
func _pedir_refresco_rutina() -> void:
	if _refresco_pendiente:
		return
	_refresco_pendiente = true
	_refrescar_ahora.call_deferred()


func _refrescar_ahora() -> void:
	_refresco_pendiente = false
	if not is_inside_tree():
		return
	_refrescar_hechos()
	_refrescar_rutina()


## Con la mesa abierta llega 10 veces por segundo mientras se vierte: las páginas de la derecha solo se reescriben si están a la vista
## (mostrar_paso() pone al día la que se enseña); la lista de pasos y el pie, siempre.
func _refrescar_rutina() -> void:
	match paso_actual:
		RutinaPrevia.PASO_ABANICO:
			_refrescar_abanico_gesto()
		RutinaPrevia.PASO_MEZCLA:
			_refrescar_mezcla()
		RutinaPrevia.PASO_VISCOSIDAD:
			_refrescar_viscosidad()
	_refrescar_pasos()
	_actualizar_aviso()


func _refrescar_hechos() -> void:
	# Se llama con cada cambio de la rutina (10 veces por segundo mientras se vierte en la mesa): si los «hecho» no han cambiado, nada que tocar
	# (el aviso del pie lo pone _refrescar_rutina, conectada a la misma señal).
	var clave := str(GestorSesion.rutina_pedida())
	for id: StringName in botones_hecho:
		clave += "1" if GestorSesion.esta_hecho(id) else "0"
	if clave == _clave_hechos:
		return
	_clave_hechos = clave
	for id: StringName in botones_hecho:
		var b: Button = botones_hecho[id]
		var hecho := GestorSesion.esta_hecho(id)
		b.set_pressed_no_signal(hecho)
		b.text = ("%s  %s" % ["✓" if hecho else "·", NOMBRES_HECHO[id]]).to_upper()
		# Con la rutina física, «limpiar la pistola» no se marca a mano: el simulador ve si se ha purgado (y limpiado si venía sucia).
		var lo_ve_el_simulador := RutinaPrevia.HECHOS_DE_LA_MESA.has(id) and GestorSesion.rutina_pedida()
		b.disabled = lo_ve_el_simulador
		if lo_ve_el_simulador:
			var ayuda := _texto_rutina("antes_hecho_%s" % id)
			# Solo si cambia: se refresca 10 veces por segundo mientras se vierte en la mesa.
			if b.tooltip_text != ayuda:
				b.tooltip_text = ayuda
	if _aviso != null:
		_actualizar_aviso()


## Botón de 64 px de alto (el mínimo para el rayo): con el aire de arriba y de abajo del tema (20 px) los botones
## de la lista medirían 87 y no cabrían a la vez. Mismos colores y bordes del tema (de la variación `variacion`),
## menos aire arriba y abajo. No cambia la letra.
static func _compactar(b: Button, variacion: String = "Button") -> void:
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var original := TemaIndustrial.tema().get_stylebox(estado, variacion) as StyleBoxFlat
		if original == null:
			continue
		var caja := original.duplicate() as StyleBoxFlat
		caja.content_margin_top = 10.0
		caja.content_margin_bottom = 10.0
		b.add_theme_stylebox_override(estado, caja)


## Pone el color del texto del botón en todos sus estados (null = el del tema).
static func _colorear(b: Button, color: Variant) -> void:
	for clave: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		if color == null:
			if b.has_theme_color_override(clave):
				b.remove_theme_color_override(clave)
		else:
			_color_si_cambia(b, clave, color as Color)


## Cambia un color del tema solo si es otro: cada cambio obliga a recolocar el control (y la mesa lo pide mientras se vierte).
static func _color_si_cambia(control: Control, clave: StringName, color: Color) -> void:
	if not control.has_theme_color_override(clave) or control.get_theme_color(clave) != color:
		control.add_theme_color_override(clave, color)


# --- Páginas (el paso que se ve a la derecha) -----------------------------------------------

func _pagina(paso: StringName) -> VBoxContainer:
	var pagina := VBoxContainer.new()
	pagina.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pagina.add_theme_constant_override("separation", 8)
	var k := RutinaPrevia.PASOS.find(paso) + 1
	pagina.add_child(ComponentesUI.etiqueta("%d  %s" % [k, String(TITULOS[paso]).to_upper()], "Rotulo"))
	return pagina


func _pagina_ficha() -> VBoxContainer:
	var pagina := _pagina(RutinaPrevia.PASO_FICHA)
	var nombre := ComponentesUI.etiqueta("", "Subtitulo", true)
	nombre.name = "NombreProducto"
	pagina.add_child(nombre)
	var datos := GridContainer.new()
	datos.name = "DatosFicha"
	datos.columns = 2
	datos.add_theme_constant_override("h_separation", 24)
	datos.add_theme_constant_override("v_separation", 6)
	pagina.add_child(datos)
	return pagina


func _pagina_boquilla() -> VBoxContainer:
	var pagina := _pagina(RutinaPrevia.PASO_BOQUILLA)
	etiqueta_ficha_boquilla = ComponentesUI.etiqueta("", "Secundario", true)
	pagina.add_child(etiqueta_ficha_boquilla)
	var lista := ComponentesUI.rejilla(3, 8)
	var boquillas: PackedFloat32Array = _pistola.call(&"boquillas_disponibles") if _pistola != null else PackedFloat32Array()
	for diametro in boquillas:
		var b := ComponentesUI.opcion("%s mm" % FormatoUI.decimal(diametro, 1), "", _grupo_boquilla)
		b.custom_minimum_size.y = 76.0
		b.name = "Boquilla_%s" % String.num(diametro, 1).replace(".", "_")
		b.pressed.connect(func() -> void: _pistola.call(&"establecer_boquilla", diametro))
		botones_boquilla[String.num(diametro, 1)] = b
		lista.add_child(b)
	if boquillas.is_empty():
		lista.add_child(ComponentesUI.etiqueta("Sin pistola: se usa la boquilla de su ficha.", "Secundario", true))
	pagina.add_child(lista)
	etiqueta_estado_boquilla = ComponentesUI.etiqueta("", "Secundario", true)
	pagina.add_child(etiqueta_estado_boquilla)
	etiqueta_caudal = ComponentesUI.etiqueta("", "Secundario", true)
	pagina.add_child(etiqueta_caudal)
	return pagina


func _pagina_mezcla() -> VBoxContainer:
	var pagina := _pagina(RutinaPrevia.PASO_MEZCLA)
	etiqueta_mezcla_ficha = ComponentesUI.etiqueta("", "Dato", true)
	pagina.add_child(etiqueta_mezcla_ficha)
	etiqueta_mezcla_gesto = ComponentesUI.etiqueta("", "Secundario", true)
	pagina.add_child(etiqueta_mezcla_gesto)
	etiqueta_mezcla_vaso = ComponentesUI.etiqueta("", "Subtitulo", true)
	pagina.add_child(etiqueta_mezcla_vaso)
	return pagina


func _pagina_viscosidad() -> VBoxContainer:
	var pagina := _pagina(RutinaPrevia.PASO_VISCOSIDAD)
	etiqueta_viscosidad = ComponentesUI.etiqueta("", "Dato")
	pagina.add_child(etiqueta_viscosidad)
	etiqueta_estado_viscosidad = ComponentesUI.etiqueta("", "Subtitulo", true)
	pagina.add_child(etiqueta_estado_viscosidad)
	etiqueta_viscosidad_gesto = ComponentesUI.etiqueta("", "Secundario", true)
	pagina.add_child(etiqueta_viscosidad_gesto)
	return pagina


func _pagina_presion() -> VBoxContainer:
	var pagina := _pagina(RutinaPrevia.PASO_PRESION)
	# El manómetro a la izquierda y, a su lado, el valor con − / + y el rango de la ficha.
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 24)
	manometro = Manometro.new()
	manometro.custom_minimum_size = Vector2(230.0, 230.0)
	manometro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(manometro)
	var mando := VBoxContainer.new()
	mando.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mando.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mando.add_theme_constant_override("separation", 12)
	etiqueta_presion = ComponentesUI.etiqueta("", "Dato")
	etiqueta_presion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mando.add_child(_menos_mas(Pistola.AJUSTE_PRESION, botones_presion, etiqueta_presion))
	etiqueta_rango_presion = ComponentesUI.etiqueta("", "Secundario", true)
	mando.add_child(etiqueta_rango_presion)
	fila.add_child(mando)
	pagina.add_child(fila)
	return pagina


func _pagina_abanico() -> VBoxContainer:
	var pagina := _pagina(RutinaPrevia.PASO_ABANICO)
	etiqueta_abanico = ComponentesUI.etiqueta("", "Subtitulo")
	etiqueta_abanico.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pagina.add_child(_menos_mas(Pistola.AJUSTE_ABANICO, botones_abanico, etiqueta_abanico))
	etiqueta_abanico_gesto = ComponentesUI.etiqueta("", "Secundario", true)
	pagina.add_child(etiqueta_abanico_gesto)
	return pagina


func _pagina_mano_color() -> VBoxContainer:
	var pagina := _pagina(RutinaPrevia.PASO_MANO_COLOR)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	for tipo: String in [CriteriosEvaluacion.MANO_NORMAL, CriteriosEvaluacion.MANO_CAPA_FINA]:
		var b := ComponentesUI.boton("Normal" if tipo == CriteriosEvaluacion.MANO_NORMAL else "Capa fina", "", 64.0)
		b.toggle_mode = true
		b.button_group = _grupo_mano
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.name = "Mano_%s" % tipo
		b.pressed.connect(func() -> void: GestorSesion.establecer_tipo_mano(tipo))
		botones_mano[tipo] = b
		fila.add_child(b)
	pagina.add_child(fila)
	etiqueta_mano = ComponentesUI.etiqueta("", "Secundario", true)
	pagina.add_child(etiqueta_mano)
	pagina.add_child(ComponentesUI.separador_vertical(6.0))
	etiqueta_color = ComponentesUI.etiqueta("COLOR", "Subtitulo")
	pagina.add_child(etiqueta_color)
	_fila_colores = HFlowContainer.new()
	_fila_colores.add_theme_constant_override("h_separation", 8)
	_fila_colores.add_theme_constant_override("v_separation", 8)
	pagina.add_child(_fila_colores)
	return pagina


## [−] valor [+]: un regulador de la pistola con sus dos botones a los lados.
func _menos_mas(parametro: StringName, guardar: Array[Button], valor: Label) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	var menos := _boton_ajuste("−", parametro, -1)
	var mas := _boton_ajuste("+", parametro, 1)
	guardar.append(menos)
	guardar.append(mas)
	valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	valor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(menos)
	fila.add_child(valor)
	fila.add_child(mas)
	return fila


func _boton_ajuste(texto: String, parametro: StringName, pasos: int) -> Button:
	var b := ComponentesUI.boton(texto, "", 64.0)
	b.custom_minimum_size.x = 96.0
	b.pressed.connect(func() -> void:
		if _pistola != null:
			_pistola.call(&"ajustar", parametro, pasos))
	return b


# --- Valores -----------------------------------------------------------------------------

func _boquilla() -> float:
	return float(_pistola.call(&"obtener_boquilla_mm")) if _pistola != null else 0.0


func _presion() -> float:
	return float(_pistola.call(&"obtener_presion_bar")) if _pistola != null else 0.0


## Los datos de la ficha del producto (paso 1).
func _refrescar_ficha() -> void:
	var prod := producto()
	var pagina: VBoxContainer = _paginas.get(RutinaPrevia.PASO_FICHA) if not _paginas.is_empty() else null
	if pagina == null:
		return
	var nombre: Label = pagina.get_node("NombreProducto")
	var datos: GridContainer = pagina.get_node("DatosFicha")
	for hijo in datos.get_children():
		datos.remove_child(hijo)
		hijo.queue_free()
	if prod == null:
		nombre.text = ""
		return
	nombre.text = prod.nombre
	var sistema := GestorSesion.sistema_efectivo()
	if sistema != null:
		nombre.text = "%s · %s" % [sistema.nombre, prod.nombre] if capa < 0 \
				else "%s · capa %d de %d" % [prod.nombre, capa + 1, sistema.numero_capas()]
	var pieza := GestorSesion.pieza
	var seco := "%s (%s)" % [_micras(prod.espesor_seco_objetivo_um), FormatoUI.rango(prod.espesor_seco_min_um, prod.espesor_seco_max_um, 0, "µm")]
	if pieza != null:
		seco = "%s (%s)" % [_micras(pieza.objetivo_seco_um(prod)),
				FormatoUI.rango(pieza.minimo_seco_um(prod), pieza.maximo_seco_um(prod), 0, "µm")]
	_fila_ficha(datos, "Espesor seco", "%s en %d %s" % [seco, prod.manos_recomendadas, "mano" if prod.manos_recomendadas == 1 else "manos"])
	_fila_ficha(datos, "Oreo entre manos", VentanaRepintado.texto_tiempo(prod.tiempo_oreo_s))
	_fila_ficha(datos, "Repintado", VentanaRepintado.texto(VentanaRepintado.de(prod, VentanaRepintado.ENTRE_CAPAS)))
	_fila_ficha(datos, "Boquilla", prod.texto_boquillas() if not prod.texto_boquillas().is_empty() else "cualquiera")
	if prod.presion_maxima_bar > 0.0:
		_fila_ficha(datos, "Presión", FormatoUI.rango(prod.presion_minima_bar, prod.presion_maxima_bar, 1, "bar"))
	if prod.viscosidad_ford4_s > 0.0:
		_fila_ficha(datos, "Viscosidad", "%s s en copa Ford 4" % FormatoUI.decimal(prod.viscosidad_ford4_s, 0))


static func _fila_ficha(datos: GridContainer, rotulo: String, valor: String) -> void:
	var r := ComponentesUI.etiqueta(rotulo, "Secundario")
	r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	datos.add_child(r)
	var v := ComponentesUI.etiqueta(valor, "Subtitulo", true)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	datos.add_child(v)


func _refrescar_boquillas() -> void:
	var prod := producto()
	var ayudas := GestorSesion.ayudas_visuales_activas()
	if etiqueta_ficha_boquilla != null:
		var pide := prod.texto_boquillas() if prod != null else ""
		etiqueta_ficha_boquilla.text = "La ficha pide %s." % pide if not pide.is_empty() \
				else "La ficha no pide una boquilla en concreto."
	for clave: String in botones_boquilla:
		var b: Button = botones_boquilla[clave]
		var adecuada := prod == null or prod.boquilla_adecuada(float(clave))
		(b.find_child("Detalle", true, false) as Label).text = "" if not ayudas else ("Es la de la ficha" if adecuada else "Descuelga antes")
	if _pistola == null:
		return
	var actual := _boquilla()
	for clave: String in botones_boquilla:
		(botones_boquilla[clave] as Button).set_pressed_no_signal(absf(float(clave) - actual) < 0.05)
	if etiqueta_estado_boquilla != null:
		etiqueta_estado_boquilla.text = ""
		if ayudas and RutinaPrevia.estado_boquilla(prod, actual) == RutinaPrevia.Estado.AVISO:
			etiqueta_estado_boquilla.text = "⚠ %s mm no es de la ficha: el producto descuelga antes." % FormatoUI.decimal(actual, 1)
			_color_si_cambia(etiqueta_estado_boquilla, "font_color", TemaIndustrial.AVISO)
		elif ayudas and RutinaPrevia.estado_boquilla(prod, actual) == RutinaPrevia.Estado.BIEN:
			etiqueta_estado_boquilla.text = "✓ %s mm es de la ficha." % FormatoUI.decimal(actual, 1)
			_color_si_cambia(etiqueta_estado_boquilla, "font_color", TemaIndustrial.BIEN)
	var ficha: FichaPistola = _pistola.get(&"ficha_pistola") as FichaPistola
	if ficha != null:
		etiqueta_caudal.text = "Caudal a fondo: %s ml/min (de serie, %s mm: %s)." % [
			FormatoUI.decimal(ficha.caudal_maximo_ml_min * ficha.factor_caudal_boquilla(actual), 0),
			FormatoUI.decimal(ficha.diametro_boquilla_mm, 1), FormatoUI.decimal(ficha.caudal_maximo_ml_min, 0)]


## El paso de la mezcla: lo que pide la ficha (se ve en todos los niveles, también en examen), cómo se hace y, con la ayuda de
## Fácil, lo que llevas en el vaso.
func _refrescar_mezcla() -> void:
	var prod := producto()
	if etiqueta_mezcla_ficha == null or prod == null:
		return
	if not GestorSesion.mesa_pedida():
		etiqueta_mezcla_ficha.text = "El producto sale ya mezclado."
		_poner_texto(etiqueta_mezcla_gesto, _texto_rutina("antes_mezcla_preparada" if GestorSesion.preparacion_ya_hecha() else "antes_mezcla_sin_rutina"))
		etiqueta_mezcla_vaso.text = ""
		return
	etiqueta_mezcla_ficha.text = "La ficha pide %s" % _texto_mezcla_ficha(prod)
	_poner_texto(etiqueta_mezcla_gesto, _texto_rutina("antes_gesto_mezcla"))
	etiqueta_mezcla_vaso.text = ""
	var est := GestorSesion.estado_preparando(capa)
	if est != null and GestorSesion.ayudas_visuales_activas() and est.ayuda_visual:
		etiqueta_mezcla_vaso.text = "En el vaso: base %s ml · endurecedor %s ml · diluyente %s ml" % [FormatoUI.decimal(est.base_ml, 0),
				FormatoUI.decimal(est.endurecedor_ml, 0), FormatoUI.decimal(est.diluyente_ml, 0)]


## «3 : 1 (base : endurecedor) y 0–10 % de diluyente».
static func _texto_mezcla_ficha(prod: FichaProducto) -> String:
	var texto := ""
	if prod.mezcla_endurecedor > 0.0 and prod.mezcla_base > 0.0:
		var razon := prod.mezcla_base / prod.mezcla_endurecedor
		texto = "%s : 1 (base : endurecedor)" % FormatoUI.decimal(razon, 0 if is_equal_approx(razon, roundf(razon)) else 1)
	else:
		texto = "solo base y diluyente"
	if prod.diluyente_max_pct > 0.0:
		texto += " con %s–%s %% de diluyente" % [FormatoUI.decimal(prod.diluyente_min_pct, 0), FormatoUI.decimal(prod.diluyente_max_pct, 0)]
	return texto + "."


func _refrescar_viscosidad() -> void:
	var prod := producto()
	if etiqueta_viscosidad == null or prod == null:
		return
	var rutina := GestorSesion.mesa_pedida()
	var visc := prod.viscosidad_ficha_s()
	if rutina and prod.viscosidad_min_ford4_s > 0.0:
		etiqueta_viscosidad.text = "La ficha pide %s s · copa Ford 4" % FormatoUI.rango(prod.viscosidad_min_ford4_s, prod.viscosidad_max_ford4_s, 0, "").strip_edges()
	else:
		etiqueta_viscosidad.text = "%s s · copa Ford 4" % FormatoUI.decimal(visc, 0) if visc > 0.0 else "La ficha no da la viscosidad"
	if not rutina:
		etiqueta_estado_viscosidad.text = ""
		etiqueta_viscosidad_gesto.text = "Medida con la copa a 20 °C. Más diluido (menos segundos) descuelga antes; más espeso, piel de naranja."
		if GestorSesion.ayudas_visuales_activas() and RutinaPrevia.estado_viscosidad(prod) == RutinaPrevia.Estado.BIEN:
			etiqueta_estado_viscosidad.text = "✓ El producto sale mezclado con la viscosidad de la ficha."
			_color_si_cambia(etiqueta_estado_viscosidad, "font_color", TemaIndustrial.BIEN)
		return
	_poner_texto(etiqueta_viscosidad_gesto, _texto_rutina("antes_gesto_viscosidad"))
	var est := GestorSesion.estado_preparando(capa)
	var estado := ""
	if est != null and est.medida_hecha and GestorSesion.ayudas_visuales_activas():
		estado = "Última medida: %s s%s" % [FormatoUI.decimal(est.medido_s, 1), "" if est.medida_valida else " (no vale: %s)" % est.medida_motivo]
	_poner_texto(etiqueta_estado_viscosidad, estado)


func _refrescar_presion() -> void:
	if _pistola == null:
		return
	var presion := _presion()
	var rango: Vector2 = _pistola.call(&"rango_presion_bar")
	manometro.minimo_bar = rango.x
	manometro.maximo_bar = rango.y
	manometro.recomendada_bar = float(_pistola.call(&"presion_recomendada_bar"))
	var prod := producto()
	if prod != null and prod.presion_maxima_bar > 0.0:
		manometro.minimo_producto_bar = prod.presion_minima_bar
		manometro.maximo_producto_bar = prod.presion_maxima_bar
		manometro.recomendada_bar = prod.presion_recomendada_bar
		etiqueta_rango_presion.text = "%s pide %s–%s bar." % [prod.nombre, FormatoUI.decimal(prod.presion_minima_bar, 1),
				FormatoUI.decimal(prod.presion_maxima_bar, 1)]
		if GestorSesion.ayudas_visuales_activas() and not prod.presion_en_rango(presion):
			etiqueta_rango_presion.text += " Fuera de rango: %s." % ("piel de naranja" if presion < prod.presion_minima_bar
					else "pulverizado seco")
	manometro.valor_bar = presion
	etiqueta_presion.text = "%s bar" % FormatoUI.decimal(presion, 1)
	botones_presion[0].disabled = presion <= rango.x + 0.001
	botones_presion[1].disabled = presion >= rango.y - 0.001


const TEXTO_ABANICO := "Abanico cerrado = chorro redondo; abierto = elipse achatada, que facilita el solape. El correcto es el más " \
		+ "alargado posible sin que el centro se estreche."


## El texto del paso del abanico; preparando en la mesa, además, la prueba en el cartón y lo que se ha visto.
func _refrescar_abanico_gesto() -> void:
	if etiqueta_abanico_gesto == null:
		return
	var texto := TEXTO_ABANICO
	if GestorSesion.mesa_pedida():
		texto += " " + _texto_rutina("antes_gesto_abanico")
		var est := GestorSesion.estado_preparando(capa)
		if est != null and est.probeta_veces > 0 and GestorSesion.ayudas_visuales_activas():
			texto += " Prueba hecha: %s." % ("mancha torcida" if est.probeta_torcida else "mancha recta")
	_poner_texto(etiqueta_abanico_gesto, texto)


## Pone el texto de una etiqueta solo si cambia (con la mesa abierta se refresca 10 veces por segundo y los textos largos cuestan de componer).
static func _poner_texto(etiqueta: Label, texto: String) -> void:
	if etiqueta.text != texto:
		etiqueta.text = texto


## Un texto de «Antes de pintar» que está en data/rutina/ (textos).
static func _texto_rutina(clave: String) -> String:
	return GestorSesion.configuracion_rutina.texto(clave) if GestorSesion.configuracion_rutina != null else ""


func _refrescar_abanico() -> void:
	_refrescar_abanico_gesto()
	if _pistola == null:
		return
	var abanico := float(_pistola.call(&"obtener_regulacion_abanico"))
	var ficha: FichaPistola = _pistola.get(&"ficha_pistola") as FichaPistola
	etiqueta_abanico.text = FormatoUI.porcentaje(abanico * 100.0)
	if ficha != null:
		etiqueta_abanico.text += " · %s a %s" % [FormatoUI.centimetros(ficha.anchura_abanico_m * abanico, 0),
				FormatoUI.centimetros(ficha.distancia_referencia_m, 0)]


func _refrescar_colores() -> void:
	if _fila_colores == null:
		return
	for hijo in _fila_colores.get_children():
		_fila_colores.remove_child(hijo)
		hijo.queue_free()
	botones_color.clear()
	var paleta := GestorSesion.paleta
	var nombre := GestorSesion.nombre_color()
	etiqueta_color.text = "COLOR: %s" % (nombre if not nombre.is_empty() else "el del producto").to_upper()
	var prod := producto()
	var indices := PackedInt32Array([-1])
	if paleta != null:
		indices.append_array(paleta.indices_para(prod))
	for k in indices:
		var color := prod.color if k < 0 and prod != null else (paleta.colores[k] if k >= 0 else Color.WHITE)
		var b := Button.new()
		b.custom_minimum_size = Vector2(TemaIndustrial.ALTO_MIN_BOTON, TemaIndustrial.ALTO_MIN_BOTON)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "Del producto" if k < 0 else paleta.nombres[k]
		var elegido := k == GestorSesion.color_indice
		b.add_theme_stylebox_override("normal", TemaIndustrial.caja(color,
				TemaIndustrial.ACENTO if elegido else TemaIndustrial.LINEA, 5 if elegido else 2, 4))
		b.add_theme_stylebox_override("hover", TemaIndustrial.caja(color, TemaIndustrial.TEXTO, 3, 4))
		b.pressed.connect(func() -> void: GestorSesion.establecer_color(k))
		ComponentesUI.avisar_al_pulsar(b)
		botones_color[k] = b
		_fila_colores.add_child(b)


## Botones de normal / capa fina y el espesor que se pide con la elegida. En un sistema, cada capa lleva
## su mano normal (con su espesor y sus manos).
func _refrescar_mano() -> void:
	if etiqueta_mano == null:
		return
	var prod := producto()
	var en_sistema := GestorSesion.sistema_efectivo() != null
	var admite := prod != null and prod.admite_capa_fina() and not en_sistema
	var tipo := GestorSesion.tipo_mano_efectivo()
	(botones_mano[CriteriosEvaluacion.MANO_CAPA_FINA] as Button).disabled = not admite
	for clave: String in botones_mano:
		(botones_mano[clave] as Button).set_pressed_no_signal(clave == tipo)
	if prod == null or GestorSesion.pieza == null:
		etiqueta_mano.text = ""
	elif tipo == CriteriosEvaluacion.MANO_CAPA_FINA:
		etiqueta_mano.text = "Capa fina: %s secas (%s), una mano ligera." % [FormatoUI.micras(prod.capa_fina_objetivo_um),
				FormatoUI.rango(prod.capa_fina_min_um, prod.capa_fina_max_um, 0, "µm")]
	else:
		var pieza := GestorSesion.pieza
		var nota := ""
		if en_sistema:
			nota = " En un sistema, cada capa se da con mano normal."
		elif not admite:
			nota = " Este producto no se da en capa fina."
		etiqueta_mano.text = "Normal: %s secas (%s) en %d %s.%s" % [FormatoUI.micras(pieza.objetivo_seco_um(prod)),
				FormatoUI.rango(pieza.minimo_seco_um(prod), pieza.maximo_seco_um(prod), 0, "µm"),
				prod.manos_recomendadas, "mano" if prod.manos_recomendadas == 1 else "manos", nota]


## Pie: lo que no cumple la ficha y lo que falta marcar (en aprendizaje; en examen, sin pistas) y, con la
## rutina normal, lo que impide empezar.
func _actualizar_aviso() -> void:
	if _aviso == null:
		return
	var avisos := PackedStringArray()
	if capa < 0:
		var pendientes := GestorSesion.requisitos_pendientes()
		boton_empezar.disabled = not pendientes.is_empty()
		if not pendientes.is_empty():
			_aviso.text = " ".join(pendientes)
			_color_si_cambia(_aviso, "font_color", TemaIndustrial.AVISO)
			return
	var prod := producto()
	if GestorSesion.ayudas_visuales_activas():
		avisos = RutinaPrevia.avisos(prod, _boquilla(), _presion())
		if not avisos.is_empty():
			_aviso.text = "%s (se puede pintar igual)" % ", ".join(avisos)
			_color_si_cambia(_aviso, "font_color", TemaIndustrial.AVISO)
			return
		# La mesa: lo que falta o sobra de pintura (solo con ayudas; en examen, nada).
		var aviso_mesa := GestorSesion.aviso_rutina(capa)
		if not aviso_mesa.is_empty():
			_aviso.text = aviso_mesa
			_color_si_cambia(_aviso, "font_color", TemaIndustrial.AVISO)
			return
		# La práctica rápida no pide la rutina: no se insiste con lo que falta por marcar.
		if not GestorSesion.practica_rapida_lista():
			var faltan := PackedStringArray()
			for id in GestorSesion.hechos_pendientes():
				faltan.append(String(NOMBRES_HECHO[id]).to_lower())
			if not faltan.is_empty():
				_aviso.text = "Falta marcar: %s." % ", ".join(faltan)
				_color_si_cambia(_aviso, "font_color", TemaIndustrial.AVISO)
				return
	_aviso.text = _texto_neutro()
	_color_si_cambia(_aviso, "font_color", TemaIndustrial.TEXTO_SECUNDARIO)


func _texto_neutro() -> String:
	if capa >= 0:
		return "Equipo para la capa %d" % (capa + 1)
	return "%s · %s" % [GestorSesion.alumno, GestorSesion.pieza.nombre] if GestorSesion.pieza != null else GestorSesion.alumno


func _al_cambiar_pistola() -> void:
	_refrescar_boquillas()
	_refrescar_presion()
	_refrescar_abanico()
	_refrescar_pasos()
	_actualizar_aviso()


func _al_cambiar_configuracion() -> void:
	_refrescar_mano()
	_refrescar_viscosidad()
	_refrescar_pasos()


func _atras() -> void:
	if capa >= 0:
		_menu.salir_de_equipo_entre_capas()
	else:
		_menu.salir_de_equipo()


func _aridad(senal: StringName) -> int:
	for info: Dictionary in _pistola.get_signal_list():
		if info["name"] == senal:
			return (info["args"] as Array).size()
	return 0


## «20 µm» o «17,5 µm»: con decimal solo si hace falta.
static func _micras(valor_um: float) -> String:
	return "%s µm" % FormatoUI.decimal(valor_um, 0 if is_equal_approx(valor_um, roundf(valor_um)) else 1)
