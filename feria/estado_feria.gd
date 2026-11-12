class_name EstadoFeria
extends RefCounted
## Lo único que el modo feria recuerda entre arranques:
##   - si el modo está activo (para que, si la app se cuelga o se reinicia, vuelva a feria);
##   - cuántos visitantes han pintado hoy y la mejor nota de hoy (0-100), sin nombres.
## Se reinicia cada día (cuenta y mejor nota). Nada más: ni informes, ni nombres, ni datos
## personales. Fichero: ConfiguracionFeria.ruta_estado (user://feria.cfg).
##
## Lógica sin nodos: se prueba en headless (tests/feria/test_estado_feria.gd).

const SECCION := "feria"
## Sin ninguna nota todavía hoy.
const SIN_NOTA := -1

## Fichero donde se guarda. Vacío = no se guarda (tests).
var ruta: String = ""
var activo: bool = false
## Fecha (AAAA-MM-DD) a la que pertenecen el contador y la mejor nota.
var dia: String = ""
var visitantes: int = 0
var mejor_nota: int = SIN_NOTA
## Devuelve la fecha de hoy (AAAA-MM-DD). Los tests la cambian para simular otro día.
var fecha_hoy: Callable = func() -> String: return Time.get_date_string_from_system()

## La instancia que comparten la portada y la escena de la práctica.
static var _compartido: EstadoFeria = null


## Estado guardado (o el de por defecto si no hay fichero o está mal).
static func cargar(ruta_fichero: String) -> EstadoFeria:
	var estado := EstadoFeria.new()
	estado.ruta = ruta_fichero
	var fichero := ConfigFile.new()
	if not ruta_fichero.is_empty() and FileAccess.file_exists(ruta_fichero) and fichero.load(ruta_fichero) == OK:
		estado.activo = bool(fichero.get_value(SECCION, "activo", false))
		estado.dia = str(fichero.get_value(SECCION, "dia", ""))
		estado.visitantes = maxi(0, int(fichero.get_value(SECCION, "visitantes", 0)))
		estado.mejor_nota = clampi(int(fichero.get_value(SECCION, "mejor_nota", SIN_NOTA)), SIN_NOTA, 100)
	return estado


## El estado de este equipo (se carga del fichero la primera vez).
static func compartido() -> EstadoFeria:
	if _compartido == null:
		var config := ConfiguracionFeria.por_defecto()
		_compartido = cargar(config.ruta_estado if config != null else "")
	return _compartido


## Sustituye la instancia compartida (los tests, con una sin fichero). null = volver a cargar.
static func establecer_compartido(estado: EstadoFeria) -> void:
	_compartido = estado


func guardar() -> Error:
	if ruta.is_empty():
		return OK
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var fichero := ConfigFile.new()
	fichero.set_value(SECCION, "activo", activo)
	fichero.set_value(SECCION, "dia", dia)
	fichero.set_value(SECCION, "visitantes", visitantes)
	fichero.set_value(SECCION, "mejor_nota", mejor_nota)
	var error := fichero.save(ruta)
	if error != OK:
		push_warning("EstadoFeria: no se pudo guardar '%s' (error %d)." % [ruta, error])
	return error


func establecer_activo(valor: bool) -> void:
	activo = valor
	refrescar_dia()
	guardar()


## Si ha cambiado el día, empieza de cero (contador y mejor nota). Devuelve true si ha reiniciado.
func refrescar_dia() -> bool:
	var hoy: String = fecha_hoy.call()
	if hoy == dia:
		return false
	dia = hoy
	visitantes = 0
	mejor_nota = SIN_NOTA
	guardar()
	return true


## Visitantes de hoy.
func visitantes_hoy() -> int:
	refrescar_dia()
	return visitantes


## Mejor nota (0-100) de hoy, o SIN_NOTA.
func mejor_nota_hoy() -> int:
	refrescar_dia()
	return mejor_nota


## Una persona más ha empezado el reto.
func registrar_visitante() -> void:
	refrescar_dia()
	visitantes += 1
	guardar()


## Anota una nota (0-100). Devuelve true si supera la mejor de hoy (la primera del día
## siempre la supera; la celebración la decide quien llama con el umbral de feria).
func registrar_nota(nota: int) -> bool:
	refrescar_dia()
	nota = clampi(nota, 0, 100)
	var supera := nota > mejor_nota
	if supera:
		mejor_nota = nota
		guardar()
	return supera
