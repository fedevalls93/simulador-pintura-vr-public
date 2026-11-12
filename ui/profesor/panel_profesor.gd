class_name PanelProfesor
extends Window
## Ventana del PC para el profesor: qué hace el alumno (vista en directo de la
## cabina), sus métricas en directo y el historial de intentos.
##
## Es una ventana nativa aparte (force_native), así que con las gafas puestas el
## monitor del PC la sigue mostrando. No se crea en Android (no hay PC).
## Lee el EventBus y el autoload GestorSesion; no toca nodos de otros módulos.
##
## Repetición (replay/): si la escena tiene un nodo Repeticion, el detalle de cada
## intento tiene "Ver repetición" (la grabación guardada junto a su informe) y,
## mientras hay una abierta, sus controles sustituyen a las métricas en directo.
##
## Para pasar de alumno en alumno: el profesor escribe aquí el nombre del siguiente
## mientras el anterior se quita las gafas («Preparar»); el alumno solo pulsa
## Empezar. Si las gafas o los mandos fallan, «Terminar y evaluar», «Cancelar
## intento» y «Reiniciar puesto» (F10) se manejan desde aquí con el ratón.
##
## Coste por frame acotado (docs/rendimiento.md): la vista en directo se redibuja a
## frecuencia_vista_profesor_hz del preset, las cifras 10 veces por segundo y la
## tabla del historial se actualiza fila a fila (como mucho MAX_FILAS_HISTORIAL).

## Pide abrir o cerrar la vista de espectador (para proyectar; la atiende InterfazSesion).
signal proyectar_pedido
## Pide cambiar la cámara de la vista de espectador (alumno / exterior).
signal camara_espectador_pedida

const TAMANO_INICIAL := Vector2i(1360, 820)
const RESOLUCION_VISTA := Vector2i(960, 540)
const NOMBRES_ESTADO := {
	&"menu": "EN EL MENÚ",
	&"cuenta_atras": "CUENTA ATRÁS",
	&"pintando": "PINTANDO",
	&"evaluando": "EVALUANDO",
	&"resultados": "RESULTADOS",
	&"recuperando": "RECUPERANDO",
	&"entre_capas": "ENTRE CAPAS",
}
## Filas del historial que se enseñan (las más recientes que cumplan el filtro).
const MAX_FILAS_HISTORIAL := 300
## Veces por segundo que se refrescan las cifras en directo.
const REFRESCOS_POR_SEGUNDO := 10.0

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
var _rotulo_vista: Label = null
## Métricas y gráfica en directo (se ocultan durante una repetición).
var _en_directo: Array[Control] = []
var _repeticion: Repeticion = null
## Controles de la repetición (null si la escena no tiene repetición).
var panel_repeticion: PanelRepeticion = null
var boton_ver_repeticion: Button = null
var _vista: SubViewport = null
var _frecuencia_vista_hz: float = 0.0
var _desde_vista_s: float = 0.0
var _desde_refresco_s: float = 0.0
var _filas_historial: int = 0
var _campo_siguiente: LineEdit = null
var _boton_preparar: Button = null
var _boton_terminar: Button = null
var _aviso: Label = null
var _boton_proyectar: Button = null
var _boton_camara: Button = null
## Ventana del editor de fichas (productos, pistolas y sistemas). null si no está abierta.
var ventana_editor: Window = null
var boton_editor: Button = null
## «Modo feria» (activa o sale del modo feria: feria/).
var boton_feria: Button = null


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
	columna.add_child(_crear_barra_puesto())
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
	EventBus.pintura_aplicada.connect(_al_aplicar_pintura)
	GestorSesion.estado_cambiado.connect(_al_cambiar_estado)
	GestorSesion.configuracion_cambiada.connect(_actualizar_cabecera)
	GestorSesion.pausa_cambiada.connect(func(_p: bool, _m: String) -> void: _actualizar_cabecera())
	GestorSesion.historial_actualizado.connect(_al_anadir_intento)
	var calidad := get_node_or_null(^"/root/Calidad")
	if calidad != null:
		calidad.preset_aplicado.connect(_al_aplicar_preset)
		if calidad.get(&"preset_actual") != null:
			_al_aplicar_preset(calidad.preset_actual)
	_actualizar_cabecera()
	_rellenar_tabla()
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	var inicio := Time.get_ticks_usec()
	_colocar_camara()
	_reloj.text = FormatoUI.reloj(GestorSesion.tiempo_pintando_s)
	_desde_refresco_s += delta
	if _desde_refresco_s >= 1.0 / REFRESCOS_POR_SEGUNDO:
		_desde_refresco_s = 0.0
		_refrescar_indicadores()
		_aviso.text = _texto_aviso()
	boton_editor.disabled = not GestorSesion.puede_editar_fichas(true)
	refrescar_boton_feria()
	if _frecuencia_vista_hz > 0.0:
		_desde_vista_s += delta
		if _desde_vista_s >= 1.0 / _frecuencia_vista_hz:
			_desde_vista_s = 0.0
			_vista.render_target_update_mode = SubViewport.UPDATE_ONCE
	Rendimiento.anotar("ventana del profesor", inicio)


