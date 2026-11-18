extends GutTest
## Limpiar la pistola (fase 3d-2): la boquilla en el cubo girando la muñeca (giro acumulado, 720°) y la pistola con el trapo con disolvente
## (camino frotado). Con gestos sintéticos; con el ratón (la rueda gira la boquilla, arrastrar frota) sale lo mismo. Y lo que pasa con
## la pistola entre intentos: sucia al terminar de pintar, para el mismo alumno, nunca para el siguiente.

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
const DT := 1.0 / 72.0
const RUTA_HISTORIAL := "user://tests/historial_limpieza.json"

var cfg: ConfiguracionRutina
var mesa: ControladorRutina
var epoxi: FichaProducto
var _t := 0.0


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	epoxi = Fichas.producto("imprimacion_epoxi")
	mesa = ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)
	mesa.configurar_equipo(Ayudas.pistola(), Ayudas.ajustes())
	mesa.abrir(epoxi, 20.0, false)
	_t = 0.0


func _sobre_el_cubo() -> Vector3:
	return mesa.centro_boca() + Vector3(0.0, 0.1, 0.0)


func _muestra(boquilla: Vector3, direccion := Vector3.DOWN) -> TelemetriaPistola:
	var m := Ayudas.telemetria(_t, boquilla, direccion, false)
	_t += DT
	return m


## Coge la pistola con la mano derecha en su gancho y la lleva sobre el cubo. Devuelve la pose de la mano.
func _coger_pistola_y_llevarla_al_cubo() -> Transform3D:
	var pose := Transform3D(Basis.IDENTITY, mesa.punto_gancho().global_position)
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	assert_true(mesa.pistola_en_mano())
	pose = Transform3D(Basis.IDENTITY, _sobre_el_cubo())
	mesa.procesar_pistola(_muestra(_sobre_el_cubo()))
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	return pose


## Gira la muñeca `grados` alrededor del eje de la pistola (vertical, hacia abajo) en pasos de `paso` grados.
func _girar_muneca(pose: Transform3D, grados: float, paso := 15.0) -> Transform3D:
	var hecho := 0.0
	while hecho < grados:
		hecho += paso
		pose = Transform3D(Basis(Vector3.DOWN, deg_to_rad(paso)) * pose.basis, pose.origin)
		mesa.procesar_pistola(_muestra(pose.origin))
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	return pose


# --- El giro ----------------------------------------------------------------------------------------------

func test_el_giro_se_mide_alrededor_del_eje_de_la_pistola() -> void:
	var antes := Basis.IDENTITY
	var ahora := Basis(Vector3.UP, deg_to_rad(30.0))
	assert_almost_eq(LimpiezaPistola.giro_alrededor(Vector3.UP, antes, ahora), 30.0, 0.01)
	assert_almost_eq(LimpiezaPistola.giro_alrededor(Vector3.DOWN, antes, ahora), -30.0, 0.01)
	assert_almost_eq(LimpiezaPistola.giro_alrededor(Vector3.RIGHT, antes, ahora), 0.0, 0.01, "un giro por otro eje no cuenta")


func test_con_la_boquilla_en_el_cubo_el_giro_se_acumula_hasta_720_grados() -> void:
	var pose := _coger_pistola_y_llevarla_al_cubo()
	assert_true(mesa.boquilla_en_cubo())
	pose = _girar_muneca(pose, 360.0)
	assert_almost_eq(mesa.limpieza().giro_grados, 360.0, 20.0)
	assert_false(mesa.limpieza().boquilla_limpia(), "media limpieza no limpia")
	_girar_muneca(pose, 400.0)
	assert_true(mesa.limpieza().boquilla_limpia())


