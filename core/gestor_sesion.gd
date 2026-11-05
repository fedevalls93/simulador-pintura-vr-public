extends Node
## Gestor de sesión (autoload "GestorSesion"): el flujo de una práctica.
##
##   MENÚ ──iniciar_sesion()──> CUENTA ATRÁS ──> PINTANDO ──terminar_sesion()──>
##   EVALUANDO ──(EventBus.evaluacion_lista)──> RESULTADOS ──repetir()──> CUENTA ATRÁS
##                                                         └─volver_al_menu()──> MENÚ
##
## Antes de iniciar: establecer_alumno(), pieza (la elige ui/ emitiendo
## EventBus.pieza_seleccionada), seleccionar_producto() y establecer_modo().
##
## En EventBus emite sesion_iniciada (al acabar la cuenta atrás) y
## sesion_terminada; escucha pieza_seleccionada y evaluacion_lista.
## Sus señales propias (abajo) son para ui/ y pieces/.
## Guarda el historial de intentos en un JSON (ruta en data/sesion/).

## Cambio de fase: ESTADO_MENU, ESTADO_CUENTA_ATRAS, ESTADO_PINTANDO,
## ESTADO_EVALUANDO o ESTADO_RESULTADOS.
signal estado_cambiado(estado: StringName)
## Cada segundo de la cuenta atrás (3, 2, 1…).
signal cuenta_atras_actualizada(segundos_restantes: int)
## Ha cambiado el alumno, la pieza, el producto o el modo.
signal configuracion_cambiada
## Nueva altura del centro de la pieza sobre el suelo (m).
signal altura_soporte_cambiada(altura_m: float)
## Qué se ve sobre la pieza en resultados: VISTA_ACABADO o VISTA_ESPESOR.
signal vista_pieza_cambiada(vista: StringName)
## Ha llegado el resultado (null si evaluation/ no respondió a tiempo).
signal resultado_recibido(resultado: ResultadoEvaluacion)
## Se ha añadido un intento al historial.
signal historial_actualizado

const ESTADO_MENU := &"menu"
const ESTADO_CUENTA_ATRAS := &"cuenta_atras"
const ESTADO_PINTANDO := &"pintando"
const ESTADO_EVALUANDO := &"evaluando"
const ESTADO_RESULTADOS := &"resultados"

## Aprendizaje: con ayudas visuales. Examen: sin ayudas.
const MODO_APRENDIZAJE := &"aprendizaje"
const MODO_EXAMEN := &"examen"
## Tutorial para principiantes (tutorial/): con ayudas; cada intento es un paso del tutorial.
const MODO_TUTORIAL := &"tutorial"

const VISTA_ACABADO := &"acabado"
const VISTA_ESPESOR := &"espesor"

const MOTIVO_COMPLETADA := &"completada"
const MOTIVO_CANCELADA := &"cancelada"

const RUTA_CONFIGURACION := "res://data/sesion/por_defecto.tres"
const LONGITUD_MAXIMA_NOMBRE := 40

var configuracion: ConfiguracionSesion = null
var estado: StringName = ESTADO_MENU
var alumno: String = ""
var pieza: FichaPieza = null
var producto: FichaProducto = null
var pistola: FichaPistola = null
var modo: StringName = MODO_APRENDIZAJE
## Altura del centro de la pieza sobre el suelo (m).
var altura_soporte_m: float = 0.0
var vista_pieza: StringName = VISTA_ACABADO
## En resultados, si la vista de la pieza se alterna sola (se apaga al elegirla a mano).
var alternar_vista_automatico: bool = true
var id_sesion: String = ""
## Segundos pintando en el intento actual.
var tiempo_pintando_s: float = 0.0
var ultimo_resultado: ResultadoEvaluacion = null
## Intentos guardados, del más antiguo al más reciente (ver _resumen_intento()).
var historial: Array[Dictionary] = []

var _restante_s: float = 0.0
var _ultimo_segundo_anunciado: int = -1
var _espera_evaluacion_s: float = 0.0
var _tiempo_vista_s: float = 0.0
var _inicializado: bool = false


