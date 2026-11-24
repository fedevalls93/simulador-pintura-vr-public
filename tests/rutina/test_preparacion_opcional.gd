extends GutTest
## La mesa de preparación es OPCIONAL (paso «Preparación» del asistente): con «Ya preparada» la sesión arranca con un estado IDÉNTICO al de una
## preparación perfecta en la mesa (el mismo EstadoRutina, relleno en un único sitio: EstadoRutina.preparar_perfecta), y ningún defecto de
## preparación. Además: el chorro que llena el depósito cae vertical dentro de su boca; el trapo antiestático (cobertura y estado, y el polvo que
## deja sin pasarlo); y el cartón de pruebas, que se pinta con el sistema de pintura normal.

const DT := 1.0 / 72.0
const RUTA_HISTORIAL := "user://tests/historial_preparacion.json"

var _gestor: Node
var _config: ConfiguracionSesion
var _cfg: ConfiguracionRutina
var _aplicadas: Array[EstadoRutina] = []
var epoxi: FichaProducto


func before_each() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	_config = ConfiguracionSesion.new()
	_config.id = "prueba"
	_config.pistola_id = "hvlp_gravedad_1_3"
	_config.segundos_cuenta_atras = 0.0
	_config.segundos_max_espera_evaluacion = 2.0
	_config.segundos_alternar_vista = 4.0
	_config.altura_soporte_min_m = 0.8
	_config.altura_soporte_max_m = 1.7
	_config.altura_soporte_defecto_m = 1.2
	_config.paso_altura_m = 0.05
	_config.ruta_historial = RUTA_HISTORIAL
	_config.max_intentos_historial = 50
	_config.rutina_fisica_activa = true
	_gestor = autofree(load("res://core/gestor_sesion.gd").new())
	_gestor.inicializar(_config)
	_gestor.azar_rutina.seed = 4321
	_cfg = _gestor.configuracion_rutina
	_aplicadas = []
	EventBus.rutina_aplicada.connect(_guardar)
	epoxi = Fichas.producto("imprimacion_epoxi")
	_gestor.establecer_alumno("Prueba Preparación")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	_gestor.seleccionar_producto("imprimacion_epoxi")
	# Fácil: nunca siembra la boquilla sucia (lo que se compara no depende del azar).
	_gestor.establecer_dificultad("facil")


func after_each() -> void:
	if EventBus.rutina_aplicada.is_connected(_guardar):
		EventBus.rutina_aplicada.disconnect(_guardar)
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)


func after_all() -> void:
	GestorSesion.restablecer()


func _guardar(estado: EstadoRutina) -> void:
	_aplicadas.append(estado)


func _pintar() -> EstadoRutina:
	assert_true(_gestor.iniciar_sesion())
	_gestor.avanzar(0.01)
	assert_eq(_gestor.estado, _gestor.ESTADO_PINTANDO)
	return _aplicadas[-1] if not _aplicadas.is_empty() else null


## Una preparación PERFECTA hecha en la mesa, contada como la cuenta rutina/ (las mismas señales): la mezcla de la ficha para llenar el
## depósito, vertida entera en él, medida con la copa, la pistola bien purgada, la prueba de abanico, y el trapo antiestático por toda la pieza.
## El taller, a la temperatura de las fichas (si no, la misma mezcla daría otra viscosidad: eso no es un fallo de preparación).
func _preparar_perfecto_en_la_mesa() -> void:
	_gestor.pedir_mesa(true)
	assert_true(_gestor.mesa_visible())
	_gestor.estado_mesa().temperatura_c = _cfg.temperatura_referencia_c
	var por := ModeloMezcla.objetivos_para_base(epoxi, 1.0)
	var base := _cfg.capacidad_deposito_ml / (1.0 + float(por["endurecedor"]) + float(por["diluyente"]))
	var endurecedor := base * float(por["endurecedor"])
	var diluyente := base * float(por["diluyente"])
	_gestor.registrar_mezcla(base, endurecedor, diluyente, 0.0)
	_gestor.registrar_recipientes({"vaso": {}, "deposito": {ModeloMezcla.BASE: base, ModeloMezcla.ENDURECEDOR: endurecedor,
			ModeloMezcla.DILUYENTE: diluyente}, "deposito_previo_ml": 0.0})
	var v: float = _gestor.estado_mesa().viscosidad_s
	_gestor.registrar_medida(v, v, true, "")
	# Una purga muy larga: los restos de la pistola, prácticamente cero.
	_gestor.registrar_purga(_cfg.ml_purga * 40.0, 60.0, 0.0)
	_gestor.registrar_probeta(1, 0.14, 0.0, false)
	_gestor.registrar_antiestatico(1.0)