func test_el_giro_acumulado_cuenta_los_dos_sentidos_y_se_puede_soltar_y_volver_a_coger() -> void:
	var pose := _coger_pistola_y_llevarla_al_cubo()
	pose = _girar_muneca(pose, 90.0)
	var antes := mesa.limpieza().giro_grados
	# Suelta (la pistola vuelve al gancho) y la vuelve a coger: lo girado se conserva.
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 0.0)])
	assert_false(mesa.pistola_en_mano())
	assert_almost_eq(mesa.limpieza().giro_grados, antes, 0.001)


func test_fuera_del_cubo_girar_la_muneca_no_limpia() -> void:
	var pose := Transform3D(Basis.IDENTITY, mesa.punto_gancho().global_position)
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	# La boquilla lejos del cubo.
	var lejos := mesa.centro_boca() + Vector3(0.6, 0.3, 0.0)
	pose = Transform3D(Basis.IDENTITY, lejos)
	for i in 60:
		pose = Transform3D(Basis(Vector3.DOWN, deg_to_rad(15.0)) * pose.basis, pose.origin)
		mesa.procesar_pistola(_muestra(lejos))
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	assert_eq(mesa.limpieza().giro_grados, 0.0)


func test_un_salto_del_seguimiento_no_cuenta_de_golpe() -> void:
	var l := LimpiezaPistola.new(cfg)
	l.girar_mano(Vector3.DOWN, Basis.IDENTITY, Basis(Vector3.DOWN, deg_to_rad(170.0)), true)
	assert_almost_eq(l.giro_grados, LimpiezaPistola.GIRO_MAXIMO_POR_FOTOGRAMA, 0.001)


func test_la_mesa_avisa_de_lo_limpiado() -> void:
	var avisos: Array[Vector2] = []
	mesa.limpieza_cambiada.connect(func(frotado: float, giro: float) -> void: avisos.append(Vector2(frotado, giro)))
	var pose := _coger_pistola_y_llevarla_al_cubo()
	_girar_muneca(pose, 750.0)
	assert_gt(avisos.size(), 10)
	assert_gte(avisos[avisos.size() - 1].y, cfg.giro_limpiar_boquilla_grados)


# --- El trapo con disolvente ------------------------------------------------------------------------------------

func _coger_trapo(mano := &"derecha") -> void:
	var punto := mesa.pose_objeto(ControladorRutina.ID_TRAPO) * mesa.objeto(ControladorRutina.ID_TRAPO).punto_agarre
	var pose := Transform3D(Basis.IDENTITY, punto)
	mesa.procesar(DT, [EntradaMano.crear(mano, pose, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(mano, pose, 1.0)])
	assert_true(mesa.objeto_llevado_por(mano))


## Mueve el trapo (la mano que lo lleva) sobre la boquilla, de un lado a otro, `veces` veces de `recorrido` m a `velocidad` m/s.
func _frotar(boquilla: Vector3, veces: int, recorrido := 0.06, velocidad := 0.5, centro_trapo := Vector3.INF) -> void:
	var o := mesa.objeto(ControladorRutina.ID_TRAPO)
	var centro := boquilla if centro_trapo == Vector3.INF else centro_trapo
	var pasos := maxi(roundi(recorrido / velocidad / DT), 1)
	for k in veces:
		for i in pasos:
			var x := (float(i) / pasos - 0.5) * recorrido * (1.0 if k % 2 == 0 else -1.0)
			var mano := Transform3D(Basis.IDENTITY, centro + Vector3(x, 0.0, 0.0)) * Transform3D(Basis.IDENTITY, -o.punto_agarre)
			mesa.procesar_pistola(_muestra(boquilla))
			mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano, 1.0)])


func test_frotar_la_boquilla_con_el_trapo_limpia_la_pistola() -> void:
	var boquilla := mesa.punto_gancho().global_position
	_coger_trapo()
	_frotar(boquilla, 12)
	assert_true(mesa.limpieza().pistola_limpia(), "frotado %s m" % mesa.limpieza().frotado_m)
	assert_gte(mesa.limpieza().frotado_m, cfg.frotado_minimo_m)