func _ready() -> void:
	if not _inicializado:
		inicializar(load(RUTA_CONFIGURACION) as ConfiguracionSesion)


## Carga la configuración, la pistola y el historial, y se conecta al EventBus.
## Los tests la llaman con una configuración propia sin añadir el nodo al árbol.
func inicializar(config: ConfiguracionSesion) -> void:
	_inicializado = true
	configuracion = config
	if configuracion == null:
		push_error("GestorSesion: no se pudo cargar la configuración '%s'." % RUTA_CONFIGURACION)
		configuracion = ConfiguracionSesion.new()
	for error in configuracion.validar():
		push_error("GestorSesion: configuración incorrecta: %s" % error)
	pistola = Fichas.pistola(configuracion.pistola_id) if not configuracion.pistola_id.is_empty() else null
	altura_soporte_m = configuracion.altura_soporte_defecto_m
	_cargar_historial()
	if not EventBus.pieza_seleccionada.is_connected(_al_seleccionar_pieza):
		EventBus.pieza_seleccionada.connect(_al_seleccionar_pieza)
	if not EventBus.evaluacion_lista.is_connected(_al_recibir_evaluacion):
		EventBus.evaluacion_lista.connect(_al_recibir_evaluacion)


func _process(delta: float) -> void:
	avanzar(delta)


# --- Preparación ---------------------------------------------------------------

## Ayudas visuales en aprendizaje y tutorial; nunca en examen.
func ayudas_visuales_activas() -> bool:
	return modo != MODO_EXAMEN


## Nombre del alumno (sin espacios sobrantes). Devuelve false si está vacío.
func establecer_alumno(nombre: String) -> bool:
	var limpio := nombre.strip_edges().left(LONGITUD_MAXIMA_NOMBRE)
	if limpio.is_empty():
		return false
	alumno = limpio
	configuracion_cambiada.emit()
	return true


## Producto para la pieza elegida (debe estar en sus productos permitidos).
func seleccionar_producto(producto_id: String) -> bool:
	if pieza != null and not pieza.admite_producto(producto_id):
		return false
	var ficha := Fichas.producto(producto_id)
	if ficha == null:
		return false
	producto = ficha
	configuracion_cambiada.emit()
	return true


func establecer_modo(nuevo_modo: StringName) -> bool:
	if nuevo_modo != MODO_APRENDIZAJE and nuevo_modo != MODO_EXAMEN and nuevo_modo != MODO_TUTORIAL:
		return false
	modo = nuevo_modo
	configuracion_cambiada.emit()
	return true


## Altura del centro de la pieza (m), limitada al rango de la configuración.
## No se puede cambiar mientras se pinta. Devuelve la altura aplicada.
func establecer_altura_soporte(altura_m: float) -> float:
	if estado == ESTADO_PINTANDO or estado == ESTADO_CUENTA_ATRAS:
		return altura_soporte_m
	altura_soporte_m = clampf(altura_m, configuracion.altura_soporte_min_m, configuracion.altura_soporte_max_m)
	altura_soporte_cambiada.emit(altura_soporte_m)
	return altura_soporte_m


## Sube (pasos > 0) o baja (pasos < 0) la pieza un número de pasos.
func ajustar_altura_soporte(pasos: int) -> float:
	return establecer_altura_soporte(altura_soporte_m + pasos * configuracion.paso_altura_m)


## Lo que falta para poder empezar (vacío = se puede empezar).
func requisitos_pendientes() -> PackedStringArray:
	var pendientes := PackedStringArray()
	if alumno.is_empty():
		pendientes.append("Falta el nombre del alumno.")
	if pieza == null:
		pendientes.append("Falta elegir la pieza.")
	if producto == null:
		pendientes.append("Falta elegir el producto.")
	elif pieza != null and not pieza.admite_producto(producto.id):
		pendientes.append("El producto no es válido para esta pieza.")
	if pistola == null:
		pendientes.append("No se encuentra la ficha de la pistola.")
	return pendientes