# --- «Ya preparada» = una preparación perfecta ------------------------------------------------------------------

func test_ya_preparada_deja_un_estado_identico_a_una_preparacion_perfecta_en_la_mesa() -> void:
	_preparar_perfecto_en_la_mesa()
	var mesa := _pintar()
	_gestor.terminar_sesion(_gestor.MOTIVO_CANCELADA)
	assert_true(_gestor.establecer_preparacion(_gestor.PREPARACION_YA_PREPARADA))
	_gestor.pedir_mesa(true)
	assert_false(_gestor.mesa_visible(), "«Ya preparada» no pasa por la mesa")
	var lista := _pintar()
	assert_eq(lista.preparacion, EstadoRutina.PREPARACION_YA_PREPARADA)
	assert_eq(mesa.preparacion, EstadoRutina.PREPARACION_MESA)
	# Lo que leen gun/, paint/ y evaluation/: lo mismo.
	assert_eq(lista.pedida, mesa.pedida)
	assert_almost_eq(lista.deposito_ml, mesa.deposito_ml, 0.01, "el depósito lleno")
	assert_almost_eq(lista.deposito_ml, _cfg.capacidad_deposito_ml, 0.01)
	assert_almost_eq(lista.capacidad_deposito_ml, mesa.capacidad_deposito_ml, 0.0001)
	assert_almost_eq(lista.viscosidad_s, mesa.viscosidad_s, 0.001, "la viscosidad de la ficha")
	assert_almost_eq(lista.viscosidad_s, epoxi.viscosidad_ficha_s(), 0.001)
	assert_almost_eq(lista.relacion_endurecedor(), mesa.relacion_endurecedor(), 0.0001, "la proporción de la ficha")
	assert_almost_eq(lista.diluyente_pct(), mesa.diluyente_pct(), 0.0001)
	assert_eq(lista.estado_viscosidad(), EstadoRutina.VISCOSIDAD_BIEN)
	assert_eq(lista.estado_viscosidad(), mesa.estado_viscosidad())
	assert_true(lista.purga_buena() and mesa.purga_buena(), "pistola purgada")
	assert_almost_eq(lista.carga_suciedad(0.0), mesa.carga_suciedad(0.0), 0.001, "sin restos ni polvo: ninguna mota")
	assert_almost_eq(lista.carga_suciedad(0.0), 0.0, 0.0001)
	assert_eq(lista.asimetria_abanico(), mesa.asimetria_abanico(), "boquilla limpia: abanico recto")
	assert_eq(lista.asimetria_abanico(), 0.0)
	assert_false(lista.restos_pendientes())
	assert_true(lista.antiestatico_hecho and mesa.antiestatico_hecho, "pieza limpia y antiestática")
	assert_eq(lista.medida_hecha and lista.medida_valida, mesa.medida_hecha and mesa.medida_valida)
	assert_eq(lista.probeta_veces, mesa.probeta_veces)
	# Ningún defecto de preparación: sin causas ni avisos en el informe.
	assert_eq(lista.avisos(), mesa.avisos())
	assert_eq(lista.texto_causa_diluida(), "")
	assert_eq(lista.texto_causa_espesa(), "")
	assert_eq(lista.texto_causa_abanico(), "")
	assert_false(lista.mezcla_corta())


func test_ya_preparada_rellena_el_mismo_estado_en_un_unico_sitio() -> void:
	# Lo que «ya preparada» pone sale de EstadoRutina.preparar_perfecta: el mismo estado que la mesa, sin campos aparte.
	var e := EstadoRutina.new()
	e.aplicar_ficha(epoxi)
	e.aplicar_configuracion(_cfg, Fichas.pistola("hvlp_gravedad_1_3"))
	e.pedida = true
	e.boquilla_sucia = true
	e.boquilla_asimetria = 0.3
	e.pistola_sin_limpiar = true
	e.preparar_perfecta(epoxi, _cfg)
	assert_eq(e.asimetria_abanico(), 0.0, "aunque viniera sucia: sale limpia")
	assert_false(e.restos_pendientes())
	assert_eq(e.residuo_pistola(), 0.0, "purgada")
	assert_true(e.antiestatico_hecho)
	assert_almost_eq(e.deposito_mesa_ml(), _cfg.capacidad_deposito_ml, 0.01)
	assert_eq(e.lineas_informe().size(), 1, "el informe lo dice en una línea")
	assert_string_contains(e.lineas_informe()[0], "ya preparada")
	assert_eq(e.a_diccionario()["preparacion"], "preparada")


