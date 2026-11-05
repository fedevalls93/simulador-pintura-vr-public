extends Node
## Autoload "Calidad": elige el preset de calidad de la plataforma y lo aplica.
##
## - En Android (APK de las Pico) usa "pico_standalone"; en el resto, "pc_alta".
## - Para probar otro preset sin cambiar de plataforma, se arranca con
##   "-- --calidad=<id>" (p. ej. probar el preset de las Pico en el Mac).
## - Los valores están en res://data/calidad/<id>.tres (PresetCalidad).
##
## Lo que aplica él mismo: MSAA, nivel de detalle, atlas y filtro de sombras,
## escala de resolución, frecuencia de la física y, con gafas, foveado y
## frecuencia de refresco. Con
## gafas, la física se iguala a la frecuencia de las gafas: una muestra de
## telemetría de la pistola por imagen (es el único que toca la física).
## Lo que aplica cada módulo al recibir la señal preset_aplicado:
##   booth/  -> luces (focos o luz simple), sombras, sonda de reflejos, materiales
##              de la cabina y "glow" del entorno.
##   paint/  -> resolución del mapa de espesor (resolucion_mapa_pintura()).
## También lleva el diagnóstico del error de render multivista de las gafas
## (DiagnosticoMultivista, ver docs/rendimiento.md, «Registro de las gafas»).

## Se emite cada vez que se aplica un preset (al arrancar y si se cambia después).
signal preset_aplicado(preset: PresetCalidad)

const RUTA_PRESETS := "res://data/calidad"
const PRESET_PC := "pc_alta"
const PRESET_PICO := "pico_standalone"
## Argumento de línea de comandos (detrás de "--") para forzar un preset.
const ARGUMENTO_PRESET := "--calidad="
## Diferencia máxima (Hz) para dar por buena una frecuencia que ofrece la gafa.
const TOLERANCIA_FRECUENCIA_HZ := 0.5

## Preset en uso (null solo si no se pudo cargar ninguno).
var preset_actual: PresetCalidad

var _monitor: MonitorRendimiento
var _diagnostico: DiagnosticoMultivista


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_monitor = MonitorRendimiento.new()
	_monitor.name = "MonitorRendimiento"
	add_child(_monitor)
	_diagnostico = DiagnosticoMultivista.new()
	_diagnostico.name = "DiagnosticoMultivista"
	add_child(_diagnostico)

	var id_plataforma := id_preset_para_plataforma(OS.has_feature("android"), PackedStringArray())
	var id := id_preset_para_plataforma(OS.has_feature("android"), OS.get_cmdline_user_args())
	var preset := cargar_preset(id)
	if preset == null and id != id_plataforma:
		push_error("Calidad: el preset '%s' no existe; se usa '%s'." % [id, id_plataforma])
		preset = cargar_preset(id_plataforma)
	aplicar(preset)

	var xr := _interfaz_openxr()
	if xr != null:
		# La frecuencia de refresco solo se puede cambiar con la sesión de la gafa en marcha.
		xr.session_begun.connect(_aplicar_xr)


## Id del preset que toca: el indicado con "--calidad=<id>" o, si no hay, el de la plataforma.
static func id_preset_para_plataforma(es_android: bool, argumentos: PackedStringArray) -> String:
	for argumento: String in argumentos:
		if argumento.begins_with(ARGUMENTO_PRESET):
			var id := argumento.substr(ARGUMENTO_PRESET.length()).strip_edges()
			if not id.is_empty():
				return id
	return PRESET_PICO if es_android else PRESET_PC


static func ruta_preset(id: String) -> String:
	return "%s/%s.tres" % [RUTA_PRESETS, id]


## Carga un preset de data/calidad/. Devuelve null si no existe o no es un PresetCalidad.
static func cargar_preset(id: String) -> PresetCalidad:
	var ruta := ruta_preset(id)
	if not ResourceLoader.exists(ruta):
		push_error("Calidad: no existe el preset '%s'." % ruta)
		return null
	return load(ruta) as PresetCalidad


## De las frecuencias que ofrece la gafa, la más cercana al objetivo (0 si ninguna
## está a menos de TOLERANCIA_FRECUENCIA_HZ).
static func elegir_frecuencia(disponibles: Array, objetivo_hz: float) -> float:
	var mejor := 0.0
	var mejor_diferencia := TOLERANCIA_FRECUENCIA_HZ
	for valor: Variant in disponibles:
		var frecuencia := float(valor)
		var diferencia := absf(frecuencia - objetivo_hz)
		if diferencia <= mejor_diferencia:
			mejor = frecuencia
			mejor_diferencia = diferencia
	return mejor


