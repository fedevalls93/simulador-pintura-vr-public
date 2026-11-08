extends GutTest
## Ciclo de vida de la sesión OpenXR (xr/ciclo_sesion_xr.gd y el rig) simulando los
## eventos del runtime de Pico (Pico XRT 3.0.1, OpenXR 1.0) en distintos órdenes:
## quitarse y ponerse las gafas, pausa y reanudación de Android, avisos que se pierden
## o llegan tarde, sesión parada y vuelta a empezar, y árbol en pausa.
##
## El caso que colgaba el simulador (noviembre de 2026): al quitarse las gafas los mandos
## dejan de dar señal (sin foco OpenXR no actualiza la entrada), la práctica se pausaba
## por "mando sin señal" y, al volver, el mando se daba por disponible sin avisar: esa
## pausa no se quitaba nunca. Ver test_rig_mando_perdido_sin_foco_no_deja_pausa_colgada.

const C := preload("res://xr/ciclo_sesion_xr.gd")
const ESCENA_RIG := preload("res://xr/rig.tscn")

var _ciclo: CicloSesionXR


## Hace de OpenXRInterface: mismas señales y get_session_state().
class OpenXRFalso:
	extends RefCounted
	signal session_begun
	signal session_synchronized
	signal session_visible
	signal session_focussed
	signal session_stopping
	signal session_loss_pending
	signal instance_exiting
	signal user_presence_changed(presente: bool)
	signal pose_recentered
	var estado: int = CicloSesionXR.IDLE
	var inicializada: bool = true

	func get_session_state() -> int:
		return estado

	func is_initialized() -> bool:
		return inicializada

	## Cambia de estado como el runtime: primero el estado y luego la señal (si la hay).
	func ir_a(nuevo: int, con_senal: bool = true) -> void:
		estado = nuevo
		if not con_senal:
			return
		match nuevo:
			CicloSesionXR.READY: session_begun.emit()
			CicloSesionXR.SYNCHRONIZED: session_synchronized.emit()
			CicloSesionXR.VISIBLE: session_visible.emit()
			CicloSesionXR.FOCUSED: session_focussed.emit()
			CicloSesionXR.STOPPING: session_stopping.emit()
			CicloSesionXR.LOSS_PENDING: session_loss_pending.emit()
			CicloSesionXR.EXITING: instance_exiting.emit()

	func ponerse_gafas() -> void:
		for e in [CicloSesionXR.READY, CicloSesionXR.SYNCHRONIZED, CicloSesionXR.VISIBLE, CicloSesionXR.FOCUSED]:
			ir_a(e)

	## Lo que hace la Pico al quitarse las gafas: pierde el foco, deja de verse, se para
	## y queda en IDLE (sin señal para IDLE).
	func quitarse_gafas() -> void:
		for e in [CicloSesionXR.VISIBLE, CicloSesionXR.SYNCHRONIZED, CicloSesionXR.STOPPING]:
			ir_a(e)
		ir_a(CicloSesionXR.IDLE, false)


func before_each() -> void:
	_ciclo = CicloSesionXR.new(C.IDLE)
	_ciclo.escribir = func(_l: String) -> void: pass


func _arrancar(ciclo: CicloSesionXR) -> void:
	for e in [C.READY, C.SYNCHRONIZED, C.VISIBLE, C.FOCUSED]:
		ciclo.recibir_estado(e, "prueba")


# --- Ciclo puro -----------------------------------------------------------------------

func test_solo_en_focused_las_gafas_estan_en_uso() -> void:
	watch_signals(_ciclo)
	for e in [C.READY, C.SYNCHRONIZED, C.VISIBLE]:
		_ciclo.recibir_estado(e, "prueba")
		assert_false(_ciclo.en_uso, "en %s todavía no" % C.nombre(e))
	_ciclo.recibir_estado(C.FOCUSED, "prueba")
	assert_true(_ciclo.en_uso)
	assert_signal_emit_count(_ciclo, "en_uso_cambiado", 1)
	assert_true(_ciclo.sesion_corriendo())


func test_una_linea_por_cambio_con_estado_anterior_y_nuevo() -> void:
	_ciclo.recibir_estado(C.READY, "señal session_begun")
	_ciclo.recibir_estado(C.READY, "sondeo")
	var lineas := Array(_ciclo.lineas).filter(func(l: String) -> bool: return l.contains("->"))
	assert_eq(lineas.size(), 1, "un estado repetido no escribe otra línea")
	assert_eq(lineas[0], "[sesion_xr] IDLE -> READY (señal session_begun)")


