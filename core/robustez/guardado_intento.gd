class_name GuardadoIntento
extends Node
## Guardado automático del intento en curso y su recuperación al reiniciar.
##
## Mientras se pinta guarda, cada intervalo_guardado_s (data/sesion/) y siempre en
## segundo plano (sin frenar las gafas):
##   <carpeta_recuperacion>/intento.json     alumno, pieza, producto, modo, altura, tiempo, fase
##   <carpeta_recuperacion>/telemetria.bin   toda la telemetría de la pistola (CodecTelemetria)
## Con la telemetría se rehace todo: paint/ deposita la misma pintura con la misma
## telemetría y evaluation/ mide la misma técnica (el mapa de espesor no hace falta
## guardarlo, y así no hay que leerlo de la GPU mientras se pinta).
##
## Si el programa se cierra de golpe (corte de luz, cuelgue, gafas sin batería,
## ventana cerrada), al volver a abrirlo lo ofrece con GestorSesion.ofrecer_recuperacion().
## Al recuperar (GestorSesion.recuperacion_solicitada), repite la telemetría por
## EventBus repartida entre frames (TrabajoRepartido): paint/ y evaluation/ la
## reciben como si se estuviera pintando. Mientras dura, GestorSesion está en
## ESTADO_RECUPERANDO y la pistola, suspendida (core/principal).
## Los ficheros se borran cuando el intento acaba (resultados, cancelado o descartado).
## «Dejar secar» (EventBus.secado_adelantado) también se guarda: en intento.json, "secados" =
## [[muestras grabadas en ese momento, segundos], …]; al repetir, cada salto de tiempo se vuelve
## a dar justo después de su muestra, así la película seca igual que la primera vez.
##
## Va en la escena principal (core/principal.tscn).

## Empieza la repetición de un intento guardado (total = muestras).
signal repeticion_iniciada(total: int)
## Se ha repetido todo: la pistola debe seguir el reloj desde tiempo_final_s.
signal repeticion_terminada(tiempo_final_s: float)

const FORMATO := "simulador-pintura-vr/intento-en-curso"
const VERSION := 1
const NOMBRE_META := "intento.json"
const NOMBRE_TELEMETRIA := "telemetria.bin"
## Cabecera del fichero de telemetría.
const MAGIA := "SPVT"
const CARRIL := "guardado_intento"
const _Gestor := preload("res://core/gestor_sesion.gd")

## Gestor de sesión (por defecto el autoload GestorSesion). Los tests ponen uno propio.
var gestor: _Gestor = null

## false en el modo feria (feria/): no se guarda nada del intento en curso.
@export var guardar_intentos: bool = true

## true mientras se guarda la telemetría del intento actual.
var _activo: bool = false
var _meta: Dictionary = {}
var _bufer := PackedFloat32Array()
var _muestras_guardadas: int = 0
var _desde_volcado_s: float = 0.0
## Telemetría leída del disco, para repetirla si se recupera el intento.
var _pendiente := PackedFloat32Array()
var _repeticion: TrabajoRepartido = null
var _ultima_repetida: TelemetriaPistola = null
var _tareas: Array[TareaSegundoPlano] = []


func _ready() -> void:
	if gestor == null:
		gestor = get_node_or_null(^"/root/GestorSesion") as _Gestor
	if gestor == null:
		push_error("GuardadoIntento: no está el autoload GestorSesion.")
		return
	EventBus.sesion_iniciada.connect(_al_iniciar_sesion)
	EventBus.sesion_terminada.connect(_al_terminar_sesion)
	EventBus.telemetria_pistola_actualizada.connect(_al_recibir_telemetria)
	EventBus.secado_adelantado.connect(_al_dejar_secar)
	gestor.estado_cambiado.connect(_al_cambiar_estado)
	gestor.pausa_cambiada.connect(_al_cambiar_pausa)
	gestor.recuperacion_solicitada.connect(_al_solicitar_recuperacion)
	gestor.recuperacion_descartada.connect(_al_descartar)
	var pendiente := comprobar_pendiente()
	if not pendiente.is_empty():
		print("[recuperación] Hay un intento interrumpido de %s (%d muestras): se ofrece recuperarlo." % [
			pendiente.get("alumno", "?"), int(pendiente.get("muestras", 0))])
		gestor.ofrecer_recuperacion(pendiente)


func _process(delta: float) -> void:
	if not _activo or gestor == null:
		return
	_desde_volcado_s += delta
	if _desde_volcado_s >= _configuracion().intervalo_guardado_s:
		volcar()


func _notification(que: int) -> void:
	if gestor == null:
		return
	match que:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_EXIT_TREE:
			# Se cierra la ventana, la Pico se duerme o se sale de la escena: que lo
			# último quede en el disco ya (en Android el sistema puede matar la app
			# después sin avisar).
			volcar_ya()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			volcar()


