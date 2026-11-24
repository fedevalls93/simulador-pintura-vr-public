extends GutTest
## La mesa de preparación en la escena principal de verdad (core/principal.tscn, sin gafas): se ve en «Antes de pintar» y no en otro
## sitio, la pistola cuelga de su gancho y vuelve a la mano al empezar la cuenta atrás, no se dibuja nada nuevo pintando, y se hace
## la rutina entera con las manos del ratón (mezclar y medir) hasta pintar con la mezcla del alumno.

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_rutina_escena.json"
const CARPETA_RECUPERACION := "user://tests/recuperacion_rutina_escena"
const DT := 1.0 / 72.0

var _vista: SubViewport
var _principal: Node3D
var _rig: RigAlumno
var _mesa: ControladorRutina
var _pistola: Pistola
var _interfaz: InterfazSesion
var _resolucion_cpu := 0
var _ajustes_pintura: AjustesPintura


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 3.0
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	config.practica_rapida = false
	config.segundos_max_espera_preparacion = 0.0
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	_ajustes_pintura = AjustesPintura.por_defecto()
	_resolucion_cpu = _ajustes_pintura.resolucion_maxima_cpu
	_ajustes_pintura.resolucion_maxima_cpu = 64


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	GestorSesion.azar_rutina.seed = 7
	AjustesJugador.establecer_compartidos(AjustesJugador.new(ConfiguracionJugador.por_defecto(), ""))
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_interfaz = _principal.get_node("InterfazSesion") as InterfazSesion
	_interfaz.mostrar_panel_profesor = false
	_vista.add_child(_principal)
	await wait_physics_frames(3)
	_rig = _principal.get("rig")
	_mesa = _principal.get("rutina")
	_pistola = _principal.get("pistola")
	# Si un intento anterior dejó su guardado, la escena ofrece recuperarlo: aquí no interesa.
	GestorSesion.descartar_intento_recuperable()
	GestorSesion.establecer_alumno("María López")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.seleccionar_producto("imprimacion_epoxi")
	GestorSesion.establecer_dificultad("medio")


func after_each() -> void:
	# Una práctica a medias deja su guardado de recuperación: se anula para que el test siguiente no encuentre «intento por recuperar».
	if GestorSesion.practica_en_marcha():
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	if is_instance_valid(_principal):
		_principal.queue_free()
		await wait_physics_frames(2)
	_principal = null
	AjustesJugador.establecer_compartidos(null)


func _abrir_equipo() -> void:
	_interfaz.menu.mostrar_equipo()
	await wait_physics_frames(2)


## El alumno ha vertido esos ml en el depósito de la pistola (lo que le cuenta la mesa a GestorSesion).
func _echar_en_el_deposito(base: float, endurecedor: float) -> void:
	GestorSesion.registrar_recipientes({"vaso": {}, "deposito": {ModeloMezcla.BASE: base, ModeloMezcla.ENDURECEDOR: endurecedor},
			"deposito_previo_ml": 0.0})


func test_la_mesa_solo_se_ve_en_antes_de_pintar() -> void:
	assert_false(_mesa.abierta, "en el menú de la pieza no hay mesa")
	_interfaz.menu.ir_a_paso(MenuSesion.PASO_PINTURA)
	await wait_physics_frames(2)
	assert_false(_mesa.abierta, "ni en el paso de la pintura del asistente")
	await _abrir_equipo()
	assert_true(_mesa.abierta, "en «Antes de pintar» sí")
	assert_gt(CosteEscena.contar(_mesa).mallas, 5)
	_interfaz.menu.ir_a_paso(MenuSesion.PASO_PINTURA)
	await wait_physics_frames(2)
	assert_false(_mesa.abierta, "al salir de la pantalla se oculta")
	assert_eq(CosteEscena.contar(_mesa).mallas, 0)


