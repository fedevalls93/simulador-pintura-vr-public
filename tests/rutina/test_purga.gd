extends GutTest
## Purgar la pistola (fase 3d-2): el alumno coge la pistola del gancho, apunta al cubo y dispara; se mide el tiempo y el caudal que sale
## al cubo y la cantidad purgada baja la «carga de suciedad» s que saca las motas. Con gestos sintéticos, sin gafas ni ratón; y con el
## ratón (ManosEscritorio) sale lo mismo.

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
const DT := 1.0 / 72.0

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


## Muestra de la pistola con la boquilla en `boquilla` apuntando hacia `direccion`.
func _muestra(boquilla: Vector3, direccion: Vector3, pulsado := true, caudal := 135.0, a_pieza := false) -> TelemetriaPistola:
	var m := Ayudas.telemetria(_t, boquilla, direccion, pulsado, caudal)
	m.apunta_a_pieza = a_pieza
	_t += DT
	return m


## Boquilla a 15 cm sobre el centro de la boca del cubo, apuntando hacia abajo.
func _sobre_el_cubo() -> Vector3:
	return mesa.centro_boca() + Vector3(0.0, 0.15, 0.0)


func _disparar_al_cubo(segundos: float) -> void:
	var boquilla := _sobre_el_cubo()
	for i in roundi(segundos / DT):
		mesa.procesar_pistola(_muestra(boquilla, Vector3.DOWN))
		mesa.procesar(DT, [])


func _estado(purga_ml := 0.0, purga_s := 0.0) -> EstadoRutina:
	var e := EstadoRutina.new()
	e.pedida = true
	# La pistola de serie (135 ml/min): purgar hasta residuo bueno son unos 5,7 ml, ~2,5 s.
	e.aplicar_configuracion(cfg, Fichas.pistola("hvlp_gravedad_1_3"))
	e.purga_ml = purga_ml
	e.purga_s = purga_s
	return e


# --- La pistola se coge del gancho -------------------------------------------------------------------

func _punto_gancho() -> Vector3:
	return mesa.punto_gancho().global_position


func test_la_mano_de_la_pistola_coge_la_pistola_del_gancho() -> void:
	var coge: Array[StringName] = []
	mesa.pistola_cogida.connect(func(mano: StringName) -> void: coge.append(mano))
	var pose := Transform3D(Basis.IDENTITY, _punto_gancho())
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 0.0)])
	assert_false(mesa.pistola_en_mano())
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	assert_true(mesa.pistola_en_mano())
	assert_eq(coge, [&"derecha"])


func test_la_otra_mano_no_puede_coger_la_pistola() -> void:
	var pose := Transform3D(Basis.IDENTITY, _punto_gancho())
	mesa.procesar(DT, [EntradaMano.crear(&"izquierda", pose, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"izquierda", pose, 1.0)])
	assert_false(mesa.pistola_en_mano(), "la pistola solo la coge la mano de la pistola")


func test_la_pistola_no_se_coge_con_la_mano_lejos() -> void:
	var pose := Transform3D(Basis.IDENTITY, _punto_gancho() + Vector3(0.5, 0.0, 0.0))
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	assert_false(mesa.pistola_en_mano())


func test_al_soltar_el_agarre_la_pistola_vuelve_al_gancho() -> void:
	var soltada := [0]
	mesa.pistola_soltada.connect(func() -> void: soltada[0] += 1)
	var pose := Transform3D(Basis.IDENTITY, _punto_gancho())
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 0.0)])
	assert_false(mesa.pistola_en_mano())
	assert_eq(soltada[0], 1)


func test_en_el_relleno_la_pistola_no_se_puede_coger() -> void:
	mesa.establecer_pistola_permitida(false)
	var pose := Transform3D(Basis.IDENTITY, _punto_gancho())
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	assert_false(mesa.pistola_en_mano())
	assert_false(mesa.coger_pistola())


