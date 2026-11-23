extends GutTest
## El modo feria en la escena principal de verdad (core/principal.tscn + feria/): el flujo
## completo espera → mano → tutorial → reto → resultado → siguiente persona con las pantallas
## reales y GestorSesion; que no se guarda nada; que ningún botón lleva a menús avanzados; que no
## se sale sin la combinación y que el modo se mantiene al reiniciar.
##
## En headless no hay GPU: paint/ pinta con su motor de CPU (mapa pequeño para ir rápido). La
## escena va dentro de un SubViewport propio, como en tests/test_escena_principal.gd.

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_feria.json"
const CARPETA_INFORMES := "user://tests/informes_feria"
const CARPETA_RECUPERACION := "user://tests/recuperacion_feria"
const RUTA_ESTADO := "user://tests/estado_feria_escena.cfg"

var _vista: SubViewport
var _principal: Node3D
var _estado: EstadoFeria
var _config: ConfiguracionFeria
var _resolucion_cpu := 0
var _ajustes_pintura: AjustesPintura
var _criterios: CriteriosEvaluacion
var _carpeta_informes := ""
var _ajustes_originales: AjustesJugador
var _ahora: float = 0.0


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	_ajustes_pintura = AjustesPintura.por_defecto()
	_resolucion_cpu = _ajustes_pintura.resolucion_maxima_cpu
	_ajustes_pintura.resolucion_maxima_cpu = 64
	_criterios = Fichas.criterios("por_defecto")
	_carpeta_informes = _criterios.carpeta_informes
	_criterios.carpeta_informes = CARPETA_INFORMES
	_config = ConfiguracionFeria.por_defecto()


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	_criterios.carpeta_informes = _carpeta_informes
	EstadoFeria.establecer_compartido(null)
	AjustesJugador.establecer_compartidos(null)
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_ESTADO)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	GestorSesion.historial_activo = true
	DirAccess.remove_absolute(RUTA_ESTADO)
	_ajustes_originales = AjustesJugador.new(ConfiguracionJugador.por_defecto(), "")
	AjustesJugador.establecer_compartidos(_ajustes_originales)
	_estado = EstadoFeria.cargar(RUTA_ESTADO)
	EstadoFeria.establecer_compartido(_estado)
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)


func after_each() -> void:
	if is_instance_valid(_principal):
		_principal.queue_free()
		await wait_physics_frames(2)
	_principal = null
	GestorSesion.historial_activo = true


## Monta la escena principal con el modo feria activo (como tras reiniciar la app).
func _montar(activo: bool = true) -> ControladorFeria:
	if activo:
		_estado.establecer_activo(true)
		EstadoFeria.establecer_compartido(EstadoFeria.cargar(RUTA_ESTADO))
		_estado = EstadoFeria.compartido()
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(3)
	return _principal.get("feria") as ControladorFeria


func _pantallas(feria: ControladorFeria) -> InterfazFeria:
	return feria.pantallas


func _hasta_el_reto(feria: ControladorFeria) -> void:
	_pantallas(feria).disparo_pedido.emit()
	(_pantallas(feria).botones["derecha"] as Button).pressed.emit()
	(_pantallas(feria).botones["saltar"] as Button).pressed.emit()


# --- Arranque y persistencia ----------------------------------------------------------------

func test_sin_modo_feria_la_escena_es_la_de_siempre() -> void:
	var feria := await _montar(false)
	assert_false(feria.activo)
	var interfaz := _principal.get("interfaz") as InterfazSesion
	assert_false(interfaz.menu.suspendido)
	assert_true(interfaz.menu.visible)
	assert_null(feria.pantallas)
	assert_true(GestorSesion.historial_activo)


func test_si_el_modo_estaba_activo_arranca_directamente_en_feria() -> void:
	var feria := await _montar(true)
	assert_true(feria.activo, "el modo se mantiene al reiniciar")
	assert_eq(feria.flujo.fase, FlujoFeria.ESPERA)
	var interfaz := _principal.get("interfaz") as InterfazSesion
	assert_true(interfaz.menu.suspendido, "el menú de la práctica no se ve")
	assert_eq(feria.pantallas.get_parent(), interfaz.panel.viewport, "las pantallas de feria van en el panel")
	assert_eq(GestorSesion.pieza.id, _config.pieza_id, "la pieza del reto, ya montada detrás de la espera")