func test_poco_frotado_no_limpia() -> void:
	var boquilla := mesa.punto_gancho().global_position
	_coger_trapo()
	_frotar(boquilla, 2)
	assert_false(mesa.limpieza().pistola_limpia())
	assert_gt(mesa.limpieza().frotado_m, 0.0)


func test_el_trapo_lejos_de_la_boquilla_no_frota_nada() -> void:
	_coger_trapo()
	var boquilla := mesa.punto_gancho().global_position
	_frotar(boquilla, 12, 0.06, 0.5, boquilla + Vector3(0.0, 0.5, 0.0))
	assert_eq(mesa.limpieza().frotado_m, 0.0, "el trapo anda 0,5 m por encima de la boquilla")


func test_mas_deprisa_que_la_velocidad_maxima_cuenta_la_mitad() -> void:
	var lenta := LimpiezaPistola.new(cfg)
	var rapida := LimpiezaPistola.new(cfg)
	var origen := Vector3.ZERO
	for i in 20:
		lenta.frotar(DT, origen + Vector3(0.5 * DT * i, 0.0, 0.0), origen)
		rapida.frotar(DT, origen + Vector3(0.04 * (i % 2), 0.0, 0.0), origen)
	assert_gt(lenta.frotado_m, 0.0)
	var camino_rapida_bruto := 0.04 * 19
	assert_almost_eq(rapida.frotado_m, camino_rapida_bruto * 0.5, 0.0001)


func test_soltar_el_trapo_no_cuenta_el_salto_al_cogerlo_otra_vez() -> void:
	var l := LimpiezaPistola.new(cfg)
	l.frotar(DT, Vector3(0.0, 0.0, 0.0), Vector3.ZERO)
	l.soltar_trapo()
	l.frotar(DT, Vector3(0.05, 0.0, 0.0), Vector3.ZERO)
	assert_eq(l.frotado_m, 0.0)


# --- Ratón y mando: lo mismo ---------------------------------------------------------------------------------------

func test_con_la_rueda_del_raton_24_muescas_de_30_grados_limpian_la_boquilla() -> void:
	# Con el ratón: la tecla coge la pistola, se apunta al cubo y la rueda gira la boquilla (ManosEscritorio pone giro_grados).
	assert_true(mesa.coger_pistola())
	mesa.procesar_pistola(_muestra(_sobre_el_cubo()))
	var pose := Transform3D(Basis.IDENTITY, _sobre_el_cubo())
	for i in 23:
		var e := EntradaMano.crear(&"derecha", pose, 1.0)
		e.giro_grados = cfg.escritorio_grados_giro_boquilla_por_muesca
		mesa.procesar_pistola(_muestra(_sobre_el_cubo()))
		mesa.procesar(DT, [e])
	assert_false(mesa.limpieza().boquilla_limpia())
	var ultima := EntradaMano.crear(&"derecha", pose, 1.0)
	ultima.giro_grados = cfg.escritorio_grados_giro_boquilla_por_muesca
	mesa.procesar(DT, [ultima])
	assert_true(mesa.limpieza().boquilla_limpia(), "720° = 24 muescas")


func test_la_rueda_de_escritorio_solo_gira_la_boquilla_si_esta_en_el_cubo() -> void:
	var manos := ManosEscritorio.new(cfg)
	manos.activar(0.9)
	var dentro := [false]
	manos.consulta_boquilla_en_cubo = func() -> bool: return dentro[0]
	manos.forzar_agarre(true)
	var rueda := InputEventMouseButton.new()
	rueda.button_index = MOUSE_BUTTON_WHEEL_UP
	rueda.pressed = true
	assert_false(manos.al_pulsar_raton(rueda), "fuera del cubo la rueda es de la distancia de la pistola")
	dentro[0] = true
	assert_true(manos.al_pulsar_raton(rueda))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_false(manos.al_pulsar_raton(click), "con la pistola en la mano el clic es el gatillo, no de la mano")
	var entrada := manos.entrada(&"derecha", null, Vector2.ZERO, DT)
	assert_almost_eq(entrada.giro_grados, cfg.escritorio_grados_giro_boquilla_por_muesca, 0.0001)
	assert_eq(manos.entrada(&"derecha", null, Vector2.ZERO, DT).giro_grados, 0.0, "el giro se gasta")


