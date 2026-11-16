extends GutTest
## Medición (no es un test: no lo ejecuta tools/check.sh) de una práctica simulada
## larga con la escena principal, para buscar tirones del hilo principal:
##   1. Menú: pasos alumno → pieza → producto (cambiar de pantalla).
##   2. Empezar (cuenta atrás de verdad) y pintar en zigzag MEDIR_SEGUNDOS segundos de
##      reloj de la práctica (por defecto 120 s, a 72 Hz como en las Pico), con el menú
##      de mano abierto (lectura en vivo cada 2 s) y soltando el gatillo en cada vuelta.
##   3. Terminar y esperar la nota (resultados).
##   4. Repetir: empezar otra práctica (lo de la anterior se libera) y volver al menú.
## Mide cada receptor de las señales que más trabajan (telemetría de la pistola, cambio
## de fase, nota, inicio y fin de la práctica, lecturas del mapa) por separado, envolviendo
## sus conexiones: así se ve quién tarda, aunque el producto no lo anote. Escribe además
## los tirones del contador (autoload Rendimiento) y las secciones anotadas.
## Las cifras de docs/rendimiento.md («Práctica larga») salen de aquí.
##
##     tools/bin/godot --headless --path . --xr-mode off -s res://addons/gut/gut_cmdln.gd \
##         -gtest=res://tests/rendimiento/medicion_practica_larga.gd -gexit
##
## En headless paint/ pinta con su motor de CPU (mapa de 64 aquí, para que no tape lo
## demás): su receptor sale aparte («SuperficiePintable.depositar») y no es lo que
## hay en las gafas (allí pinta la GPU).

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_medicion_larga.json"
const CARPETA_INFORMES := "user://tests/informes_medicion_larga"
const CARPETA_RECUPERACION := "user://tests/recuperacion_medicion_larga"
const HZ := 72.0
const LADO_VISTA := Vector2i(320, 180)

var _vista: SubViewport
var _principal: Node3D
var _fisica_hz := 0
var _criterios: CriteriosEvaluacion
var _ajustes_pintura: AjustesPintura
var _carpeta_informes := ""
var _resolucion_cpu := 0
## "señal | receptor" -> {"veces", "total_ms", "max_ms"}
var _medidas: Dictionary = {}
## [señal, callable original, envoltorio] para dejarlo como estaba.
var _envueltas: Array = []
var _fase := ""


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	# Esta práctica es de pintura: sin la mesa de preparación (con ella, el depósito de la pistola empezaría vacío si no se mezcla).
	config.rutina_fisica_activa = false
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	config.duracion_maxima_s = 0.0
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	_criterios = Fichas.criterios("por_defecto")
	_carpeta_informes = _criterios.carpeta_informes
	_criterios.carpeta_informes = CARPETA_INFORMES
	_ajustes_pintura = AjustesPintura.por_defecto()
	_resolucion_cpu = _ajustes_pintura.resolucion_maxima_cpu
	_ajustes_pintura.resolucion_maxima_cpu = 64
	_fisica_hz = Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = int(HZ)
	# Como en el programa (con pantalla): la pieza elegida se genera en otro hilo.
	PuestoPieza.en_segundo_plano_sin_pantalla = true