func test_la_pistola_empieza_colgada_en_su_gancho_y_vuelve_a_la_mano_con_la_cuenta_atras() -> void:
	await _abrir_equipo()
	assert_true(_pistola.esta_colgada())
	assert_eq(_pistola.get_parent(), _mesa.punto_gancho(), "cuelga del gancho de la mesa")
	assert_eq(_rig.obtener_apertura_gatillo(), 0.0)
	assert_true(GestorSesion.iniciar_sesion())
	await wait_physics_frames(2)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_CUENTA_ATRAS)
	assert_false(_mesa.abierta, "la mesa se oculta al empezar la cuenta atrás")
	assert_false(_pistola.esta_colgada(), "la pistola vuelve a la mano")
	assert_eq(_pistola.get_parent(), _rig.obtener_anclaje_herramienta(), "en el anclaje de la mano, como siempre")
	assert_eq(CosteEscena.contar(_mesa).mallas, 0)


func test_pintando_no_se_dibuja_nada_nuevo() -> void:
	await _abrir_equipo()
	_mesa.procesar(DT, [])
	GestorSesion.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	GestorSesion.iniciar_sesion()
	GestorSesion.avanzar(3.1)
	await wait_physics_frames(3)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	assert_eq(CosteEscena.contar(_mesa).mallas, 0, "pintando, la mesa no dibuja ni una malla")
	assert_eq(CosteEscena.contar(_mesa).triangulos, 0)


func test_la_mesa_se_pone_en_la_pared_izquierda_bajo_el_cartel_sea_cual_sea_la_mano() -> void:
	await _abrir_equipo()
	var cabina := _principal.get("cabina") as Cabina
	var cartel := cabina.obtener_punto_cartel()
	var centro := _mesa.centro_mesa()
	var cfg := _mesa.configuracion
	assert_almost_eq(centro.x, cartel.origin.x + cfg.desplazamiento_cartel_m, 0.001, "centrada bajo el cartel")
	assert_almost_eq(centro.z, cartel.origin.z + cfg.distancia_pared_mesa_m + cfg.tamano_mesa_m.y * 0.5, 0.001, "pegada a la pared del cartel")
	assert_almost_eq(centro.y, cfg.altura_mesa_m, 0.001)
	assert_lt(centro.z, cabina.obtener_punto_alumno().origin.z, "a la izquierda del alumno que mira a la pieza")
	# Con la pistola en la otra mano la mesa no se mueve: se espeja lo de encima y el lado del gancho.
	var gancho_derecha := _mesa.punto_gancho().global_position
	_principal.call("establecer_mano_pistola", "izquierda")
	assert_eq(_mesa.centro_mesa(), centro, "el puesto sigue en el mismo sitio")
	assert_almost_eq(_mesa.punto_gancho().global_position.x - centro.x, -(gancho_derecha.x - centro.x), 0.001, "pero el gancho pasa al otro lado")


func test_sin_gafas_la_camara_de_antes_de_pintar_se_acerca_al_puesto_de_la_pared() -> void:
	await _abrir_equipo()
	var camara := _rig.obtener_camara()
	var centro := _mesa.centro_mesa()
	assert_lt(camara.global_position.distance_to(centro), 1.2, "se acerca a la mesa")
	var hacia := (centro - camara.global_position).normalized()
	assert_gt((-camara.global_transform.basis.z).dot(hacia), 0.9, "y la mira")
	assert_gt(camara.global_position.z, centro.z, "desde el lado del alumno, no desde detrás de la pared")


func test_sin_gafas_las_manos_son_el_raton_y_la_pistola_no_pinta_colgada() -> void:
	await _abrir_equipo()
	assert_false(_rig.es_vr())
	var derecha := _rig.entrada_mano(&"derecha")
	assert_eq(derecha.mano, &"derecha")
	assert_almost_eq(derecha.pose.origin.y, _mesa.altura_tapa_m() + _mesa.configuracion.escritorio_altura_inicial_m, 0.001,
			"la mano del ratón flota sobre la mesa")
	assert_eq(derecha.agarre, 0.0)
	# Un clic del ratón no dispara la pistola colgada.
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	_rig.get_node("Escritorio")._al_pulsar_raton(clic)
	assert_eq(_rig.obtener_apertura_gatillo(), 0.0, "el clic es de la mano, no del gatillo")