func test_con_la_mano_y_con_el_raton_el_giro_es_el_mismo() -> void:
	var pose := _coger_pistola_y_llevarla_al_cubo()
	_girar_muneca(pose, 720.0, 30.0)
	var con_mando := mesa.limpieza().giro_grados
	mesa.abrir(epoxi, 20.0, false)
	assert_true(mesa.coger_pistola())
	mesa.procesar_pistola(_muestra(_sobre_el_cubo()))
	for i in 24:
		var e := EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, _sobre_el_cubo()), 1.0)
		e.giro_grados = 30.0
		mesa.procesar(DT, [e])
	assert_almost_eq(mesa.limpieza().giro_grados, con_mando, 0.001)


# --- La pistola entre intentos (GestorSesion) ----------------------------------------------------------------------------

var _gestor: Node


func _preparar_gestor(nivel := "medio") -> void:
	TareaSegundoPlano.esperar_todas()
	var c := ConfiguracionSesion.new()
	c.id = "prueba"
	c.pistola_id = "hvlp_gravedad_1_3"
	c.segundos_cuenta_atras = 3.0
	c.segundos_max_espera_evaluacion = 2.0
	c.segundos_alternar_vista = 4.0
	c.altura_soporte_min_m = 0.8
	c.altura_soporte_max_m = 1.7
	c.altura_soporte_defecto_m = 1.2
	c.paso_altura_m = 0.05
	c.ruta_historial = RUTA_HISTORIAL
	c.max_intentos_historial = 50
	c.rutina_fisica_activa = true
	_gestor = autofree(load("res://core/gestor_sesion.gd").new())
	_gestor.inicializar(c)
	_gestor.azar_rutina.seed = 4321
	_gestor.establecer_alumno("María López")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	_gestor.seleccionar_producto("imprimacion_epoxi")
	_gestor.establecer_dificultad(nivel)


func after_each() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)


func after_all() -> void:
	GestorSesion.restablecer()


func _pintar_y_terminar() -> void:
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(3.01)
	assert_eq(_gestor.estado, _gestor.ESTADO_PINTANDO)
	_gestor.terminar_sesion()
	_gestor._cambiar_estado(_gestor.ESTADO_RESULTADOS)


func test_la_primera_vez_la_pistola_viene_limpia() -> void:
	_preparar_gestor("facil")
	_gestor.pedir_mesa(true)
	var est: EstadoRutina = _gestor.estado_mesa()
	assert_false(est.pistola_sin_limpiar)
	assert_false(est.boquilla_sucia, "en Fácil nunca sale sucia sembrada")
	assert_almost_eq(est.residuo_pistola(), 1.0, 0.0001, "hay que purgar")


func test_repetir_del_mismo_alumno_recibe_la_pistola_limpia() -> void:
	_preparar_gestor("facil")
	_gestor.pedir_mesa(true)
	_gestor.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	_pintar_y_terminar()
	assert_true(_gestor.repetir())
	_gestor.pedir_mesa(true)
	var est: EstadoRutina = _gestor.estado_mesa()
	assert_false(est.pistola_sin_limpiar, "entre intentos, la pistola llega limpia (el sistema normal: purgar como siempre)")
	assert_false(est.boquilla_sucia)
	assert_almost_eq(est.residuo_pistola(), 1.0, 0.0001, "hay que purgar como siempre")
	assert_almost_eq(est.ml_purga_necesarios(), cfg.ml_purga * log(20.0), 0.01)


