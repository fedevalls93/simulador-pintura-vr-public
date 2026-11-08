class_name AjustesJugador
extends RefCounted
## Ajustes del jugador: volumen general, mano dominante (la que lleva la pistola) y
## estatura del alumno. Se cambian en la portada (Ajustes) y en el menú de pausa
## (Ajustes): los dos usan la misma instancia, AjustesJugador.compartidos(), y se
## guardan en un solo fichero (ConfiguracionJugador.ruta_ajustes, por defecto
## user://ajustes_jugador.cfg) cada vez que cambian. Se avisa por la señal local
## "cambiado" y por EventBus.ajustes_jugador_cambiados.
##
## Qué hace cada uno (lo aplica core/principal en la práctica):
##   volumen        -> volumen del bus "Master" (se aplica en el momento).
##   mano_dominante -> mano de la pistola; los botones de los mandos se espejan.
##   estatura_m     -> la pieza empieza a una altura proporcionada a la estatura
##                     (altura_pieza_para()); el alumno la sigue pudiendo cambiar con
##                     − / + en el menú de la pieza.

signal cambiado

const MANO_DERECHA := &"derecha"
const MANO_IZQUIERDA := &"izquierda"
const SECCION := "jugador"
## Por debajo de este volumen se silencia el bus.
const VOLUMEN_SILENCIO := 0.001

var volumen: float = 1.0
var mano_dominante: StringName = MANO_DERECHA
var estatura_m: float = 1.7
## Fichero donde se guardan. Vacío = no se guardan (tests).
var ruta: String = ""

var _config: ConfiguracionJugador = null

## La instancia que comparten la portada, la práctica y el menú de pausa.
static var _compartidos: AjustesJugador = null


func _init(config: ConfiguracionJugador = null, ruta_fichero: String = "") -> void:
	_config = config if config != null else ConfiguracionJugador.new()
	ruta = ruta_fichero
	_poner_por_defecto()


## Ajustes guardados (o los de por defecto si no hay fichero o está mal).
## ruta_fichero vacía = la de la configuración.
static func cargar(config: ConfiguracionJugador, ruta_fichero: String = "") -> AjustesJugador:
	var ajustes := AjustesJugador.new(config, ruta_fichero if not ruta_fichero.is_empty() else config.ruta_ajustes)
	var fichero := ConfigFile.new()
	if FileAccess.file_exists(ajustes.ruta) and fichero.load(ajustes.ruta) == OK:
		ajustes.volumen = clampf(float(fichero.get_value(SECCION, "volumen", ajustes.volumen)), 0.0, 1.0)
		var mano := StringName(str(fichero.get_value(SECCION, "mano_dominante", ajustes.mano_dominante)))
		if mano == MANO_DERECHA or mano == MANO_IZQUIERDA:
			ajustes.mano_dominante = mano
		ajustes.estatura_m = ajustes._limitar_estatura(float(fichero.get_value(SECCION, "estatura_m", ajustes.estatura_m)))
	return ajustes


## Los ajustes de este equipo (se cargan del fichero la primera vez).
static func compartidos() -> AjustesJugador:
	if _compartidos == null:
		_compartidos = cargar(ConfiguracionJugador.por_defecto())
	return _compartidos


## Sustituye la instancia compartida (los tests, con una sin fichero). null = volver a cargar.
static func establecer_compartidos(ajustes: AjustesJugador) -> void:
	_compartidos = ajustes


func configuracion() -> ConfiguracionJugador:
	return _config


## Altura de los ojos (m) que corresponde a la estatura.
func altura_ojos_m() -> float:
	return estatura_m * _config.proporcion_ojos_estatura


func guardar() -> Error:
	if ruta.is_empty():
		return OK
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var fichero := ConfigFile.new()
	fichero.set_value(SECCION, "volumen", snappedf(volumen, 0.01))
	fichero.set_value(SECCION, "mano_dominante", String(mano_dominante))
	fichero.set_value(SECCION, "estatura_m", snappedf(estatura_m, 0.001))
	var error := fichero.save(ruta)
	if error != OK:
		push_warning("AjustesJugador: no se pudieron guardar los ajustes en '%s' (error %d)." % [ruta, error])
	return error


# --- Cambios ---------------------------------------------------------------------

func establecer_volumen(valor: float) -> void:
	volumen = clampf(valor, 0.0, 1.0)
	aplicar_volumen()
	_avisar()


## Sube (pasos > 0) o baja el volumen en pasos de 10 %.
func ajustar_volumen(pasos: int) -> void:
	establecer_volumen(snappedf(volumen + pasos * 0.1, 0.1))


## MANO_DERECHA o MANO_IZQUIERDA. Devuelve false si la mano no es válida.
func establecer_mano(mano: StringName) -> bool:
	if mano != MANO_DERECHA and mano != MANO_IZQUIERDA:
		return false
	mano_dominante = mano
	_avisar()
	return true


func establecer_estatura(valor_m: float) -> void:
	estatura_m = _limitar_estatura(valor_m)
	_avisar()


## Sube (pasos > 0) o baja la estatura en pasos de la configuración.
func ajustar_estatura(pasos: int) -> void:
	establecer_estatura(estatura_m + pasos * _config.paso_estatura_m)


## Con las gafas puestas y de pie: estatura a partir de la altura de los ojos (m).
func medir_estatura(altura_ojos_m: float) -> void:
	if _config.proporcion_ojos_estatura > 0.0:
		establecer_estatura(altura_ojos_m / _config.proporcion_ojos_estatura)


## Vuelve a los valores de por defecto (y los guarda).
func restablecer() -> void:
	_poner_por_defecto()
	aplicar_volumen()
	_avisar()


# --- Consultas -----------------------------------------------------------------------

## Altura del centro de la pieza para este alumno, a partir de la de la ficha:
## sube o baja en proporción a lo que el alumno mida más o menos que la referencia.
func altura_pieza_para(altura_ficha_m: float) -> float:
	return altura_ficha_m + (estatura_m - _config.estatura_referencia_m) * _config.factor_altura_pieza


## Volumen del bus en decibelios para un volumen 0–1.
static func volumen_a_db(valor: float) -> float:
	return linear_to_db(maxf(valor, VOLUMEN_SILENCIO))


## Pone el volumen en el bus "Master".
func aplicar_volumen() -> void:
	AudioServer.set_bus_volume_db(0, volumen_a_db(volumen))
	AudioServer.set_bus_mute(0, volumen <= VOLUMEN_SILENCIO)


## Avisa por EventBus (al arrancar, para quien quiera los valores iniciales).
func publicar() -> void:
	var bus := _event_bus()
	if bus != null:
		bus.emit_signal(&"ajustes_jugador_cambiados", volumen, mano_dominante, estatura_m)


# --- Interno -------------------------------------------------------------------------

func _poner_por_defecto() -> void:
	volumen = clampf(_config.volumen_defecto, 0.0, 1.0)
	mano_dominante = MANO_DERECHA
	estatura_m = _config.estatura_defecto_m if _config.estatura_defecto_m > 0.0 else 1.7


func _limitar_estatura(valor_m: float) -> float:
	if _config.estatura_min_m <= 0.0 or _config.estatura_max_m < _config.estatura_min_m:
		return valor_m
	return snappedf(clampf(valor_m, _config.estatura_min_m, _config.estatura_max_m), 0.001)


func _avisar() -> void:
	guardar()
	cambiado.emit()
	publicar()


func _event_bus() -> Node:
	var arbol := Engine.get_main_loop() as SceneTree
	return arbol.root.get_node_or_null(^"EventBus") if arbol != null else null
