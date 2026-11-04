class_name RegistroSesion
extends Node
## Nodo que escucha EventBus durante una práctica y guarda todo lo necesario
## para evaluarla: fichas, telemetría y pintura emitida.
##
## Uso previsto (lo hará core/ cuando exista GestorSesion):
##   1. Añadir un RegistroSesion a la escena principal.
##   2. registro.alumno = "Nombre Apellido" (antes de empezar la práctica).
##   3. Al terminar la sesión, pedir a paint/ su mapa, copiarlo en un
##      MapaEspesorEvaluacion y llamar a registro.evaluar(mapa).
## evaluar() calcula el resultado, guarda el informe (si exportar_informe) y lo
## publica con EventBus.evaluacion_lista.

## Guardar JSON + CSV + PNG y el histórico al evaluar.
@export var exportar_informe: bool = true

## Alumno de la práctica actual (lo pone la UI antes de empezar).
var alumno: String = ""
## Intento: 0 = el siguiente del histórico del alumno.
var intento: int = 0
## Rutas del último informe guardado (ver ExportadorInforme.exportar).
var ultimo_informe: Dictionary = {}

## Bus de eventos (autoload EventBus). Se busca por su ruta para que este
## script compile también cuando se carga sin autoloads (p. ej. con -s).
var _bus: Node = null
var _datos: DatosSesionEvaluacion = null
var _grabando: bool = false
var _motivo_fin: StringName = &""


func _ready() -> void:
	_bus = get_node_or_null(^"/root/EventBus")
	if _bus == null:
		push_error("RegistroSesion: no está el autoload EventBus.")
		return
	_bus.connect(&"sesion_iniciada", _on_sesion_iniciada)
	_bus.connect(&"sesion_terminada", _on_sesion_terminada)
	_bus.connect(&"telemetria_pistola_actualizada", _on_telemetria)
	_bus.connect(&"pintura_aplicada", _on_pintura_aplicada)


## Datos acumulados de la sesión actual o de la última (null si no hubo ninguna).
func datos_sesion() -> DatosSesionEvaluacion:
	return _datos


func esta_grabando() -> bool:
	return _grabando


## Evalúa la sesión con su mapa de espesor. Devuelve null si no hay sesión, si
## se canceló o si faltan datos.
func evaluar(mapa: MapaEspesorEvaluacion, config: ConfiguracionEvaluacion = null) -> ResultadoEvaluacionCompleto:
	if _datos == null:
		push_warning("RegistroSesion: no hay ninguna sesión que evaluar.")
		return null
	if _motivo_fin == &"cancelada":
		return null
	if config == null:
		config = ConfiguracionEvaluacion.cargar_por_defecto()
	_datos.alumno = alumno
	_datos.intento = intento
	var resultado := Evaluador.evaluar(_datos, mapa, config)
	if resultado == null:
		return null
	if exportar_informe:
		ultimo_informe = ExportadorInforme.exportar(resultado, config.carpeta_informes)
	if _bus != null:
		_bus.emit_signal(&"evaluacion_lista", resultado)
	return resultado


func _on_sesion_iniciada(id_sesion: String, ficha_pieza: FichaPieza, ficha_producto: FichaProducto,
		ficha_pistola: FichaPistola) -> void:
	_datos = DatosSesionEvaluacion.new()
	_datos.id_sesion = id_sesion
	_datos.pieza = ficha_pieza
	_datos.producto = ficha_producto
	_datos.pistola = ficha_pistola
	_datos.criterios = Fichas.criterios(ficha_pieza.criterios_evaluacion_id) if ficha_pieza != null else null
	_grabando = true
	_motivo_fin = &""


func _on_sesion_terminada(id_sesion: String, motivo: StringName) -> void:
	if _datos == null or id_sesion != _datos.id_sesion:
		return
	_grabando = false
	_motivo_fin = motivo
	_datos.fecha_iso = Time.get_datetime_string_from_system()


func _on_telemetria(telemetria: TelemetriaPistola) -> void:
	if _grabando and telemetria != null:
		# Copia: gun/ puede reutilizar el mismo objeto en cada frame.
		_datos.muestras.append(telemetria.duplicate() as TelemetriaPistola)


func _on_pintura_aplicada(_telemetria: TelemetriaPistola, volumen_emitido_ml: float, volumen_depositado_ml: float) -> void:
	if not _grabando:
		return
	_datos.volumen_emitido_ml = maxf(_datos.volumen_emitido_ml, 0.0) + volumen_emitido_ml
	_datos.volumen_depositado_ml = maxf(_datos.volumen_depositado_ml, 0.0) + volumen_depositado_ml
