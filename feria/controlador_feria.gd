class_name ControladorFeria
extends Node
## Modo feria: lo monta y lo conecta con la práctica (core/principal.gd lo llama con
## vincular() al acabar de montar la escena). Pensado para ferias y exposiciones: público que
## nunca ha usado VR ni ha pintado, unos 3 minutos por persona y relevo rápido.
##
##   espera → mano → mini tutorial → reto (esmalte monocapa, nivel Fácil, ayudas y mapa de calor)
##          → nota, mapa de calor y consejos → «Siguiente persona» → espera
##
## Mientras está activo:
##   - el panel principal enseña solo las pantallas de feria (InterfazFeria); el menú de la
##     práctica queda suspendido y los botones que llevan a menús (pausa, menú de mano, ayudas,
##     coger paneles, A/B) y los de caudal/abanico/presión no hacen nada;
##   - se vuelve solo a la espera si se quitan las gafas unos segundos (data/feria/);
##   - no se guarda nada: ni informes, ni historial, ni grabaciones, ni el intento en curso, ni
##     los ajustes del jugador (mano, volumen, estatura): solo EstadoFeria (activo, visitantes de
##     hoy y mejor nota de hoy);
##   - solo se sale con la combinación de botones mantenida (o desde el panel del profesor);
##   - el estado «activo» se recuerda: si la app se reinicia, arranca directamente en feria.
## La lógica de las fases está en FlujoFeria (sin nodos); aquí solo está lo que toca la escena.

signal activado
signal desactivado

var config: ConfiguracionFeria = null
var estado: EstadoFeria = null
var flujo: FlujoFeria = null
var monitor: MonitorEnVivo = null
var pantallas: InterfazFeria = null
var activo: bool = false
## Combinaciones para salir (gafas y teclado del PC).
var combinacion_vr: CombinacionSalida = null
var combinacion_pc: CombinacionSalida = null

var _principal: Node3D = null
var _interfaz: InterfazSesion = null
var _rig: RigAlumno = null
var _pistola: Pistola = null
var _puesto: PuestoPieza = null
var _ajustes_originales: AjustesJugador = null
var _ajustes_feria: AjustesJugador = null
## true mientras este controlador cambia el estado de GestorSesion (no es una emergencia).
var _conduciendo: bool = false
var _gatillo_anterior: bool = false


func _ready() -> void:
	config = ConfiguracionFeria.por_defecto()
	for error in config.validar():
		push_error("ControladorFeria: data/feria incorrecto: %s" % error)
	estado = EstadoFeria.compartido()
	combinacion_vr = CombinacionSalida.para_gafas(config)
	combinacion_pc = CombinacionSalida.para_escritorio(config)
	set_process(false)
	# Los ajustes del jugador se cambian ya: la escena principal los lee en su _ready, justo después.
	if estado.activo:
		_preparar_ajustes()


## Lo llama core/principal.gd al acabar de montar la escena. Si el modo está guardado como
## activo (la app se ha reiniciado), arranca en feria.
func vincular(principal: Node3D) -> void:
	_principal = principal
	_interfaz = principal.get("interfaz")
	_rig = principal.get("rig")
	_pistola = principal.get("pistola")
	_puesto = principal.get("puesto")
	if estado.activo:
		activar()


func esta_activo() -> bool:
	return activo


