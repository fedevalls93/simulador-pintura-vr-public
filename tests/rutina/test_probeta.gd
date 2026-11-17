extends GutTest
## Prueba de abanico en la probeta (fase 3d-2): la mancha se calcula en la CPU con el mismo modelo de depósito que la pieza, sobre una
## rejilla de 64 × 32, y con la boquilla sucia (asimetría del abanico) sale torcida.

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
const DT := 1.0 / 72.0

var cfg: ConfiguracionRutina
var probeta: ProbetaAbanico
var modelo: ModeloPulverizacion


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	modelo = Ayudas.modelo()
	probeta = ProbetaAbanico.new(cfg, modelo)
	# Papel en z = 0 mirando a +Z (hacia quien dispara), centrado en el origen.
	probeta.colocar(Vector3.ZERO, Basis.IDENTITY)


## Disparo con la boquilla delante del papel (+Z), apuntando a −Z, con el abanico en vertical (eje mayor = arriba).
func _disparar(segundos: float, boquilla := Vector3(0.0, 0.0, 0.13), caudal := 135.0) -> void:
	var t := 0.0
	while t < segundos:
		var m := Ayudas.telemetria(t, boquilla, Vector3.BACK * -1.0, true, caudal)
		probeta.procesar(DT, m)
		t += DT
	probeta.sincronizar()


func _suma() -> float:
	probeta.sincronizar()
	var s := 0.0
	for um in probeta.espesor_um:
		s += um
	return s


func test_el_datos_de_la_ficha_son_validos() -> void:
	assert_eq(cfg.validar(), PackedStringArray())


func test_la_rejilla_es_de_64_por_32() -> void:
	assert_eq(probeta.espesor_um.size(), 64 * 32)


func test_un_disparo_deja_una_mancha_centrada() -> void:
	_disparar(0.5)
	assert_gt(_suma(), 0.0)
	var c := probeta.centro_de_masas()
	assert_almost_eq(c.x, 0.0, 0.005)
	assert_almost_eq(c.y, 0.0, 0.005)


func test_la_mancha_coincide_con_el_modelo_de_deposito() -> void:
	# La celda central recibe lo que dice ModeloPulverizacion.tasa_um_s en ese punto.
	_disparar(0.5)
	var nx := cfg.rejilla_probeta.x
	var ny := cfg.rejilla_probeta.y
	var ix := nx / 2
	var iy := ny / 2
	var celda_x := (ix + 0.5) / nx * cfg.tamano_probeta_m.x - cfg.tamano_probeta_m.x * 0.5
	var celda_y := cfg.tamano_probeta_m.y * 0.5 - (iy + 0.5) / ny * cfg.tamano_probeta_m.y
	var pistola := Ayudas.pistola()
	var esperado := modelo.tasa_um_s(Vector3(celda_x, celda_y, 0.0), Vector3.BACK, Vector3(0, 0, 0.13), Vector3.FORWARD,
			Vector3.UP, 135.0, pistola.anchura_abanico_m * 0.5, pistola.relacion_aspecto_abanico) * (0.5 + DT)
	assert_almost_eq(probeta.espesor_um[iy * nx + ix], esperado, esperado * 0.05)


func test_la_misma_integral_con_distinta_asimetria() -> void:
	_disparar(0.5)
	var simetrica := _suma()
	var tilt := ProbetaAbanico.new(cfg, Ayudas.modelo())
	tilt.colocar(Vector3.ZERO, Basis.IDENTITY)
	tilt.establecer_asimetria(0.4)
	var t := 0.0
	while t < 0.5:
		tilt.procesar(DT, Ayudas.telemetria(t, Vector3(0, 0, 0.13), Vector3.FORWARD, true, 135.0))
		t += DT
	tilt.sincronizar()
	var suma := 0.0
	for um in tilt.espesor_um:
		suma += um
	# Una inclinación lineal del reparto no cambia la masa total (a la resolución de la rejilla, algo menos de 2 %).
	assert_almost_eq(suma, simetrica, simetrica * 0.03)


func test_boquilla_limpia_mancha_simetrica_y_no_torcida() -> void:
	_disparar(0.5)
	assert_lt(absf(probeta.desviacion_reparto()), 0.01)
	assert_eq(probeta.veces, 1)
	assert_false(probeta.torcida)


func test_con_asimetria_el_centro_de_masas_se_desplaza_y_sale_torcida() -> void:
	probeta.establecer_asimetria(0.3)
	_disparar(0.5)
	var c := probeta.centro_de_masas()
	# El eje mayor del abanico es vertical (+Y): carga más el lado de arriba (asimetría positiva).
	assert_gt(c.y, 0.0005)
	assert_almost_eq(c.x, 0.0, 0.002)
	assert_true(probeta.torcida)
	assert_gt(absf(probeta.desviacion), cfg.desviacion_mancha_torcida)