func test_con_la_tecla_de_escritorio_se_coge_y_se_cuelga() -> void:
	assert_true(mesa.coger_pistola())
	assert_true(mesa.pistola_en_mano())
	mesa.colgar_pistola()
	assert_false(mesa.pistola_en_mano())


# --- Apuntar al cubo ------------------------------------------------------------------------------------

func test_apunta_al_cubo_si_el_eje_corta_la_boca_a_menos_de_25_cm() -> void:
	var boca := mesa.centro_boca()
	var p := mesa.purga()
	assert_true(p.apunta_al_cubo(boca + Vector3(0, 0.15, 0), Vector3.DOWN, boca))
	assert_false(p.apunta_al_cubo(boca + Vector3(0, 0.4, 0), Vector3.DOWN, boca), "a 40 cm queda lejos (máximo 25)")
	assert_false(p.apunta_al_cubo(boca + Vector3(0.3, 0.15, 0), Vector3.DOWN, boca), "fuera de la boca")
	assert_false(p.apunta_al_cubo(boca + Vector3(0, 0.15, 0), Vector3.UP, boca), "apuntando hacia arriba")
	assert_false(p.apunta_al_cubo(boca + Vector3(0, 0.15, 0), Vector3.FORWARD, boca), "apuntando de lado")


# --- Lo que se purga ------------------------------------------------------------------------------------------

func test_disparar_al_cubo_cuenta_el_tiempo_y_los_ml_que_salen() -> void:
	_disparar_al_cubo(2.0)
	var p := mesa.purga()
	assert_almost_eq(p.segundos, 2.0, 0.05)
	# 135 ml/min = 2,25 ml/s.
	assert_almost_eq(p.ml, 2.25 * 2.0, 0.1)
	assert_almost_eq(p.ml_fuera, 0.0, 0.0001)


func test_el_residuo_baja_exponencialmente_con_los_ml_purgados() -> void:
	var e := _estado()
	assert_almost_eq(e.residuo_pistola(), 1.0, 0.0001)
	for ml in [0.0, 1.5, 3.0, 6.0, 9.0]:
		e.purga_ml = ml
		assert_almost_eq(e.residuo_pistola(), exp(-ml / cfg.ml_purga), 0.0001)


func test_la_purga_buena_son_unos_6_ml_y_unos_2_5_s() -> void:
	var e := _estado()
	assert_false(e.purga_buena())
	assert_almost_eq(e.ml_purga_necesarios(), cfg.ml_purga * log(20.0), 0.01)
	assert_almost_eq(e.segundos_purga_necesarios(), 2.5, 0.1)
	assert_between(e.segundos_purga_necesarios(), 2.0, 3.0)
	e.purga_ml = e.ml_purga_necesarios()
	assert_true(e.purga_buena())


func test_con_el_gatillo_sin_pasar_del_umbral_no_se_purga() -> void:
	var boquilla := _sobre_el_cubo()
	for i in 72:
		mesa.procesar_pistola(_muestra(boquilla, Vector3.DOWN, false))
	assert_eq(mesa.purga().ml, 0.0)
	assert_eq(mesa.purga().segundos, 0.0)


func test_disparar_fuera_del_cubo_gasta_pintura_pero_no_purga() -> void:
	var lejos := _sobre_el_cubo() + Vector3(0.4, 0.0, 0.0)
	for i in 72:
		mesa.procesar_pistola(_muestra(lejos, Vector3.DOWN))
	assert_eq(mesa.purga().ml, 0.0)
	assert_gt(mesa.purga().ml_fuera, 1.0)


func test_disparar_a_la_pieza_avisa_que_aun_no_se_esta_pintando() -> void:
	var avisos := [0]
	mesa.purga().disparo_a_la_pieza.connect(func() -> void: avisos[0] += 1)
	var lejos := _sobre_el_cubo() + Vector3(0.4, 0.0, 0.0)
	for i in 20:
		mesa.procesar_pistola(_muestra(lejos, Vector3.FORWARD, true, 135.0, true))
	assert_eq(avisos[0], 1, "un aviso por disparo, no uno por fotograma")