## Entra en el modo feria (y lo deja guardado para el próximo arranque).
func activar() -> void:
	if activo or _principal == null:
		return
	activo = true
	# El modo feria no pide la rutina de preparación (el equipo sale preparado): ver GestorSesion.rutina_pedida().
	GestorSesion.en_feria = true
	estado.establecer_activo(true)
	_preparar_ajustes()
	_poner_guardado(false)
	if not GestorSesion.intento_recuperable.is_empty():
		GestorSesion.descartar_intento_recuperable()
	monitor = MonitorEnVivo.new(null)
	EventBus.telemetria_pistola_actualizada.connect(monitor.registrar_telemetria)
	EventBus.gatillo_cambiado.connect(monitor.registrar_gatillo)
	flujo = FlujoFeria.new(config, estado)
	flujo.fase_cambiada.connect(_al_cambiar_fase)
	flujo.fin_de_reto_pedido.connect(_terminar_practica)
	pantallas = InterfazFeria.new(config, estado, flujo, monitor)
	pantallas.disparo_pedido.connect(flujo.disparar)
	pantallas.mano_elegida.connect(flujo.elegir_mano)
	pantallas.saltar_pedido.connect(flujo.saltar_tutorial)
	pantallas.terminar_pedido.connect(_al_pedir_terminar)
	pantallas.siguiente_pedido.connect(flujo.siguiente_persona)
	GestorSesion.resultado_recibido.connect(_al_recibir_resultado)
	GestorSesion.estado_cambiado.connect(_al_cambiar_estado_gestor)
	_interfaz.menu.suspender(true)
	_interfaz.panel.establecer_contenido(pantallas)
	_interfaz.establecer_modo_feria(true)
	_rig.reguladores_bloqueados = true
	_entrar_espera()
	set_process(true)
	if config.abrir_espectador and _interfaz.vista_espectador != null and not _interfaz.vista_espectador.abierta():
		_interfaz.alternar_vista_espectador()
	print("[feria] Modo feria activado.")
	activado.emit()


## Sale del modo feria y devuelve la práctica a como estaba (no cambia de escena: eso lo hace
## quien lo pida, normalmente la escena de arranque con EventBus.feria_pedida).
func desactivar() -> void:
	if not activo:
		return
	activo = false
	GestorSesion.en_feria = false
	set_process(false)
	estado.establecer_activo(false)
	_conducir_a_menu()
	GestorSesion.siguiente_alumno()
	_restaurar_global()
	if monitor != null:
		if EventBus.telemetria_pistola_actualizada.is_connected(monitor.registrar_telemetria):
			EventBus.telemetria_pistola_actualizada.disconnect(monitor.registrar_telemetria)
		if EventBus.gatillo_cambiado.is_connected(monitor.registrar_gatillo):
			EventBus.gatillo_cambiado.disconnect(monitor.registrar_gatillo)
	if GestorSesion.resultado_recibido.is_connected(_al_recibir_resultado):
		GestorSesion.resultado_recibido.disconnect(_al_recibir_resultado)
	if GestorSesion.estado_cambiado.is_connected(_al_cambiar_estado_gestor):
		GestorSesion.estado_cambiado.disconnect(_al_cambiar_estado_gestor)
	if _interfaz != null and _interfaz.vista_espectador != null:
		_interfaz.vista_espectador.ocultar_resultado_feria()
	if pantallas != null:
		pantallas.queue_free()
		pantallas = null
	if _interfaz != null:
		_interfaz.menu.suspender(false)
		_interfaz.establecer_modo_feria(false)
	if _rig != null:
		_rig.reguladores_bloqueados = false
	print("[feria] Modo feria desactivado.")
	desactivado.emit()


## Combinación de salida completada: sale y pide volver a la portada.
func salir() -> void:
	desactivar()
	EventBus.feria_pedida.emit(false)


## Si la escena se va con el modo activo (cambio de escena), lo global se deja como estaba.
func _exit_tree() -> void:
	if activo:
		GestorSesion.en_feria = false
		_restaurar_global()
		if monitor != null and EventBus.telemetria_pistola_actualizada.is_connected(monitor.registrar_telemetria):
			EventBus.telemetria_pistola_actualizada.disconnect(monitor.registrar_telemetria)
			EventBus.gatillo_cambiado.disconnect(monitor.registrar_gatillo)
	elif _ajustes_originales != null and AjustesJugador.compartidos() == _ajustes_feria:
		AjustesJugador.establecer_compartidos(_ajustes_originales)


# --- Cada frame ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not activo:
		return
	flujo.practica_corriendo = GestorSesion.estado == GestorSesion.ESTADO_PINTANDO and not GestorSesion.en_pausa()
	flujo.registrar_lectura(monitor.apunta_a_pieza, monitor.gatillo_pulsado, monitor.estado_distancia(), monitor.estado_velocidad())
	if _rig.es_vr():
		flujo.gafas_cambiado(_rig.gafas_en_uso())
	if flujo.fase == FlujoFeria.ESPERA:
		var apretado := _gatillo_apretado()
		if apretado and not _gatillo_anterior:
			flujo.disparar()
		_gatillo_anterior = apretado
	flujo.avanzar(delta)
	_vigilar_salida(delta)


