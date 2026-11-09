extends GutTest
## La velocidad correcta se recalcula al momento cuando el alumno cambia el equipo o el producto
## (GestorSesion + EventBus), y los criterios de la práctica la llevan puesta. Con fichas reales de data/.

const RUTA_HISTORIAL := "user://tests/historial_velocidad_equipo.json"

var _cambios: Array[float] = []


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)


func after_all() -> void:
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	_poner_equipo_de_serie()
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_poner_equipo_de_serie()
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.seleccionar_producto("acabado_poliuretano")
	_cambios.clear()


func after_each() -> void:
	GestorSesion.restablecer()


func _poner_equipo_de_serie() -> void:
	EventBus.boquilla_cambiada.emit(1.3)
	EventBus.presion_aire_cambiada.emit(2.0)
	EventBus.reguladores_cambiados.emit(1.0, 1.0)


func _esperada(equipo: EquipoPulverizacion) -> float:
	var criterios := Fichas.criterios("por_defecto")
	return VelocidadCorrecta.para_criterios(Fichas.producto("acabado_poliuretano"), GestorSesion.pistola, equipo, criterios)


func test_la_velocidad_correcta_es_la_del_equipo_de_serie_y_los_criterios_la_llevan() -> void:
	var v := GestorSesion.velocidad_correcta_m_s()
	assert_gt(v, 0.0)
	var serie := EquipoPulverizacion.new()
	serie.boquilla_mm = 1.3
	serie.presion_bar = 2.0
	assert_almost_eq(v, _esperada(serie), 1e-6)
	var criterios := GestorSesion.criterios_practica(Fichas.pieza("panel_plano"))
	assert_almost_eq(criterios.velocidad_correcta_m_s, v, 1e-6, "los criterios de la práctica llevan la velocidad correcta")
	assert_almost_eq(criterios.velocidad_optima_min_m_s, v * (1.0 - criterios.velocidad_tolerancia_pct / 100.0), 1e-6)
	assert_almost_eq(criterios.velocidad_optima_max_m_s, v * (1.0 + criterios.velocidad_tolerancia_pct / 100.0), 1e-6)


func test_al_cambiar_boquilla_caudal_abanico_o_presion_se_recalcula_al_momento() -> void:
	GestorSesion.velocidad_correcta_cambiada.connect(func(v: float) -> void: _cambios.append(v))
	var criterios := GestorSesion.criterios_practica(Fichas.pieza("panel_plano"))
	var v0 := GestorSesion.velocidad_correcta_m_s()

	EventBus.boquilla_cambiada.emit(1.5)
	var v_boquilla := GestorSesion.velocidad_correcta_m_s()
	assert_gt(v_boquilla, v0, "una boquilla más grande da más caudal: la velocidad buena sube")
	assert_almost_eq(v_boquilla, v0 * pow(1.5 / 1.3, 2.0), 0.001 * v0, "el caudal crece con la sección")
	assert_almost_eq(criterios.velocidad_correcta_m_s, v_boquilla, 1e-6, "el mismo objeto de criterios, ya con la velocidad nueva")
	EventBus.boquilla_cambiada.emit(1.3)

	EventBus.reguladores_cambiados.emit(0.5, 1.0)
	assert_almost_eq(GestorSesion.velocidad_correcta_m_s(), v0 * 0.5, 0.001 * v0, "con la mitad de caudal, la mitad de velocidad")
	EventBus.reguladores_cambiados.emit(1.0, 0.5)
	assert_almost_eq(GestorSesion.velocidad_correcta_m_s(), v0 * 2.0, 0.001 * v0, "con la mitad de abanico, las pasadas van más juntas: el doble")
	EventBus.reguladores_cambiados.emit(1.0, 1.0)

	EventBus.presion_aire_cambiada.emit(3.0)
	assert_lt(GestorSesion.velocidad_correcta_m_s(), v0, "con más aire llega menos pintura: la velocidad buena baja")
	EventBus.presion_aire_cambiada.emit(2.0)
	assert_almost_eq(GestorSesion.velocidad_correcta_m_s(), v0, 1e-6, "al volver al equipo de serie, la de antes")
	assert_gt(_cambios.size(), 4, "cada cambio avisa")


func test_al_cambiar_de_producto_cambia_la_velocidad_correcta() -> void:
	var v_acabado := GestorSesion.velocidad_correcta_m_s()
	assert_true(GestorSesion.seleccionar_producto("imprimacion_epoxi"))
	assert_ne(GestorSesion.velocidad_correcta_m_s(), v_acabado, "cada producto pide su espesor por mano")


func test_el_tutorial_se_evalua_siempre_con_el_nivel_facil() -> void:
	var pieza := Fichas.pieza("panel_plano")
	assert_true(GestorSesion.establecer_dificultad("dificil"))
	assert_eq(GestorSesion.criterios_practica(pieza).dificultad_id, "dificil")
	assert_true(GestorSesion.establecer_modo(GestorSesion.MODO_TUTORIAL))
	assert_eq(GestorSesion.criterios_practica(pieza).dificultad_id, "facil", "en el tutorial manda Fácil, elijan lo que elijan en el menú")
	assert_eq(GestorSesion.nivel_dificultad_efectivo(), "facil")
	assert_true(GestorSesion.criterios_practica(pieza).velocidad_correcta_m_s > 0.0)


func test_el_menu_empieza_en_facil() -> void:
	GestorSesion.restablecer()
	assert_eq(GestorSesion.dificultad, "facil")