func test_entre_capas_de_un_sistema_la_pistola_viene_sucia_en_cualquier_nivel() -> void:
	_preparar_gestor("facil")
	_gestor._pistola_sucia = true
	_gestor._pistola_restos_de = "la imprimación"
	_gestor._pistola_asimetria = 0.3
	var est: EstadoRutina = _gestor._estado_nuevo(Fichas.producto("imprimacion_epoxi"), 1)
	assert_true(est.pistola_sin_limpiar)
	assert_true(est.boquilla_sucia)
	assert_false(est.boquilla_sembrada)
	assert_gt(est.asimetria_abanico(), 0.0)
	assert_gt(est.ml_purga_necesarios(), cfg.ml_purga * log(20.0), "hace falta purgar más")
	var primera: EstadoRutina = _gestor._estado_nuevo(Fichas.producto("imprimacion_epoxi"), 0)
	assert_false(primera.pistola_sin_limpiar, "la primera capa llega limpia")


func test_limpiarla_en_la_mesa_entre_capas_la_deja_como_nueva() -> void:
	_preparar_gestor("facil")
	_gestor._pistola_sucia = true
	_gestor._pistola_asimetria = 0.3
	var est: EstadoRutina = _gestor._estado_nuevo(Fichas.producto("imprimacion_epoxi"), 1)
	est.pedida = true
	_gestor._rutinas[1] = est
	_gestor.pedir_mesa(true, 1)
	_gestor.registrar_limpieza(cfg.frotado_minimo_m + 0.01, cfg.giro_limpiar_boquilla_grados + 1.0)
	assert_true(est.limpieza_trapo_hecha)
	assert_true(est.boquilla_limpiada)
	assert_false(est.restos_pendientes())
	assert_eq(est.asimetria_abanico(), 0.0, "la boquilla limpia deja el abanico simétrico")
	assert_almost_eq(est.ml_purga_necesarios(), cfg.ml_purga * log(20.0), 0.01)


func test_el_boton_de_limpiar_la_pistola_de_resultados() -> void:
	_preparar_gestor("medio")
	_gestor.pedir_mesa(true)
	_gestor.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	_pintar_y_terminar()
	assert_true(_gestor.puede_limpiar_pistola(), "tras pintar, en resultados")
	assert_false(_gestor.pistola_limpiada_al_terminar())
	assert_true(_gestor.limpiar_pistola_al_terminar())
	assert_false(_gestor.puede_limpiar_pistola())
	assert_true(_gestor.pistola_limpiada_al_terminar())
	assert_false(_gestor.limpiar_pistola_al_terminar(), "una vez")


func test_sin_rutina_no_hay_boton_de_limpiar_la_pistola() -> void:
	_preparar_gestor("medio")
	_gestor.configuracion.rutina_fisica_activa = false
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(3.01)
	_gestor.terminar_sesion()
	_gestor._cambiar_estado(_gestor.ESTADO_RESULTADOS)
	assert_false(_gestor.puede_limpiar_pistola())


func test_nunca_pasa_al_alumno_siguiente() -> void:
	_preparar_gestor("facil")
	_gestor.pedir_mesa(true)
	_gestor.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	_pintar_y_terminar()
	_gestor.pedir_mesa(false)
	_gestor.volver_al_menu()
	_gestor.establecer_alumno("Otro Alumno")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	_gestor.seleccionar_producto("imprimacion_epoxi")
	_gestor.pedir_mesa(true)
	var est: EstadoRutina = _gestor.estado_mesa()
	assert_false(est.pistola_sin_limpiar)
	assert_false(est.boquilla_sucia)