## Cualquiera de los dos gatillos (aunque no se apunte al panel).
func _gatillo_apretado() -> bool:
	if _rig.es_vr():
		for mano: String in [RigAlumno.MANO_DERECHA, RigAlumno.MANO_IZQUIERDA]:
			var mando := _rig.obtener_mando(mano)
			if mando != null and mando.get_is_active() and mando.is_button_pressed(&"trigger_click"):
				return true
		return false
	return false


func _vigilar_salida(delta: float) -> void:
	var izquierdo := _rig.obtener_mando(RigAlumno.MANO_IZQUIERDA) if _rig.es_vr() else null
	var derecho := _rig.obtener_mando(RigAlumno.MANO_DERECHA) if _rig.es_vr() else null
	var completada := combinacion_vr.actualizar(LectorBotones.leer(combinacion_vr.botones, izquierdo, derecho), delta)
	completada = combinacion_pc.actualizar(LectorBotones.leer(combinacion_pc.botones, null, null), delta) or completada
	if pantallas != null:
		pantallas.mostrar_salida(maxf(combinacion_vr.progreso(), combinacion_pc.progreso()))
	if completada:
		salir()


# --- Fases --------------------------------------------------------------------------------

func _al_cambiar_fase(fase: StringName) -> void:
	match fase:
		FlujoFeria.ESPERA:
			_entrar_espera()
		FlujoFeria.TUTORIAL:
			_aplicar_mano()
			_empezar_practica()
		FlujoFeria.RETO:
			_aplicar_mano()
			_empezar_practica()
		FlujoFeria.RESULTADO:
			_mostrar_en_espectador()
	if fase != FlujoFeria.RESULTADO and _interfaz != null and _interfaz.vista_espectador != null:
		_interfaz.vista_espectador.ocultar_resultado_feria()


## Todo como al principio: práctica terminada, pieza limpia, ajustes por defecto y mano a preguntar.
func _entrar_espera() -> void:
	_conducir_a_menu()
	_conduciendo = true
	GestorSesion.siguiente_alumno()
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	GestorSesion.establecer_dificultad(config.dificultad_id)
	var ficha := Fichas.pieza(config.pieza_id)
	if ficha != null and (GestorSesion.pieza == null or GestorSesion.pieza.id != ficha.id):
		EventBus.pieza_seleccionada.emit(ficha)
	if GestorSesion.producto == null or GestorSesion.producto.id != config.producto_id:
		GestorSesion.seleccionar_producto(config.producto_id)
	_ajustes_feria.estatura_m = _ajustes_feria.configuracion().estatura_defecto_m
	_ajustes_feria.establecer_mano(AjustesJugador.MANO_DERECHA)
	_pistola.reiniciar_reguladores()
	_limpiar_pieza()
	monitor.reiniciar()
	monitor.criterios = null
	_gatillo_anterior = _gatillo_apretado()
	_conduciendo = false


func _aplicar_mano() -> void:
	if flujo.mano != &"" and _ajustes_feria.mano_dominante != flujo.mano:
		_ajustes_feria.establecer_mano(flujo.mano)


## Empieza una práctica nueva (la del tutorial o la del reto) con la pieza limpia.
func _empezar_practica() -> void:
	_conducir_a_menu()
	_conduciendo = true
	GestorSesion.establecer_alumno(config.alumno)
	var ficha := Fichas.pieza(config.pieza_id)
	if ficha != null and (GestorSesion.pieza == null or GestorSesion.pieza.id != ficha.id):
		EventBus.pieza_seleccionada.emit(ficha)
	GestorSesion.seleccionar_producto(config.producto_id)
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	GestorSesion.establecer_dificultad(config.dificultad_id)
	monitor.reiniciar()
	if not GestorSesion.iniciar_sesion():
		push_warning("ControladorFeria: la práctica no ha podido empezar: %s" % ", ".join(GestorSesion.requisitos_pendientes()))
	monitor.criterios = GestorSesion.criterios_practica(GestorSesion.pieza)
	_conduciendo = false