func test_la_mesa_de_rellenar_se_abre_pintando_con_la_pistola_colgada() -> void:
	await _abrir_equipo()
	GestorSesion.registrar_mezcla(30.0, 10.0, 0.0, 0.0)
	_echar_en_el_deposito(30.0, 10.0)
	GestorSesion.iniciar_sesion()
	GestorSesion.avanzar(3.1)
	await wait_physics_frames(3)
	assert_true(GestorSesion.puede_rellenar())
	assert_eq(_pistola.deposito_ml(), 40.0, "lo que se vertió en el depósito es lo que lleva la pistola")
	var panel := _interfaz.menu.pantalla_actual as PantallaPintando
	assert_not_null(panel.boton_rellenar, "el panel ofrece «Rellenar»")
	assert_false(panel.aviso_relleno.visible, "sin la mesa abierta, no hay aviso")
	panel.boton_rellenar.button_pressed = true
	await wait_physics_frames(3)
	assert_true(_mesa.abierta, "con el reloj en marcha, la mesa a la vista")
	assert_true(panel.aviso_relleno.visible, "el panel avisa de que hay que ir al puesto de la pared")
	assert_string_contains(panel.aviso_relleno.text, "puesto")
	assert_true(_pistola.esta_colgada(), "la pistola, parada en su gancho")
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	GestorSesion.registrar_mezcla(100.0, 33.0, 0.0, 0.0)
	_echar_en_el_deposito(100.0, 33.0)
	panel.boton_rellenar.button_pressed = false
	await wait_physics_frames(3)
	assert_false(_mesa.abierta)
	assert_false(panel.aviso_relleno.visible, "y el aviso se quita al cerrar")
	assert_false(_pistola.esta_colgada())
	assert_eq(_pistola.deposito_ml(), 40.0 + 133.0, "lo que se vierte en el depósito al rellenar se suma a lo que quedaba")


func test_el_tablero_de_antes_de_pintar_marca_lo_que_ve_hecho() -> void:
	await _abrir_equipo()
	var pantalla := _interfaz.menu.pantalla_actual as PantallaEquipo
	assert_true(pantalla.botones_paso.has(RutinaPrevia.PASO_MEZCLA))
	assert_true(pantalla.botones_paso.has(RutinaPrevia.PASO_VISCOSIDAD))
	assert_eq(pantalla.estado_paso(RutinaPrevia.PASO_MEZCLA), RutinaPrevia.Estado.INFO, "sin mezclar, sin marca")
	GestorSesion.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	await get_tree().process_frame
	assert_eq(pantalla.estado_paso(RutinaPrevia.PASO_MEZCLA), RutinaPrevia.Estado.BIEN, "mezclado, ✓")
	assert_true((pantalla.botones_paso[RutinaPrevia.PASO_MEZCLA] as Button).text.begins_with("✓"))
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	pantalla.refrescar()
	assert_eq(pantalla.estado_paso(RutinaPrevia.PASO_MEZCLA), RutinaPrevia.Estado.INFO, "en examen, sin marcas")


