extends Node
## Autoload "Rendimiento": vigila que ningún frame se pase del presupuesto y
## mide lo que cuesta cada sistema.
##
## - Presupuesto de frame: 1000 / frecuencia objetivo del preset de calidad
##   (11,1 ms a 90 Hz en el PC; 13,9 ms a 72 Hz en las Pico).
## - Tirón: un frame que dura más de factor_tiron × presupuesto. Se cuenta, se
##   guarda con su contexto (fase de la práctica y sistemas que trabajaron en ese
##   frame) y se escribe en la consola: "[rendimiento] Tirón de 45 ms …".
## - Secciones: cada sistema anota lo que tarda con anotar(nombre, inicio_us).
##   Las estadísticas (veces, media, máximo) salen en estadisticas() y en los
##   monitores "simulador/…" del depurador de Godot.
## - Entrega los resultados de las tareas en segundo plano (TareaSegundoPlano).
## - Al cerrar el programa espera a que acaben las tareas pendientes (para no
##   dejar a medias un informe o el guardado automático).
## - Lleva el registro de errores (registro_errores, RegistroErrores): cuenta los
##   errores distintos y, en las Pico, calla los que se repiten en cada frame.
## - emitir_midiendo(): emite una señal midiendo a cada receptor por separado (la
##   telemetría de la pistola la usa): un tirón dice qué receptor tardó y cuánto.
## - La línea de cada tirón lleva los ms de cada sección en ese frame y cuánto suma
##   lo medido en el hilo principal: si es poco, el frame lo alargó el render (GPU) o
##   el sistema, no el código del simulador.
##
## Detalle y límites de cada sistema: docs/rendimiento.md.

## Un frame se ha pasado del umbral de tirón.
signal tiron_detectado(duracion_ms: float, contexto: String)

const FACTOR_TIRON_POR_DEFECTO := 1.5
## Frecuencia que se supone si el preset no dice ninguna (Hz).
const FRECUENCIA_POR_DEFECTO_HZ := 90.0
## Tirones que se guardan con su detalle (los más recientes).
const MAX_TIRONES_GUARDADOS := 50
## Un frame más largo que esto no es un tirón sino una pausa del sistema
## (depurador, equipo suspendido, ventana arrastrada…): no cuenta.
const PAUSA_SISTEMA_MS := 2000.0
## Frames del arranque que no cuentan (carga de la escena y compilación inicial).
const FRAMES_ARRANQUE := 30
## Secciones que se escriben en la línea de un tirón (las que más tardaron).
const SECCIONES_EN_TIRON := 5

## Frecuencia objetivo (Hz), del preset de calidad.
var frecuencia_objetivo_hz: float = FRECUENCIA_POR_DEFECTO_HZ
## Un frame es un tirón si dura más de factor_tiron × presupuesto.
var factor_tiron: float = FACTOR_TIRON_POR_DEFECTO
## Milisegundos por frame que puede gastar un TrabajoRepartido (del preset).
var presupuesto_tarea_ms: float = 2.0
## Si se escribe cada tirón en la consola.
var avisar_en_consola: bool = true

## Tirones desde el arranque (o desde reiniciar_contadores()).
var tirones_totales: int = 0
## Frame más largo medido (ms), sin contar el arranque ni las pausas del sistema.
var peor_frame_ms: float = 0.0
## Últimos tirones: {"ms", "contexto", "fase", "secciones", "instante_ms"}.
var tirones: Array[Dictionary] = []
## Registro de errores (solo el autoload lo da de alta en Godot con OS.add_logger).
var registro_errores := RegistroErrores.new()

var _por_fase: Dictionary = {}
var _secciones: Dictionary = {}
var _secciones_frame := PackedStringArray()
## ms de cada sección en el frame actual (nombre -> ms).
var _ms_frame: Dictionary = {}
## Receptor (Callable) -> nombre para las secciones de emitir_midiendo().
var _nombres_receptores: Dictionary = {}
var _ultimo_frame_us: int = 0
var _frames: int = 0
## Solo el autoload publica monitores en el depurador (no las copias de los tests).
var _publicar_monitores: bool = false
var _monitores: Array[StringName] = []


