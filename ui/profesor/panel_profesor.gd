class_name PanelProfesor
extends Window
## Ventana del PC para el profesor: qué hace el alumno (vista en directo de la
## cabina), sus métricas en directo y el historial de intentos.
##
## Es una ventana nativa aparte (force_native), así que con las gafas puestas el
## monitor del PC la sigue mostrando. No se crea en Android (no hay PC).
## Lee el EventBus y el autoload GestorSesion; no toca nodos de otros módulos.

const TAMANO_INICIAL := Vector2i(1360, 820)
const RESOLUCION_VISTA := Vector2i(960, 540)
const NOMBRES_ESTADO := {
	&"menu": "EN EL MENÚ",
	&"cuenta_atras": "CUENTA ATRÁS",
	&"pintando": "PINTANDO",
	&"evaluando": "EVALUANDO",
	&"resultados": "RESULTADOS",
}

var monitor := MonitorEnVivo.new()
var camara: Camera3D = null
## Si se fija, la cámara de supervisión copia su posición (p. ej. un Marker3D).
var referencia_camara: Node3D = null

var _estado: Label = null
var _contexto: Label = null
var _reloj: Label = null
var _boton_cancelar: Button = null
var _indicadores: Dictionary = {}
var _grafica: GraficaDistancia = null
var _filtro: LineEdit = null
var _tabla: Tree = null
var _detalle: Label = null


func _init() -> void:
	title = "Panel del profesor — Simulador de pintura"
	size = TAMANO_INICIAL
	min_size = Vector2i(1000, 640)
	# force_native solo se puede cambiar con la ventana oculta; se enseña en _ready().
	visible = false
	force_native = true
	transient = false
	initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_OTHER_SCREEN
	close_requested.connect(hide)


func _ready() -> void:
	var raiz := Panel.new()
	raiz.theme = TemaIndustrial.tema_escritorio()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)
	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	columna.add_theme_constant_override("separation", 0)
	raiz.add_child(columna)
	columna.add_child(ComponentesUI.FranjaSeguridad.new(6.0))
	columna.add_child(_crear_barra())
	var margen := MarginContainer.new()
	margen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 16)
	columna.add_child(margen)
	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 16)
	margen.add_child(cuerpo)
	cuerpo.add_child(_crear_directo())
	cuerpo.add_child(_crear_historial())

	EventBus.sesion_iniciada.connect(_al_iniciar_sesion)
	EventBus.telemetria_pistola_actualizada.connect(monitor.registrar_telemetria)
	EventBus.gatillo_cambiado.connect(monitor.registrar_gatillo)
	EventBus.pintura_aplicada.connect(func(_t: TelemetriaPistola, emitido: float, depositado: float) -> void:
		monitor.registrar_pintura(emitido, depositado))
	GestorSesion.estado_cambiado.connect(func(_e: StringName) -> void: _actualizar_cabecera())
	GestorSesion.configuracion_cambiada.connect(_actualizar_cabecera)
	GestorSesion.historial_actualizado.connect(_rellenar_tabla)
	_actualizar_cabecera()
	_rellenar_tabla()
	show()


func _process(_delta: float) -> void:
	if not visible:
		return
	_colocar_camara()
	_reloj.text = FormatoUI.reloj(GestorSesion.tiempo_pintando_s)
	_refrescar_indicadores()


# --- Construcción ---------------------------------------------------------------

func _crear_barra() -> Control:
	var barra := PanelContainer.new()
	barra.theme_type_variation = "Barra"
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	barra.add_child(fila)
	var titulo := ComponentesUI.etiqueta("PANEL DEL PROFESOR", "Subtitulo")
	titulo.add_theme_font_override("font", TemaIndustrial.fuente_titulo())
	fila.add_child(titulo)
	_estado = ComponentesUI.etiqueta("", "Rotulo")
	fila.add_child(_estado)
	_contexto = ComponentesUI.etiqueta("", "Secundario")
	_contexto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contexto.clip_text = true
	fila.add_child(_contexto)
	_reloj = ComponentesUI.etiqueta("00:00", "Dato")
	fila.add_child(_reloj)
	_boton_cancelar = ComponentesUI.boton("Cancelar intento", "BotonPeligro", 40.0)
	_boton_cancelar.pressed.connect(func() -> void: GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA))
	fila.add_child(_boton_cancelar)
	var carpeta := ComponentesUI.boton("Carpeta de datos", "", 40.0)
	carpeta.tooltip_text = "Abre la carpeta donde se guardan el historial y los informes."
	carpeta.pressed.connect(func() -> void: OS.shell_open(ProjectSettings.globalize_path("user://")))
	fila.add_child(carpeta)
	return barra


