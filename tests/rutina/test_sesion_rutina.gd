extends GutTest
## El flujo de la sesión con la rutina de preparación (fase 3d, PR 3d-1): cuándo se pide, cuándo se ve la mesa (y que se oculta al
## empezar la cuenta atrás), la temperatura del taller de cada intento, la mezcla → viscosidad → producto con el que se pinta, el
## depósito que se queda corto y «Rellenar» con el reloj en marcha, y qué cambia con el nivel y el modo.

const RUTA_HISTORIAL := "user://tests/historial_rutina.json"

var _gestor: Node
var _config: ConfiguracionSesion
var _cfg: ConfiguracionRutina
var _aplicadas: Array[EstadoRutina] = []
var _mesas: Array[bool] = []


func _nueva_configuracion() -> ConfiguracionSesion:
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
	c.practica_rapida = true
	return c


func before_each() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	_config = _nueva_configuracion()
	_gestor = autofree(load("res://core/gestor_sesion.gd").new())
	_gestor.inicializar(_config)
	_gestor.azar_rutina.seed = 12345
	_cfg = _gestor.configuracion_rutina
	_aplicadas = []
	_mesas = []
	_gestor.mesa_cambiada.connect(func(visible: bool) -> void: _mesas.append(visible))
	EventBus.rutina_aplicada.connect(_guardar_aplicada)
	_gestor.establecer_alumno("María López")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	_gestor.seleccionar_producto("imprimacion_epoxi")
	_gestor.establecer_dificultad("medio")


func after_each() -> void:
	if EventBus.rutina_aplicada.is_connected(_guardar_aplicada):
		EventBus.rutina_aplicada.disconnect(_guardar_aplicada)
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)


func after_all() -> void:
	GestorSesion.restablecer()


func _guardar_aplicada(estado: EstadoRutina) -> void:
	_aplicadas.append(estado)


## Mezcla de la ficha de la epoxi (3 : 1) con `base` ml de base, y los ml que se pasen de diluyente.
func _mezclar(base: float = 240.0, diluyente: float = 0.0) -> void:
	_gestor.registrar_mezcla(base, base / 3.0, diluyente, 0.0)


## El alumno vierte esos ml en el depósito de la pistola (lo que cuenta rutina/ al cambiar los recipientes: el depósito con su contenido y el vaso con lo
## que le sobra). El vaso de mezcla ya no pasa solo al depósito.
func _verter_en_el_deposito(base: float, endurecedor: float, diluyente: float = 0.0, sobra_en_el_vaso: float = 0.0) -> void:
	_gestor.registrar_recipientes({
			"vaso": {ModeloMezcla.BASE: sobra_en_el_vaso, ModeloMezcla.ENDURECEDOR: 0.0, ModeloMezcla.DILUYENTE: 0.0},
			"deposito": {ModeloMezcla.BASE: base, ModeloMezcla.ENDURECEDOR: endurecedor, ModeloMezcla.DILUYENTE: diluyente},
			"deposito_previo_ml": 0.0})


func _empezar_a_pintar() -> void:
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(_config.segundos_cuenta_atras + 0.01)
	assert_eq(_gestor.estado, _gestor.ESTADO_PINTANDO)


# --- Cuándo se pide ----------------------------------------------------------------------------

func test_la_practica_normal_pide_la_rutina() -> void:
	assert_true(_gestor.rutina_pedida())


func test_sin_la_rutina_activada_nunca_se_pide() -> void:
	_config.rutina_fisica_activa = false
	assert_false(_gestor.rutina_pedida())
	_gestor.pedir_mesa(true)
	assert_false(_gestor.mesa_visible())


func test_el_modo_feria_y_el_tutorial_no_piden_la_rutina() -> void:
	_gestor.en_feria = true
	assert_false(_gestor.rutina_pedida(), "el modo feria no la pide")
	_gestor.en_feria = false
	assert_true(_gestor.rutina_pedida())
	_gestor.modo = _gestor.MODO_TUTORIAL
	assert_false(_gestor.rutina_pedida(), "el tutorial no la pide")