func _ready() -> void:
	# Sin pantalla (tests, tools/check.sh) los frames largos son normales: se cuentan
	# pero no se escriben.
	avisar_en_consola = DisplayServer.get_name() != "headless"
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Lo primero de cada frame: mide el frame anterior antes de que trabaje nadie.
	process_priority = -1000
	_publicar_monitores = get_parent() == get_tree().root and name == &"Rendimiento"
	if _publicar_monitores:
		OS.add_logger(registro_errores)
	var calidad := get_node_or_null(^"/root/Calidad")
	if calidad != null:
		calidad.preset_aplicado.connect(configurar)
		if calidad.get(&"preset_actual") != null:
			configurar(calidad.preset_actual)
	_monitor(&"simulador/tirones", func() -> int: return tirones_totales)
	_monitor(&"simulador/peor_frame_ms", func() -> float: return peor_frame_ms)
	_monitor(&"simulador/tareas_segundo_plano", func() -> int: return TareaSegundoPlano.pendientes())


func _process(_delta: float) -> void:
	registro_errores.procesar(Time.get_ticks_msec())
	TareaSegundoPlano.sondear()
	var ahora := Time.get_ticks_usec()
	if _ultimo_frame_us > 0:
		registrar_frame((ahora - _ultimo_frame_us) / 1000.0)
	_ultimo_frame_us = ahora


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST:
		# Que no se quede a medias un informe ni el guardado automático.
		TareaSegundoPlano.esperar_todas()


func _exit_tree() -> void:
	TareaSegundoPlano.esperar_todas()
	registro_errores.restaurar()
	if _publicar_monitores:
		OS.remove_logger(registro_errores)
	# Los monitores guardan funciones de este script: hay que quitarlos antes de
	# que se descargue (si no, Godot se cuelga al cerrar).
	for id: StringName in _monitores:
		if Performance.has_custom_monitor(id):
			Performance.remove_custom_monitor(id)
	_monitores.clear()


## Toma la frecuencia objetivo y el presupuesto de tareas del preset de calidad.
func configurar(preset: PresetCalidad) -> void:
	if preset == null:
		return
	frecuencia_objetivo_hz = preset.frecuencia_objetivo_hz if preset.frecuencia_objetivo_hz > 0.0 else FRECUENCIA_POR_DEFECTO_HZ
	if preset.factor_tiron > 1.0:
		factor_tiron = preset.factor_tiron
	if preset.presupuesto_tarea_ms > 0.0:
		presupuesto_tarea_ms = preset.presupuesto_tarea_ms
	# Sin pantalla (tests, tools/check.sh) nunca se calla nada: GUT necesita ver los errores.
	registro_errores.silenciar_repetidos = preset.silenciar_errores_repetidos and avisar_en_consola
	registro_errores.intervalo_muestreo_s = preset.intervalo_muestreo_errores_s
	if not registro_errores.silenciar_repetidos:
		registro_errores.restaurar()


## Presupuesto de un frame (ms) a la frecuencia objetivo.
func presupuesto_frame_ms() -> float:
	return 1000.0 / frecuencia_objetivo_hz


## Duración (ms) a partir de la cual un frame es un tirón.
func umbral_tiron_ms() -> float:
	return presupuesto_frame_ms() * factor_tiron


## Anota lo que ha tardado una sección desde inicio_us (Time.get_ticks_usec()).
## Devuelve los ms.
func anotar(nombre: String, inicio_us: int) -> float:
	var ms := (Time.get_ticks_usec() - inicio_us) / 1000.0
	anotar_ms(nombre, ms)
	return ms


## Anota una duración ya medida (ms). Las de segundo plano no cuentan para el
## frame (en_hilo_principal = false), pero sí en las estadísticas.
func anotar_ms(nombre: String, ms: float, en_hilo_principal: bool = true) -> void:
	var datos: Dictionary = _secciones.get(nombre, {})
	if datos.is_empty():
		datos = {"veces": 0, "total_ms": 0.0, "max_ms": 0.0, "hilo_principal": en_hilo_principal}
		_secciones[nombre] = datos
		_monitor(StringName("simulador/%s_max_ms" % nombre.replace("/", "_").replace(" ", "_")),
				func() -> float: return float(_secciones.get(nombre, {}).get("max_ms", 0.0)))
	datos["veces"] = int(datos["veces"]) + 1
	datos["total_ms"] = float(datos["total_ms"]) + ms
	datos["max_ms"] = maxf(float(datos["max_ms"]), ms)
	if en_hilo_principal:
		if not _ms_frame.has(nombre):
			_secciones_frame.append(nombre)
		_ms_frame[nombre] = float(_ms_frame.get(nombre, 0.0)) + ms