## Aplica un preset. Si no es válido, no cambia nada y avisa por consola.
func aplicar(preset: PresetCalidad) -> void:
	if preset == null:
		push_error("Calidad: no hay preset que aplicar.")
		return
	var errores := preset.validar()
	if not errores.is_empty():
		push_error("Calidad: el preset '%s' no es válido: %s" % [preset.id, " ".join(errores)])
		return
	preset_actual = preset

	var ventana := get_tree().root
	ventana.msaa_3d = preset.msaa_3d as Viewport.MSAA
	ventana.mesh_lod_threshold = preset.umbral_detalle_px
	ventana.positional_shadow_atlas_size = preset.tamano_atlas_sombras
	RenderingServer.positional_soft_shadow_filter_set_quality(
		preset.calidad_filtro_sombras as RenderingServer.ShadowQuality)
	Engine.physics_ticks_per_second = preset.frecuencia_fisica_hz
	# Con gafas la escala va en el tamaño de imagen que se pide a OpenXR (_aplicar_xr);
	# sin gafas, en la ventana.
	ventana.scaling_3d_scale = 1.0 if _xr_en_marcha() else preset.escala_resolucion
	_aplicar_xr()
	_monitor.configurar(preset)
	_diagnostico.configurar(preset)

	print("[calidad] Preset '%s' aplicado." % preset.nombre)
	preset_aplicado.emit(preset)


## Lado (texels) del mapa de espesor para una pieza en esta plataforma.
func resolucion_mapa_pintura(ficha_pieza: FichaPieza) -> int:
	if preset_actual == null:
		return ficha_pieza.resolucion_mapa_espesor if ficha_pieza != null else 0
	return preset_actual.resolucion_mapa_para(ficha_pieza)


func mostrar_monitor(si: bool) -> void:
	_monitor.mostrar(si)


func monitor_visible() -> bool:
	return _monitor.visible


## El diagnóstico del error de render multivista (para tests y para quien quiera
## saber si está buscando el culpable).
func diagnostico_multivista() -> DiagnosticoMultivista:
	return _diagnostico


func _interfaz_openxr() -> OpenXRInterface:
	return XRServer.find_interface("OpenXR") as OpenXRInterface


func _xr_en_marcha() -> bool:
	var xr := _interfaz_openxr()
	return xr != null and xr.is_initialized()


## Ajustes que solo existen con gafas: escala de resolución, foveado y frecuencia
## de refresco.
func _aplicar_xr() -> void:
	var xr := _interfaz_openxr()
	if xr == null or not xr.is_initialized() or preset_actual == null:
		return
	if not is_equal_approx(xr.render_target_size_multiplier, preset_actual.escala_resolucion):
		xr.render_target_size_multiplier = preset_actual.escala_resolucion
	var tamano := xr.get_render_target_size()
	print("[calidad] Resolución de render: %d × %d por ojo (escala %.2f)." % [
		tamano.x, tamano.y, preset_actual.escala_resolucion])
	if xr.is_foveation_supported():
		xr.foveation_level = preset_actual.foveacion_nivel
		xr.foveation_dynamic = preset_actual.foveacion_dinamica
	elif preset_actual.foveacion_nivel > 0:
		print("[calidad] Estas gafas no admiten renderizado foveado desde el simulador.")

	var disponibles := xr.get_available_display_refresh_rates()
	if disponibles.is_empty():
		# La sesión aún no ha empezado: se vuelve a intentar con session_begun.
		return
	var frecuencia := xr.display_refresh_rate
	if preset_actual.frecuencia_objetivo_hz > 0.0:
		var elegida := elegir_frecuencia(disponibles, preset_actual.frecuencia_objetivo_hz)
		if elegida > 0.0:
			xr.display_refresh_rate = elegida
			frecuencia = elegida
			print("[calidad] Frecuencia de las gafas: %.0f Hz." % elegida)
		else:
			print("[calidad] No se puede pedir %.0f Hz a las gafas (ofrecen: %s). Se deja la suya." % [
				preset_actual.frecuencia_objetivo_hz, str(disponibles)])
	igualar_fisica_a(frecuencia)


## Una muestra de telemetría por imagen: la física a la frecuencia de las gafas
## (si se conoce; si no, se queda la del preset).
func igualar_fisica_a(frecuencia_hz: float) -> void:
	if frecuencia_hz <= 0.0:
		return
	Engine.physics_ticks_per_second = roundi(frecuencia_hz)
	print("[calidad] Física a %d Hz (frecuencia de las gafas)." % Engine.physics_ticks_per_second)