func test_la_feria_arranca_con_el_panel_plano_y_el_esmalte_a_60_um() -> void:
	# Pase lo que pase con el asistente de la práctica (data/asistente/) o con lo que admite cada pieza,
	# el reto de la feria es siempre el panel plano con el esmalte monocapa a 60 µm, sin sistema de capas.
	var feria := await _montar(true)
	assert_eq(GestorSesion.pieza.id, "panel_plano", "la pieza montada detrás de la espera")
	_hasta_el_reto(feria)
	assert_eq(feria.flujo.fase, FlujoFeria.RETO)
	assert_eq(GestorSesion.pieza.id, "panel_plano")
	assert_eq(GestorSesion.producto.id, "acabado_poliuretano", "el esmalte")
	assert_null(GestorSesion.sistema_efectivo(), "una sola capa, sin sistema")
	assert_eq(GestorSesion.producto_de_sesion().id, "acabado_poliuretano")
	assert_eq(GestorSesion.pieza.objetivo_seco_um(GestorSesion.producto_de_sesion()), 60.0, "60 µm secos")
	assert_eq(GestorSesion.pieza.minimo_seco_um(GestorSesion.producto_de_sesion()), 51.0)
	assert_eq(GestorSesion.pieza.maximo_seco_um(GestorSesion.producto_de_sesion()), 76.0)
	var interfaz := _principal.get("interfaz") as InterfazSesion
	assert_true(interfaz.menu.suspendido, "sin el paso del trabajo: la feria no pasa por los menús")


func test_el_estado_activo_sobrevive_a_un_reinicio_real() -> void:
	var feria := await _montar(true)
	assert_true(feria.activo)
	_principal.queue_free()
	await wait_physics_frames(2)
	# Se «reinicia la app»: el estado se vuelve a leer del fichero.
	var recargado := EstadoFeria.cargar(RUTA_ESTADO)
	assert_true(recargado.activo, "guardado en disco")
	EstadoFeria.establecer_compartido(recargado)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(3)
	assert_true((_principal.get("feria") as ControladorFeria).activo)


func test_la_espera_dice_las_palabras_pedidas_y_los_datos_discretos_del_dia() -> void:
	_estado.establecer_activo(true)
	_estado.registrar_visitante()
	_estado.registrar_visitante()
	_estado.registrar_nota(77)
	var feria := await _montar(true)
	var textos := _textos(feria.pantallas.pantalla_actual)
	assert_true(" ".join(textos).to_upper().contains("PONTE LAS GAFAS Y APRIETA EL GATILLO"))
	var esquina := textos.filter(func(t: String) -> bool: return t.begins_with("Hoy:"))
	assert_eq(esquina.size(), 1)
	assert_eq(esquina[0], "Hoy: 2 visitantes · Mejor nota: 77")


func _textos(raiz: Node) -> Array[String]:
	var salida: Array[String] = []
	for nodo in raiz.find_children("*", "Label", true, false):
		salida.append((nodo as Label).text)
	return salida


# --- El flujo completo --------------------------------------------------------------------------