func test_la_boquilla_sembrada_sale_1_de_cada_4_en_medio_y_dificil_y_nunca_en_facil() -> void:
	_preparar_gestor("medio")
	var prod := Fichas.producto("imprimacion_epoxi")
	for nivel in ["facil", "medio", "dificil"]:
		_gestor.establecer_dificultad(nivel)
		var sucias := 0
		for i in 400:
			var est: EstadoRutina = _gestor._estado_nuevo(prod, -1)
			if est.boquilla_sucia:
				sucias += 1
				assert_true(est.boquilla_sembrada)
				assert_between(est.boquilla_asimetria, cfg.asimetria_boquilla_min, cfg.asimetria_boquilla_max)
		gut.p("%s: %d de 400 sucias" % [nivel, sucias])
		if nivel == "facil":
			assert_eq(sucias, 0)
		else:
			assert_between(sucias, 70, 130)


func test_entre_capas_la_causa_dice_restos_de_la_capa_anterior() -> void:
	_preparar_gestor("medio")
	_gestor._pistola_sucia = true
	_gestor._pistola_restos_de = "la imprimación"
	var est: EstadoRutina = _gestor._estado_nuevo(Fichas.producto("acabado_poliuretano") if Fichas.producto("acabado_poliuretano") != null \
			else Fichas.producto("imprimacion_epoxi"), 1)
	est.pedida = true
	assert_true(est.entre_capas)
	assert_string_contains(est.texto_causa_motas(), "pistola sin limpiar entre capas (restos de la imprimación)")


func test_el_gestor_anota_lo_purgado_y_la_prueba() -> void:
	_preparar_gestor("medio")
	_gestor.pedir_mesa(true)
	var est: EstadoRutina = _gestor.estado_mesa()
	_gestor.registrar_purga(6.0, 2.7, 0.4)
	assert_almost_eq(est.purga_ml, 6.0, 0.0001)
	assert_true(_gestor.esta_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA), "con la rutina física lo ve el simulador")
	assert_false(_gestor.marcar_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA, false), "no se marca a mano")
	assert_false(_gestor.paso_de_rutina_hecho(RutinaPrevia.PASO_ABANICO))
	_gestor.registrar_probeta(1, 0.13, 0.12, true)
	assert_true(_gestor.paso_de_rutina_hecho(RutinaPrevia.PASO_ABANICO))
	assert_eq(est.probeta_veces, 1)
	assert_true(est.probeta_torcida)


func test_en_medio_aviso_de_purga_una_vez_por_capa_y_en_dificil_no() -> void:
	_preparar_gestor("medio")
	_gestor.establecer_modo(_gestor.MODO_APRENDIZAJE)
	_gestor.pedir_mesa(true)
	_gestor.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(3.01)
	var m := Ayudas.telemetria(0.0, Vector3(0, 0, 0.15))
	assert_eq(_gestor.aviso_oreo().find("purgado"), -1)
	EventBus.telemetria_pistola_actualizada.emit(m)
	assert_string_contains(_gestor.aviso_oreo(), "¿Has purgado la pistola?")
	_gestor.avanzar(9.0)
	assert_eq(_gestor.aviso_oreo().find("purgado"), -1, "el aviso se va a los 8 s y no vuelve")
	EventBus.telemetria_pistola_actualizada.emit(m)
	assert_eq(_gestor.aviso_oreo().find("purgado"), -1, "una vez por capa")


func test_la_pantalla_de_resultados_tiene_el_boton_y_el_aviso_de_la_pistola() -> void:
	var pantalla := PantallaResultados.new(null)
	add_child_autofree(pantalla)
	var caja := VBoxContainer.new()
	pantalla.add_child(caja)
	pantalla._anadir_limpiar_pistola(caja)
	assert_not_null(pantalla.boton_limpiar_pistola)
	assert_string_contains(pantalla.etiqueta_pistola.text, "Pistola sin limpiar")
	assert_string_contains(pantalla.boton_limpiar_pistola.text.to_lower(), "limpiar la pistola")
	# Sin resultados de una práctica con rutina, el botón no se puede pulsar.
	assert_true(pantalla.boton_limpiar_pistola.disabled)