func test_el_punto_de_reposicion_llena_el_deposito_y_lo_anota() -> void:
	var e := EstadoRutina.new()
	e.aplicar_ficha(epoxi)
	e.aplicar_configuracion(_cfg, null)
	e.preparar_perfecta(epoxi, _cfg)
	assert_almost_eq(e.reponer_deposito(100.0), _cfg.capacidad_deposito_ml - 100.0, 0.001, "lo que falta para llenarlo")
	assert_eq(e.rellenos.size(), 1)
	assert_almost_eq(float(e.rellenos[0]["viscosidad_s"]), e.viscosidad_s, 0.0001, "con la misma mezcla")
	assert_eq(e.reponer_deposito(_cfg.capacidad_deposito_ml), 0.0, "lleno: nada")


func test_cambiar_de_preparacion_olvida_lo_preparado() -> void:
	_gestor.pedir_mesa(true)
	_gestor.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	assert_not_null(_gestor.estado_preparando())
	_gestor.establecer_preparacion(_gestor.PREPARACION_YA_PREPARADA)
	assert_false(_gestor.mesa_visible(), "se cierra la mesa")
	assert_null(_gestor.estado_preparando(), "otra forma de preparar, otro estado")


# --- El trapo antiestático -------------------------------------------------------------------------------------

func test_sin_trapo_antiestatico_la_pieza_lleva_polvo_que_saca_motas() -> void:
	var e := EstadoRutina.new()
	e.aplicar_configuracion(_cfg, null)
	e.pedida = true
	e.purga_ml = _cfg.ml_purga * 40.0
	assert_true(e.purga_buena())
	assert_almost_eq(e.carga_polvo(), _cfg.polvo_sin_antiestatico, 0.0001, "el polvo de data/rutina/")
	assert_almost_eq(e.carga_suciedad(0.0), _cfg.polvo_sin_antiestatico, 0.001, "aunque la pistola esté purgada")
	assert_almost_eq(e.carga_suciedad(1000.0), _cfg.polvo_sin_antiestatico, 0.001, "y no se va al pintar")
	assert_string_contains(e.texto_causa_motas(), "trapo antiestático")
	assert_eq(e.paso_de_las_motas(), "antiestatico")
	assert_string_contains(e.lineas_antiestatico()[0], "no lo pasaste")
	e.antiestatico_cobertura = 0.9
	e.antiestatico_hecho = true
	assert_eq(e.carga_polvo(), 0.0, "con el trapo pasado, sin polvo")
	assert_almost_eq(e.carga_suciedad(0.0), 0.0, 0.0001)
	assert_string_contains(e.lineas_antiestatico()[0], "bien")


func test_la_cobertura_del_trapo_se_cuenta_por_los_puntos_de_la_pieza() -> void:
	var trapo := TrapoAntiestatico.new(_cfg)
	var puntos := PackedVector3Array()
	for i in 10:
		for j in 10:
			puntos.append(Vector3(i * 0.05, j * 0.05, 0.0))
	trapo.establecer_puntos(puntos)
	assert_eq(trapo.cobertura(), 0.0)
	assert_false(trapo.hecho())
	# Una pasada por la primera fila: cubre lo que está a menos del radio.
	for i in 10:
		trapo.pasar(Vector3(i * 0.05, 0.0, 0.01))
	assert_almost_eq(trapo.cobertura(), 0.2, 0.001, "la fila y la de al lado (a 5 cm, dentro de los 6 cm)")
	for j in range(0, 10, 2):
		for i in 10:
			trapo.pasar(Vector3(i * 0.05, j * 0.05, 0.01))
	assert_true(trapo.hecho(), "cubierta la cara: hecho (cobertura %s)" % trapo.cobertura())
	trapo.reiniciar(0.5)
	assert_almost_eq(trapo.cobertura(), 0.5, 0.01, "al volver a «Antes de pintar» se conserva lo hecho")