func test_flujo_completo_por_las_pantallas() -> void:
	var feria := await _montar(true)
	var pantallas := _pantallas(feria)
	# 1. Espera → mano.
	pantallas.disparo_pedido.emit()
	assert_eq(feria.flujo.fase, FlujoFeria.MANO)
	assert_true(pantallas.botones.has("izquierda") and pantallas.botones.has("derecha"), "dos botones grandes")
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU, "todavía no se pinta")
	# 2. Mano → tutorial (con práctica de verdad para ver la pistola y el semáforo).
	(pantallas.botones["izquierda"] as Button).pressed.emit()
	assert_eq(feria.flujo.fase, FlujoFeria.TUTORIAL)
	assert_eq((_principal.get("rig") as RigAlumno).obtener_mano_pistola(), "izquierda", "la pistola va a la mano elegida")
	assert_eq(AjustesJugador.compartidos().mano_dominante, AjustesJugador.MANO_IZQUIERDA)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	assert_eq(GestorSesion.alumno, _config.alumno, "sin nombres de personas")
	assert_eq(GestorSesion.modo, GestorSesion.MODO_APRENDIZAJE)
	assert_eq(GestorSesion.dificultad, "facil")
	assert_eq(GestorSesion.producto.id, _config.producto_id)
	assert_true(pantallas.botones.has("saltar"), "el tutorial se puede saltar")
	# 3. Tutorial → reto.
	(pantallas.botones["saltar"] as Button).pressed.emit()
	assert_eq(feria.flujo.fase, FlujoFeria.RETO)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO, "práctica nueva para el reto")
	assert_eq(_estado.visitantes_hoy(), 1)
	assert_not_null(pantallas.reloj, "reloj del reto")
	assert_not_null(pantallas.cobertura, "mapa de calor en directo")
	assert_true(pantallas.botones.has("terminar"))
	# 4. Reto → evaluando → resultado.
	(pantallas.botones["terminar"] as Button).pressed.emit()
	assert_eq(feria.flujo.fase, FlujoFeria.EVALUANDO)
	await wait_until(func() -> bool: return feria.flujo.fase == FlujoFeria.RESULTADO, 20.0, 0.1)
	assert_eq(feria.flujo.fase, FlujoFeria.RESULTADO)
	assert_between(feria.flujo.nota, 0, 100)
	assert_gte(feria.flujo.consejos.size(), 1)
	assert_lte(feria.flujo.consejos.size(), _config.consejos_max)
	assert_not_null(pantallas.etiqueta_nota)
	assert_eq(pantallas.etiqueta_nota.text, str(feria.flujo.nota), "nota grande")
	assert_eq(pantallas.etiquetas_consejos.size(), feria.flujo.consejos.size())
	assert_true(pantallas.botones.has("siguiente"))
	assert_eq(_estado.mejor_nota_hoy(), feria.flujo.nota)
	# 5. Siguiente persona → como al principio, en menos de 5 s.
	var inicio := Time.get_ticks_msec()
	(pantallas.botones["siguiente"] as Button).pressed.emit()
	assert_lt(Time.get_ticks_msec() - inicio, 5000, "el relevo tarda menos de 5 s")
	assert_eq(feria.flujo.fase, FlujoFeria.ESPERA)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU)
	assert_eq(GestorSesion.alumno, "")
	assert_eq(AjustesJugador.compartidos().mano_dominante, AjustesJugador.MANO_DERECHA, "ajustes por defecto")
	assert_eq(feria.flujo.mano, &"", "la mano se pregunta otra vez")
	pantallas.disparo_pedido.emit()
	assert_eq(feria.flujo.fase, FlujoFeria.MANO, "lista para la siguiente persona")


func test_siguiente_persona_deja_los_ajustes_y_la_pieza_como_al_principio() -> void:
	var feria := await _montar(true)
	var pistola := _principal.get("pistola") as Pistola
	_hasta_el_reto(feria)
	# El visitante intenta tocar los pomos (no puede) y pinta algo.
	var caudal_inicial := pistola.obtener_regulacion_caudal()
	(_principal.get("rig") as RigAlumno)._al_pedir_accion(MapaControles.ACCION_CAUDAL_MENOS)
	assert_eq(pistola.obtener_regulacion_caudal(), caudal_inicial, "los pomos no se pueden tocar en feria")
	pistola.ajustar(&"caudal", -2)
	assert_ne(pistola.obtener_regulacion_caudal(), caudal_inicial, "(pero por código se pueden mover, para comprobar el reinicio)")
	feria.flujo.reiniciar(&"siguiente")
	assert_eq(pistola.obtener_regulacion_caudal(), caudal_inicial, "pomos a su valor por defecto")
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU)
	assert_eq(GestorSesion.alumno, "")


# --- No se guarda nada --------------------------------------------------------------------------