func test_la_practica_rapida_lleva_la_preparacion_que_elija_el_alumno() -> void:
	_gestor.siguiente_alumno()
	_gestor.establecer_alumno("Otro alumno")
	assert_true(_gestor.practica_rapida_activa, "siguiente alumno deja la práctica rápida")
	assert_true(_gestor.rutina_pedida(), "la práctica rápida también lleva la preparación (paso «Preparación» de su asistente)")
	assert_true(_gestor.mesa_pedida(), "con «Mezclar en la mesa», la mesa")
	assert_true(_gestor.establecer_preparacion(_gestor.PREPARACION_YA_PREPARADA))
	assert_false(_gestor.mesa_pedida(), "con «Ya preparada», sin mesa")
	assert_true(_gestor.preparacion_ya_hecha())
	_gestor.pedir_mesa(true)
	assert_false(_gestor.mesa_visible(), "ya preparada: la mesa no se abre")
	assert_false(_gestor.establecer_preparacion(&"otra"), "solo «mesa» o «preparada»")


func test_ya_preparada_sale_con_la_mezcla_de_la_ficha_y_el_deposito_lleno() -> void:
	_gestor.siguiente_alumno()
	_gestor.establecer_alumno("Otro alumno")
	_gestor.establecer_preparacion(_gestor.PREPARACION_YA_PREPARADA)
	_empezar_a_pintar()
	var estado: EstadoRutina = _gestor.estado_rutina_actual()
	assert_true(estado.pedida, "la preparación cuenta: el mismo EstadoRutina que con la mesa")
	assert_eq(estado.preparacion, EstadoRutina.PREPARACION_YA_PREPARADA)
	assert_eq(_aplicadas.size(), 1)
	assert_almost_eq(_aplicadas[0].deposito_ml, _cfg.capacidad_deposito_ml, 0.01, "gun/ recibe el depósito lleno")
	assert_almost_eq(_gestor.producto_de_sesion().viscosidad_ford4_s, Fichas.producto("imprimacion_epoxi").viscosidad_ficha_s(), 0.001,
			"se pinta con la viscosidad de la ficha")
	assert_true(_gestor.puede_rellenar(), "«Rellenar» repone el depósito")
	assert_false(_gestor.relleno_con_mesa())
	assert_false(_gestor.abrir_relleno(), "sin mesa")
	_gestor.consulta_deposito_ml = func() -> float: return 150.0
	watch_signals(EventBus)
	assert_almost_eq(_gestor.reponer_deposito(), _cfg.capacidad_deposito_ml - 150.0, 0.01, "vuelve a estar lleno")
	assert_signal_emitted(EventBus, "deposito_rellenado")
	assert_eq(estado.rellenos.size(), 1, "y queda en el informe")


# --- La mesa ------------------------------------------------------------------------------------

func test_la_mesa_se_ve_en_antes_de_pintar_y_se_oculta_al_empezar_la_cuenta_atras() -> void:
	_gestor.pedir_mesa(true)
	assert_true(_gestor.mesa_visible())
	assert_eq(_mesas, [true])
	assert_not_null(_gestor.estado_mesa())
	assert_true(_gestor.iniciar_sesion())
	assert_eq(_gestor.estado, _gestor.ESTADO_CUENTA_ATRAS)
	assert_false(_gestor.mesa_visible(), "al empezar la cuenta atrás, la mesa se oculta")
	assert_eq(_mesas, [true, false])


func test_sin_cuenta_atras_la_mesa_se_oculta_igual_al_pintar() -> void:
	_config.segundos_cuenta_atras = 0.0
	_gestor.pedir_mesa(true)
	assert_true(_gestor.iniciar_sesion())
	assert_eq(_gestor.estado, _gestor.ESTADO_PINTANDO)
	assert_false(_gestor.mesa_visible())


func test_pintando_la_mesa_no_se_puede_pedir() -> void:
	_mezclar()
	_empezar_a_pintar()
	_gestor.pedir_mesa(true)
	assert_false(_gestor.mesa_visible(), "pintando no se dibuja nada nuevo (solo con «Rellenar»)")


func test_quitar_la_pantalla_oculta_la_mesa_y_volver_a_ponerla_la_muestra() -> void:
	_gestor.pedir_mesa(true)
	_gestor.pedir_mesa(false)
	assert_false(_gestor.mesa_visible())
	_gestor.pedir_mesa(true)
	assert_true(_gestor.mesa_visible())
	assert_eq(_mesas, [true, false, true])