func _crear_directo() -> Control:
	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.size_flags_stretch_ratio = 1.6
	columna.add_theme_constant_override("separation", 10)
	columna.add_child(ComponentesUI.etiqueta("EN DIRECTO", "Rotulo"))
	var contenedor := SubViewportContainer.new()
	contenedor.stretch = true
	contenedor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenedor.custom_minimum_size = Vector2(0.0, 300.0)
	var vista := SubViewport.new()
	vista.size = RESOLUCION_VISTA
	vista.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vista.handle_input_locally = false
	camara = Camera3D.new()
	camara.name = "CamaraSupervision"
	camara.fov = 55.0
	camara.current = true
	vista.add_child(camara)
	contenedor.add_child(vista)
	columna.add_child(contenedor)

	var rejilla := GridContainer.new()
	rejilla.columns = 4
	for clave: String in ["Distancia", "Velocidad", "Ángulo", "Gatillo", "Emitida", "Depositada", "Eficiencia", "Gatillo sobre pieza"]:
		var indicador := ComponentesUI.Indicador.new(clave, 26)
		indicador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_indicadores[clave] = indicador
		rejilla.add_child(indicador)
	columna.add_child(rejilla)
	columna.add_child(ComponentesUI.etiqueta("DISTANCIA · ÚLTIMOS 10 s", "Rotulo"))
	_grafica = GraficaDistancia.new()
	_grafica.monitor = monitor
	columna.add_child(_grafica)
	return columna


func _crear_historial() -> Control:
	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.add_theme_constant_override("separation", 10)
	columna.add_child(ComponentesUI.etiqueta("HISTORIAL DE INTENTOS", "Rotulo"))
	_filtro = LineEdit.new()
	_filtro.placeholder_text = "Filtrar por alumno o pieza"
	_filtro.clear_button_enabled = true
	_filtro.text_changed.connect(func(_t: String) -> void: _rellenar_tabla())
	columna.add_child(_filtro)
	_tabla = Tree.new()
	_tabla.columns = 5
	_tabla.column_titles_visible = true
	_tabla.hide_root = true
	_tabla.select_mode = Tree.SELECT_ROW
	_tabla.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var anchos_minimos := [95, 0, 0, 125, 105]
	for k in 5:
		_tabla.set_column_title(k, ["FECHA", "ALUMNO", "PIEZA", "MODO", "NOTA"][k])
		_tabla.set_column_expand(k, k == 1 or k == 2)
		_tabla.set_column_clip_content(k, k == 1 or k == 2)
		if anchos_minimos[k] > 0:
			_tabla.set_column_custom_minimum_width(k, anchos_minimos[k])
	_tabla.item_selected.connect(_al_seleccionar_intento)
	columna.add_child(_tabla)
	_detalle = ComponentesUI.etiqueta("Selecciona un intento para ver el detalle.", "Secundario", true)
	_detalle.custom_minimum_size = Vector2(0.0, 110.0)
	columna.add_child(ComponentesUI.tarjeta(_detalle))
	return columna


# --- Actualización -----------------------------------------------------------------

func _al_iniciar_sesion(_id: String, pieza: FichaPieza, _producto: FichaProducto, _pistola: FichaPistola) -> void:
	monitor.reiniciar()
	monitor.criterios = Fichas.criterios(pieza.criterios_evaluacion_id) if pieza != null else null


func _actualizar_cabecera() -> void:
	var estado := GestorSesion.estado
	_estado.text = NOMBRES_ESTADO.get(estado, String(estado).to_upper())
	_estado.add_theme_color_override("font_color", TemaIndustrial.ACENTO if estado == GestorSesion.ESTADO_PINTANDO else TemaIndustrial.TEXTO_SECUNDARIO)
	var partes := PackedStringArray()
	partes.append(GestorSesion.alumno if not GestorSesion.alumno.is_empty() else "sin alumno")
	if GestorSesion.pieza != null:
		partes.append(GestorSesion.pieza.nombre)
	if GestorSesion.producto != null:
		partes.append(GestorSesion.producto.nombre)
	partes.append(String(GestorSesion.modo))
	_contexto.text = " · ".join(partes)
	_boton_cancelar.disabled = estado != GestorSesion.ESTADO_PINTANDO and estado != GestorSesion.ESTADO_CUENTA_ATRAS
	if monitor.criterios == null and GestorSesion.pieza != null:
		monitor.criterios = Fichas.criterios(GestorSesion.pieza.criterios_evaluacion_id)