func test_en_feria_no_se_guarda_ni_informe_ni_historial_ni_nada_personal() -> void:
	var feria := await _montar(true)
	var historial_antes := GestorSesion.historial.size()
	_hasta_el_reto(feria)
	(_pantallas(feria).botones["terminar"] as Button).pressed.emit()
	await wait_until(func() -> bool: return feria.flujo.fase == FlujoFeria.RESULTADO, 20.0, 0.1)
	TareaSegundoPlano.esperar_todas()
	assert_eq(GestorSesion.historial.size(), historial_antes, "ningún intento en el historial")
	assert_false(FileAccess.file_exists(RUTA_HISTORIAL), "ni fichero de historial")
	assert_true(GestorSesion.ultimo_resultado == null or GestorSesion.ultimo_resultado.rutas_informe.is_empty(), "ni informe")
	assert_false(DirAccess.dir_exists_absolute(CARPETA_INFORMES), "ni carpeta de informes")
	assert_false(DirAccess.dir_exists_absolute(CARPETA_RECUPERACION) and not DirAccess.get_directories_at(CARPETA_RECUPERACION).is_empty(),
			"ni guardado del intento en curso")
	# Lo único que queda es el contador y la mejor nota.
	var fichero := ConfigFile.new()
	assert_eq(fichero.load(RUTA_ESTADO), OK)
	assert_eq(fichero.get_section_keys("feria"), PackedStringArray(["activo", "dia", "visitantes", "mejor_nota"]))


func test_los_ajustes_del_jugador_del_profesor_no_se_pisan() -> void:
	_ajustes_originales.estatura_m = 1.55
	_ajustes_originales.mano_dominante = AjustesJugador.MANO_IZQUIERDA
	var feria := await _montar(true)
	var feria_ajustes := AjustesJugador.compartidos()
	assert_ne(feria_ajustes, _ajustes_originales)
	assert_eq(feria_ajustes.ruta, "", "los de feria no se guardan en fichero")
	assert_eq(feria_ajustes.mano_dominante, AjustesJugador.MANO_DERECHA)
	_hasta_el_reto(feria)
	feria.desactivar()
	assert_eq(AjustesJugador.compartidos(), _ajustes_originales, "al salir, los suyos")
	assert_eq(_ajustes_originales.estatura_m, 1.55)
	assert_eq(_ajustes_originales.mano_dominante, AjustesJugador.MANO_IZQUIERDA)


# --- El visitante no puede salir ni llegar a menús avanzados -----------------------------------------

func test_ningun_boton_lleva_a_menus_avanzados() -> void:
	var feria := await _montar(true)
	var rig := _principal.get("rig") as RigAlumno
	var interfaz := _principal.get("interfaz") as InterfazSesion
	_hasta_el_reto(feria)
	watch_signals(rig)
	for accion in [MapaControles.ACCION_PAUSA, MapaControles.ACCION_MENU_MANO, MapaControles.ACCION_AYUDAS,
			MapaControles.ACCION_COGER_PANEL, MapaControles.ACCION_ACEPTAR, MapaControles.ACCION_ATRAS,
			MapaControles.ACCION_CAUDAL_MAS, MapaControles.ACCION_CAUDAL_MENOS, MapaControles.ACCION_ABANICO_MAS,
			MapaControles.ACCION_ABANICO_MENOS, MapaControles.ACCION_PRESION_MAS, MapaControles.ACCION_PRESION_MENOS]:
		rig._al_pedir_accion(accion)
	assert_false(interfaz.pausa_abierta(), "ni pausa")
	assert_false(interfaz.menu_mano_abierto(), "ni menú de mano")
	assert_false(GestorSesion.en_pausa())
	assert_false((_principal as Node).call("alternar_ayudas"), "ni apagar las ayudas")
	assert_signal_not_emitted(rig, "ajuste_pedido", "ni mover caudal, abanico ni presión")
	assert_true(feria.activo)
	assert_false(interfaz.menu.visible, "el menú de la práctica no se ve")
	assert_null(interfaz.menu.marco_activo(), "y no responde a Aceptar / Atrás / joystick")
	assert_false(interfaz.hay_menu_abierto())


func test_las_pantallas_de_feria_no_tienen_atajos_a_otros_menus() -> void:
	var feria := await _montar(true)
	var permitidos := {
		FlujoFeria.ESPERA: [],
		FlujoFeria.MANO: ["izquierda", "derecha"],
		FlujoFeria.TUTORIAL: ["saltar"],
		FlujoFeria.RETO: ["terminar"],
		FlujoFeria.EVALUANDO: [],
		FlujoFeria.RESULTADO: ["siguiente"],
	}
	for fase: StringName in permitidos:
		feria.pantallas.mostrar(fase)
		var esperados: Array = permitidos[fase]
		var reales: Array = feria.pantallas.botones.keys()
		reales.sort()
		esperados = esperados.duplicate()
		esperados.sort()
		assert_eq(reales, esperados, "botones de la fase %s" % fase)
		var botones := feria.pantallas.pantalla_actual.find_children("*", "BaseButton", true, false)
		assert_eq(botones.size(), esperados.size(), "ni un botón más en %s" % fase)