func after_all() -> void:
	PuestoPieza.en_segundo_plano_sin_pantalla = false
	_desenvolver()
	TareaSegundoPlano.esperar_todas()
	_criterios.carpeta_informes = _carpeta_informes
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	_criterios = null
	_ajustes_pintura = null
	Engine.physics_ticks_per_second = _fisica_hz
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	_borrar(ProjectSettings.globalize_path(CARPETA_INFORMES))
	_borrar(ProjectSettings.globalize_path(CARPETA_RECUPERACION))
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func test_medir_practica_larga() -> void:
	var segundos := float(OS.get_environment("MEDIR_SEGUNDOS")) if not OS.get_environment("MEDIR_SEGUNDOS").is_empty() else 120.0
	GestorSesion.restablecer()
	_vista = SubViewport.new()
	_vista.size = LADO_VISTA
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(30)
	_envolver_todo()
	var interfaz := _principal.get("interfaz") as InterfazSesion
	var menu := interfaz.menu

	# 1. Menú.
	await _empezar_fase("menú")
	GestorSesion.alumno = ""
	menu.ir_a_paso(MenuSesion.PASO_ALUMNO)
	await wait_process_frames(3)
	assert_true(GestorSesion.establecer_alumno("Medición Larga"))
	menu.ir_a_paso(MenuSesion.PASO_PIEZA)
	await wait_process_frames(3)
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	await wait_process_frames(3)
	await wait_until(func() -> bool: return not GestorSesion.preparando_pieza(), 30.0)
	menu.ir_a_paso(MenuSesion.PASO_TRABAJO)
	await wait_process_frames(3)
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	menu.ir_a_paso(MenuSesion.PASO_EQUIPO)
	await wait_process_frames(3)
	await wait_process_frames(30)
	_informe_fase()

	# 2. Empezar y pintar.
	await _empezar_fase("empezar y pintar %.0f s" % segundos)
	assert_true(GestorSesion.iniciar_sesion())
	await wait_until(func() -> bool: return GestorSesion.estado == GestorSesion.ESTADO_PINTANDO, 60.0)
	interfaz.abrir_menu_mano()
	await _pintar_zigzag(segundos)
	_informe_fase()

	# 3. Terminar y resultados.
	await _empezar_fase("terminar y resultados")
	interfaz.cerrar_menu_mano()
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)
	await wait_until(func() -> bool: return GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS, 120.0)
	await wait_process_frames(60)
	_informe_fase()

	# 4. Otra práctica (se libera la anterior) y vuelta al menú.
	await _empezar_fase("repetir y volver al menú")
	assert_true(GestorSesion.repetir())
	await wait_until(func() -> bool: return GestorSesion.estado == GestorSesion.ESTADO_PINTANDO, 60.0)
	await wait_physics_frames(20)
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	await wait_process_frames(30)
	_informe_fase()
	_desenvolver()
	TareaSegundoPlano.esperar_todas()


func _empezar_fase(nombre: String) -> void:
	await wait_process_frames(2)
	_fase = nombre
	_medidas.clear()
	Rendimiento.reiniciar_contadores()


func _informe_fase() -> void:
	gut.p("== Fase: %s · umbral de tirón %.1f ms · %s" % [_fase, Rendimiento.umbral_tiron_ms(), Rendimiento.resumen()])
	for tiron: Dictionary in Rendimiento.tirones:
		gut.p("   Tirón de %.1f ms durante: %s" % [tiron["ms"], tiron["contexto"]])
	var claves := _medidas.keys()
	claves.sort_custom(func(a: String, b: String) -> bool: return float(_medidas[a]["max_ms"]) > float(_medidas[b]["max_ms"]))
	for clave: String in claves.slice(0, 25):
		var d: Dictionary = _medidas[clave]
		gut.p("   Receptor %s: máx %.2f ms · media %.3f ms · %d veces" % [clave, d["max_ms"],
				float(d["total_ms"]) / int(d["veces"]), d["veces"]])
	var estadisticas := Rendimiento.estadisticas()
	var nombres := estadisticas.keys()
	nombres.sort_custom(func(a: String, b: String) -> bool:
		return float(estadisticas[a]["max_ms"]) > float(estadisticas[b]["max_ms"]))
	for nombre: String in nombres.slice(0, 20):
		var e: Dictionary = estadisticas[nombre]
		gut.p("   Sección «%s»: máx %.2f ms · media %.3f ms (%s)" % [nombre, e["max_ms"], e["media_ms"],
				"hilo principal" if e["hilo_principal"] else "otro hilo"])


## Zigzag por la cara del panel a 0,45 m/s, bajando 10 cm en cada vuelta y soltando el
## gatillo fuera de la pieza, durante `segundos` de reloj de la práctica.
func _pintar_zigzag(segundos: float) -> void:
	var rig := _principal.get("rig") as RigAlumno
	var pistola := _principal.get("pistola") as Pistola
	var puesto := _principal.get("puesto") as PuestoPieza
	var pieza := puesto.obtener_pieza()
	var camara := rig.obtener_camara_escritorio()
	var escritorio := rig.get_node("Escritorio") as ControlEscritorio
	var malla := pieza.obtener_malla()
	var caja := puesto.global_transform.affine_inverse() * (malla.global_transform * malla.get_aabb())
	var cursor := func(x_m: float, y_m: float) -> Vector2:
		var objetivo := camara.global_transform.affine_inverse() * (puesto.global_transform * Vector3(x_m, y_m, 0.0))
		var desfase := escritorio.desplazamiento_herramienta + pistola.posicion_boquilla_local()
		var en_plano := Vector3(objetivo.x - desfase.x, objetivo.y - desfase.y, -escritorio.distancia_herramienta_m)
		return camara.unproject_position(camara.global_transform * en_plano)
	var x0 := caja.position.x - 0.1
	var x1 := caja.end.x + 0.1
	var paso := 0.45 / HZ
	var y := caja.end.y - 0.05
	var x := x0
	var sentido := 1.0
	var frames := int(segundos * HZ)
	var pulsado := false
	for k in frames:
		x += sentido * paso
		if x > x1 or x < x0:
			sentido = -sentido
			x = clampf(x, x0, x1)
			y -= 0.1
			if y < caja.position.y + 0.05:
				y = caja.end.y - 0.05
			_raton(cursor.call(x, y), true, false)
			pulsado = false
		elif not pulsado:
			_raton(cursor.call(x, y), true, true)
			pulsado = true
		else:
			_raton(cursor.call(x, y), false, false)
		await wait_physics_frames(1)
	_raton(cursor.call(x, y), true, false)