# --- Interfaz pública -------------------------------------------------------

func carpeta() -> String:
	return _configuracion().carpeta_recuperacion


func ruta_meta() -> String:
	return carpeta().path_join(NOMBRE_META)


func ruta_telemetria() -> String:
	return carpeta().path_join(NOMBRE_TELEMETRIA)


## true mientras se está guardando un intento.
func esta_guardando() -> bool:
	return _activo


## true mientras se repite un intento recuperado.
func esta_repitiendo() -> bool:
	return _repeticion != null and not _repeticion.esta_terminado() and not _repeticion.esta_cancelado()


## Muestras escritas (o mandadas a escribir) del intento actual.
func muestras_guardadas() -> int:
	return _muestras_guardadas + CodecTelemetria.cuantas(_bufer)


## Busca un intento interrumpido en la carpeta de recuperación. Devuelve su
## resumen (lo de intento.json más "muestras") o {} si no hay ninguno que
## valga la pena. Se queda con la telemetría para repetirla si se recupera.
func comprobar_pendiente() -> Dictionary:
	_pendiente = PackedFloat32Array()
	if not EscrituraSegura.existe(ruta_meta()):
		return {}
	var meta: Variant = JSON.parse_string(EscrituraSegura.leer_texto(ruta_meta()))
	if not meta is Dictionary or meta.get("formato", "") != FORMATO or int(meta.get("version", 0)) != VERSION:
		push_warning("GuardadoIntento: '%s' no es un intento guardado válido; se aparta." % ruta_meta())
		EscrituraSegura.apartar_corrupto(ruta_meta())
		_borrar_ficheros_ya()
		return {}
	var telemetria := leer_telemetria(ruta_telemetria())
	var cuantas := CodecTelemetria.cuantas(telemetria)
	if cuantas == 0:
		# Se cerró antes de pintar nada: no hay nada que recuperar.
		_borrar_ficheros_ya()
		return {}
	_pendiente = telemetria
	var resumen: Dictionary = meta
	resumen["muestras"] = cuantas
	return resumen


## Lee la telemetría guardada. Tolera un final a medias (corte mientras se
## escribía): se queda con los bloques completos.
static func leer_telemetria(ruta: String) -> PackedFloat32Array:
	var datos := PackedFloat32Array()
	if not FileAccess.file_exists(ruta):
		return datos
	var fichero := FileAccess.open(ruta, FileAccess.READ)
	if fichero == null or fichero.get_length() < 12:
		return datos
	if fichero.get_buffer(4).get_string_from_ascii() != MAGIA or fichero.get_32() != CodecTelemetria.VERSION \
			or fichero.get_32() != CodecTelemetria.FLOATS_POR_MUESTRA:
		push_warning("GuardadoIntento: '%s' no es telemetría de esta versión." % ruta)
		return datos
	while fichero.get_length() - fichero.get_position() >= 4:
		var bytes := fichero.get_32()
		if bytes <= 0 or bytes % 4 != 0 or fichero.get_length() - fichero.get_position() < bytes:
			break
		datos.append_array(fichero.get_buffer(bytes).to_float32_array())
	datos.resize(CodecTelemetria.cuantas(datos) * CodecTelemetria.FLOATS_POR_MUESTRA)
	return datos


## Manda a escribir (en segundo plano) lo pendiente y el estado del intento.
func volcar() -> void:
	_desde_volcado_s = 0.0
	if _meta.is_empty():
		return
	if not _bufer.is_empty():
		var bloque := _bufer
		_bufer = PackedFloat32Array()
		_muestras_guardadas += CodecTelemetria.cuantas(bloque)
		_lanzar(_trabajo_anadir(ruta_telemetria(), bloque), "guardado: telemetría")
	_actualizar_meta()
	_lanzar(_trabajo_meta(ruta_meta(), _meta.duplicate(true)), "guardado: intento")


## Como volcar(), pero espera a que esté en el disco (cierre del programa).
func volcar_ya() -> void:
	volcar()
	esperar()


## Espera (bloqueando) a que acaben las escrituras pendientes. Tests y cierre.
func esperar() -> void:
	for tarea in _tareas.duplicate():
		tarea.esperar()
	_tareas.clear()


# --- Eventos ------------------------------------------------------------------