func _al_aplicar_preset(preset: PresetCalidad) -> void:
	_frecuencia_vista_hz = preset.frecuencia_vista_profesor_hz
	_vista.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if _frecuencia_vista_hz <= 0.0 \
			else SubViewport.UPDATE_ONCE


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
	_boton_proyectar = ComponentesUI.boton("Proyectar (F4)", "", 40.0)
	_boton_proyectar.tooltip_text = "Abre una ventana con lo que ve el alumno (o la cabina desde fuera) para el proyector."
	_boton_proyectar.pressed.connect(func() -> void: proyectar_pedido.emit())
	fila.add_child(_boton_proyectar)
	_boton_camara = ComponentesUI.boton("Cámara", "", 40.0)
	_boton_camara.tooltip_text = "Cambia la vista de espectador entre lo que ve el alumno y la cabina desde fuera."
	_boton_camara.visible = false
	_boton_camara.pressed.connect(func() -> void: camara_espectador_pedida.emit())
	fila.add_child(_boton_camara)
	boton_feria = ComponentesUI.boton("Modo feria", "", 40.0)
	boton_feria.tooltip_text = "Activa o desactiva el modo feria (público sin experiencia: espera, mini tutorial, reto de 90 s y nota). Se recuerda al reiniciar."
	boton_feria.pressed.connect(alternar_feria)
	fila.add_child(boton_feria)
	boton_editor = ComponentesUI.boton("Editor de fichas", "", 40.0)
	boton_editor.tooltip_text = "Ver y cambiar los valores de productos, pistolas y sistemas de pintado (sin tocar data/)."
	boton_editor.pressed.connect(abrir_editor)
	fila.add_child(boton_editor)
	var carpeta := ComponentesUI.boton("Carpeta de datos", "", 40.0)
	carpeta.tooltip_text = "Abre la carpeta donde se guardan el historial y los informes."
	carpeta.pressed.connect(func() -> void: OS.shell_open(ProjectSettings.globalize_path("user://")))
	fila.add_child(carpeta)
	return barra


## Segunda fila: siguiente alumno, terminar, reiniciar el puesto y avisos.
func _crear_barra_puesto() -> Control:
	var margen := MarginContainer.new()
	for lado in ["left", "right"]:
		margen.add_theme_constant_override("margin_" + lado, 16)
	margen.add_theme_constant_override("margin_top", 10)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	margen.add_child(fila)
	fila.add_child(ComponentesUI.etiqueta("SIGUIENTE ALUMNO", "Rotulo"))
	_campo_siguiente = ComponentesUI.campo_texto("Nombre y apellidos")
	_campo_siguiente.max_length = GestorSesion.LONGITUD_MAXIMA_NOMBRE
	_campo_siguiente.custom_minimum_size.x = 300.0
	_campo_siguiente.text_submitted.connect(func(_t: String) -> void: _preparar_siguiente())
	fila.add_child(_campo_siguiente)
	_boton_preparar = ComponentesUI.boton("Preparar", "BotonPrimario", 40.0)
	_boton_preparar.tooltip_text = "Deja el puesto listo para este alumno con la misma práctica: en las gafas solo tendrá que pulsar Empezar."
	_boton_preparar.pressed.connect(_preparar_siguiente)
	fila.add_child(_boton_preparar)
	_aviso = ComponentesUI.etiqueta("", "Secundario")
	_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso.clip_text = true
	fila.add_child(_aviso)
	_boton_terminar = ComponentesUI.boton("Terminar y evaluar", "", 40.0)
	_boton_terminar.tooltip_text = "Termina el intento y calcula la nota (por si el alumno no puede pulsar Terminar)."
	_boton_terminar.pressed.connect(func() -> void: GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA))
	fila.add_child(_boton_terminar)
	var reiniciar := ComponentesUI.boton("Reiniciar puesto (F10)", "BotonPeligro", 40.0)
	reiniciar.tooltip_text = "Emergencia: vuelve al menú desde cualquier pantalla. Lo que se esté pintando queda como cancelado."
	reiniciar.pressed.connect(func() -> void: GestorSesion.forzar_menu())
	fila.add_child(reiniciar)
	return margen