## Emite "senal" con "valor" llamando a cada receptor por separado y anota lo que
## tarda cada uno ("<prefijo>: <Clase>.<método>") y todos juntos ("<prefijo>:
## receptores"). Devuelve los ms totales. Es lo mismo que senal.emit(valor) (mismo
## orden), pero si un receptor se pasa de tiempo, la línea del tirón dice cuál.
func emitir_midiendo(senal: Signal, valor: Variant, prefijo: String) -> float:
	var inicio_total := Time.get_ticks_usec()
	for conexion: Dictionary in senal.get_connections():
		var receptor: Callable = conexion["callable"]
		if not receptor.is_valid():
			continue
		var inicio := Time.get_ticks_usec()
		receptor.call(valor)
		anotar_ms(_nombre_receptor(receptor, prefijo), (Time.get_ticks_usec() - inicio) / 1000.0)
	var total := (Time.get_ticks_usec() - inicio_total) / 1000.0
	anotar_ms(prefijo + ": receptores", total)
	return total


func _nombre_receptor(receptor: Callable, prefijo: String) -> String:
	var clave := [receptor, prefijo]
	var nombre: Variant = _nombres_receptores.get(clave)
	if nombre != null:
		return nombre
	var objeto := receptor.get_object()
	var clase := "?"
	if objeto != null:
		clase = objeto.get_class()
		var script := objeto.get_script() as Script
		if script != null:
			clase = String(script.get_global_name()) if not String(script.get_global_name()).is_empty() \
					else script.resource_path.get_file().get_basename()
	var texto := "%s: %s.%s" % [prefijo, clase, receptor.get_method()]
	_nombres_receptores[clave] = texto
	return texto


## Ejecuta un Callable midiendo lo que tarda (en el hilo principal).
func medir(nombre: String, trabajo: Callable) -> Variant:
	var inicio := Time.get_ticks_usec()
	var resultado: Variant = trabajo.call()
	anotar(nombre, inicio)
	return resultado


## Estadísticas por sección: nombre -> {"veces", "media_ms", "max_ms", "total_ms", "hilo_principal"}.
func estadisticas() -> Dictionary:
	var salida := {}
	for nombre: String in _secciones:
		var d: Dictionary = _secciones[nombre]
		var veces := int(d["veces"])
		salida[nombre] = {
			"veces": veces,
			"media_ms": float(d["total_ms"]) / veces if veces > 0 else 0.0,
			"max_ms": d["max_ms"],
			"total_ms": d["total_ms"],
			"hilo_principal": d["hilo_principal"],
		}
	return salida


## Tirones por fase de la práctica: fase -> {"tirones", "peor_ms"}.
func tirones_por_fase() -> Dictionary:
	return _por_fase.duplicate(true)


## Mide un frame de duracion_ms. Lo llama _process() en cada frame; los tests,
## a mano. Devuelve true si ha sido un tirón.
func registrar_frame(duracion_ms: float) -> bool:
	_frames += 1
	var secciones := _secciones_frame
	var ms_secciones := _ms_frame
	_secciones_frame = PackedStringArray()
	_ms_frame = {}
	if _frames <= FRAMES_ARRANQUE or duracion_ms >= PAUSA_SISTEMA_MS:
		return false
	peor_frame_ms = maxf(peor_frame_ms, duracion_ms)
	if duracion_ms <= umbral_tiron_ms():
		return false
	var fase := _fase_actual()
	var contexto := fase + texto_secciones(secciones, ms_secciones)
	tirones_totales += 1
	var por_fase: Dictionary = _por_fase.get(fase, {"tirones": 0, "peor_ms": 0.0})
	por_fase["tirones"] = int(por_fase["tirones"]) + 1
	por_fase["peor_ms"] = maxf(float(por_fase["peor_ms"]), duracion_ms)
	_por_fase[fase] = por_fase
	tirones.append({
		"ms": snappedf(duracion_ms, 0.1),
		"contexto": contexto,
		"fase": fase,
		"secciones": Array(secciones),
		"ms_secciones": ms_secciones,
		"instante_ms": Time.get_ticks_msec(),
	})
	while tirones.size() > MAX_TIRONES_GUARDADOS:
		tirones.pop_front()
	if avisar_en_consola:
		print("[rendimiento] Tirón de %.1f ms (presupuesto %.1f ms) durante: %s" % [
			duracion_ms, presupuesto_frame_ms(), contexto])
	tiron_detectado.emit(duracion_ms, contexto)
	return true