func test_quitarse_y_ponerse_las_gafas_en_la_pico() -> void:
	_arrancar(_ciclo)
	# Quitarse las gafas: foco fuera, Android pausa la actividad y la sesión se para.
	_ciclo.recibir_senal(&"session_visible")
	assert_false(_ciclo.en_uso)
	_ciclo.aplicacion_en_segundo_plano(true)
	_ciclo.recibir_senal(&"session_synchronized")
	_ciclo.recibir_senal(&"session_stopping")
	_ciclo.sondear(C.IDLE)
	assert_true(_ciclo.sesion_parada())
	# Ponérselas: Android reanuda y la sesión vuelve a empezar.
	_ciclo.aplicacion_en_segundo_plano(false)
	_arrancar(_ciclo)
	assert_true(_ciclo.en_uso, "vuelve sola")


func test_si_falta_el_aviso_de_android_el_foco_lo_arregla() -> void:
	_arrancar(_ciclo)
	_ciclo.aplicacion_en_segundo_plano(true)
	_ciclo.recibir_estado(C.VISIBLE, "prueba")
	# No llega NOTIFICATION_APPLICATION_RESUMED (o llega antes que la pausa):
	_ciclo.recibir_estado(C.FOCUSED, "prueba")
	assert_true(_ciclo.aplicacion_en_primer_plano)
	assert_true(_ciclo.en_uso)


func test_reanudar_antes_que_pausar_no_bloquea() -> void:
	_arrancar(_ciclo)
	_ciclo.aplicacion_en_segundo_plano(false)
	_ciclo.recibir_estado(C.VISIBLE, "prueba")
	_ciclo.aplicacion_en_segundo_plano(true)
	assert_false(_ciclo.en_uso)
	_ciclo.recibir_estado(C.FOCUSED, "prueba")
	assert_true(_ciclo.en_uso, "el foco manda aunque el orden de Android sea raro")


func test_presencia_del_usuario() -> void:
	_arrancar(_ciclo)
	_ciclo.presencia_usuario(false)
	assert_false(_ciclo.en_uso, "sensor de proximidad: se las ha quitado")
	_ciclo.presencia_usuario(true)
	assert_true(_ciclo.en_uso)
	# Ausencia que se queda sin su aviso de vuelta: el siguiente foco la quita.
	_ciclo.presencia_usuario(false)
	_ciclo.recibir_estado(C.VISIBLE, "prueba")
	_ciclo.recibir_estado(C.FOCUSED, "prueba")
	assert_true(_ciclo.en_uso)


func test_el_sondeo_corrige_senales_perdidas() -> void:
	# Ninguna señal: solo lo que dice get_session_state() en cada frame.
	for e in [C.READY, C.FOCUSED]:
		_ciclo.sondear(e)
	assert_true(_ciclo.en_uso)
	_ciclo.sondear(C.IDLE)
	assert_false(_ciclo.en_uso)
	assert_true(_ciclo.sesion_parada())
	assert_true(Array(_ciclo.lineas).any(func(l: String) -> bool: return l.contains("FOCUSED -> IDLE (sondeo)")))


func test_estado_desconocido_no_rompe_nada() -> void:
	assert_false(_ciclo.recibir_estado(42, "prueba"))
	assert_eq(_ciclo.estado, C.IDLE)


func test_cualquier_orden_acaba_bien() -> void:
	# Órdenes raros vistos en runtimes: foco antes de begun, stopping repetido…
	var secuencias := [
		[C.FOCUSED, C.READY, C.SYNCHRONIZED, C.VISIBLE, C.FOCUSED],
		[C.STOPPING, C.STOPPING, C.IDLE, C.READY, C.FOCUSED],
		[C.VISIBLE, C.FOCUSED, C.VISIBLE, C.FOCUSED],
		[C.LOSS_PENDING, C.IDLE, C.READY, C.SYNCHRONIZED, C.VISIBLE, C.FOCUSED],
	]
	for secuencia: Array in secuencias:
		var ciclo := CicloSesionXR.new(C.FOCUSED)
		ciclo.escribir = func(_l: String) -> void: pass
		ciclo.aplicacion_en_segundo_plano(true)
		ciclo.presencia_usuario(false)
		for e: int in secuencia:
			ciclo.recibir_estado(e, "prueba")
		assert_true(ciclo.en_uso, "termina en uso: %s" % str(secuencia))


# --- Rig con una interfaz OpenXR falsa ---------------------------------------------------