## Pone el nombre del siguiente alumno (desde resultados pasa antes a «Siguiente alumno»).
func _preparar_siguiente() -> void:
	var nombre := _campo_siguiente.text.strip_edges()
	if nombre.is_empty():
		return
	if GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS or GestorSesion.estado == GestorSesion.ESTADO_CUENTA_ATRAS:
		GestorSesion.siguiente_alumno()
	if GestorSesion.estado != GestorSesion.ESTADO_MENU:
		return
	if GestorSesion.establecer_alumno(nombre):
		_campo_siguiente.clear()


## Abre (o trae delante) la ventana del editor de fichas. Solo con el puesto en el menú o en
## resultados (GestorSesion.puede_editar_fichas): con una práctica en marcha no se cambian.
## El botón dice «Modo feria» o, con el modo activo, «Salir del modo feria».
func refrescar_boton_feria() -> void:
	boton_feria.text = ("Salir del modo feria" if EstadoFeria.compartido().activo else "Modo feria").to_upper()


## Pide activar el modo feria, o salir de él si ya está activo (lo atiende la escena de arranque).
func alternar_feria() -> void:
	EventBus.feria_pedida.emit(not EstadoFeria.compartido().activo)


func abrir_editor() -> bool:
	if not GestorSesion.puede_editar_fichas(true):
		return false
	if ventana_editor != null and is_instance_valid(ventana_editor):
		ventana_editor.show()
		ventana_editor.grab_focus()
		return true
	ventana_editor = Window.new()
	ventana_editor.title = "Editor de fichas — Simulador de pintura"
	ventana_editor.size = Vector2i(1280, 820)
	ventana_editor.visible = false
	ventana_editor.force_native = true
	ventana_editor.close_requested.connect(_cerrar_editor)
	var raiz := Panel.new()
	raiz.theme = TemaIndustrial.tema_escritorio()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 16)
	raiz.add_child(margen)
	margen.add_child(PantallaEditorFichas.new(_cerrar_editor, true, true))
	ventana_editor.add_child(raiz)
	add_child(ventana_editor)
	ventana_editor.show()
	return true


func _cerrar_editor() -> void:
	if ventana_editor != null and is_instance_valid(ventana_editor):
		ventana_editor.queue_free()
	ventana_editor = null


func _texto_aviso() -> String:
	var partes := PackedStringArray()
	if GestorSesion.en_pausa():
		partes.append("EN PAUSA: " + GestorSesion.motivo_pausa())
	if not GestorSesion.intento_recuperable.is_empty():
		partes.append("Hay un intento interrumpido de %s para recuperar." % GestorSesion.intento_recuperable.get("alumno", "?"))
	partes.append("Rendimiento: " + Rendimiento.resumen())
	return " · ".join(partes)


func _crear_directo() -> Control:
	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.size_flags_stretch_ratio = 1.6
	columna.add_theme_constant_override("separation", 10)
	_rotulo_vista = ComponentesUI.etiqueta("EN DIRECTO", "Rotulo")
	columna.add_child(_rotulo_vista)
	var contenedor := SubViewportContainer.new()
	contenedor.stretch = true
	contenedor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenedor.custom_minimum_size = Vector2(0.0, 300.0)
	_vista = SubViewport.new()
	_vista.size = RESOLUCION_VISTA
	_vista.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_vista.handle_input_locally = false
	camara = Camera3D.new()
	camara.name = "CamaraSupervision"
	camara.fov = 55.0
	camara.current = true
	_vista.add_child(camara)
	contenedor.add_child(_vista)
	columna.add_child(contenedor)

	var rejilla := GridContainer.new()
	rejilla.columns = 4
	for clave: String in ["Distancia", "Velocidad", "Ángulo", "Gatillo", "Emitida", "Depositada", "Eficiencia", "Gatillo sobre pieza"]:
		var indicador := ComponentesUI.Indicador.new(clave, 26)
		indicador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_indicadores[clave] = indicador
		rejilla.add_child(indicador)
	columna.add_child(rejilla)
	var rotulo_grafica := ComponentesUI.etiqueta("DISTANCIA · ÚLTIMOS 10 s", "Rotulo")
	columna.add_child(rotulo_grafica)
	_grafica = GraficaDistancia.new()
	_grafica.monitor = monitor
	columna.add_child(_grafica)
	_en_directo = [rejilla, rotulo_grafica, _grafica]
	_repeticion = Repeticion.buscar(Engine.get_main_loop() as SceneTree)
	if _repeticion != null:
		panel_repeticion = PanelRepeticion.new(_repeticion, "Cerrar repetición", 40.0)
		panel_repeticion.visible = false
		panel_repeticion.size_flags_vertical = Control.SIZE_FILL
		panel_repeticion.custom_minimum_size.y = 330.0
		columna.add_child(panel_repeticion)
		_repeticion.abierta.connect(_al_abrir_repeticion)
		_repeticion.cerrada.connect(_al_cerrar_repeticion)
	return columna