func test_los_puntos_de_la_pieza_son_los_de_su_cara_de_delante() -> void:
	var generada := CatalogoPiezas.generar(Fichas.pieza("panel_plano"))
	var puntos := TrapoAntiestatico.puntos_de_malla(generada.malla, Transform3D.IDENTITY, _cfg.puntos_cobertura_antiestatico)
	assert_eq(puntos.size(), _cfg.puntos_cobertura_antiestatico)
	for p in puntos:
		assert_gte(p.z, -0.0001, "solo la cara que mira al alumno (+Z), no la trasera")


func test_en_la_mesa_coger_el_trapo_y_pasarlo_por_la_pieza_lo_marca_hecho() -> void:
	var mesa := ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)
	var puntos := PackedVector3Array()
	for i in 8:
		for j in 6:
			puntos.append(Vector3(1.0 + i * 0.05, 1.0 + j * 0.05, 1.0))
	mesa.establecer_pieza(puntos)
	mesa.abrir(epoxi, 20.0, false)
	watch_signals(mesa)
	var mano := GestosMesa.coger(mesa, ControladorRutina.ID_TRAPO_ANTIESTATICO)
	assert_true(mesa.lleva_trapo_antiestatico(&"derecha"))
	# Lleva el trapo a la pieza y lo pasa fila a fila.
	for j in 6:
		for i in 8:
			var punto := Vector3(1.0 + i * 0.05, 1.0 + j * 0.05, 1.02)
			var objetivo := Transform3D(Basis.IDENTITY, punto - mesa.objeto(ControladorRutina.ID_TRAPO_ANTIESTATICO).punto_agarre)
			mesa.procesar(DT, [EntradaMano.crear(&"derecha", GestosMesa.mano_para(mesa, ControladorRutina.ID_TRAPO_ANTIESTATICO, objetivo), 1.0)])
	GestosMesa.soltar(mesa, &"derecha", mano)
	assert_true(mesa.antiestatico().hecho(), "cobertura %s" % mesa.antiestatico().cobertura())
	assert_signal_emitted(mesa, "antiestatico_cambiado")
	var cobertura: float = get_signal_parameters(mesa, "antiestatico_cambiado")[0]
	assert_gte(cobertura, _cfg.cobertura_antiestatico)
	# GestorSesion lo anota en el estado de la preparación.
	_gestor.pedir_mesa(true)
	_gestor.registrar_antiestatico(cobertura)
	assert_true(_gestor.estado_preparando().antiestatico_hecho)
	assert_true(_gestor.esta_hecho(RutinaPrevia.HECHO_ANTIESTATICO), "entra en la lista de «Antes de pintar»")
	assert_false(_gestor.marcar_hecho(RutinaPrevia.HECHO_ANTIESTATICO, false), "con la preparación no se marca a mano: lo ve el simulador")


# --- El chorro del depósito ---------------------------------------------------------------------------------------

func test_el_chorro_que_llena_el_deposito_cae_vertical_dentro_de_su_boca_con_la_pistola_inclinada() -> void:
	var mesa := ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)
	mesa.abrir(epoxi, 20.0, false, {"base": 120.0, "endurecedor": 40.0})
	var pistola := mesa.objeto(ControladorRutina.ID_PISTOLA)
	var mano_pistola := Transform3D(Basis.IDENTITY, pistola.punto_agarre_global())
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano_pistola, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano_pistola, 1.0)])
	# La pistola inclinada 30° hacia un lado (la taza también).
	var base := Basis(Vector3(0, 0, -1), deg_to_rad(30.0))
	mesa.procesar_pistola(GestosMesa.muestra_pistola(Vector3(-0.1, 1.2, 0.5), Vector3(0, 0, -1), base * Vector3.RIGHT, 1.0))
	var boca := mesa.pose_boca_deposito().origin
	var otra := [EntradaMano.crear(&"derecha", mano_pistola, 1.0)]
	# El pico del vaso, algo desplazado del centro de la boca (dentro de la tolerancia de puntería).
	GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 140.0, boca + Vector3(_cfg.tolerancia_vertido_deposito_m * 0.8, 0.04, 0.0), 1.0, &"izquierda", otra)
	assert_gt(mesa.deposito_ml(), 0.0, "entra en el depósito")
	var chorro := mesa.get_node("Chorro") as MeshInstance3D
	assert_true(chorro.visible)
	var eje := chorro.global_transform.basis.y.normalized()
	assert_almost_eq(eje.dot(Vector3.UP), 1.0, 0.0001, "vertical (la del mundo), no perpendicular a la taza")
	var horizontal := Vector2(chorro.global_position.x - boca.x, chorro.global_position.z - boca.z).length()
	assert_lte(horizontal, _cfg.radio_deposito_m, "cae dentro de la boca")


