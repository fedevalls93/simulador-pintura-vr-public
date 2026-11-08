class_name CicloSesionXR
extends RefCounted
## Ciclo de vida de la sesión OpenXR, sin nodos (se prueba en headless simulando los
## eventos: tests/xr/test_ciclo_sesion_xr.gd).
##
## Estados de OpenXR (XrSessionState), en el orden normal:
##   IDLE → READY → SYNCHRONIZED → VISIBLE → FOCUSED      (ponerse las gafas)
##   FOCUSED → VISIBLE → SYNCHRONIZED → STOPPING → IDLE   (quitárselas, en la Pico)
##   … → LOSS_PENDING / EXITING                           (el runtime se cierra)
## Solo en FOCUSED la aplicación recibe los mandos y el alumno ve el simulador.
##
## Qué recibe:
##   - recibir_estado(): de las señales de OpenXRInterface (session_begun = READY,
##     session_synchronized, session_visible, session_focussed, session_stopping,
##     session_loss_pending, instance_exiting).
##   - sondear(): el estado real que da OpenXRInterface.get_session_state() en cada
##     frame. Corrige las señales que no llegan (p. ej. STOPPING → IDLE no tiene señal,
##     y en Android pueden llegar de golpe al volver a primer plano).
##   - aplicacion_en_segundo_plano(): pausa y reanudación de la actividad de Android.
##   - presencia_usuario(): sensor de proximidad de las gafas (si el runtime lo da).
##
## Qué decide: en_uso (el alumno lleva las gafas y el simulador tiene el foco) y si la
## sesión está corriendo. Funciona con los eventos en cualquier orden: llegar a FOCUSED
## demuestra que la aplicación está en primer plano y que hay alguien con las gafas,
## así que deshace una pausa de Android o una ausencia que se quedaran sin su aviso
## de vuelta.
##
## Registro: una línea "[sesion_xr] ANTERIOR -> NUEVO (origen)" por cada cambio de
## estado de la sesión (y de primer/segundo plano y presencia), para logcat.

## Cambia el estado de la sesión. origen: qué lo ha dicho ("señal session_visible",
## "sondeo"…).
signal estado_cambiado(anterior: int, nuevo: int, origen: String)
## Cambia en_uso.
signal en_uso_cambiado(en_uso: bool)

const UNKNOWN := 0
const IDLE := 1
const READY := 2
const SYNCHRONIZED := 3
const VISIBLE := 4
const FOCUSED := 5
const STOPPING := 6
const LOSS_PENDING := 7
const EXITING := 8

const NOMBRES := ["UNKNOWN", "IDLE", "READY", "SYNCHRONIZED", "VISIBLE", "FOCUSED",
		"STOPPING", "LOSS_PENDING", "EXITING"]
## Señales de OpenXRInterface y el estado al que corresponden.
const SENALES := {
	&"session_begun": READY,
	&"session_synchronized": SYNCHRONIZED,
	&"session_visible": VISIBLE,
	&"session_focussed": FOCUSED,
	&"session_stopping": STOPPING,
	&"session_loss_pending": LOSS_PENDING,
	&"instance_exiting": EXITING,
}
## Líneas de registro que se guardan (para los tests y el diagnóstico).
const MAXIMO_LINEAS := 200
const PREFIJO := "[sesion_xr]"

var estado: int = UNKNOWN
var aplicacion_en_primer_plano: bool = true
var usuario_presente: bool = true
var en_uso: bool = false
## Últimas líneas escritas en el registro (las más recientes al final).
var lineas := PackedStringArray()
## Dónde se escribe cada línea (por defecto, print: en Android sale en logcat).
## Los tests ponen una función vacía para no ensuciar la salida.
var escribir: Callable = func(linea: String) -> void: print(linea)


## Estado inicial (al arrancar con gafas, el que diga el runtime).
func _init(estado_inicial: int = UNKNOWN) -> void:
	estado = estado_inicial if estado_inicial >= UNKNOWN and estado_inicial <= EXITING else UNKNOWN
	en_uso = _calcular_en_uso()