# --- Flujo de la práctica ----------------------------------------------------------

## Empieza un intento: cuenta atrás y después EventBus.sesion_iniciada.
## Si se pasa pieza_id y es otra pieza, se selecciona antes (emite pieza_seleccionada).
func iniciar_sesion(pieza_id: String = "") -> bool:
	if estado != ESTADO_MENU and estado != ESTADO_RESULTADOS:
		return false
	if not pieza_id.is_empty() and (pieza == null or pieza.id != pieza_id):
		var ficha := Fichas.pieza(pieza_id)
		if ficha == null:
			return false
		EventBus.pieza_seleccionada.emit(ficha)
	if not requisitos_pendientes().is_empty():
		return false
	id_sesion = _nuevo_id_sesion()
	ultimo_resultado = null
	tiempo_pintando_s = 0.0
	establecer_vista_pieza(VISTA_ACABADO)
	if configuracion.segundos_cuenta_atras <= 0.0:
		_comenzar_pintura()
	else:
		_restante_s = configuracion.segundos_cuenta_atras
		_ultimo_segundo_anunciado = -1
		_cambiar_estado(ESTADO_CUENTA_ATRAS)
		_anunciar_cuenta_atras()
	return true


## Termina el intento. Durante la cuenta atrás, la anula y vuelve al menú.
## Pintando: "completada" pasa a evaluar; "cancelada" vuelve al menú (queda en el historial).
func terminar_sesion(motivo: StringName = MOTIVO_COMPLETADA) -> bool:
	if estado == ESTADO_CUENTA_ATRAS:
		_cambiar_estado(ESTADO_MENU)
		return true
	if estado != ESTADO_PINTANDO:
		return false
	EventBus.sesion_terminada.emit(id_sesion, motivo)
	if motivo == MOTIVO_CANCELADA:
		_anadir_al_historial(_resumen_intento(null, "cancelado"))
		_cambiar_estado(ESTADO_MENU)
	else:
		_espera_evaluacion_s = 0.0
		_cambiar_estado(ESTADO_EVALUANDO)
	return true


## Otro intento con la misma pieza, producto y modo.
func repetir() -> bool:
	if estado != ESTADO_RESULTADOS:
		return false
	return iniciar_sesion()


## Vuelve al menú (para cambiar de pieza, producto, modo o alumno).
func volver_al_menu() -> bool:
	if estado == ESTADO_PINTANDO or estado == ESTADO_EVALUANDO:
		return false
	establecer_vista_pieza(VISTA_ACABADO)
	_cambiar_estado(ESTADO_MENU)
	return true


## Vuelve al menú y olvida el alumno (para que entre el siguiente).
func cambiar_alumno() -> bool:
	if estado == ESTADO_PINTANDO or estado == ESTADO_EVALUANDO:
		return false
	alumno = ""
	configuracion_cambiada.emit()
	return volver_al_menu()


## Segundos que faltan de cuenta atrás.
func segundos_restantes_cuenta_atras() -> float:
	return maxf(0.0, _restante_s) if estado == ESTADO_CUENTA_ATRAS else 0.0


## Avanza el reloj de la sesión. Lo llama _process(); los tests lo llaman a mano.
func avanzar(delta: float) -> void:
	match estado:
		ESTADO_CUENTA_ATRAS:
			_restante_s -= delta
			if _restante_s <= 0.0:
				_comenzar_pintura()
			else:
				_anunciar_cuenta_atras()
		ESTADO_PINTANDO:
			tiempo_pintando_s += delta
			if configuracion.duracion_maxima_s > 0.0 and tiempo_pintando_s >= configuracion.duracion_maxima_s:
				terminar_sesion(MOTIVO_COMPLETADA)
		ESTADO_EVALUANDO:
			_espera_evaluacion_s += delta
			if _espera_evaluacion_s >= configuracion.segundos_max_espera_evaluacion:
				push_warning("GestorSesion: evaluation/ no ha respondido; se muestran resultados sin nota.")
				_registrar_resultado(null)
		ESTADO_RESULTADOS:
			if alternar_vista_automatico and configuracion.segundos_alternar_vista > 0.0 \
					and ultimo_resultado != null and ultimo_resultado.mapa_calor != null:
				_tiempo_vista_s += delta
				if _tiempo_vista_s >= configuracion.segundos_alternar_vista:
					alternar_vista_pieza()