## Deja a GestorSesion en el menú, sea cual sea la fase (cancela lo que haya en marcha).
func _conducir_a_menu() -> void:
	_conduciendo = true
	match GestorSesion.estado:
		GestorSesion.ESTADO_MENU:
			pass
		GestorSesion.ESTADO_CUENTA_ATRAS, GestorSesion.ESTADO_PINTANDO:
			GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
		GestorSesion.ESTADO_RESULTADOS:
			GestorSesion.volver_al_menu()
		_:
			GestorSesion.forzar_menu()
	_conduciendo = false


func _limpiar_pieza() -> void:
	if _puesto == null:
		return
	var pieza := _puesto.obtener_pieza()
	if pieza == null or pieza.obtener_malla() == null:
		return
	var superficie := pieza.obtener_malla().get_node_or_null("SuperficiePintable")
	if superficie != null and superficie.has_method(&"reiniciar"):
		superficie.call(&"reiniciar")


func _al_pedir_terminar() -> void:
	# Durante la cuenta atrás todavía no ha empezado: el botón no hace nada.
	if GestorSesion.estado == GestorSesion.ESTADO_PINTANDO:
		flujo.terminar_reto()


## Se acabó el tiempo (o el visitante ha terminado): la práctica se cierra y se evalúa.
func _terminar_practica() -> void:
	_conduciendo = true
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)
	_conduciendo = false
	# Sin práctica en marcha (p. ej. aún en la cuenta atrás) no habrá evaluación: otra vez a la espera.
	if GestorSesion.estado == GestorSesion.ESTADO_MENU:
		flujo.reiniciar(&"sin_practica")


func _al_recibir_resultado(resultado: ResultadoEvaluacion) -> void:
	if flujo.fase != FlujoFeria.EVALUANDO and flujo.fase != FlujoFeria.RETO:
		return
	var criterios := GestorSesion.criterios_practica(GestorSesion.pieza)
	var consejos := ConsejosFeria.para(resultado, config, criterios, GestorSesion.pieza, GestorSesion.producto)
	if resultado == null:
		flujo.resultado_listo(0.0, 10.0, consejos)
	else:
		flujo.resultado_listo(resultado.nota, resultado.nota_maxima, consejos)


## Si la práctica se va al menú sin que lo haya pedido este controlador (F10, un fallo), se vuelve
## a la espera.
func _al_cambiar_estado_gestor(nuevo: StringName) -> void:
	if _conduciendo or not activo:
		return
	if nuevo == GestorSesion.ESTADO_MENU and flujo.fase != FlujoFeria.ESPERA and flujo.fase != FlujoFeria.MANO:
		flujo.reiniciar(&"emergencia")


func _mostrar_en_espectador() -> void:
	if _interfaz == null or _interfaz.vista_espectador == null:
		return
	var resultado := GestorSesion.ultimo_resultado
	_interfaz.vista_espectador.mostrar_resultado_feria(flujo.nota, resultado.mapa_calor if resultado != null else null,
			flujo.celebrar, config.texto("celebracion"), estado.mejor_nota_hoy())


# --- Lo que se cambia fuera y se devuelve -----------------------------------------------------

## Ajustes del jugador solo para la feria (sin fichero): por defecto en cada persona y sin pisar
## los del profesor. Conservan el volumen que tuviera el profesor.
func _preparar_ajustes() -> void:
	if _ajustes_feria != null:
		return
	_ajustes_originales = AjustesJugador.compartidos()
	_ajustes_feria = AjustesJugador.new(_ajustes_originales.configuracion(), "")
	_ajustes_feria.volumen = _ajustes_originales.volumen
	AjustesJugador.establecer_compartidos(_ajustes_feria)


## Informes, historial, grabaciones y guardado del intento: apagados en feria (guardar = false).
func _poner_guardado(guardar: bool) -> void:
	GestorSesion.historial_activo = guardar
	if _principal == null:
		return
	var registro: Variant = _principal.get("registro")
	if registro != null:
		registro.exportar_informe = guardar
	var guardado: Variant = _principal.get("guardado")
	if guardado != null:
		guardado.guardar_intentos = guardar
	var repeticion := _principal.get_node_or_null("Repeticion")
	if repeticion != null:
		repeticion.guardar_grabaciones = guardar


func _restaurar_global() -> void:
	_poner_guardado(true)
	if _ajustes_originales != null:
		AjustesJugador.establecer_compartidos(_ajustes_originales)
		_ajustes_originales.aplicar_volumen()
	_ajustes_feria = null