# --- El cartón de pruebas -------------------------------------------------------------------------------------------

func _carton_preparado(asimetria := 0.0) -> CartonPruebas:
	var carton := CartonPruebas.new(_cfg)
	add_child_autofree(carton)
	carton.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 0.0))
	carton.preparar(epoxi, Fichas.pistola("hvlp_gravedad_1_3"), asimetria)
	return carton


## Dispara 0,6 s de frente al cartón desde `distancia` m (la boquilla mirando −Z: el cartón mira a +Z).
func _disparar(carton: CartonPruebas, distancia: float, segundos := 0.6) -> void:
	for k in roundi(segundos / DT):
		var m := GestosMesa.muestra_pistola(carton.global_position + Vector3(0.0, 0.0, distancia), Vector3(0, 0, -1), Vector3.RIGHT, k * DT)
		m.gatillo_pulsado = true
		m.apertura_gatillo = 1.0
		m.caudal_ml_min = 170.0
		carton.procesar(DT, m)


func test_el_carton_es_una_pieza_de_data_y_se_pinta_con_el_sistema_de_pintura_normal() -> void:
	var ficha := load(_cfg.ficha_carton) as FichaPieza
	assert_not_null(ficha, "una FichaPieza en data/rutina/")
	assert_eq(ficha.validar(), PackedStringArray())
	assert_false(Fichas.listar(Fichas.CARPETA_PIEZAS).has(ficha.id), "no sale en el asistente (no está en data/piezas/)")
	var carton := _carton_preparado()
	assert_true(carton.listo(), "preparado con paint/ (SuperficiePintable)")
	_disparar(carton, 0.15)
	var contabilidad := carton.superficie().contabilidad()
	assert_gt(float(contabilidad["pintura_emitida_ml"]), 0.0, "paint/ pinta el cartón: %s" % str(contabilidad))
	assert_eq(carton.veces, 1, "una prueba de abanico a 15 cm")
	assert_false(carton.torcida, "boquilla limpia: recta")
	assert_almost_eq(carton.distancia_m, 0.15, 0.001)


func test_lejos_o_sin_apuntar_al_carton_no_cuenta_como_prueba() -> void:
	var carton := _carton_preparado()
	_disparar(carton, 0.4)
	assert_eq(carton.veces, 0, "a 40 cm, fuera del rango de la prueba")


func test_con_la_boquilla_sucia_la_mancha_sale_torcida_y_carton_nuevo_lo_deja_en_blanco() -> void:
	var carton := _carton_preparado(0.3)
	watch_signals(carton)
	_disparar(carton, 0.15)
	assert_true(carton.torcida, "asimetría 0,3: torcida")
	assert_signal_emitted(carton, "prueba_hecha")
	carton.en_blanco()
	var contabilidad := carton.superficie().contabilidad()
	assert_eq(float(contabilidad["pintura_emitida_ml"]), 0.0, "en blanco otra vez")
	assert_eq(carton.veces, 1, "las pruebas hechas no se borran")


func test_el_pulsador_carton_nuevo_de_la_mesa() -> void:
	var mesa := ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)
	mesa.configurar_equipo(Fichas.pistola("hvlp_gravedad_1_3"))
	mesa.abrir(epoxi, 20.0, false)
	assert_true(mesa.carton().listo(), "al abrir la mesa, el cartón está listo para pintar")
	# Bajar el dedo sobre la seta del cartón.
	var seta := mesa.punto_boton_carton()
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, seta + Vector3(0.0, 0.2, 0.0)), 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, seta + Vector3(0.0, 0.005, 0.0)), 0.0)])
	assert_eq(mesa.aviso_actual(), _cfg.texto("carton_nuevo"), "el pulsador deja el cartón en blanco")
	mesa.cerrar()
	assert_false(mesa.carton().listo(), "al cerrar la mesa, nada que pintar")