## Deja el gestor como recién arrancado: menú, sin alumno, sin pieza, modo
## aprendizaje (el historial se conserva). Lo usan los tests.
func restablecer() -> void:
	estado = ESTADO_MENU
	alumno = ""
	pieza = null
	producto = null
	modo = MODO_APRENDIZAJE
	id_sesion = ""
	tiempo_pintando_s = 0.0
	ultimo_resultado = null
	vista_pieza = VISTA_ACABADO
	alternar_vista_automatico = true
	altura_soporte_m = configuracion.altura_soporte_defecto_m
	estado_cambiado.emit(estado)
	configuracion_cambiada.emit()


# --- Vista de la pieza en resultados --------------------------------------------------

## Cambia la vista. Si la elige el alumno (manual = true) deja de alternarse sola.
func establecer_vista_pieza(vista: StringName, manual: bool = false) -> void:
	_tiempo_vista_s = 0.0
	if manual:
		alternar_vista_automatico = false
	if vista == vista_pieza:
		return
	vista_pieza = vista
	vista_pieza_cambiada.emit(vista_pieza)


func alternar_vista_pieza() -> void:
	establecer_vista_pieza(VISTA_ESPESOR if vista_pieza == VISTA_ACABADO else VISTA_ACABADO)


# --- Historial ----------------------------------------------------------------------

## Intentos de un alumno (del más antiguo al más reciente).
func intentos_de(nombre_alumno: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for intento: Dictionary in historial:
		if str(intento.get("alumno", "")).to_lower() == nombre_alumno.strip_edges().to_lower():
			lista.append(intento)
	return lista


## Nombres de los últimos alumnos, sin repetir, del más reciente al más antiguo.
func alumnos_recientes(maximo: int) -> PackedStringArray:
	var nombres := PackedStringArray()
	for k in range(historial.size() - 1, -1, -1):
		var nombre := str(historial[k].get("alumno", ""))
		if not nombre.is_empty() and not nombres.has(nombre):
			nombres.append(nombre)
			if nombres.size() >= maximo:
				break
	return nombres


# --- Interno ------------------------------------------------------------------------

func _cambiar_estado(nuevo: StringName) -> void:
	estado = nuevo
	estado_cambiado.emit(estado)


func _anunciar_cuenta_atras() -> void:
	var segundo := ceili(_restante_s)
	if segundo != _ultimo_segundo_anunciado:
		_ultimo_segundo_anunciado = segundo
		cuenta_atras_actualizada.emit(segundo)


func _comenzar_pintura() -> void:
	_restante_s = 0.0
	tiempo_pintando_s = 0.0
	_cambiar_estado(ESTADO_PINTANDO)
	EventBus.sesion_iniciada.emit(id_sesion, pieza, producto, pistola)


func _al_seleccionar_pieza(ficha: FichaPieza) -> void:
	if ficha == null or (estado != ESTADO_MENU and estado != ESTADO_RESULTADOS):
		return
	pieza = ficha
	if producto == null or not pieza.admite_producto(producto.id):
		producto = Fichas.producto(pieza.producto_id)
	var altura := pieza.altura_trabajo_m if pieza.altura_trabajo_m > 0.0 else configuracion.altura_soporte_defecto_m
	establecer_altura_soporte(altura)
	configuracion_cambiada.emit()


func _al_recibir_evaluacion(resultado: ResultadoEvaluacion) -> void:
	if estado != ESTADO_EVALUANDO or resultado == null:
		return
	if not resultado.id_sesion.is_empty() and resultado.id_sesion != id_sesion:
		return
	_registrar_resultado(resultado)


func _registrar_resultado(resultado: ResultadoEvaluacion) -> void:
	ultimo_resultado = resultado
	alternar_vista_automatico = true
	_anadir_al_historial(_resumen_intento(resultado, "evaluado" if resultado != null else "sin_evaluacion"))
	_tiempo_vista_s = 0.0
	_cambiar_estado(ESTADO_RESULTADOS)
	resultado_recibido.emit(resultado)


## Lo que se guarda de cada intento en el historial (JSON).
func _resumen_intento(resultado: ResultadoEvaluacion, estado_intento: String) -> Dictionary:
	var resumen := {
		"id_sesion": id_sesion,
		"fecha_iso": Time.get_datetime_string_from_system(),
		"alumno": alumno,
		"pieza_id": pieza.id if pieza != null else "",
		"pieza_nombre": pieza.nombre if pieza != null else "",
		"producto_id": producto.id if producto != null else "",
		"producto_nombre": producto.nombre if producto != null else "",
		"modo": String(modo),
		"estado": estado_intento,
		"duracion_s": snappedf(tiempo_pintando_s, 0.1),
	}
	if resultado != null:
		resumen["nota"] = resultado.nota
		resumen["nota_maxima"] = resultado.nota_maxima
		resumen["porcentaje_en_tolerancia"] = resultado.porcentaje_en_tolerancia
		resumen["espesor_medio_um"] = resultado.espesor_medio_um
		resumen["eficiencia_transferencia"] = resultado.eficiencia_transferencia
		resumen["defectos"] = resultado.defectos.size()
		if resultado.rutas_informe.has("json"):
			resumen["informe"] = resultado.rutas_informe["json"]
	return resumen


func _anadir_al_historial(intento: Dictionary) -> void:
	historial.append(intento)
	var maximo := maxi(1, configuracion.max_intentos_historial)
	while historial.size() > maximo:
		historial.pop_front()
	_guardar_historial()
	historial_actualizado.emit()


func _cargar_historial() -> void:
	historial.clear()
	if configuracion.ruta_historial.is_empty() or not FileAccess.file_exists(configuracion.ruta_historial):
		return
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(configuracion.ruta_historial))
	if not datos is Array:
		push_warning("GestorSesion: el historial '%s' no es válido; se empieza uno nuevo." % configuracion.ruta_historial)
		return
	for intento: Variant in datos:
		if intento is Dictionary:
			historial.append(intento)