func test_mas_asimetria_mas_desviacion_monotono() -> void:
	var anterior := -1.0
	for a in [0.0, 0.1, 0.2, 0.3, 0.4]:
		var p := ProbetaAbanico.new(cfg, Ayudas.modelo())
		p.colocar(Vector3.ZERO, Basis.IDENTITY)
		p.establecer_asimetria(a)
		var t := 0.0
		while t < 0.4:
			p.procesar(DT, Ayudas.telemetria(t, Vector3(0, 0, 0.13), Vector3.FORWARD, true, 135.0))
			t += DT
		p.sincronizar()
		var d := absf(p.desviacion_reparto())
		assert_gt(d, anterior, "asimetría %s" % a)
		anterior = d


func test_el_cuarto_de_lado_a_lado_del_papel_cabe() -> void:
	# El abanico de 18 cm a 13 cm de la probeta cabe en el papel de 30 × 20 cm: ~38 × 10 celdas.
	_disparar(0.3)
	var nx := cfg.rejilla_probeta.x
	var con_pintura := 0
	for um in probeta.espesor_um:
		if um > 0.0:
			con_pintura += 1
	assert_gt(con_pintura, 100)
	assert_lt(con_pintura, nx * cfg.rejilla_probeta.y)


func test_solo_cuenta_si_se_dispara_a_distancia_buena() -> void:
	# A 40 cm el abanico mancha pero la prueba no cuenta (la distancia de pintar es 8–20 cm).
	_disparar(0.5, Vector3(0, 0, 0.4))
	assert_eq(probeta.veces, 0)
	assert_gt(_suma(), 0.0)


func test_con_el_gatillo_suelto_no_hay_mancha_ni_prueba() -> void:
	var t := 0.0
	while t < 0.5:
		probeta.procesar(DT, Ayudas.telemetria(t, Vector3(0, 0, 0.13), Vector3.FORWARD, false))
		t += DT
	assert_eq(_suma(), 0.0)
	assert_eq(probeta.veces, 0)


func test_un_disparo_demasiado_corto_no_cuenta() -> void:
	_disparar(0.05)
	assert_eq(probeta.veces, 0)


func test_dos_disparos_separados_son_dos_pruebas() -> void:
	_disparar(0.4)
	# Pausa de más de 0,5 s con el gatillo suelto.
	for i in 60:
		probeta.procesar(DT, Ayudas.telemetria(i * DT, Vector3(0, 0, 0.13), Vector3.FORWARD, false))
	_disparar(0.4)
	assert_eq(probeta.veces, 2)


func test_una_pasada_horizontal_cuenta_una_sola_prueba() -> void:
	var t := 0.0
	while t < 0.6:
		var x := -0.1 + t * 0.3
		probeta.procesar(DT, Ayudas.telemetria(t, Vector3(x, 0, 0.13), Vector3.FORWARD, true, 135.0))
		t += DT
	probeta.sincronizar()
	assert_eq(probeta.veces, 1)


func test_la_imagen_es_de_8_kb_y_enseña_la_mancha_y_la_elipse() -> void:
	_disparar(0.5)
	var imagen: Image = probeta.imagen(Color(0.2, 0.3, 0.8), false)
	assert_eq(imagen.get_size(), Vector2i(64, 32))
	assert_eq(imagen.get_data().size(), 64 * 32 * 4)
	var con_elipse: Image = probeta.imagen(Color(0.2, 0.3, 0.8), true)
	assert_ne(imagen.get_data(), con_elipse.get_data())
	# En el centro, la mancha es más oscura que el papel.
	assert_lt(imagen.get_pixel(32, 16).get_luminance(), imagen.get_pixel(2, 2).get_luminance())


# --- La probeta de la mesa (con la pistola en la mano) ---------------------------------------------------------

func _mesa(asimetria := 0.0) -> ControladorRutina:
	var mesa := ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)
	mesa.configurar_equipo(Ayudas.pistola(), Ayudas.ajustes())
	mesa.abrir(Fichas.producto("imprimacion_epoxi"), 20.0, false, {"pistola": {"asimetria": asimetria}})
	return mesa


## Disparo de `segundos` a 13 cm del papel de la mesa, apuntando hacia él.
func _disparar_a_la_mesa(mesa: ControladorRutina, segundos: float, t0 := 0.0) -> float:
	var centro: Vector3 = mesa.probeta()._centro
	var boquilla := centro + Vector3(0.0, 0.0, 0.13)
	var t := t0
	while t < t0 + segundos:
		mesa.procesar_pistola(Ayudas.telemetria(t, boquilla, Vector3.FORWARD, true, 135.0))
		mesa.procesar(DT, [])
		t += DT
	mesa.probeta().sincronizar()
	return t


func test_en_la_mesa_el_papel_esta_en_la_probeta_y_mira_al_alumno() -> void:
	var mesa := _mesa()
	var p := mesa.probeta()
	assert_almost_eq(p._centro.y, 0.9 + cfg.altura_probeta_m + cfg.tamano_probeta_m.y * 0.5, 0.001)
	assert_almost_eq((p._base.z - Vector3.BACK).length(), 0.0, 0.001)