func test_rutina_entera_con_las_manos_del_raton_y_se_pinta_con_la_mezcla_del_alumno() -> void:
	await _abrir_equipo()
	# Mezcla con las manos (las entradas de las manos del ratón, fabricadas por el rig): se coge la lata y se vierte en el vaso.
	var lata := _mesa.objeto(ControladorRutina.ID_LATA_BASE)
	var punto := _mesa.pose_objeto(ControladorRutina.ID_LATA_BASE) * lata.punto_agarre
	var cfg := _mesa.configuracion
	var mano := Transform3D(Basis.IDENTITY, punto)
	_mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano, 0.0), EntradaMano.crear(&"izquierda", Transform3D.IDENTITY, 0.0)])
	_mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano, 1.0), EntradaMano.crear(&"izquierda", Transform3D.IDENTITY, 0.0)])
	var base_inclinada := Basis(Vector3.BACK, -deg_to_rad(90.0))
	var pico := Vertido.punto_pico(Transform3D(base_inclinada, Vector3.ZERO), cfg.radio_lata_m, cfg.alto_lata_m)
	var objetivo := Transform3D(base_inclinada, _mesa.centro_vaso() + Vector3(0.0, 0.12, 0.0) - pico)
	var mano_vertiendo := objetivo * lata.desfase.affine_inverse()
	for k in roundi(6.0 / DT):
		_mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano_vertiendo, 1.0), EntradaMano.crear(&"izquierda", Transform3D.IDENTITY, 0.0)])
	var estado := GestorSesion.estado_mesa()
	assert_gt(estado.base_ml, 100.0, "la lata ha echado en el vaso (la mesa se lo cuenta a GestorSesion por señales)")
	assert_gt(estado.viscosidad_s, 0.0)
	assert_true(GestorSesion.paso_de_rutina_hecho(RutinaPrevia.PASO_MEZCLA) == false, "sin endurecedor aún no está hecha la mezcla")
	# El depósito de la pistola se llena a mano: el vaso se coge y se vierte en su boca (la pistola cuelga del gancho con la taza hacia arriba).
	var boca := _mesa.pose_boca_deposito().origin
	var mano_vaso := GestosMesa.verter(_mesa, ControladorRutina.ID_VASO, 140.0, boca + Vector3(0.0, 0.04, 0.0), 12.0)
	GestosMesa.soltar(_mesa, &"derecha", mano_vaso)
	var echado := GestorSesion.estado_mesa().deposito_mesa_ml()
	assert_gt(echado, 100.0, "el vaso ha echado su mezcla en el depósito (la mesa se lo cuenta a GestorSesion por señales)")
	# Se empieza a pintar: la pintura recibe la viscosidad de ESA mezcla y el depósito, sus ml.
	GestorSesion.iniciar_sesion()
	GestorSesion.avanzar(3.1)
	await wait_physics_frames(2)
	var rutina := GestorSesion.estado_rutina_actual()
	assert_true(rutina.pedida)
	assert_almost_eq(_pistola.deposito_ml(), echado, 0.01, "la pistola lleva lo que el alumno vertió en su depósito")
	assert_almost_eq(rutina.deposito_ml, rutina.base_ml - rutina.vaso_ml, 0.5, "y lo que sobró en el vaso se anota")
	assert_almost_eq(GestorSesion.producto_de_sesion().viscosidad_ford4_s, rutina.viscosidad_s, 0.0001)


# --- Coger la pistola con cada mano, y que el gancho esté al alcance (arreglos de la mesa, 2.ª tanda) --------------------------

## Alcance desde donde se trabaja (ColocacionPuesto, con las medidas de data/rutina/: hombros a ±20 cm y 20 cm bajo los ojos, brazo de 70 cm): el alumno
## de 1,70 m (data/jugador/) de pie a 25 cm del borde de la mesa. Todo en el marco del puesto.
func test_el_gancho_esta_al_alcance_del_alumno_desde_su_sitio_con_la_pistola_en_cada_mano() -> void:
	await _abrir_equipo()
	var cfg := _mesa.configuracion
	var jugador := ConfiguracionJugador.por_defecto()
	var ojos := jugador.estatura_defecto_m * jugador.proporcion_ojos_estatura
	for mano in ["derecha", "izquierda"]:
		_principal.establecer_mano_pistola(mano)
		await wait_physics_frames(2)
		var marco := _mesa.marco_puesto()
		var agarre: Vector3 = marco.affine_inverse() * _mesa.objeto(ControladorRutina.ID_PISTOLA).punto_agarre_global()
		var boca: Vector3 = marco.affine_inverse() * _mesa.pose_boca_deposito().origin
		var hombro_pistola := ColocacionPuesto.hombro(cfg, ojos, mano == "derecha")
		assert_true(ColocacionPuesto.alcanza(cfg, hombro_pistola, agarre),
				"pistola en la %s: la mano de la pistola llega al gancho sin dar un paso (%.2f m del hombro)" % [mano, hombro_pistola.distance_to(agarre)])
		assert_true(ColocacionPuesto.alcanza(cfg, hombro_pistola, boca),
				"y a la boca del depósito, para verter el vaso con esa mano (%.2f m)" % hombro_pistola.distance_to(boca))
		# El gancho está del lado de la pistola, en la pared del puesto, y la boca de la taza no pasa de la altura que alcanza el ratón.
		assert_eq(agarre.x > 0.0, mano == "derecha", "pistola en la %s: el gancho, de ese lado" % mano)
		assert_lt(boca.y, cfg.altura_mesa_m + cfg.escritorio_altura_max_m, "la boca se alcanza con la mano del ratón (Mayús + rueda)")