func test_cambiar_de_alumno_o_volver_al_menu_la_cierra_y_olvida_lo_mezclado() -> void:
	_gestor.pedir_mesa(true)
	_mezclar()
	_gestor.volver_al_menu()
	assert_false(_gestor.mesa_visible())
	assert_null(_gestor.estado_preparando(), "lo mezclado se olvida")


# --- La temperatura del taller ------------------------------------------------------------------

func test_la_temperatura_sale_entre_15_y_25_y_es_la_misma_durante_el_intento() -> void:
	_gestor.pedir_mesa(true)
	var t: float = _gestor.estado_mesa().temperatura_c
	assert_true(t >= 15.0 and t <= 25.0, "temperatura %s" % t)
	_gestor.pedir_mesa(false)
	_gestor.pedir_mesa(true)
	assert_eq(_gestor.estado_mesa().temperatura_c, t, "al volver a abrir la mesa en el mismo intento, la misma")


func test_cada_intento_tiene_su_temperatura_al_azar_dentro_del_rango() -> void:
	var vistas := {}
	for k in 40:
		_gestor.volver_al_menu()
		_gestor.establecer_alumno("María López")
		_gestor.pedir_mesa(true)
		var t: float = _gestor.estado_mesa().temperatura_c
		assert_true(t >= _cfg.temperatura_min_c and t <= _cfg.temperatura_max_c)
		vistas[t] = true
	assert_gt(vistas.size(), 5, "sale al azar (en 40 intentos, varias temperaturas distintas)")


# --- Mezcla → viscosidad → pintura --------------------------------------------------------------

func test_la_mezcla_da_una_viscosidad_que_se_guarda_en_el_estado() -> void:
	_gestor.pedir_mesa(true)
	var estado: EstadoRutina = _gestor.estado_mesa()
	_mezclar(240.0, 0.0)
	var producto := Fichas.producto("imprimacion_epoxi")
	assert_almost_eq(estado.viscosidad_s, ModeloMezcla.viscosidad_s(producto, _cfg, 240.0, 80.0, 0.0, estado.temperatura_c), 0.0001)
	var antes := estado.viscosidad_s
	_mezclar(240.0, 60.0)
	assert_lt(estado.viscosidad_s, antes, "con más diluyente, menos segundos")
	assert_eq(estado.base_ml, 240.0)
	assert_eq(estado.diluyente_ml, 60.0)


func test_al_pintar_la_viscosidad_de_la_mezcla_entra_en_el_producto_de_sesion() -> void:
	_gestor.pedir_mesa(true)
	_mezclar(240.0, 80.0)
	var viscosidad: float = _gestor.estado_mesa().viscosidad_s
	_empezar_a_pintar()
	var producto: FichaProducto = _gestor.producto_de_sesion()
	assert_almost_eq(producto.viscosidad_ford4_s, viscosidad, 0.0001, "paint/ y evaluation/ reciben la viscosidad de SU mezcla")
	assert_eq(producto.viscosidad_ficha_s(), Fichas.producto("imprimacion_epoxi").viscosidad_ford4_s, "la de la ficha se guarda aparte")
	assert_eq(Fichas.producto("imprimacion_epoxi").viscosidad_ford4_s, 14.0, "la ficha de data/ no se toca")
	assert_lt(viscosidad, 12.0, "muy diluida: por debajo del rango de la ficha")


