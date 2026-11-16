class_name RegistroSesion
extends Node
## Nodo que escucha EventBus durante una práctica, guarda lo necesario para
## evaluarla (fichas, telemetría y pintura emitida) y la evalúa sola cuando paint/
## publica el mapa de espesor (EventBus.mapa_espesor_listo).
##
## Uso: se pone un RegistroSesion en la escena principal y no hay que hacer nada
## más. Al evaluar calcula el resultado, guarda el informe (si exportar_informe),
## anota sus rutas en resultado.rutas_informe y lo publica con
## EventBus.evaluacion_lista.
##
## Cuando llega el mapa de paint/, la evaluación y el guardado del informe se hacen
## en otro hilo (TareaSegundoPlano): cuestan 150–200 ms en un PC y más en las Pico,
## y en el hilo principal serían un tirón en las gafas. evaluar(mapa) sigue
## evaluando en el hilo principal (tests, herramientas).
##
## El nombre del alumno sale del autoload GestorSesion (core/); si no está (tests),
## del campo `alumno`.

## Guardar JSON + CSV + PNG y el histórico al evaluar.
@export var exportar_informe: bool = true
## Evaluar en otro hilo al llegar el mapa (false solo para depurar).
@export var evaluar_en_segundo_plano: bool = true

## Carril de las evaluaciones: una detrás de otra (el informe de un alumno no se
## escribe a la vez que otro).
const CARRIL_EVALUACION := "evaluacion"

## Alumno de la práctica si no hay GestorSesion (vacío = el de GestorSesion).
var alumno: String = ""
## Modo de la práctica si no hay GestorSesion (vacío = el de GestorSesion).
var modo: String = ""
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
## Boquilla montada en la pistola (mm; EventBus.boquilla_cambiada). 0 = la de la ficha.
var _boquilla_mm: float = 0.0
## La rutina del intento que está a punto de empezar (EventBus.rutina_aplicada llega antes que sesion_iniciada) y el tiempo de la
## última muestra, para contar cuánto se pintó sin pintura en el depósito.
var _rutina_pendiente: EstadoRutina = null
var _tiempo_anterior_s: float = -1.0


func _ready() -> void:
	_bus = get_node_or_null(^"/root/EventBus")
	if _bus == null:
		push_error("RegistroSesion: no está el autoload EventBus.")
		return
	_bus.connect(&"sesion_iniciada", _on_sesion_iniciada)
	_bus.connect(&"sesion_terminada", _on_sesion_terminada)
	_bus.connect(&"telemetria_pistola_actualizada", _on_telemetria)
	_bus.connect(&"pintura_aplicada", _on_pintura_aplicada)
	_bus.connect(&"mapa_espesor_listo", _on_mapa_espesor_listo)
	if _bus.has_signal(&"boquilla_cambiada"):
		_bus.connect(&"boquilla_cambiada", _on_boquilla_cambiada)
	if _bus.has_signal(&"rutina_aplicada"):
		_bus.connect(&"rutina_aplicada", _on_rutina_aplicada)
		_bus.connect(&"deposito_rellenado", _on_deposito_rellenado)
	if _bus.has_signal(&"sistema_terminado"):
		_bus.connect(&"sistema_terminado", _on_sistema_terminado)


## Datos acumulados de la sesión actual o de la última (null si no hubo ninguna).
func datos_sesion() -> DatosSesionEvaluacion:
	return _datos


func esta_grabando() -> bool:
	return _grabando


## Evalúa la sesión con su mapa de espesor. Devuelve null si no hay sesión, si
## se canceló o si faltan datos.
func evaluar(mapa: MapaEspesor) -> ResultadoEvaluacionCompleto:
	if _datos == null:
		push_warning("RegistroSesion: no hay ninguna sesión que evaluar.")
		return null
	if _motivo_fin == &"cancelada":
		return null
	_datos.alumno = _nombre_alumno()
	_datos.intento = intento
	if _datos.modo.is_empty():
		_datos.modo = _modo_practica()
	var resultado := Evaluador.evaluar(_datos.con_muestras(), mapa)
	if resultado == null:
		return null
	if exportar_informe:
		ultimo_informe = ExportadorInforme.exportar(resultado, _datos.criterios.carpeta_informes)
		if int(ultimo_informe.get("error", OK)) == OK:
			resultado.rutas_informe = ultimo_informe.duplicate()
	if _bus != null:
		_bus.emit_signal(&"evaluacion_lista", resultado)
	return resultado