func _crear_historial() -> Control:
	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.add_theme_constant_override("separation", 10)
	columna.add_child(ComponentesUI.etiqueta("HISTORIAL DE INTENTOS", "Rotulo"))
	_filtro = ComponentesUI.campo_texto("Filtrar por alumno o pieza")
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
	if _repeticion != null:
		boton_ver_repeticion = ComponentesUI.boton("Ver repetición", "", 40.0)
		boton_ver_repeticion.tooltip_text = "Reproduce en la cabina la práctica elegida (pistola y pintura)."
		boton_ver_repeticion.pressed.connect(_ver_repeticion)
		columna.add_child(boton_ver_repeticion)
		_actualizar_boton_repeticion()
	return columna


# --- Actualización -----------------------------------------------------------------

func _al_cambiar_estado(_estado: StringName) -> void:
	_actualizar_cabecera()
	_actualizar_boton_repeticion()


func _al_iniciar_sesion(_id: String, pieza: FichaPieza, _producto: FichaProducto, _pistola: FichaPistola) -> void:
	monitor.reiniciar()
	monitor.criterios = GestorSesion.criterios_practica(pieza) if pieza != null else null


func _actualizar_cabecera() -> void:
	var estado := GestorSesion.estado
	_estado.text = NOMBRES_ESTADO.get(estado, String(estado).to_upper())
	_estado.add_theme_color_override("font_color", TemaIndustrial.ACENTO if estado == GestorSesion.ESTADO_PINTANDO else TemaIndustrial.TEXTO_SECUNDARIO)
	var partes := PackedStringArray()
	partes.append(GestorSesion.alumno if not GestorSesion.alumno.is_empty() else "sin alumno")
	if GestorSesion.pieza != null:
		partes.append(GestorSesion.pieza.nombre)
	if GestorSesion.sistema_en_marcha():
		partes.append(GestorSesion.texto_capa_y_mano())
	elif GestorSesion.sistema != null:
		partes.append(GestorSesion.sistema.nombre)
	elif GestorSesion.producto != null:
		partes.append(GestorSesion.producto.nombre)
	partes.append(String(GestorSesion.modo))
	_contexto.text = " · ".join(partes)
	_boton_cancelar.disabled = estado != GestorSesion.ESTADO_PINTANDO and estado != GestorSesion.ESTADO_CUENTA_ATRAS
	_boton_terminar.disabled = estado != GestorSesion.ESTADO_PINTANDO
	_boton_preparar.disabled = estado == GestorSesion.ESTADO_PINTANDO or estado == GestorSesion.ESTADO_EVALUANDO \
			or estado == GestorSesion.ESTADO_RECUPERANDO
	_aviso.text = _texto_aviso()
	if monitor.criterios == null and GestorSesion.pieza != null:
		monitor.criterios = GestorSesion.criterios_practica(GestorSesion.pieza)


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


## Rehace la tabla (al abrir y al cambiar el filtro): los MAX_FILAS_HISTORIAL
## intentos más recientes que cumplan el filtro.
func _rellenar_tabla() -> void:
	_tabla.clear()
	_tabla.create_item()
	_filas_historial = 0
	for k in range(GestorSesion.historial.size() - 1, -1, -1):
		if _filas_historial >= MAX_FILAS_HISTORIAL:
			break
		var intento: Dictionary = GestorSesion.historial[k]
		if _cumple_filtro(intento):
			_crear_fila(intento, -1)
	_actualizar_boton_repeticion()