func test_una_boquilla_limpia_da_una_mancha_recta_y_la_prueba_cuenta() -> void:
	var mesa := _mesa(0.0)
	var avisos: Array[Dictionary] = []
	mesa.probeta_cambiada.connect(func(veces: int, d: float, desv: float, torcida: bool) -> void:
		avisos.append({"veces": veces, "d": d, "desv": desv, "torcida": torcida}))
	_disparar_a_la_mesa(mesa, 0.6)
	assert_eq(avisos.size(), 1)
	assert_eq(avisos[0]["veces"], 1)
	assert_almost_eq(float(avisos[0]["d"]), 0.13, 0.01)
	assert_false(avisos[0]["torcida"])


func test_con_la_asimetria_minima_de_la_ficha_la_mancha_ya_sale_torcida() -> void:
	# Lo mínimo que siembra data/rutina/ (20 %) tiene que verse en la probeta: si no, la prueba no serviría de nada.
	var mesa := _mesa(cfg.asimetria_boquilla_min)
	_disparar_a_la_mesa(mesa, 0.6)
	assert_true(mesa.probeta().torcida, "desviación %s" % mesa.probeta().desviacion)


func test_limpiar_la_boquilla_deja_el_abanico_recto_y_el_papel_limpio() -> void:
	var mesa := _mesa(0.3)
	mesa.coger_pistola()
	_disparar_a_la_mesa(mesa, 0.6)
	assert_true(mesa.probeta().torcida)
	# Boquilla en el cubo y 24 muescas (720°).
	var sobre_el_cubo := mesa.centro_boca() + Vector3(0.0, 0.1, 0.0)
	var t := 2.0
	mesa.procesar_pistola(Ayudas.telemetria(t, sobre_el_cubo, Vector3.DOWN, false))
	for i in 24:
		var e := EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, sobre_el_cubo), 1.0)
		e.giro_grados = 30.0
		mesa.procesar(DT, [e])
	assert_true(mesa.limpieza().boquilla_limpia())
	var suma := 0.0
	for um in mesa.probeta().espesor_um:
		suma += um
	assert_eq(suma, 0.0, "otro papel para repetir la prueba")
	_disparar_a_la_mesa(mesa, 0.6, 3.0)
	assert_false(mesa.probeta().torcida, "tras limpiar sale recta")
	assert_lt(absf(mesa.probeta().desviacion_reparto()), 0.01)


func test_con_el_raton_y_con_el_mando_la_mancha_es_la_misma() -> void:
	var con_mando := _mesa(0.3)
	var pose := Transform3D(Basis.IDENTITY, con_mando.punto_gancho().global_position)
	con_mando.procesar(DT, [EntradaMano.crear(&"derecha", pose, 0.0)])
	con_mando.procesar(DT, [EntradaMano.crear(&"derecha", pose, 1.0)])
	_disparar_a_la_mesa(con_mando, 0.6)
	var con_raton := _mesa(0.3)
	assert_true(con_raton.coger_pistola())
	_disparar_a_la_mesa(con_raton, 0.6)
	assert_eq(con_raton.probeta().espesor_um, con_mando.probeta().espesor_um)
	assert_eq(con_raton.probeta().veces, con_mando.probeta().veces)


func test_la_asimetria_de_la_prueba_es_la_misma_que_la_de_pintar() -> void:
	# La mancha de la probeta usa el MISMO modelo que la pieza: ModeloPulverizacion con la misma asimetría.
	var m := Ayudas.modelo()
	m.asimetria_abanico = 0.3
	var simetrico := Ayudas.modelo()
	var punto := Vector3(0.0, 0.03, 0.0)
	var a := m.tasa_um_s(punto, Vector3.BACK, Vector3(0, 0, 0.13), Vector3.FORWARD, Vector3.UP, 135.0)
	var b := simetrico.tasa_um_s(punto, Vector3.BACK, Vector3(0, 0, 0.13), Vector3.FORWARD, Vector3.UP, 135.0)
	var c := m.tasa_um_s(-punto, Vector3.BACK, Vector3(0, 0, 0.13), Vector3.FORWARD, Vector3.UP, 135.0)
	assert_gt(a, b, "el lado cargado recibe más")
	assert_lt(c, b, "el otro, menos")
	assert_almost_eq(a + c, 2.0 * b, b * 0.01, "una inclinación lineal no cambia la masa")


func test_el_hilo_no_se_bloquea_con_muchas_muestras() -> void:
	# La mancha es un cálculo acotado (solo las celdas que toca el abanico): un disparo de 1 s a 72 Hz cabe de sobra en un fotograma.
	var t := 0.0
	var peor_us := 0
	for i in 72:
		var m := Ayudas.telemetria(t, Vector3(0.0, 0.0, 0.13), Vector3.FORWARD, true, 135.0)
		var t0 := Time.get_ticks_usec()
		probeta.procesar(DT, m)
		peor_us = maxi(peor_us, Time.get_ticks_usec() - t0)
		t += DT
	probeta.sincronizar()
	gut.p("Peor fotograma del hilo principal: %d µs" % peor_us)
	assert_lt(peor_us, 1500, "en el hilo principal solo se apunta la muestra y se lanza el lote: menos de 1,5 ms")
	assert_gt(_suma(), 0.0)