func test_rutina_aplicada_llega_antes_que_la_sesion_con_todo_lo_que_hizo_el_alumno() -> void:
	var orden: Array[String] = []
	var al_aplicar := func(_e: EstadoRutina) -> void: orden.append("rutina")
	var al_iniciar := func(_i: String, _p: FichaPieza, _pr: FichaProducto, _g: FichaPistola) -> void: orden.append("sesion")
	EventBus.rutina_aplicada.connect(al_aplicar)
	EventBus.sesion_iniciada.connect(al_iniciar)
	_gestor.pedir_mesa(true)
	_mezclar(240.0, 0.0)
	_verter_en_el_deposito(240.0, 80.0, 0.0, 15.0)
	_gestor.registrar_medida(14.2, 14.0, true, "")
	_empezar_a_pintar()
	EventBus.rutina_aplicada.disconnect(al_aplicar)
	EventBus.sesion_iniciada.disconnect(al_iniciar)
	assert_eq(orden, ["rutina", "sesion"])
	var estado := _aplicadas[0]
	assert_true(estado.pedida)
	assert_eq(estado.nivel, "medio")
	assert_eq(estado.deposito_ml, 320.0, "solo lo que el alumno ha vertido en el depósito de la pistola es pintura disponible")
	assert_eq(estado.vaso_ml, 15.0, "lo que sobra en el vaso se anota")
	assert_string_contains("\n".join(estado.lineas_informe()), "te sobraron 15 ml en el vaso")
	assert_true(estado.medida_hecha and estado.medida_valida)
	assert_eq(estado.medidas, 1)
	assert_gt(estado.pintura_necesaria_ml, 0.0)


func test_mezclar_sin_llenar_el_deposito_deja_la_pistola_sin_pintura() -> void:
	_gestor.pedir_mesa(true)
	_mezclar(240.0, 0.0)
	_gestor.registrar_recipientes({"vaso": {ModeloMezcla.BASE: 240.0, ModeloMezcla.ENDURECEDOR: 80.0}, "deposito": {}})
	assert_string_contains(_gestor.aviso_rutina(), "Aún no has llenado el depósito")
	_empezar_a_pintar()
	assert_eq(_aplicadas[0].deposito_ml, 0.0, "el vaso ya no pasa solo al depósito: sin gesto, la pistola echa solo aire")
	assert_eq(_aplicadas[0].vaso_ml, 320.0, "y todo lo mezclado se queda en el vaso")
	assert_string_contains("\n".join(_aplicadas[0].lineas_informe()), "no llenaste el depósito de la pistola")


func test_llenar_de_menos_se_acaba_antes_y_el_informe_lo_dice() -> void:
	_gestor.pedir_mesa(true)
	_mezclar(240.0, 0.0)
	_verter_en_el_deposito(12.0, 4.0, 0.0, 300.0)
	_empezar_a_pintar()
	var estado: EstadoRutina = _aplicadas[0]
	assert_eq(estado.deposito_ml, 16.0)
	assert_true(estado.mezcla_corta())
	assert_eq(estado.avisos().size() >= 1, true)


func test_la_viscosidad_con_la_que_se_pinta_es_la_del_deposito() -> void:
	_gestor.pedir_mesa(true)
	_mezclar(240.0, 0.0)
	# Lo vertido al depósito es más espeso que lo que había en el vaso (después se diluyó el vaso, pero el depósito no lo supo).
	_verter_en_el_deposito(240.0, 80.0, 0.0)
	_mezclar(240.0, 120.0)
	_verter_en_el_deposito(240.0, 80.0, 0.0)
	_empezar_a_pintar()
	var producto := Fichas.producto("imprimacion_epoxi")
	assert_almost_eq(_aplicadas[0].viscosidad_s, ModeloMezcla.viscosidad_s(producto, _cfg, 240.0, 80.0, 0.0, _aplicadas[0].temperatura_c), 0.001)


func test_sin_mezclar_nada_el_deposito_sale_vacio() -> void:
	_gestor.pedir_mesa(true)
	_empezar_a_pintar()
	assert_eq(_aplicadas[0].deposito_ml, 0.0)
	assert_true(_aplicadas[0].pedida)


func test_si_nunca_se_abrio_la_mesa_tambien_sale_vacio_con_temperatura_del_taller() -> void:
	_empezar_a_pintar()
	assert_eq(_aplicadas[0].deposito_ml, 0.0)
	assert_true(_aplicadas[0].temperatura_c >= 15.0 and _aplicadas[0].temperatura_c <= 25.0)


func test_mezcla_corta_para_la_pieza_avisa_en_el_pie_y_en_el_informe() -> void:
	_gestor.pedir_mesa(true)
	_gestor.registrar_mezcla(12.0, 4.0, 0.0, 0.0)
	_verter_en_el_deposito(12.0, 4.0)
	assert_string_contains(_gestor.aviso_rutina(), "pide unos")
	_empezar_a_pintar()
	var estado: EstadoRutina = _aplicadas[0]
	assert_true(estado.mezcla_corta())
	assert_eq(estado.avisos().size() >= 1, true)