## Un intento nuevo: se añade arriba sin rehacer la tabla (con 1000 intentos,
## rehacerla entera costaría varios ms en el frame en que llega la nota).
func _al_anadir_intento() -> void:
	if GestorSesion.historial.is_empty():
		_rellenar_tabla()
		return
	var intento: Dictionary = GestorSesion.historial[GestorSesion.historial.size() - 1]
	if not _cumple_filtro(intento):
		return
	_crear_fila(intento, 0)
	var raiz := _tabla.get_root()
	while _filas_historial > MAX_FILAS_HISTORIAL and raiz.get_child_count() > 0:
		raiz.remove_child(raiz.get_child(raiz.get_child_count() - 1))
		_filas_historial -= 1


func _cumple_filtro(intento: Dictionary) -> bool:
	var filtro := _filtro.text.strip_edges().to_lower()
	if filtro.is_empty():
		return true
	return filtro in str(intento.get("alumno", "")).to_lower() or filtro in str(intento.get("pieza_nombre", "")).to_lower()


func _crear_fila(intento: Dictionary, posicion: int) -> void:
	var fila := _tabla.create_item(_tabla.get_root(), posicion)
	_filas_historial += 1
	fila.set_text(0, FormatoUI.fecha_corta(str(intento.get("fecha_iso", ""))))
	fila.set_text(1, str(intento.get("alumno", "")))
	fila.set_text(2, str(intento.get("pieza_nombre", "")))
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
	_actualizar_boton_repeticion()


# --- Repetición (replay/) ------------------------------------------------------------

## Grabación del intento elegido en la tabla ("" si no hay).
func _ruta_repeticion_elegida() -> String:
	var fila := _tabla.get_selected() if _tabla != null else null
	if fila == null:
		return ""
	var intento: Dictionary = fila.get_metadata(0)
	var ruta := GrabacionRepeticion.ruta_junto_a_informe(str(intento.get("informe", "")))
	return ruta if not ruta.is_empty() and FileAccess.file_exists(ruta) else ""


func _actualizar_boton_repeticion() -> void:
	if boton_ver_repeticion == null:
		return
	var ruta := _ruta_repeticion_elegida()
	boton_ver_repeticion.disabled = ruta.is_empty() or not _repeticion.puede_abrir()
	if _tabla.get_selected() == null:
		boton_ver_repeticion.tooltip_text = "Elige un intento de la tabla."
	elif ruta.is_empty():
		boton_ver_repeticion.tooltip_text = "Este intento no tiene grabación (cancelado, sin nota o anterior a las repeticiones)."
	elif not _repeticion.puede_abrir():
		boton_ver_repeticion.tooltip_text = "Solo se puede ver una repetición en el menú o en los resultados, no mientras se pinta."
	else:
		boton_ver_repeticion.tooltip_text = "Reproduce en la cabina la práctica elegida (pistola y pintura)."


func _ver_repeticion() -> void:
	var ruta := _ruta_repeticion_elegida()
	if ruta.is_empty() or not _repeticion.abrir_fichero(ruta):
		_actualizar_boton_repeticion()
		return
	_repeticion.reproducir()


func _al_abrir_repeticion(_grabacion: GrabacionRepeticion) -> void:
	_mostrar_repeticion(true)


func _al_cerrar_repeticion() -> void:
	_mostrar_repeticion(false)
	_actualizar_boton_repeticion()


func _mostrar_repeticion(abierta: bool) -> void:
	panel_repeticion.visible = abierta
	for control in _en_directo:
		control.visible = not abierta
	_rotulo_vista.text = "REPETICIÓN EN LA CABINA" if abierta else "EN DIRECTO"


## La pieza de la repetición también avisa de la pintura que deposita: no es de la
## práctica en directo, así que no cuenta en las métricas.
func _al_aplicar_pintura(_t: TelemetriaPistola, emitido: float, depositado: float) -> void:
	if _repeticion != null and _repeticion.esta_abierta():
		return
	monitor.registrar_pintura(emitido, depositado)


static func _texto_nota(intento: Dictionary) -> String:
	if not intento.has("nota"):
		match str(intento.get("estado", "")):
			"cancelado":
				return "cancelado"
			"interrumpido":
				return "interrumpido"
		return "sin nota"
	return "%s / %s" % [FormatoUI.decimal(float(intento["nota"]), 1), FormatoUI.decimal(float(intento.get("nota_maxima", 10.0)), 0)]


## Cámara de supervisión: copia la referencia o mira la pieza desde detrás del alumno.
## La vista de espectador se ha abierto o cerrado.
func al_cambiar_proyeccion(abierta: bool) -> void:
	if _boton_proyectar != null:
		_boton_proyectar.text = ("Dejar de proyectar" if abierta else "Proyectar (F4)").to_upper()
		_boton_camara.visible = abierta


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