static func nombre(e: int) -> String:
	return NOMBRES[e] if e >= 0 and e < NOMBRES.size() else "DESCONOCIDO(%d)" % e


## La sesión está en marcha (se le mandan imágenes a las gafas).
func sesion_corriendo() -> bool:
	return estado == READY or estado == SYNCHRONIZED or estado == VISIBLE or estado == FOCUSED


## La sesión se ha parado o se está cerrando: no se dibuja nada en las gafas hasta
## que vuelva a READY.
func sesion_parada() -> bool:
	return estado == IDLE or estado == STOPPING or estado == LOSS_PENDING or estado == EXITING


## El runtime cierra la sesión o la instancia (cable desenchufado, servicio de VR cerrado).
func sesion_perdida() -> bool:
	return estado == LOSS_PENDING or estado == EXITING


## Nuevo estado de la sesión (de una señal o del sondeo). Devuelve true si ha cambiado.
func recibir_estado(nuevo: int, origen: String) -> bool:
	if nuevo < UNKNOWN or nuevo > EXITING:
		anotar("estado desconocido %d (%s): se ignora" % [nuevo, origen])
		return false
	if nuevo == estado:
		return false
	var anterior := estado
	estado = nuevo
	anotar("%s -> %s (%s)" % [nombre(anterior), nombre(nuevo), origen])
	if nuevo == FOCUSED:
		# Con foco, la aplicación está delante y hay alguien mirando: si faltaba el aviso
		# de vuelta de Android o del sensor de presencia, se da por recibido.
		if not aplicacion_en_primer_plano:
			aplicacion_en_primer_plano = true
			anotar("aplicación: segundo plano -> primer plano (deducido del foco: faltaba el aviso de Android)")
		if not usuario_presente:
			usuario_presente = true
			anotar("presencia: ausente -> presente (deducido del foco)")
	estado_cambiado.emit(anterior, nuevo, origen)
	_actualizar_en_uso()
	return true


## Señal de OpenXRInterface por su nombre (ver SENALES).
func recibir_senal(senal: StringName) -> bool:
	if not SENALES.has(senal):
		return false
	return recibir_estado(int(SENALES[senal]), "señal " + String(senal))


## Estado real del runtime, leído en cada frame. Devuelve true si corrige el estado.
func sondear(estado_runtime: int) -> bool:
	return recibir_estado(estado_runtime, "sondeo")


## Android manda el simulador a segundo plano (true) o lo trae delante (false).
func aplicacion_en_segundo_plano(en_segundo_plano: bool) -> void:
	var delante := not en_segundo_plano
	if delante == aplicacion_en_primer_plano:
		return
	aplicacion_en_primer_plano = delante
	anotar("aplicación: %s -> %s" % ["segundo plano" if delante else "primer plano",
			"primer plano" if delante else "segundo plano"])
	_actualizar_en_uso()


## El sensor de las gafas dice si alguien las lleva puestas.
func presencia_usuario(presente: bool) -> void:
	if presente == usuario_presente:
		return
	usuario_presente = presente
	anotar("presencia: %s -> %s" % ["ausente" if presente else "presente", "presente" if presente else "ausente"])
	_actualizar_en_uso()


## Escribe una línea con el prefijo [sesion_xr] y la guarda en `lineas`.
func anotar(texto: String) -> void:
	var linea := "%s %s" % [PREFIJO, texto]
	lineas.append(linea)
	if lineas.size() > MAXIMO_LINEAS:
		lineas = lineas.slice(lineas.size() - MAXIMO_LINEAS)
	if escribir.is_valid():
		escribir.call(linea)


func _calcular_en_uso() -> bool:
	return estado == FOCUSED and aplicacion_en_primer_plano and usuario_presente


func _actualizar_en_uso() -> void:
	var ahora := _calcular_en_uso()
	if ahora == en_uso:
		return
	en_uso = ahora
	anotar("gafas %s" % ("EN USO" if ahora else "SIN USAR (pausa)"))
	en_uso_cambiado.emit(en_uso)