## Evalúa la sesión en otro hilo (también guarda allí el informe) y, al acabar,
## publica EventBus.evaluacion_lista desde el hilo principal. Devuelve la tarea
## (null si no hay sesión que evaluar o se canceló).
func evaluar_en_hilo(mapa: MapaEspesor) -> TareaSegundoPlano:
	if _datos == null:
		push_warning("RegistroSesion: no hay ninguna sesión que evaluar.")
		return null
	if _motivo_fin == &"cancelada":
		return null
	_datos.alumno = _nombre_alumno()
	_datos.intento = intento
	if _datos.modo.is_empty():
		_datos.modo = _modo_practica()
	var carpeta := ""
	if exportar_informe:
		carpeta = _datos.criterios.carpeta_informes if _datos.criterios != null else "user://informes"
	# El hilo se queda con estos datos: aquí ya no cambian (la grabación terminó y
	# una sesión nueva crea otros). Las muestras se reconstruyen allí (con_muestras()).
	var tarea := TareaSegundoPlano.lanzar(_trabajo_evaluar(_datos, mapa, exportar_informe, carpeta),
			"evaluación", CARRIL_EVALUACION)
	tarea.terminada.connect(_al_terminar_evaluacion.bind(tarea))
	return tarea


## Trabajo del hilo: evaluar y guardar el informe. Estático para no depender de
## que el nodo siga vivo.
static func _trabajo_evaluar(datos: DatosSesionEvaluacion, mapa: MapaEspesor, exportar: bool,
		carpeta: String) -> Callable:
	return func() -> Dictionary:
		var resultado := Evaluador.evaluar(datos.con_muestras(), mapa)
		var informe := {}
		if resultado != null and exportar:
			informe = ExportadorInforme.exportar(resultado, carpeta)
			if int(informe.get("error", OK)) == OK:
				resultado.rutas_informe = informe.duplicate()
		return {"resultado": resultado, "informe": informe}


func _al_terminar_evaluacion(salida: Variant, tarea: TareaSegundoPlano) -> void:
	var rendimiento := get_node_or_null(^"/root/Rendimiento")
	if rendimiento != null:
		rendimiento.anotar_ms("evaluación (hilo)", tarea.duracion_ms, false)
	if not salida is Dictionary:
		push_error("RegistroSesion: la evaluación ha fallado; se mostrarán resultados sin nota.")
		return
	ultimo_informe = salida["informe"]
	var resultado: ResultadoEvaluacionCompleto = salida["resultado"]
	if resultado != null and _bus != null:
		_bus.emit_signal(&"evaluacion_lista", resultado)


## Sistema de pintado terminado (GestorSesion): evalúa el conjunto con los resultados de cada
## capa (EvaluadorSistema) y guarda su informe, en otro hilo si evaluar_en_segundo_plano, y
## publica EventBus.evaluacion_sistema_lista. Devuelve el resultado si se evaluó aquí mismo.
func evaluar_sistema(practica: PracticaSistema, contexto: Dictionary) -> ResultadoSistema:
	var salida: Dictionary = _trabajo_sistema(practica, contexto, exportar_informe).call()
	var resultado: ResultadoSistema = salida["resultado"]
	if _bus != null:
		_bus.emit_signal(&"evaluacion_sistema_lista", resultado)
	return resultado


func _on_sistema_terminado(_id_sistema: String, practica: PracticaSistema, contexto: Dictionary) -> void:
	if not evaluar_en_segundo_plano:
		evaluar_sistema(practica, contexto)
		return
	# La práctica ya no cambia (el sistema está cerrado): el hilo se queda con ella.
	var tarea := TareaSegundoPlano.lanzar(_trabajo_sistema(practica, contexto, exportar_informe),
			"evaluación del sistema", CARRIL_EVALUACION)
	tarea.terminada.connect(func(salida: Variant) -> void:
		var resultado: ResultadoSistema = salida["resultado"] if salida is Dictionary else null
		if resultado == null:
			push_error("RegistroSesion: la evaluación del sistema ha fallado; se mostrarán resultados sin nota.")
		if _bus != null and resultado != null:
			_bus.emit_signal(&"evaluacion_sistema_lista", resultado))


static func _trabajo_sistema(practica: PracticaSistema, contexto: Dictionary, exportar: bool) -> Callable:
	return func() -> Dictionary:
		var resultado := EvaluadorSistema.evaluar(practica, contexto)
		var informe := {}
		if resultado != null and exportar:
			var cs: CriteriosSistema = contexto.get("criterios_sistema")
			informe = ExportadorInformeSistema.exportar(resultado, cs.carpeta_informes if cs != null else "user://informes")
			if int(informe.get("error", OK)) == OK:
				resultado.rutas_informe = informe.duplicate()
				if resultado.resultado_conjunto != null:
					resultado.resultado_conjunto.rutas_informe = informe.duplicate()
		return {"resultado": resultado, "informe": informe}