func _raton(posicion: Vector2, boton: bool, pulsado: bool) -> void:
	var evento: InputEventMouse
	if boton:
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		clic.pressed = pulsado
		evento = clic
	else:
		evento = InputEventMouseMotion.new()
	evento.position = posicion
	evento.global_position = posicion
	_vista.push_input(evento)


# --- Medir cada receptor -------------------------------------------------------------

func _envolver_todo() -> void:
	for par: Array in [
			[EventBus.telemetria_pistola_actualizada, "telemetría"],
			[EventBus.gatillo_cambiado, "gatillo"],
			[EventBus.pintura_aplicada, "pintura aplicada"],
			[EventBus.sesion_iniciada, "sesión iniciada"],
			[EventBus.sesion_terminada, "sesión terminada"],
			[EventBus.mapa_espesor_listo, "mapa listo"],
			[EventBus.evaluacion_lista, "evaluación lista"],
			[EventBus.lectura_mapa_pedida, "lectura pedida"],
			[EventBus.lectura_mapa_lista, "lectura lista"],
			[GestorSesion.estado_cambiado, "fase"],
			[GestorSesion.resultado_recibido, "resultado"],
			[GestorSesion.configuracion_cambiada, "configuración"]]:
		_envolver(par[0], par[1])


func _envolver(senal: Signal, nombre: String) -> void:
	for conexion: Dictionary in senal.get_connections():
		var original: Callable = conexion["callable"]
		var objeto := original.get_object()
		var quien := "%s.%s" % [_nombre_de(objeto), original.get_method()]
		var clave := "%s | %s" % [nombre, quien]
		var envoltorio := func(a: Variant = null, b: Variant = null, c: Variant = null, d: Variant = null) -> void:
			var argumentos := [a, b, c, d].slice(0, _aridad(senal))
			var inicio := Time.get_ticks_usec()
			if original.is_valid():
				original.callv(argumentos)
			_anotar(clave, (Time.get_ticks_usec() - inicio) / 1000.0)
		senal.disconnect(original)
		senal.connect(envoltorio)
		_envueltas.append([senal, original, envoltorio])


func _desenvolver() -> void:
	for trio: Array in _envueltas:
		var senal: Signal = trio[0]
		if senal.is_connected(trio[2]):
			senal.disconnect(trio[2])
		if (trio[1] as Callable).is_valid() and not senal.is_connected(trio[1]):
			senal.connect(trio[1])
	_envueltas.clear()


func _aridad(senal: Signal) -> int:
	for info: Dictionary in senal.get_object().get_signal_list():
		if info["name"] == senal.get_name():
			return (info["args"] as Array).size()
	return 0


func _anotar(clave: String, ms: float) -> void:
	var d: Dictionary = _medidas.get(clave, {"veces": 0, "total_ms": 0.0, "max_ms": 0.0})
	d["veces"] = int(d["veces"]) + 1
	d["total_ms"] = float(d["total_ms"]) + ms
	d["max_ms"] = maxf(float(d["max_ms"]), ms)
	_medidas[clave] = d


static func _nombre_de(objeto: Object) -> String:
	if objeto == null:
		return "?"
	var script := objeto.get_script() as Script
	if script != null:
		var nombre := script.get_global_name()
		if not String(nombre).is_empty():
			return String(nombre)
		return script.resource_path.get_file().get_basename()
	return objeto.get_class()


func _borrar(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for sub in dir.get_directories():
		_borrar(ruta.path_join(sub))
	for fichero in dir.get_files():
		dir.remove(fichero)
	DirAccess.remove_absolute(ruta)