func test_en_examen_no_hay_avisos_en_el_pie() -> void:
	_gestor.establecer_modo(_gestor.MODO_EXAMEN)
	_gestor.pedir_mesa(true)
	assert_eq(_gestor.aviso_rutina(), "", "en examen, sin pistas")


# --- Las marcas de la guía ---------------------------------------------------------------------

func test_la_guia_marca_lo_que_ve_hecho() -> void:
	_gestor.pedir_mesa(true)
	assert_false(_gestor.paso_de_rutina_hecho(RutinaPrevia.PASO_MEZCLA))
	_gestor.registrar_mezcla(240.0, 0.0, 0.0, 0.0)
	assert_false(_gestor.paso_de_rutina_hecho(RutinaPrevia.PASO_MEZCLA), "sin endurecedor no está hecha")
	_mezclar()
	assert_true(_gestor.paso_de_rutina_hecho(RutinaPrevia.PASO_MEZCLA))
	assert_false(_gestor.paso_de_rutina_hecho(RutinaPrevia.PASO_VISCOSIDAD))
	_gestor.registrar_medida(14.0, 14.0, false, "copa inclinada")
	assert_false(_gestor.paso_de_rutina_hecho(RutinaPrevia.PASO_VISCOSIDAD), "una medida que no vale no cuenta")
	_gestor.registrar_medida(14.0, 14.0, true, "")
	assert_true(_gestor.paso_de_rutina_hecho(RutinaPrevia.PASO_VISCOSIDAD))


# --- Niveles ---------------------------------------------------------------------------------

func test_facil_lleva_ayuda_y_no_resta_medio_y_dificil_no_y_examen_nunca() -> void:
	var casos := {"facil": [true, true], "medio": [false, false], "dificil": [false, false]}
	for nivel: String in casos:
		_gestor.volver_al_menu()
		_gestor.establecer_alumno("María López")
		_gestor.establecer_dificultad(nivel)
		_gestor.pedir_mesa(true)
		var estado: EstadoRutina = _gestor.estado_mesa()
		assert_eq(estado.ayuda_visual, casos[nivel][0], "%s: ayuda visual" % nivel)
		assert_eq(estado.sin_descuento, casos[nivel][1], "%s: sin descuento" % nivel)
		assert_eq(estado.nivel, nivel)
	_gestor.volver_al_menu()
	_gestor.establecer_alumno("María López")
	_gestor.establecer_dificultad("facil")
	_gestor.establecer_modo(_gestor.MODO_EXAMEN)
	_gestor.pedir_mesa(true)
	assert_false(_gestor.estado_mesa().ayuda_visual, "en examen, ninguna ayuda ni con Fácil")
	assert_false(_gestor.estado_mesa().sin_descuento, "en examen, los defectos restan siempre")
	assert_true(_gestor.estado_mesa().examen)


# --- Rellenar ----------------------------------------------------------------------------------

func test_rellenar_abre_la_mesa_con_el_reloj_en_marcha_y_lo_vertido_pasa_al_deposito() -> void:
	_gestor.pedir_mesa(true)
	_mezclar(30.0)
	_verter_en_el_deposito(30.0, 10.0)
	_empezar_a_pintar()
	assert_true(_gestor.puede_rellenar())
	var rellenos: Array = []
	var al_rellenar := func(ml: float, v: float) -> void: rellenos.append([ml, v])
	EventBus.deposito_rellenado.connect(al_rellenar)
	var reloj: float = _gestor.tiempo_pintando_s
	assert_true(_gestor.abrir_relleno())
	assert_true(_gestor.mesa_visible())
	assert_true(_gestor.mesa_rellenando())
	assert_eq(_gestor.estado, _gestor.ESTADO_PINTANDO, "se sigue pintando: el reloj no se para")
	_gestor.avanzar(2.0)
	assert_almost_eq(_gestor.tiempo_pintando_s, reloj + 2.0, 0.0001, "el reloj sigue en marcha con la mesa abierta")
	_gestor.registrar_mezcla(150.0, 50.0, 0.0, 3.0)
	_verter_en_el_deposito(150.0, 50.0, 0.0, 40.0)
	var ml: float = _gestor.cerrar_relleno()
	EventBus.deposito_rellenado.disconnect(al_rellenar)
	assert_eq(ml, 200.0)
	assert_false(_gestor.mesa_visible())
	assert_eq(rellenos.size(), 1)
	assert_eq(rellenos[0][0], 200.0)
	assert_gt(rellenos[0][1], 0.0, "con su viscosidad")
	assert_eq(_gestor.estado_rutina_actual().rellenos[0]["sobrante_ml"], 40.0, "lo que sobra en el vaso se anota también al rellenar")
	assert_eq(_gestor.estado_rutina_actual().rellenos.size(), 1)
	assert_eq(_gestor.estado_rutina_actual().pintura_total_ml(), 30.0 + 10.0 + 200.0)
	assert_eq(_gestor.estado_rutina_actual().base_ml, 30.0, "la mezcla del intento sigue siendo la primera")