func _rig_vr(android: bool) -> Array:
	var rig := ESCENA_RIG.instantiate() as RigAlumno
	add_child_autofree(rig)
	rig.es_android = android
	var xr := OpenXRFalso.new()
	xr.estado = C.FOCUSED
	rig.usar_interfaz_xr(xr)
	return [rig, xr]


func test_rig_android_sigue_en_vr_con_la_sesion_parada_y_vuelve_solo() -> void:
	var partes := _rig_vr(true)
	var rig: RigAlumno = partes[0]
	var xr: OpenXRFalso = partes[1]
	assert_true(rig.es_vr())
	assert_true(rig.gafas_en_uso())
	watch_signals(rig)
	xr.quitarse_gafas()
	rig._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	rig._process(0.016)
	assert_false(rig.gafas_en_uso())
	assert_true(rig.es_vr(), "en Android no se pasa a escritorio (no hay escritorio)")
	assert_signal_emitted_with_parameters(rig, "gafas_en_uso_cambiado", [false])
	rig._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	xr.ponerse_gafas()
	rig._process(0.016)
	assert_true(rig.gafas_en_uso(), "vuelve sola")
	assert_signal_emitted_with_parameters(rig, "gafas_en_uso_cambiado", [true])
	assert_signal_not_emitted(rig, "modo_cambiado")


func test_rig_pc_pasa_a_escritorio_y_vuelve_a_vr() -> void:
	var partes := _rig_vr(false)
	var rig: RigAlumno = partes[0]
	var xr: OpenXRFalso = partes[1]
	xr.quitarse_gafas()
	assert_false(rig.es_vr(), "PC: con la sesión parada, el profesor sigue con el ratón")
	xr.ponerse_gafas()
	assert_true(rig.es_vr())
	assert_true(rig.gafas_en_uso())


func test_rig_mando_perdido_sin_foco_no_deja_pausa_colgada() -> void:
	var partes := _rig_vr(true)
	var rig: RigAlumno = partes[0]
	var xr: OpenXRFalso = partes[1]
	watch_signals(rig)
	# Sin foco, los mandos no dan señal: no debe contar como "mando sin señal".
	xr.ir_a(C.VISIBLE)
	for k in 120:
		rig._process(0.016)
	assert_signal_not_emitted(rig, "mando_disponible_cambiado", "sin foco no se vigilan los mandos")
	# Si un mando se dio por perdido antes de perder el foco, al volver se avisa.
	xr.ir_a(C.FOCUSED)
	(rig._vigilantes_mando[RigAlumno.MANO_DERECHA] as VigilanteDispositivo).actualizar(false, 10.0)
	xr.ir_a(C.VISIBLE)
	xr.ir_a(C.FOCUSED)
	assert_signal_emitted_with_parameters(rig, "mando_disponible_cambiado", ["derecha", true])


func test_rig_se_recupera_con_el_arbol_en_pausa() -> void:
	var partes := _rig_vr(true)
	var rig: RigAlumno = partes[0]
	var xr: OpenXRFalso = partes[1]
	get_tree().paused = true
	assert_true(rig.can_process(), "el rig se procesa aunque el árbol esté en pausa")
	xr.quitarse_gafas()
	xr.estado = C.FOCUSED
	# Solo con el sondeo de cada frame (las señales se han perdido):
	rig._process(0.016)
	get_tree().paused = false
	assert_true(rig.gafas_en_uso())


func test_rig_sin_foco_no_pinta_ni_mueve_joysticks() -> void:
	var partes := _rig_vr(true)
	var rig: RigAlumno = partes[0]
	var xr: OpenXRFalso = partes[1]
	xr.ir_a(C.VISIBLE)
	assert_eq(rig.obtener_apertura_gatillo(), 0.0)
	assert_eq(rig.obtener_eje(MapaControles.ACCION_DESPLAZAR), Vector2.ZERO)


func test_rig_escribe_lineas_sesion_xr() -> void:
	var partes := _rig_vr(true)
	var rig: RigAlumno = partes[0]
	var xr: OpenXRFalso = partes[1]
	xr.quitarse_gafas()
	rig._process(0.016)
	var lineas := Array(rig.ciclo_sesion.lineas)
	for esperada in ["FOCUSED -> VISIBLE", "VISIBLE -> SYNCHRONIZED", "SYNCHRONIZED -> STOPPING", "STOPPING -> IDLE"]:
		assert_true(lineas.any(func(l: String) -> bool: return l.begins_with("[sesion_xr]") and l.contains(esperada)),
				"falta la línea %s" % esperada)