func _guardar_historial() -> void:
	if configuracion.ruta_historial.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(configuracion.ruta_historial.get_base_dir())
	var fichero := FileAccess.open(configuracion.ruta_historial, FileAccess.WRITE)
	if fichero == null:
		push_error("GestorSesion: no se pudo guardar el historial en '%s' (error %d)." % [configuracion.ruta_historial, FileAccess.get_open_error()])
		return
	fichero.store_string(JSON.stringify(historial, "\t"))


## Identificador legible y único: fecha-hora + alumno, p. ej. "20261104-101530_maria-lopez".
func _nuevo_id_sesion() -> String:
	var fecha := Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "-")
	var base := "%s_%s" % [fecha, _slug(alumno)]
	var candidato := base
	var contador := 2
	while candidato == id_sesion or _existe_en_historial(candidato):
		candidato = "%s_%d" % [base, contador]
		contador += 1
	return candidato


func _existe_en_historial(id: String) -> bool:
	for intento: Dictionary in historial:
		if intento.get("id_sesion", "") == id:
			return true
	return false


static func _slug(texto: String) -> String:
	const ACENTOS := {"á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u", "ü": "u", "ñ": "n", "ç": "c", "à": "a", "è": "e", "ò": "o", "ï": "i"}
	var minusculas := texto.to_lower()
	var salida := ""
	for original in minusculas:
		var letra: String = ACENTOS.get(original, original)
		if (letra >= "a" and letra <= "z") or (letra >= "0" and letra <= "9"):
			salida += letra
		elif not salida.ends_with("-"):
			salida += "-"
	salida = salida.trim_prefix("-").trim_suffix("-")
	return salida if not salida.is_empty() else "alumno"
