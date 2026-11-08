class_name RegistroErrores
extends Logger
## Registro de errores del motor y de los scripts: cuenta cada error distinto y
## evita que uno que se repite en cada frame llene el registro de las gafas.
##
## Lo crea el autoload Rendimiento (que lo da de alta con OS.add_logger) y lo
## atiende una vez por frame con procesar().
##
## - Cada error distinto se identifica por su texto y por dónde sale (función,
##   fichero y línea). El motor lo escribe la primera vez, como siempre.
## - Si el mismo error sale umbral_repeticiones veces seguidas en menos de
##   ventana_repeticion_s, se escribe UNA línea "[registro] Error repetido …" y,
##   si silenciar_repetidos está activo, se deja de escribir en la consola lo que
##   manda el motor (Engine.print_error_messages = false): así logcat no se llena
##   y las líneas [rendimiento] no se pierden.
## - Mientras está en silencio, Godot no avisa a nadie de los errores (tampoco a
##   este registro). Por eso, cada intervalo_muestreo_s se vuelven a escribir
##   durante un solo frame ("muestreo"): si en ese frame solo salen errores ya
##   conocidos, vuelve el silencio; si sale uno nuevo, se queda escrito y el
##   silencio no vuelve hasta que ese también se repita. El precio: un error que
##   salga una sola vez durante el silencio no queda escrito.
## - resumen() da una línea corta para el monitor de rendimiento.
##
## Godot llama a _log_error desde cualquier hilo: todo lo que comparten los
## hilos va protegido con un Mutex y las señales se emiten desde procesar()
## (hilo principal).

## Primera vez que aparece un error con este texto y origen.
signal error_nuevo(clave: String, texto: String)
## Un error se ha repetido en frames seguidos (se emite una vez por error).
signal error_repetido(clave: String, texto: String)

## Veces seguidas que tiene que salir un error para darlo por "repetido".
var umbral_repeticiones: int = 3
## Tiempo (s) en el que tienen que caber esas repeticiones.
var ventana_repeticion_s: float = 2.0
## Si se silencian los errores del motor cuando uno se repite (en las Pico).
var silenciar_repetidos: bool = false
## Cada cuánto (s) se vuelve a escuchar un frame mientras hay silencio.
var intervalo_muestreo_s: float = 30.0

## Función que enciende o apaga lo que escribe el motor (por defecto,
## Engine.print_error_messages). Los tests ponen una propia.
var fijar_impresion_motor: Callable = _fijar_impresion_por_defecto

var _mutex := Mutex.new()
## clave -> {"texto", "origen", "veces", "veces_ventana", "inicio_ventana_ms",
##           "ultima_ms", "repetido"}
var _errores: Dictionary = {}
## Claves vistas por primera vez desde el último procesar().
var _nuevas: PackedStringArray = PackedStringArray()
## Claves vistas (nuevas o no) desde el último procesar().
var _vistas_frame: Dictionary = {}
var _silenciado: bool = false
var _en_muestreo: bool = false
var _proximo_muestreo_ms: int = 0
## Mientras sea > 0 no se silencia (lo pide quien necesita ver los errores, p. ej.
## el diagnóstico multivista).
var _bloqueos_silencio: int = 0
## Instante (ms) del último procesar().
var _ahora_ms: int = 0


# --- Lo que llama Godot (cualquier hilo) --------------------------------------

func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	registrar(function, file, line, rationale if not rationale.is_empty() else code, error_type,
		Time.get_ticks_msec())


func _log_message(_message: String, _error: bool) -> void:
	pass


# --- Interfaz -----------------------------------------------------------------

## Apunta un error. Lo llama _log_error; los tests, a mano. Seguro entre hilos.
func registrar(funcion: String, fichero: String, linea: int, texto: String,
		tipo: int = Logger.ERROR_TYPE_ERROR, ahora_ms: int = 0) -> void:
	var clave := "%s|%s:%d|%s" % [funcion, fichero.get_file(), linea, texto]
	_mutex.lock()
	var datos: Dictionary = _errores.get(clave, {})
	if datos.is_empty():
		datos = {
			"texto": texto,
			"origen": "%s (%s:%d)" % [funcion, fichero.get_file(), linea],
			"tipo": "aviso" if tipo == Logger.ERROR_TYPE_WARNING else "error",
			"veces": 0,
			"veces_ventana": 0,
			"inicio_ventana_ms": ahora_ms,
			"ultima_ms": ahora_ms,
			"repetido": false,
		}
		_errores[clave] = datos
		_nuevas.append(clave)
	datos["veces"] = int(datos["veces"]) + 1
	if ahora_ms - int(datos["inicio_ventana_ms"]) > roundi(ventana_repeticion_s * 1000.0):
		datos["inicio_ventana_ms"] = ahora_ms
		datos["veces_ventana"] = 0
	datos["veces_ventana"] = int(datos["veces_ventana"]) + 1
	datos["ultima_ms"] = ahora_ms
	_vistas_frame[clave] = true
	_mutex.unlock()