func test_sin_la_combinacion_no_se_sale() -> void:
	var feria := await _montar(true)
	watch_signals(EventBus)
	feria.combinacion_pc.segundos = 0.2
	# Dos botones de los tres durante mucho más que el tiempo: no vale.
	for i in 40:
		feria.combinacion_vr.actualizar({"izquierda:grip_click": true, "derecha:grip_click": true}, 0.5)
	# Recorre toda la partida pulsando lo que hay en pantalla.
	_hasta_el_reto(feria)
	await wait_seconds(0.6)
	assert_true(feria.activo, "sigue en modo feria")
	assert_true(_estado.activo)
	assert_signal_not_emitted(EventBus, "feria_pedida")


func test_con_la_combinacion_mantenida_se_sale_y_se_pide_volver_a_la_portada() -> void:
	var feria := await _montar(true)
	watch_signals(EventBus)
	feria.combinacion_pc.segundos = 0.3
	var evento := InputEventKey.new()
	evento.keycode = OS.find_keycode_from_string(_config.tecla_salida_escritorio)
	evento.physical_keycode = evento.keycode
	evento.pressed = true
	Input.parse_input_event(evento)
	Input.flush_buffered_events()
	await wait_until(func() -> bool: return not feria.activo, 3.0, 0.1)
	evento.pressed = false
	Input.parse_input_event(evento)
	Input.flush_buffered_events()
	assert_false(feria.activo, "mantenida unos segundos, sale")
	assert_false(_estado.activo, "y no vuelve a arrancar en feria")
	assert_signal_emitted_with_parameters(EventBus, "feria_pedida", [false])
	assert_eq(AjustesJugador.compartidos(), _ajustes_originales)
	assert_true(GestorSesion.historial_activo, "se vuelve a guardar lo normal")
	assert_false((_principal.get("interfaz") as InterfazSesion).menu.suspendido, "vuelve el menú de la práctica")


# --- Quitarse las gafas y emergencia ---------------------------------------------------------------

func test_quitarse_las_gafas_en_el_reto_vuelve_a_la_espera_con_todo_limpio() -> void:
	var feria := await _montar(true)
	_ahora = 5000.0
	feria.flujo.reloj = func() -> float: return _ahora
	_hasta_el_reto(feria)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	feria.flujo.gafas_cambiado(false)
	_ahora += _config.segundos_gafas_quitadas + 1.0
	feria.flujo.gafas_cambiado(true)
	assert_eq(feria.flujo.fase, FlujoFeria.ESPERA)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU, "la práctica se cancela")
	assert_false((_principal.get("interfaz") as InterfazSesion).pausa_abierta(), "sin menú de pausa a la vista")
	assert_eq(_estado.visitantes_hoy(), 1, "esa persona sí empezó el reto")
	assert_eq(_estado.mejor_nota_hoy(), EstadoFeria.SIN_NOTA, "pero sin nota no hay récord")


func test_la_tecla_de_emergencia_vuelve_a_la_espera() -> void:
	var feria := await _montar(true)
	_hasta_el_reto(feria)
	GestorSesion.forzar_menu()
	assert_eq(feria.flujo.fase, FlujoFeria.ESPERA)
	assert_true(feria.activo, "sigue en feria")


func test_el_tiempo_del_reto_acaba_la_practica_y_da_nota() -> void:
	var feria := await _montar(true)
	_hasta_el_reto(feria)
	feria.flujo.tiempo_reto_s = _config.segundos_reto - 0.05
	await wait_physics_frames(6)
	await wait_until(func() -> bool: return feria.flujo.fase == FlujoFeria.RESULTADO, 20.0, 0.1)
	assert_eq(feria.flujo.fase, FlujoFeria.RESULTADO, "a los 90 s se evalúa solo")