## " (pistola 12,3 ms, telemetría: receptores 1,2 ms; medido en el hilo principal: 13,5 ms)":
## las secciones del frame que más tardaron (las que no son el total de otras) y la suma.
## Las secciones "…: receptores" son el total de las "…: Clase.método" de su prefijo:
## se escriben, pero no se suman dos veces.
static func texto_secciones(secciones: PackedStringArray, ms_secciones: Dictionary) -> String:
	if secciones.is_empty():
		return " (nada medido en el hilo principal: render, GPU o sistema)"
	var orden := Array(secciones)
	orden.sort_custom(func(a: String, b: String) -> bool:
		return float(ms_secciones.get(a, 0.0)) > float(ms_secciones.get(b, 0.0)))
	var partes := PackedStringArray()
	var suma := 0.0
	for nombre: String in orden:
		var ms := float(ms_secciones.get(nombre, 0.0))
		var es_total := nombre.ends_with(": receptores")
		if not es_total and _hay_total_de(nombre, ms_secciones):
			# Lo suma ya su total ("telemetría: receptores").
			if partes.size() < SECCIONES_EN_TIRON:
				partes.append("%s %.1f ms" % [nombre, ms])
			continue
		suma += ms
		if partes.size() < SECCIONES_EN_TIRON:
			partes.append("%s %.1f ms" % [nombre, ms])
	return " (%s; medido en el hilo principal: %.1f ms)" % [", ".join(partes), suma]


static func _hay_total_de(nombre: String, ms_secciones: Dictionary) -> bool:
	var dos_puntos := nombre.find(": ")
	return dos_puntos > 0 and ms_secciones.has(nombre.substr(0, dos_puntos) + ": receptores")


## Pone a cero tirones y estadísticas (p. ej. al empezar una prueba de rendimiento).
## Los frames siguientes cuentan desde ya; con ignorar_arranque = true, los
## FRAMES_ARRANQUE siguientes no cuentan (como al arrancar el programa).
func reiniciar_contadores(ignorar_arranque: bool = false) -> void:
	tirones_totales = 0
	peor_frame_ms = 0.0
	tirones.clear()
	_por_fase.clear()
	_secciones.clear()
	_secciones_frame = PackedStringArray()
	_ms_frame = {}
	_frames = 0 if ignorar_arranque else FRAMES_ARRANQUE


## Memoria y objetos vivos, para buscar fugas (prueba de resistencia).
static func instantanea_memoria() -> Dictionary:
	return {
		"memoria_estatica_mb": OS.get_static_memory_usage() / 1048576.0,
		"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"recursos": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"nodos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"nodos_huerfanos": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"memoria_video_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"tareas_pendientes": TareaSegundoPlano.pendientes(),
		"trabajos_repartidos": TrabajoRepartido.en_marcha(),
	}


## Una línea de resumen para la consola y el panel del profesor.
func resumen() -> String:
	if tirones_totales == 0:
		return "sin tirones (peor frame %.1f ms)" % peor_frame_ms
	return "%d tirones (peor frame %.1f ms)" % [tirones_totales, peor_frame_ms]


## Monitor en la pestaña "Monitores" del depurador de Godot (también con las
## gafas conectadas por depuración remota).
func _monitor(id: StringName, lectura: Callable) -> void:
	if _publicar_monitores and not Performance.has_custom_monitor(id):
		Performance.add_custom_monitor(id, lectura)
		_monitores.append(id)


func _fase_actual() -> String:
	var arbol := Engine.get_main_loop() as SceneTree
	var gestor: Node = arbol.root.get_node_or_null(^"GestorSesion") if arbol != null else null
	if gestor == null:
		return "sin sesión"
	return String(gestor.get(&"estado"))