## Una vez por frame, en el hilo principal: avisa de errores nuevos y repetidos,
## y decide si se silencia o se muestrea.
func procesar(ahora_ms: int) -> void:
	_ahora_ms = ahora_ms
	_mutex.lock()
	var nuevas := _nuevas
	_nuevas = PackedStringArray()
	var vistas := _vistas_frame
	_vistas_frame = {}
	var repetidas: Array[String] = []
	# Algún error de este frame es de los que se repiten (avisados o recién avisados).
	var hay_repetido := false
	for clave: String in vistas:
		var datos: Dictionary = _errores[clave]
		if not bool(datos["repetido"]) and int(datos["veces_ventana"]) >= umbral_repeticiones:
			datos["repetido"] = true
			repetidas.append(clave)
		if bool(datos["repetido"]):
			hay_repetido = true
	var textos := {}
	for clave: String in nuevas:
		textos[clave] = _errores[clave]["texto"]
	for clave: String in repetidas:
		textos[clave] = _errores[clave]["texto"]
	_mutex.unlock()

	for clave: String in nuevas:
		error_nuevo.emit(clave, textos[clave])
	for clave: String in repetidas:
		var datos: Dictionary = detalle(clave)
		print("[registro] Error repetido en cada frame (no se vuelve a escribir; recuento en las líneas [rendimiento]): «%s» en %s." % [
			textos[clave], datos.get("origen", "?")])
		error_repetido.emit(clave, textos[clave])

	if _en_muestreo:
		# Ha terminado el frame de muestreo: ¿sigue el error, ha salido otro o ya no hay?
		_en_muestreo = false
		if not nuevas.is_empty():
			print("[registro] Ha salido un error nuevo: se vuelven a escribir los errores.")
		elif not hay_repetido:
			print("[registro] El error repetido ya no sale: se vuelven a escribir los errores.")

	if _silenciado:
		if _bloqueos_silencio > 0:
			_quitar_silencio()
		elif ahora_ms >= _proximo_muestreo_ms:
			# Un frame escuchando para ver si sigue el mismo error o hay otro.
			_en_muestreo = true
			_quitar_silencio()
	elif silenciar_repetidos and _bloqueos_silencio == 0 and hay_repetido and nuevas.is_empty():
		# Solo se calla cuando lo único que sale son errores ya avisados: uno nuevo
		# se escribe al menos el frame en que aparece.
		_silenciar()


## true mientras no se escribe lo que manda el motor.
func silenciado() -> bool:
	return _silenciado


## Pide que no haya silencio (true) o lo vuelve a permitir (false). Se puede pedir
## varias veces; hace falta el mismo número de false.
func mantener_visible(si: bool) -> void:
	_bloqueos_silencio = maxi(_bloqueos_silencio + (1 if si else -1), 0)
	if si and _silenciado:
		_quitar_silencio()


## Veces que ha salido un error cuyo texto contiene `fragmento` (solo cuenta los
## que se han podido ver: durante el silencio, Godot no avisa).
func veces_que_contienen(fragmento: String) -> int:
	var total := 0
	_mutex.lock()
	for clave: String in _errores:
		if String(_errores[clave]["texto"]).contains(fragmento):
			total += int(_errores[clave]["veces"])
	_mutex.unlock()
	return total


## Copia de los datos de un error (vacío si no existe).
func detalle(clave: String) -> Dictionary:
	_mutex.lock()
	var datos: Dictionary = _errores.get(clave, {}).duplicate()
	_mutex.unlock()
	return datos


## Número de errores distintos vistos.
func distintos() -> int:
	_mutex.lock()
	var n := _errores.size()
	_mutex.unlock()
	return n


## Una línea corta para el monitor de rendimiento.
func resumen() -> String:
	_mutex.lock()
	var total := 0
	var repetidos := 0
	for clave: String in _errores:
		total += int(_errores[clave]["veces"])
		if bool(_errores[clave]["repetido"]):
			repetidos += 1
	var n := _errores.size()
	_mutex.unlock()
	if n == 0:
		return "errores: ninguno"
	# Durante el silencio Godot no avisa: las veces son las que se han podido ver.
	var texto := "errores: %d distinto%s (vistos %d veces)" % [n, "" if n == 1 else "s", total]
	if repetidos > 0:
		texto += ", %d repetido%s en cada frame" % [repetidos, "" if repetidos == 1 else "s"]
	if _silenciado:
		texto += ", consola en silencio"
	return texto


## Vuelve a escribir los errores del motor (al cerrar o al quitar el registro).
func restaurar() -> void:
	_en_muestreo = false
	if _silenciado:
		_quitar_silencio()


# --- Interno ------------------------------------------------------------------

func _silenciar() -> void:
	if _bloqueos_silencio > 0:
		return
	_silenciado = true
	_proximo_muestreo_ms = _ahora_ms + roundi(maxf(intervalo_muestreo_s, 1.0) * 1000.0)
	fijar_impresion_motor.call(false)


func _quitar_silencio() -> void:
	_silenciado = false
	fijar_impresion_motor.call(true)


static func _fijar_impresion_por_defecto(si: bool) -> void:
	Engine.print_error_messages = si