func test_sin_aire_sin_pintura_no_cuenta() -> void:
	var boquilla := _sobre_el_cubo()
	for i in 72:
		var m := _muestra(boquilla, Vector3.DOWN)
		m.sin_pintura = true
		mesa.procesar_pistola(m)
	assert_eq(mesa.purga().ml, 0.0)


func test_la_mesa_cerrada_no_cuenta_nada() -> void:
	mesa.cerrar()
	mesa.procesar_pistola(_muestra(_sobre_el_cubo(), Vector3.DOWN))
	assert_eq(mesa.purga().ml, 0.0)


func test_la_mesa_avisa_de_lo_purgado_y_el_gestor_lo_anota() -> void:
	var recibido: Array[Dictionary] = []
	mesa.purga_cambiada.connect(func(ml: float, s: float, fuera: float) -> void: recibido.append({"ml": ml, "s": s, "fuera": fuera}))
	_disparar_al_cubo(1.0)
	# Al dejar de disparar sale lo último.
	mesa.procesar_pistola(_muestra(_sobre_el_cubo(), Vector3.DOWN, false))
	mesa.procesar(DT, [])
	assert_false(recibido.is_empty())
	assert_almost_eq(float(recibido[recibido.size() - 1]["s"]), 1.0, 0.1)
	assert_gt(float(recibido[recibido.size() - 1]["ml"]), 2.0)


func test_el_residuo_de_la_mesa_coincide_con_el_del_estado() -> void:
	_disparar_al_cubo(2.0)
	var e := _estado(mesa.purga().ml, mesa.purga().segundos)
	assert_almost_eq(mesa.residuo_actual(), e.residuo_pistola(), 0.0001)


func test_sin_limpiar_hay_que_purgar_el_doble() -> void:
	var e := _estado(cfg.ml_purga)
	var limpia := e.residuo_pistola()
	e.pistola_sin_limpiar = true
	assert_gt(e.residuo_pistola(), limpia)
	assert_almost_eq(e.ml_purga_necesarios(), 2.0 * cfg.ml_purga * log(20.0), 0.01)
	# Con el trapo se limpia y vuelve a hacer falta lo normal.
	e.limpieza_trapo_hecha = true
	assert_almost_eq(e.residuo_pistola(), limpia, 0.0001)


func test_el_texto_de_la_causa_dice_cuanto_se_purgo_y_cuanto_hacia_falta() -> void:
	var e := _estado(2.0, 0.9)
	assert_string_contains(e.texto_causa_motas(), "pistola sin purgar (purgaste 0,9 s; hacen falta unos 3 s)")
	var lineas := "\n".join(e.lineas_pistola())
	assert_string_contains(lineas, "Purga: 0,9 s en el cubo (2 ml); hacen falta unos 3 s.")


func test_con_la_purga_buena_la_causa_es_otra_y_la_linea_dice_bien() -> void:
	var e := _estado(12.0, 5.3)
	assert_true(e.purga_buena())
	assert_string_contains("\n".join(e.lineas_pistola()), ": bien.")


# --- Ratón y mando ---------------------------------------------------------------------------------------------

func test_con_el_raton_y_con_el_mando_la_purga_es_la_misma() -> void:
	# Con el mando: se coge acercando la mano y apretando el agarre. Con el ratón: la tecla de escritorio. Lo que se purga es lo mismo.
	var pose := Transform3D(Basis.IDENTITY, _punto_gancho())
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	assert_true(mesa.pistola_en_mano())
	_disparar_al_cubo(1.5)
	var con_mando := [mesa.purga().ml, mesa.purga().segundos]

	mesa.abrir(epoxi, 20.0, false)
	_t = 0.0
	assert_true(mesa.coger_pistola())
	_disparar_al_cubo(1.5)
	assert_eq([mesa.purga().ml, mesa.purga().segundos], con_mando)
