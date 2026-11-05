class_name MonitorRendimiento
extends CanvasLayer
## Monitor de rendimiento: FPS, tiempo de frame (medio y peor), tiempo de GPU y lo
## que se dibuja (llamadas de dibujo, triángulos y objetos, de los dos ojos juntos
## con gafas) y la escala de resolución del preset.
##
## - En pantalla (esquina superior izquierda de la ventana). Se muestra u oculta
##   con la tecla F3 o con Calidad.mostrar_monitor(true/false).
## - En consola, cada cierto tiempo, para leerlo en las Pico con "adb logcat", en
##   todas las fases (menú, pintando, resultados…): la línea dice en cuál se ha
##   medido y cuántos errores lleva el registro (linea_consola()).
##
## Lo crea el autoload Calidad; la configuración sale del preset de calidad.

## Tecla que muestra u oculta el monitor.
const TECLA_ALTERNAR := KEY_F3
## Margen de FPS por debajo del objetivo que aún se pinta en verde (0,95 = 5 %).
const MARGEN_OBJETIVO := 0.95
const COLOR_BIEN := Color(0.45, 1.0, 0.45)
const COLOR_MAL := Color(1.0, 0.4, 0.35)

## Se emite cuando el monitor se muestra u oculta.
signal visibilidad_cambiada(visible_ahora: bool)

var _estadisticas := EstadisticasFrame.new(0.5)
var _nombre_preset: String = ""
var _escala_resolucion: float = 1.0
var _frecuencia_objetivo_hz: float = 0.0
var _intervalo_consola_s: float = 0.0
var _tiempo_desde_consola_s: float = 0.0
var _etiqueta: Label


func _init() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fondo := PanelContainer.new()
	fondo.name = "Fondo"
	# Arriba a la derecha: arriba a la izquierda va la ayuda del modo escritorio (xr/).
	fondo.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fondo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fondo.offset_left = -8.0
	fondo.offset_right = -8.0
	fondo.offset_top = 8.0
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0, 0, 0, 0.6)
	estilo.set_content_margin_all(6)
	estilo.set_corner_radius_all(4)
	fondo.add_theme_stylebox_override("panel", estilo)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	_etiqueta = Label.new()
	_etiqueta.name = "Texto"
	_etiqueta.text = "Midiendo…"
	_etiqueta.add_theme_font_size_override("font_size", 16)
	fondo.add_child(_etiqueta)


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


## Toma del preset la frecuencia objetivo, la visibilidad inicial y el intervalo de consola.
func configurar(preset: PresetCalidad) -> void:
	_nombre_preset = preset.nombre
	_escala_resolucion = preset.escala_resolucion
	_frecuencia_objetivo_hz = preset.frecuencia_objetivo_hz
	_intervalo_consola_s = preset.monitor_intervalo_consola_s
	_tiempo_desde_consola_s = 0.0
	mostrar(preset.monitor_visible)


func mostrar(si: bool) -> void:
	var cambia := visible != si
	visible = si
	_actualizar_proceso()
	if cambia:
		visibilidad_cambiada.emit(si)


func alternar() -> void:
	mostrar(not visible)


## Último resultado medido (para tests y para quien quiera leerlo).
func estadisticas() -> EstadisticasFrame:
	return _estadisticas


func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == TECLA_ALTERNAR:
		alternar()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var hay_resultados := _estadisticas.anadir(delta)
	if hay_resultados and visible:
		_etiqueta.text = _texto()
		var cumple := _estadisticas.cumple_objetivo(_frecuencia_objetivo_hz, MARGEN_OBJETIVO)
		_etiqueta.add_theme_color_override("font_color", COLOR_BIEN if cumple else COLOR_MAL)
	if _intervalo_consola_s > 0.0:
		_tiempo_desde_consola_s += delta
		if _tiempo_desde_consola_s >= _intervalo_consola_s:
			_tiempo_desde_consola_s = 0.0
			print(linea_consola())


## Línea que se escribe en la consola (logcat en las Pico): lo del monitor, la
## fase de la práctica en la que se ha medido y el resumen del registro de errores.
func linea_consola() -> String:
	var partes := PackedStringArray([_texto().replace("\n", " | ")])
	var gestor := get_node_or_null(^"/root/GestorSesion")
	if gestor != null:
		partes.append("fase: %s" % String(gestor.get(&"estado")))
	var rendimiento := get_node_or_null(^"/root/Rendimiento")
	if rendimiento != null and rendimiento.get(&"registro_errores") != null:
		partes.append((rendimiento.get(&"registro_errores") as RegistroErrores).resumen())
	return "[rendimiento] " + " | ".join(partes)


## Sin nada que enseñar ni que escribir, el monitor no gasta nada.
func _actualizar_proceso() -> void:
	set_process(visible or _intervalo_consola_s > 0.0)


func _texto() -> String:
	var rid := get_viewport().get_viewport_rid()
	var gpu_ms := RenderingServer.viewport_get_measured_render_time_gpu(rid)
	var cpu_ms := RenderingServer.viewport_get_measured_render_time_cpu(rid)
	var objetivo := "sin objetivo"
	if _frecuencia_objetivo_hz > 0.0:
		objetivo = "objetivo %d Hz (%.1f ms)" % [roundi(_frecuencia_objetivo_hz), 1000.0 / _frecuencia_objetivo_hz]
	var llamadas := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var triangulos := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var objetos := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	return ("%s · %s\nFPS %.1f · frame %.1f ms (peor %.1f ms)\nrender: GPU %.1f ms · CPU %.1f ms"
			+ "\ndibujo: %d llamadas · %d triángulos · %d objetos · escala %.2f") % [
		_nombre_preset, objetivo,
		_estadisticas.fps, _estadisticas.media_ms, _estadisticas.max_ms,
		gpu_ms, cpu_ms,
		llamadas, triangulos, objetos, _escala_resolucion,
	]