func test_no_se_puede_rellenar_sin_rutina_ni_en_pausa_ni_fuera_de_pintar() -> void:
	assert_false(_gestor.puede_rellenar(), "en el menú, no")
	assert_false(_gestor.abrir_relleno())
	_gestor.en_feria = true
	_empezar_a_pintar()
	assert_false(_gestor.puede_rellenar(), "el modo feria no lleva la preparación: sin «Rellenar»")
	assert_eq(_gestor.cerrar_relleno(), 0.0)
	assert_eq(_gestor.reponer_deposito(), 0.0)
	_gestor.en_feria = false


func test_terminar_con_el_relleno_abierto_cierra_la_mesa() -> void:
	_gestor.pedir_mesa(true)
	_mezclar(30.0)
	_empezar_a_pintar()
	_gestor.abrir_relleno()
	_gestor.terminar_sesion()
	assert_false(_gestor.mesa_visible())


# --- Repetir y reiniciar ---------------------------------------------------------------------

func test_repetir_con_rutina_vuelve_a_antes_de_pintar_con_otra_mezcla() -> void:
	_gestor.pedir_mesa(true)
	_mezclar()
	_empezar_a_pintar()
	_gestor.terminar_sesion()
	_gestor._cambiar_estado(_gestor.ESTADO_RESULTADOS)
	assert_true(_gestor.repetir())
	assert_eq(_gestor.estado, _gestor.ESTADO_MENU, "otro intento pide pintura nueva: vuelve a «Antes de pintar»")
	assert_true(_gestor.repitiendo_con_rutina)
	assert_null(_gestor.estado_preparando(), "sin mezcla del intento anterior")


func test_repetir_con_la_pintura_ya_preparada_empieza_directamente() -> void:
	_gestor.siguiente_alumno()
	_gestor.establecer_alumno("Otro alumno")
	_gestor.establecer_preparacion(_gestor.PREPARACION_YA_PREPARADA)
	_gestor.iniciar_sesion()
	_gestor.avanzar(_config.segundos_cuenta_atras + 0.01)
	_gestor.terminar_sesion()
	_gestor._cambiar_estado(_gestor.ESTADO_RESULTADOS)
	assert_true(_gestor.repetir())
	assert_eq(_gestor.estado, _gestor.ESTADO_CUENTA_ATRAS, "sin mesa, se repite como siempre (otra vez con la preparación perfecta)")


func test_reiniciar_la_pieza_conserva_la_misma_mezcla_con_el_deposito_lleno() -> void:
	_gestor.pedir_mesa(true)
	_mezclar(240.0, 20.0)
	_verter_en_el_deposito(240.0, 80.0, 20.0)
	_empezar_a_pintar()
	var temperatura: float = _gestor.estado_rutina_actual().temperatura_c
	assert_true(_gestor.reiniciar_pieza())
	_gestor.avanzar(_config.segundos_cuenta_atras + 0.01)
	var estado: EstadoRutina = _gestor.estado_rutina_actual()
	assert_eq(estado.base_ml, 240.0)
	assert_eq(estado.diluyente_ml, 20.0)
	assert_eq(estado.temperatura_c, temperatura)
	assert_eq(estado.deposito_ml, 340.0)
	assert_eq(estado.rellenos.size(), 0)