func _al_iniciar_sesion(id_sesion: String, ficha_pieza: FichaPieza, ficha_producto: FichaProducto,
		_ficha_pistola: FichaPistola) -> void:
	if gestor.estado == _Gestor.ESTADO_RECUPERANDO:
		# Es la sesión del intento que se recupera: sus ficheros ya están en el disco.
		return
	if not guardar_intentos:
		_activo = false
		return
	_cancelar_repeticion()
	_pendiente = PackedFloat32Array()
	_bufer = PackedFloat32Array()
	_muestras_guardadas = 0
	_desde_volcado_s = 0.0
	_meta = {
		"formato": FORMATO,
		"version": VERSION,
		"id_sesion": id_sesion,
		"alumno": gestor.alumno,
		"pieza_id": ficha_pieza.id if ficha_pieza != null else "",
		"pieza_nombre": ficha_pieza.nombre if ficha_pieza != null else "",
		"producto_id": ficha_producto.id if ficha_producto != null else "",
		"producto_nombre": ficha_producto.nombre if ficha_producto != null else "",
		"modo": String(gestor.modo),
		"tipo_mano": gestor.tipo_mano_efectivo(),
		"altura_soporte_m": gestor.altura_soporte_m,
		"fase": "pintando",
		"inicio_iso": Time.get_datetime_string_from_system(),
	}
	_actualizar_meta()
	_activo = true
	_lanzar(_trabajo_nuevo_intento(carpeta(), _meta.duplicate()), "guardado: nuevo intento")


func _al_recibir_telemetria(telemetria: TelemetriaPistola) -> void:
	if _activo and telemetria != null:
		CodecTelemetria.anadir(_bufer, telemetria)


func _al_dejar_secar(segundos: float) -> void:
	if not _activo:
		return
	var secados: Array = _meta.get("secados", [])
	secados.append([muestras_guardadas(), segundos])
	_meta["secados"] = secados
	# Un salto de tiempo cambia la pintura: se guarda ya (en segundo plano).
	volcar()


func _al_terminar_sesion(_id_sesion: String, _motivo: StringName) -> void:
	if _activo:
		volcar()
		_activo = false


func _al_cambiar_estado(estado: StringName) -> void:
	if estado == _Gestor.ESTADO_EVALUANDO:
		# Terminado pero sin nota todavía: si se cierra ahora, al volver se evalúa.
		if not _meta.is_empty():
			_meta["fase"] = "evaluando"
			volcar()
	elif estado == _Gestor.ESTADO_MENU or estado == _Gestor.ESTADO_RESULTADOS or estado == _Gestor.ESTADO_ENTRE_CAPAS:
		# El intento ha acabado (con nota, sin nota o cancelado): ya está en el
		# historial. Si hay uno ofrecido para recuperar, no se toca. (Sistema de pintado: entre
		# capas, la capa ya está evaluada; no se recupera una capa suelta.)
		_cancelar_repeticion()
		_activo = false
		if not _meta.is_empty() and gestor.intento_recuperable.is_empty():
			_meta = {}
			_bufer = PackedFloat32Array()
			_muestras_guardadas = 0
			_lanzar(_trabajo_borrar(carpeta()), "guardado: borrar")


func _al_cambiar_pausa(_en_pausa: bool, _motivo: String) -> void:
	# Quitarse las gafas suele ir antes de un cierre o de que la Pico se duerma.
	if _activo:
		volcar()


func _al_solicitar_recuperacion(intento: Dictionary) -> void:
	_cancelar_repeticion()
	_meta = intento.duplicate()
	_meta.erase("muestras")
	_meta["fase"] = "pintando"
	_bufer = PackedFloat32Array()
	_muestras_guardadas = CodecTelemetria.cuantas(_pendiente)
	_activo = false
	_ultima_repetida = null
	var total := CodecTelemetria.cuantas(_pendiente)
	print("[recuperación] Se repiten %d muestras de %s." % [total, intento.get("alumno", "?")])
	repeticion_iniciada.emit(total)
	var presupuesto := 2.0
	var rendimiento := get_node_or_null(^"/root/Rendimiento")
	if rendimiento != null:
		presupuesto = rendimiento.presupuesto_tarea_ms
	_repeticion = TrabajoRepartido.new("recuperación", total, _repetir_muestra, presupuesto)
	_repeticion.maximo_pasos_por_frame = _configuracion().muestras_por_frame_recuperacion
	_repeticion.progreso.connect(gestor.informar_progreso_recuperacion)
	_repeticion.terminado.connect(_al_terminar_repeticion)
	_repeticion.iniciar()


func _al_descartar() -> void:
	_cancelar_repeticion()
	_pendiente = PackedFloat32Array()
	_meta = {}
	_lanzar(_trabajo_borrar(carpeta()), "guardado: borrar")


# --- Repetición ---------------------------------------------------------------

func _repetir_muestra(i: int) -> void:
	var muestra := CodecTelemetria.muestra(_pendiente, i)
	_ultima_repetida = muestra
	EventBus.telemetria_pistola_actualizada.emit(muestra)
	# Los «Dejar secar» que se dieron después de esta muestra.
	for secado: Variant in _meta.get("secados", []):
		if secado is Array and int(secado[0]) == i + 1:
			EventBus.secado_adelantado.emit(float(secado[1]))


