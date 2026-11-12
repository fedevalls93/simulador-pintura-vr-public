class_name ComprobadorPasoTutorial
extends RefCounted
## Comprueba en directo si el alumno alcanza el umbral de un paso del tutorial.
##
## Es lógica pura (sin nodos): se alimenta con la telemetría de la pistola y con
## las pasadas que va detectando AnalizadorPasadasTutorial. Cada tipo de paso
## tiene su subclase; crear() elige la que toca.
##
## Lo que lee la interfaz:
##   progreso() 0–1, superado(), texto_progreso(), aviso y tono_aviso (respuesta a lo
##   último que ha hecho el alumno), lineas_resultado() (para la pantalla final) y
##   resumen() (lo que se guarda en el progreso del alumno).

## Tono del aviso: cómo colorearlo.
const TONO_NEUTRO := &"neutro"
const TONO_BIEN := &"bien"
const TONO_MAL := &"mal"

var paso: PasoTutorial = null
var criterios: CriteriosEvaluacion = null
var pistola: FichaPistola = null
var pieza: FichaPieza = null
## Respuesta a lo último que ha hecho el alumno (vacío al empezar).
var aviso: String = ""
var tono_aviso: StringName = TONO_NEUTRO
## Pasadas terminadas en este intento.
var pasadas_hechas: int = 0

var _superado: bool = false


## Comprobador para un paso (null si el tipo de paso no se conoce).
static func crear(paso_tutorial: PasoTutorial, criterios_evaluacion: CriteriosEvaluacion,
		ficha_pistola: FichaPistola, ficha_pieza: FichaPieza) -> ComprobadorPasoTutorial:
	if paso_tutorial == null:
		return null
	var comprobador: ComprobadorPasoTutorial = null
	match paso_tutorial.tipo():
		&"distancia":
			comprobador = ComprobadorTutorialDistancia.new()
		&"pasada":
			comprobador = ComprobadorTutorialPasada.new()
		&"solape":
			comprobador = ComprobadorTutorialSolape.new()
		&"pieza":
			comprobador = ComprobadorTutorialPieza.new()
		&"bordes":
			comprobador = ComprobadorTutorialBordes.new()
		_:
			return null
	comprobador.paso = paso_tutorial
	comprobador.criterios = criterios_evaluacion
	comprobador.pistola = ficha_pistola
	comprobador.pieza = ficha_pieza
	comprobador._preparar()
	return comprobador


## true cuando se ha alcanzado el umbral (ya no se pierde en este intento).
func superado() -> bool:
	return _superado


## Avance hacia el umbral (0–1).
func progreso() -> float:
	return 1.0 if _superado else 0.0


## true si el paso se supera solo en directo; false si hay que pulsar TERMINAR y
## esperar a la evaluación (paso de la pieza entera).
func se_supera_en_directo() -> bool:
	return true


## Muestra de telemetría de la pistola (cada frame de física).
func registrar_telemetria(_muestra: TelemetriaPistola) -> void:
	pass


## Pasada terminada (de AnalizadorPasadasTutorial).
func registrar_pasada(_pasada: Dictionary) -> void:
	pasadas_hechas += 1


## Resultado de la evaluación al terminar el intento (null si no llegó).
func registrar_resultado(_resultado: ResultadoEvaluacion) -> void:
	pass


## Avance en palabras, p. ej. "1 de 2 pasadas buenas".
func texto_progreso() -> String:
	return ""


## Líneas para la pantalla final del paso.
func lineas_resultado() -> PackedStringArray:
	return PackedStringArray()


## Lo que se guarda del intento en el progreso del alumno (JSON).
func resumen() -> Dictionary:
	return {"superado": _superado, "pasadas": pasadas_hechas}


func _preparar() -> void:
	pass


func _marcar_superado() -> void:
	_superado = true


func _avisar(texto: String, tono: StringName) -> void:
	aviso = texto
	tono_aviso = tono


# --- Textos con números en formato español -------------------------------------

static func _cm(metros: float) -> String:
	return FormatoUI.centimetros(metros, 0)


static func _rango_cm(minimo_m: float, maximo_m: float) -> String:
	return FormatoUI.rango(minimo_m * 100.0, maximo_m * 100.0, 0, "cm")


static func _rango_velocidad(minimo: float, maximo: float) -> String:
	return FormatoUI.rango_velocidad(minimo, maximo)


static func _segundos(valor: float) -> String:
	return "%s s" % FormatoUI.decimal(valor, 1)