## Criterios de la práctica: los de la pieza con las tolerancias del nivel de
## dificultad elegido (GestorSesion.criterios_practica). Sin GestorSesion, los de la pieza.
func _criterios_practica(ficha_pieza: FichaPieza) -> CriteriosEvaluacion:
	if ficha_pieza == null:
		return null
	var gestor := get_node_or_null(^"/root/GestorSesion")
	if gestor != null and gestor.has_method(&"criterios_practica"):
		return gestor.call(&"criterios_practica", ficha_pieza)
	return Fichas.criterios(ficha_pieza.criterios_evaluacion_id)


func _on_boquilla_cambiada(diametro_mm: float) -> void:
	_boquilla_mm = diametro_mm
	if _grabando and _datos != null:
		_datos.boquilla_mm = diametro_mm


func _nombre_alumno() -> String:
	if not alumno.is_empty():
		return alumno
	var gestor := get_node_or_null(^"/root/GestorSesion")
	if gestor != null:
		return str(gestor.get(&"alumno"))
	return ""


## Modo de la práctica: el de este nodo o, si está vacío, el de GestorSesion.
func _modo_practica() -> String:
	if not modo.is_empty():
		return modo
	var gestor := get_node_or_null(^"/root/GestorSesion")
	if gestor != null:
		return str(gestor.get(&"modo"))
	return ""


## La rutina de preparación del intento que va a empezar: se guarda una copia (el intento siguiente no cambia la que se evalúa).
func _on_rutina_aplicada(estado: EstadoRutina) -> void:
	_rutina_pendiente = estado.duplicate(true) as EstadoRutina if estado != null else null


## Se ha rellenado el depósito pintando: queda anotado en la rutina del intento (para el informe).
func _on_deposito_rellenado(volumen_ml: float, viscosidad_s: float) -> void:
	if _grabando and _datos != null and _datos.rutina != null:
		_datos.rutina.rellenos.append({"ml": volumen_ml, "viscosidad_s": viscosidad_s})


func _on_sesion_iniciada(id_sesion: String, ficha_pieza: FichaPieza, ficha_producto: FichaProducto,
		ficha_pistola: FichaPistola) -> void:
	_datos = DatosSesionEvaluacion.new()
	_datos.id_sesion = id_sesion
	_datos.pieza = ficha_pieza
	_datos.producto = ficha_producto
	_datos.pistola = ficha_pistola
	_datos.grabacion = GrabacionTelemetria.new()
	# Una copia, sin velocidad correcta: los criterios de la práctica en curso (GestorSesion) cambian
	# si el alumno toca el equipo o empieza otra práctica mientras se evalúa en otro hilo, y la velocidad
	# correcta de la nota se calcula al evaluar (Evaluador.con_velocidad_correcta) con el equipo con que
	# se pintó.
	var criterios := _criterios_practica(ficha_pieza)
	if criterios != null:
		criterios = criterios.duplicate(true) as CriteriosEvaluacion
		criterios.velocidad_correcta_m_s = 0.0
	_datos.criterios = criterios
	_datos.dificultad_id = _datos.criterios.dificultad_id if _datos.criterios != null else ""
	_datos.dificultad_nombre = _datos.criterios.dificultad_nombre if _datos.criterios != null else ""
	_datos.boquilla_mm = _boquilla_mm
	_datos.parametros_ahorro = ParametrosAhorro.por_defecto()
	_datos.ajustes_pintura = AjustesPintura.por_defecto()
	_datos.ajustes_pistola = AjustesPistola.por_defecto()
	_datos.rutina = _rutina_pendiente
	_rutina_pendiente = null
	_tiempo_anterior_s = -1.0
	# El modo se fija al empezar: es el de esta práctica aunque luego cambie en el menú.
	_datos.modo = _modo_practica()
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
		# Por columnas, sin copiar el objeto: coste constante por muestra.
		_datos.grabacion.anadir(telemetria)
		if telemetria.sin_pintura and _datos.rutina != null and _tiempo_anterior_s >= 0.0:
			# Gatillo apretado con el depósito vacío: solo sale aire.
			_datos.rutina.segundos_sin_pintura += maxf(telemetria.tiempo_s - _tiempo_anterior_s, 0.0)
		_tiempo_anterior_s = telemetria.tiempo_s


func _on_pintura_aplicada(_telemetria: TelemetriaPistola, volumen_emitido_ml: float, volumen_depositado_ml: float) -> void:
	if not _grabando:
		return
	_datos.volumen_emitido_ml = maxf(_datos.volumen_emitido_ml, 0.0) + volumen_emitido_ml
	_datos.volumen_depositado_ml = maxf(_datos.volumen_depositado_ml, 0.0) + volumen_depositado_ml


func _on_mapa_espesor_listo(id_sesion: String, mapa: MapaEspesor) -> void:
	if _datos == null or id_sesion != _datos.id_sesion or _grabando:
		return
	if evaluar_en_segundo_plano:
		evaluar_en_hilo(mapa)
	else:
		evaluar(mapa)