func _al_terminar_repeticion() -> void:
	_repeticion = null
	var tiempo_final := 0.0
	if _ultima_repetida != null:
		tiempo_final = _ultima_repetida.tiempo_s
		# Muestra de cierre: gatillo suelto en el mismo sitio y en el mismo instante.
		# Así lo siguiente que haga la pistola no se une con una raya de pintura a lo
		# último que se pintó antes del cierre, y la evaluación no lo cuenta como una
		# parada del gatillo encima de la pieza (no apunta a la pieza).
		var cierre := _ultima_repetida.duplicate() as TelemetriaPistola
		cierre.gatillo_pulsado = false
		cierre.apertura_gatillo = 0.0
		cierre.caudal_ml_min = 0.0
		cierre.apunta_a_pieza = false
		CodecTelemetria.anadir(_bufer, cierre)
		EventBus.telemetria_pistola_actualizada.emit(cierre)
	_pendiente = PackedFloat32Array()
	_ultima_repetida = null
	_activo = true
	print("[recuperación] Intento recuperado; se sigue desde %.1f s." % tiempo_final)
	repeticion_terminada.emit(tiempo_final)
	gestor.recuperacion_completada()


func _cancelar_repeticion() -> void:
	if _repeticion != null:
		_repeticion.cancelar()
		_repeticion = null


# --- Interno --------------------------------------------------------------------

func _configuracion() -> ConfiguracionSesion:
	return gestor.configuracion


func _actualizar_meta() -> void:
	_meta["tiempo_pintando_s"] = snappedf(gestor.tiempo_pintando_s, 0.01)
	_meta["en_pausa"] = gestor.en_pausa()
	_meta["muestras"] = muestras_guardadas()
	_meta["actualizado_iso"] = Time.get_datetime_string_from_system()


func _lanzar(trabajo: Callable, nombre: String) -> void:
	var tarea := TareaSegundoPlano.lanzar(trabajo, nombre, CARRIL)
	_tareas.append(tarea)
	tarea.terminada.connect(_al_acabar_tarea.bind(tarea))


func _al_acabar_tarea(error: Variant, tarea: TareaSegundoPlano) -> void:
	_tareas.erase(tarea)
	if error == null or int(error) != OK:
		push_warning("GuardadoIntento: %s ha fallado (%s). La práctica sigue; solo afecta a la recuperación." % [
			tarea.nombre, error_string(int(error)) if error != null else "error"])


func _borrar_ficheros_ya() -> void:
	_trabajo_borrar(carpeta()).call()


# Trabajos para TareaSegundoPlano (estáticos: no dependen de que el nodo siga vivo).

static func _trabajo_nuevo_intento(carpeta_destino: String, meta: Dictionary) -> Callable:
	return func() -> Error:
		var error := DirAccess.make_dir_recursive_absolute(carpeta_destino)
		if error != OK and error != ERR_ALREADY_EXISTS:
			return error
		EscrituraSegura.borrar(carpeta_destino.path_join(NOMBRE_META))
		var fichero := FileAccess.open(carpeta_destino.path_join(NOMBRE_TELEMETRIA), FileAccess.WRITE)
		if fichero == null:
			return FileAccess.get_open_error()
		fichero.store_buffer(MAGIA.to_ascii_buffer())
		fichero.store_32(CodecTelemetria.VERSION)
		fichero.store_32(CodecTelemetria.FLOATS_POR_MUESTRA)
		fichero.close()
		return EscrituraSegura.escribir_json(carpeta_destino.path_join(NOMBRE_META), meta)


static func _trabajo_anadir(ruta: String, bloque: PackedFloat32Array) -> Callable:
	return func() -> Error:
		if not FileAccess.file_exists(ruta):
			return ERR_FILE_NOT_FOUND
		var fichero := FileAccess.open(ruta, FileAccess.READ_WRITE)
		if fichero == null:
			return FileAccess.get_open_error()
		fichero.seek_end()
		var bytes := bloque.to_byte_array()
		fichero.store_32(bytes.size())
		fichero.store_buffer(bytes)
		fichero.flush()
		var error := fichero.get_error()
		fichero.close()
		return error


static func _trabajo_meta(ruta: String, meta: Dictionary) -> Callable:
	return func() -> Error:
		return EscrituraSegura.escribir_json(ruta, meta)


static func _trabajo_borrar(carpeta_destino: String) -> Callable:
	return func() -> Error:
		EscrituraSegura.borrar(carpeta_destino.path_join(NOMBRE_META))
		EscrituraSegura.borrar(carpeta_destino.path_join(NOMBRE_TELEMETRIA))
		return OK