func _refrescar_indicadores() -> void:
	var m := monitor
	var hay := m.hay_lectura()
	_mostrar("Distancia", FormatoUI.centimetros(m.distancia_m) if hay and m.apunta_a_pieza else "—", m.estado_distancia())
	_mostrar("Velocidad", FormatoUI.velocidad(m.velocidad_m_s) if hay else "—", m.estado_velocidad())
	_mostrar("Ángulo", FormatoUI.grados(m.angulo_grados) if hay and m.apunta_a_pieza else "—", m.estado_angulo())
	_mostrar("Gatillo", ("ABIERTO" if m.gatillo_pulsado else "cerrado") if hay else "—",
		MonitorEnVivo.OPTIMO if m.gatillo_pulsado else MonitorEnVivo.SIN_DATO,
		FormatoUI.reloj(m.tiempo_gatillo_s) + " con pintura")
	_mostrar("Emitida", FormatoUI.mililitros(m.pintura_emitida_ml))
	_mostrar("Depositada", FormatoUI.mililitros(m.pintura_depositada_ml))
	_mostrar("Eficiencia", FormatoUI.porcentaje(m.eficiencia() * 100.0) if m.pintura_emitida_ml > 0.0 else "—")
	var veces := m.arranques_sobre_pieza + m.paradas_sobre_pieza
	_mostrar("Gatillo sobre pieza", str(veces), MonitorEnVivo.OPTIMO if veces == 0 else MonitorEnVivo.FUERA,
		"%d arranques · %d paradas" % [m.arranques_sobre_pieza, m.paradas_sobre_pieza])


func _mostrar(clave: String, valor: String, estado: StringName = MonitorEnVivo.SIN_DATO, detalle: String = "") -> void:
	(_indicadores[clave] as ComponentesUI.Indicador).mostrar(valor, estado, detalle)


func _rellenar_tabla() -> void:
	_tabla.clear()
	var raiz := _tabla.create_item()
	var filtro := _filtro.text.strip_edges().to_lower()
	for k in range(GestorSesion.historial.size() - 1, -1, -1):
		var intento: Dictionary = GestorSesion.historial[k]
		var alumno := str(intento.get("alumno", ""))
		var pieza := str(intento.get("pieza_nombre", ""))
		if not filtro.is_empty() and not (filtro in alumno.to_lower() or filtro in pieza.to_lower()):
			continue
		var fila := _tabla.create_item(raiz)
		fila.set_text(0, FormatoUI.fecha_corta(str(intento.get("fecha_iso", ""))))
		fila.set_text(1, alumno)
		fila.set_text(2, pieza)
		fila.set_text(3, str(intento.get("modo", "")))
		fila.set_text(4, _texto_nota(intento))
		if intento.has("nota") and float(intento.get("nota_maxima", 0.0)) > 0.0:
			fila.set_custom_color(4, PantallaResultados.color_nota(float(intento["nota"]) / float(intento["nota_maxima"])))
		fila.set_metadata(0, intento)


func _al_seleccionar_intento() -> void:
	var fila := _tabla.get_selected()
	if fila == null:
		return
	var i: Dictionary = fila.get_metadata(0)
	var lineas := PackedStringArray([
		"%s · %s · %s" % [i.get("alumno", ""), i.get("pieza_nombre", ""), i.get("producto_nombre", "")],
		"Modo %s · %s · duración %s · nota %s" % [i.get("modo", ""), i.get("estado", ""), FormatoUI.reloj(float(i.get("duracion_s", 0.0))), _texto_nota(i)],
	])
	if i.has("espesor_medio_um"):
		lineas.append("Espesor medio %s · en tolerancia %s · eficiencia %s · %d defectos" % [
			FormatoUI.micras(float(i["espesor_medio_um"])), FormatoUI.porcentaje(float(i.get("porcentaje_en_tolerancia", 0.0))),
			FormatoUI.porcentaje(float(i.get("eficiencia_transferencia", 0.0)) * 100.0), int(i.get("defectos", 0))])
	lineas.append("Sesión: %s" % i.get("id_sesion", ""))
	if not str(i.get("informe", "")).is_empty():
		lineas.append("Informe: %s" % ProjectSettings.globalize_path(str(i["informe"])))
	_detalle.text = "\n".join(lineas)


static func _texto_nota(intento: Dictionary) -> String:
	if not intento.has("nota"):
		return "cancelado" if intento.get("estado", "") == "cancelado" else "sin nota"
	return "%s / %s" % [FormatoUI.decimal(float(intento["nota"]), 1), FormatoUI.decimal(float(intento.get("nota_maxima", 10.0)), 0)]


## Cámara de supervisión: copia la referencia o mira la pieza desde detrás del alumno.
func _colocar_camara() -> void:
	if camara == null or not camara.is_inside_tree():
		return
	if referencia_camara != null and is_instance_valid(referencia_camara):
		camara.global_transform = referencia_camara.global_transform
		return
	var puesto := get_tree().get_first_node_in_group(PuestoPieza.GRUPO) as Node3D
	if puesto == null:
		return
	var altura := float(puesto.get("altura_m"))
	var objetivo := puesto.global_transform * Vector3(0.0, altura, 0.0)
	var posicion := puesto.global_transform * Vector3(0.9, altura + 0.6, 2.3)
	if not posicion.is_equal_approx(camara.global_position):
		camara.look_at_from_position(posicion, objetivo, Vector3.UP)