func test_con_cada_mano_se_coge_y_se_cuelga_la_pistola_en_la_escena_de_verdad() -> void:
	await _abrir_equipo()
	for mano in ["derecha", "izquierda"]:
		_principal.establecer_mano_pistola(mano)
		await wait_physics_frames(2)
		var propia := StringName(mano)
		var otra := &"izquierda" if propia == &"derecha" else &"derecha"
		var punto := _mesa.objeto(ControladorRutina.ID_PISTOLA).punto_agarre_global()
		assert_true(_pistola.esta_colgada())
		assert_eq(_pistola.get_parent(), _mesa.punto_gancho(), "%s: colgada del gancho" % mano)
		# Con la otra mano no se coge.
		_mesa.procesar(DT, [EntradaMano.crear(otra, Transform3D(Basis.IDENTITY, punto), 0.0)])
		_mesa.procesar(DT, [EntradaMano.crear(otra, Transform3D(Basis.IDENTITY, punto), 1.0)])
		assert_true(_pistola.esta_colgada(), "%s: con la otra mano, no" % mano)
		_mesa.procesar(DT, [EntradaMano.crear(otra, Transform3D(Basis.IDENTITY, punto), 0.0)])
		# Con la suya, sí: la pistola pasa a la mano y puede disparar.
		_mesa.procesar(DT, [EntradaMano.crear(propia, Transform3D(Basis.IDENTITY, punto), 0.0)])
		_mesa.procesar(DT, [EntradaMano.crear(propia, Transform3D(Basis.IDENTITY, punto), 1.0)])
		assert_false(_pistola.esta_colgada(), "%s: con su mano, la coge" % mano)
		assert_eq(_pistola.get_parent(), _rig.obtener_anclaje_herramienta())
		# Y se cuelga al soltar el agarre.
		_mesa.procesar(DT, [EntradaMano.crear(propia, Transform3D(Basis.IDENTITY, punto), 0.0)])
		assert_true(_pistola.esta_colgada(), "%s: al soltar, vuelve al gancho" % mano)
		assert_eq(_pistola.get_parent(), _mesa.punto_gancho())


func test_el_cartel_y_la_guia_de_la_mesa_siguen_el_nivel_y_el_modo_de_la_escena() -> void:
	GestorSesion.establecer_dificultad("facil")
	await _abrir_equipo()
	assert_eq(_mesa.modo_guia, ConfiguracionRutina.GUIA_COMPLETA, "Fácil: guía completa")
	assert_string_contains(_mesa.estado_visual()["cartel"], "tecla G", "sin gafas el cartel dice G")
	_mesa.procesar(1.0, [])
	assert_eq(_mesa.paso_guia(), GuiaRutina.PASO_MEZCLAR)
	GestorSesion.establecer_dificultad("dificil")
	_interfaz.menu.ir_a_paso(MenuSesion.PASO_PINTURA)
	await wait_physics_frames(2)
	await _abrir_equipo()
	assert_eq(_mesa.modo_guia, ConfiguracionRutina.GUIA_NINGUNA, "Difícil: sin guía")
	_mesa.procesar(1.0, [])
	assert_eq(_mesa.paso_guia(), &"", "y sin paso que enseñar")
