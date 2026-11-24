extends GutTest
## La mesa de preparación (fase 3d) con gestos sintéticos, sin gafas ni ratón: coger un bote, verterlo en el vaso (o fuera: se derrama),
## tapar el orificio de la copa y verter el vaso en ella hasta que rebose, medir con el cronómetro de la otra mano, devolver el vaso de
## recogida a la mezcla, el pulsador «Empezar la mezcla de nuevo»; que con la mesa cerrada no se dibuja nada; y que con el ratón
## (ManosEscritorio) sale lo mismo que con los mandos.

const DT := 1.0 / 72.0

var cfg: ConfiguracionRutina
var mesa: ControladorRutina
var epoxi: FichaProducto


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	epoxi = Fichas.producto("imprimacion_epoxi")
	mesa = ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)


func _abrir(previa := {}) -> void:
	mesa.abrir(epoxi, 20.0, false, previa)


## Pone la mano en el punto de agarre de un objeto (con el agarre suelto) y aprieta: lo coge. Devuelve la pose de la mano.
func _coger(id: StringName, mano: StringName = &"derecha") -> Transform3D:
	var punto := mesa.pose_objeto(id) * mesa.objeto(id).punto_agarre
	var pose := Transform3D(Basis.IDENTITY, punto)
	mesa.procesar(DT, [EntradaMano.crear(mano, pose, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(mano, pose, 1.0)])
	return pose


## La pose de la mano que deja el objeto en `objetivo`, sabiendo la pose de la mano al cogerlo.
func _mano_para(id: StringName, mano_al_coger: Transform3D, objetivo: Transform3D) -> Transform3D:
	var desfase := mesa.objeto(id).desfase
	return objetivo * desfase.affine_inverse()


## Pose de un bote inclinado `grados` hacia +X con su pico sobre el centro del vaso (o desplazado), 4 cm por encima del borde.
func _sobre_el_vaso(id: StringName, grados: float, desplazamiento := Vector3.ZERO) -> Transform3D:
	var base := Basis(Vector3.BACK, -deg_to_rad(grados))
	var forma := mesa.forma_recipiente(id)
	var pico_local := Vertido.punto_pico(Transform3D(base, Vector3.ZERO), forma.x, forma.y)
	var objetivo_pico := mesa.centro_vaso() + Vector3(0.0, mesa.ficha_vaso().alto_m + 0.04, 0.0) + desplazamiento
	return Transform3D(base, objetivo_pico - pico_local)


func _verter(id: StringName, grados: float, segundos: float, desplazamiento := Vector3.ZERO) -> void:
	var mano0 := _coger(id)
	var objetivo := _sobre_el_vaso(id, grados, desplazamiento)
	var mano := _mano_para(id, mano0, objetivo)
	for k in roundi(segundos / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano, 1.0)])


func test_cerrada_no_dibuja_nada_y_abierta_cabe_en_el_presupuesto() -> void:
	var cerrada := CosteEscena.contar(mesa)
	assert_eq(cerrada.mallas, 0, "cerrada, no se dibuja ninguna malla")
	assert_eq(cerrada.triangulos, 0)
	_abrir()
	var abierta := CosteEscena.contar(mesa)
	gut.p("Mesa abierta: %s" % str(abierta))
	assert_gt(abierta.mallas, 0)
	assert_lte(abierta.mallas, 18, "≤ 18 mallas (presupuesto de la propuesta)")
	# El tope de la mesa es el de tests/rendimiento/test_coste_escena_pico.gd (los vasos medidores con sus números legibles, 25 nov 2026).
	assert_lte(abierta.triangulos, 4000, "≤ 4.000 triángulos")
	assert_lte(abierta.materiales, 8, "pocos materiales")
	assert_eq(abierta.luces, 0, "sin luces")
	assert_eq(abierta.particulas, 0, "sin partículas")
	assert_eq(abierta.materiales_por_pixel, 0, "todo sin sombreado")
	mesa.cerrar()
	assert_eq(CosteEscena.contar(mesa).mallas, 0, "al cerrar, otra vez nada")


func test_abrir_deja_el_vaso_vacio_y_los_botes_llenos() -> void:
	_abrir()
	assert_true(mesa.abierta)
	assert_eq(mesa.mezcla(), {"base": 0.0, "endurecedor": 0.0, "diluyente": 0.0, "derramado": 0.0})
	assert_eq(mesa.restante_ml(ControladorRutina.ID_LATA_BASE), cfg.volumen_lata_ml, "pintura: lata de 1 l")
	assert_eq(mesa.restante_ml(ControladorRutina.ID_LATA_ENDURECEDOR), cfg.volumen_lata_pequena_ml, "endurecedor: lata de 0,5 l")
	assert_eq(mesa.restante_ml(ControladorRutina.ID_LATA_DILUYENTE), cfg.volumen_botella_ml, "diluyente: botella de 1 l")


func test_verter_en_el_vaso_echa_lo_que_dice_el_angulo_y_el_tiempo() -> void:
	_abrir()
	watch_signals(mesa)
	_verter(ControladorRutina.ID_LATA_BASE, 80.0, 2.0)
	var base := float(mesa.mezcla()["base"])
	# 2 s a (80° − umbral) ÷ rango del caudal máximo; el umbral sube un poco al vaciarse la lata.
	var esperado_max := cfg.caudal_vertido_max_ml_s * clampf((80.0 - cfg.inclinacion_lata_llena_grados) / cfg.rango_inclinacion_grados, 0.0, 1.0) * 2.0
	assert_gt(base, esperado_max * 0.9, "cae lo esperado")
	assert_lte(base, esperado_max + 0.5)
	assert_eq(float(mesa.mezcla()["derramado"]), 0.0, "todo dentro del vaso")
	assert_almost_eq(mesa.restante_ml(ControladorRutina.ID_LATA_BASE), cfg.volumen_lata_ml - base, 0.01, "lo que cae sale de la lata")
	assert_signal_emitted(mesa, "mezcla_cambiada")
	assert_signal_emitted(mesa, "vibracion_pedida", "el mando vibra al verter")


func test_por_debajo_del_umbral_no_cae_nada() -> void:
	_abrir()
	_verter(ControladorRutina.ID_LATA_BASE, cfg.inclinacion_lata_llena_grados - 5.0, 1.0)
	assert_eq(float(mesa.mezcla()["base"]), 0.0)


func test_mas_inclinacion_echa_mas_en_el_mismo_tiempo() -> void:
	_abrir()
	_verter(ControladorRutina.ID_LATA_BASE, 70.0, 1.0)
	var poco := float(mesa.mezcla()["base"])
	mesa.cerrar()
	_abrir()
	_verter(ControladorRutina.ID_LATA_BASE, 90.0, 1.0)
	assert_gt(float(mesa.mezcla()["base"]), poco)


func test_verter_fuera_del_vaso_se_derrama_y_no_entra() -> void:
	_abrir()
	_verter(ControladorRutina.ID_LATA_DILUYENTE, 80.0, 1.0, Vector3(0.3, 0.0, 0.0))
	assert_eq(float(mesa.mezcla()["diluyente"]), 0.0, "no entra en el vaso")
	assert_gt(float(mesa.mezcla()["derramado"]), 5.0, "se cuenta como derramado")


func test_cada_lata_echa_su_componente() -> void:
	_abrir()
	_verter(ControladorRutina.ID_LATA_ENDURECEDOR, 80.0, 1.0)
	var m := mesa.mezcla()
	assert_eq(float(m["base"]), 0.0)
	assert_gt(float(m["endurecedor"]), 0.0)
	assert_eq(float(m["diluyente"]), 0.0)


func test_una_lata_se_vacia_y_deja_de_echar() -> void:
	_abrir()
	var id := ControladorRutina.ID_LATA_BASE
	var mano0 := _coger(id)
	var mano := _mano_para(id, mano0, _sobre_el_vaso(id, 150.0))
	for k in roundi(120.0 / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano, 1.0)])
	# El vaso tiene capacidad limitada: lo que no cabe se derrama (el vaso medidor, de 1,15 l, se llena con algo más de una lata); la lata acaba vacía.
	assert_lte(mesa.restante_ml(id), 0.001, "la lata se vacía")
	var m := mesa.mezcla()
	assert_almost_eq(float(m["base"]) + float(m["derramado"]), cfg.volumen_lata_ml, 0.5, "todo lo que salió está en el vaso o derramado")
	assert_almost_eq(float(m["base"]), minf(mesa.vaso().capacidad_ml, cfg.volumen_lata_ml), 0.5, "en el vaso, lo que cabe")


func test_al_soltar_la_lata_vuelve_a_su_sitio() -> void:
	_abrir()
	var id := ControladorRutina.ID_LATA_BASE
	var sitio := mesa.objeto(id).sitio
	_coger(id)
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, Vector3(1.0, 1.5, 1.0)), 1.0)])
	assert_ne(mesa.pose_objeto(id).origin, sitio.origin)
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, Vector3(1.0, 1.5, 1.0)), 0.0)])
	for k in roundi((cfg.segundos_volver_al_sitio + 0.1) / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, Vector3(1.0, 1.5, 1.0)), 0.0)])
	assert_eq(mesa.pose_objeto(id), sitio)


func test_hay_objeto_al_alcance_para_que_el_agarre_no_coja_el_panel() -> void:
	_abrir()
	var id := ControladorRutina.ID_LATA_BASE
	var cerca := Transform3D(Basis.IDENTITY, mesa.pose_objeto(id) * mesa.objeto(id).punto_agarre)
	mesa.procesar(DT, [EntradaMano.crear(&"izquierda", cerca, 0.0)])
	assert_true(mesa.hay_objeto_al_alcance(&"izquierda"))
	mesa.procesar(DT, [EntradaMano.crear(&"izquierda", Transform3D(Basis.IDENTITY, Vector3(5.0, 5.0, 5.0)), 0.0)])
	assert_false(mesa.hay_objeto_al_alcance(&"izquierda"))
	mesa.cerrar()
	assert_false(mesa.hay_objeto_al_alcance(&"izquierda"), "con la mesa cerrada, ningún objeto")


# --- La copa sobre su trípode -------------------------------------------------------------------

## Coge el vaso de mezcla con la derecha y lo deja inclinado `grados` con su pico sobre la boca de la copa. Devuelve la pose de la mano.
func _vaso_sobre_la_copa(grados: float) -> Transform3D:
	var id := ControladorRutina.ID_VASO
	var mano0 := _coger(id)
	var forma := mesa.forma_recipiente(id)
	var base := Basis(Vector3.BACK, -deg_to_rad(grados))
	var pico := Vertido.punto_pico(Transform3D(base, Vector3.ZERO), forma.x, forma.y)
	return _mano_para(id, mano0, Transform3D(base, mesa.boca_copa() + Vector3(0.0, 0.04, 0.0) - pico))


## La izquierda bajo el orificio (lo tapa) o lejos, y su gatillo (que la copa no usa: el cronómetro va solo).
func _izquierda(tapando: bool, gatillo := 0.0) -> EntradaMano:
	var pose := Transform3D(Basis.IDENTITY, mesa.orificio_copa() + Vector3(0.0, -0.01, 0.0) if tapando else Vector3(5.0, 5.0, 5.0))
	return EntradaMano.crear(&"izquierda", pose, 0.0, gatillo)


## Mide con la copa como en el taller: tapa el orificio con la izquierda, vierte el vaso en la copa hasta que rebosa, deja el vaso, espera
## tapado `tapado_s` y suelta (el cronómetro arranca solo); espera `parar_tras_s` (se para solo al vaciarse). `gatillo`: aprieta además el
## gatillo de la izquierda al soltar y al final (como el cronómetro manual de antes): no debe cambiar nada.
func _medir(previa: Dictionary, parar_tras_s: float, tapado_s := 1.2, temperatura := 20.0, gatillo := 0.0) -> Dictionary:
	mesa.abrir(epoxi, temperatura, false, previa)
	var medidas: Array = []
	mesa.medida_hecha.connect(func(medido: float, real: float, valida: bool, motivo: String) -> void:
			medidas.append({"medido": medido, "real": real, "valida": valida, "motivo": motivo}))
	var mano := _vaso_sobre_la_copa(120.0)
	var k := 0
	while not mesa.copa().esta_llena() and k < roundi(20.0 / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano, 1.0), _izquierda(true)])
		k += 1
	assert_true(mesa.copa().esta_llena(), "vertiendo el vaso con el orificio tapado, la copa se llena y rebosa")
	# Deja el vaso (vuelve a su sitio) y espera con el orificio tapado.
	for n in roundi(tapado_s / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0), _izquierda(true)])
	# Suelta (destapa): el cronómetro arranca solo.
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0), _izquierda(false, gatillo)])
	for n in roundi(parar_tras_s / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0), _izquierda(false)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0), _izquierda(false, gatillo)])
	assert_eq(medidas.size(), 1, "una medida")
	return medidas[0] if not medidas.is_empty() else {}


func test_medir_en_el_momento_justo_da_la_viscosidad_de_la_mezcla() -> void:
	var m := await _medir({"base": 300.0, "endurecedor": 100.0}, 14.05)
	assert_true(m["valida"], str(m))
	assert_almost_eq(float(m["real"]), 14.0, 0.05, "a 20 °C la mezcla de la ficha tiene los segundos de la ficha")
	assert_almost_eq(float(m["medido"]), float(m["real"]), 0.1)
	# Los 100 ml de la copa han caído al vaso de recogida y han salido del vaso de mezcla.
	assert_almost_eq(mesa.recogida().total_ml(), cfg.capacidad_copa_ml, 0.5, "la copa cae al vaso de recogida")
	var total := float(mesa.mezcla()["base"]) + float(mesa.mezcla()["endurecedor"])
	assert_lt(total, 400.0 - cfg.capacidad_copa_ml + 0.5, "lo vertido en la copa sale del vaso de mezcla")
	assert_almost_eq(float(mesa.mezcla()["base"]) / float(mesa.mezcla()["endurecedor"]), 3.0, 0.001, "la mezcla no cambia de proporción")


func test_con_el_taller_frio_el_hilo_dura_mas() -> void:
	mesa.abrir(epoxi, 14.0, false, {"base": 200.0, "endurecedor": 66.7})
	assert_eq(mesa.temperatura_c, 14.0)
	mesa.procesar(DT, [])
	assert_almost_eq(mesa.viscosidad_actual_s(), 16.3, 0.1, "la propuesta: a 14 °C, 16,3 s")


## Copa automática: el gatillo no interviene en nada. Apretarlo al soltar, durante la medida o al final no arranca, no para ni anula: la medida
## es la misma que sin tocarlo. Y en la mesa, soltar la copa sin llenarla avisa en el cuadro.
func test_el_gatillo_no_interviene_en_la_medida_de_la_copa() -> void:
	var sin := await _medir({"base": 300.0, "endurecedor": 100.0}, 14.05)
	mesa.cerrar()
	var con := await _medir({"base": 300.0, "endurecedor": 100.0}, 14.05, 1.2, 20.0, 1.0)
	assert_true(con["valida"], str(con))
	assert_almost_eq(float(con["medido"]), float(sin["medido"]), 0.0001, "con o sin gatillo, la misma medida")
	# Gatillo apretado a mitad de la medida: tampoco cambia nada.
	mesa.cerrar()
	mesa.abrir(epoxi, 20.0, false, {"base": 300.0, "endurecedor": 100.0})
	var mano := _vaso_sobre_la_copa(120.0)
	var k := 0
	while not mesa.copa().esta_llena() and k < roundi(20.0 / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano, 1.0), _izquierda(true)])
		k += 1
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0), _izquierda(false)])
	assert_true(mesa.copa().midiendo(), "al soltarla llena, arranca solo")
	for n in roundi(5.0 / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0, 1.0), _izquierda(false, 1.0 if n % 20 < 10 else 0.0)])
	assert_true(mesa.copa().midiendo(), "apretar gatillos no la para")
	assert_true(mesa.copa().cronometro_corriendo)


func test_soltar_la_copa_sin_llenarla_avisa_en_el_cuadro() -> void:
	mesa.abrir(epoxi, 20.0, false, {"base": 300.0, "endurecedor": 100.0})
	var mano := _vaso_sobre_la_copa(120.0)
	for n in roundi(0.5 / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano, 1.0), _izquierda(true)])
	assert_false(mesa.copa().esta_llena())
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0), _izquierda(false)])
	assert_false(mesa.copa().midiendo())
	assert_eq(mesa.aviso_actual(), cfg.texto("copa_llena_rebosar"))


func test_volcar_el_vaso_de_recogida_devuelve_la_copa_a_la_mezcla() -> void:
	await _medir({"base": 300.0, "endurecedor": 100.0}, 14.05)
	var antes := mesa.vaso().total_ml()
	var en_recogida := mesa.recogida().total_ml()
	assert_gt(en_recogida, 90.0)
	# Espera a que el vaso de mezcla vuelva a su sitio, coge el vaso de recogida y vuélcalo sobre el de mezcla.
	for n in roundi((cfg.segundos_volver_al_sitio + 0.1) / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0)])
	var id := ControladorRutina.ID_RECOGIDA
	var mano0 := _coger(id)
	var forma := mesa.forma_recipiente(id)
	var base := Basis(Vector3.BACK, -deg_to_rad(130.0))
	var pico := Vertido.punto_pico(Transform3D(base, Vector3.ZERO), forma.x, forma.y)
	var mano := _mano_para(id, mano0, Transform3D(base, mesa.centro_vaso() + Vector3(0.0, mesa.ficha_vaso().alto_m + 0.03, 0.0) - pico))
	for n in roundi(10.0 / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano, 1.0)])
	assert_almost_eq(mesa.recogida().total_ml(), 0.0, 0.01, "el vaso de recogida queda vacío")
	assert_almost_eq(mesa.vaso().total_ml(), antes + en_recogida, 0.5, "lo de la copa vuelve a la mezcla")
	assert_almost_eq(float(mesa.estado_mesa()["devuelto_ml"]), en_recogida, 0.5)


func test_si_no_se_devuelve_se_descuenta_de_la_mezcla_y_con_la_opcion_vuelve_solo() -> void:
	await _medir({"base": 300.0, "endurecedor": 100.0}, 14.05)
	assert_lt(mesa.vaso().total_ml(), 301.0, "sin devolverlo, la mezcla tiene 100 ml menos")
	var otra := cfg.duplicate() as ConfiguracionRutina
	otra.devolver_copa_sola = true
	var mesa2 := ControladorRutina.new()
	mesa2.configuracion = otra
	add_child_autofree(mesa2)
	mesa2.colocar(Transform3D.IDENTITY, true)
	mesa = mesa2
	await _medir({"base": 300.0, "endurecedor": 100.0}, 14.05)
	assert_almost_eq(mesa.vaso().total_ml(), 400.0, 0.5, "con devolver_copa_sola, la copa vuelve sola a la mezcla")
	assert_almost_eq(mesa.recogida().total_ml(), 0.0, 0.01)


# --- Empezar la mezcla de nuevo ----------------------------------------------------------------

func test_el_pulsador_vacia_todo_y_cuenta_lo_tirado() -> void:
	_abrir()
	watch_signals(mesa)
	_verter(ControladorRutina.ID_LATA_BASE, 80.0, 2.0)
	_verter(ControladorRutina.ID_LATA_DILUYENTE, 150.0, 0.5, Vector3(0.3, 0.0, 0.0))
	var sacado := 0.0
	for id in ControladorRutina.IDS_LATAS:
		sacado += mesa.volumen_de(id) - mesa.restante_ml(id)
	assert_gt(sacado, 20.0)
	# Suelta lo que lleva y pulsa la seta bajando la mano sobre ella.
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, Vector3(5.0, 5.0, 5.0)), 0.0)])
	var encima := Transform3D(Basis.IDENTITY, mesa.punto_pulsador() + Vector3(0.0, 0.1, 0.0))
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", encima, 0.0)])
	assert_signal_not_emitted(mesa, "mezcla_reiniciada", "acercarse por encima no lo pulsa")
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, mesa.punto_pulsador() + Vector3(0.0, 0.005, 0.0)), 0.0)])
	assert_signal_emitted(mesa, "mezcla_reiniciada")
	assert_almost_eq(float(get_signal_parameters(mesa, "mezcla_reiniciada")[0]), sacado, 0.01, "se tira todo lo sacado de los botes")
	assert_eq(mesa.mezcla(), {"base": 0.0, "endurecedor": 0.0, "diluyente": 0.0, "derramado": 0.0}, "el vaso vacío y nada derramado")
	for id in ControladorRutina.IDS_LATAS:
		assert_eq(mesa.restante_ml(id), mesa.volumen_de(id), "los botes, como al principio")
	assert_eq(mesa.copa().cronometro_s, 0.0)
	# Con la mano quieta sobre la seta no se vuelve a pulsar.
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, mesa.punto_pulsador() + Vector3(0.0, 0.005, 0.0)), 0.0)])
	assert_signal_emit_count(mesa, "mezcla_reiniciada", 1, "una vez por gesto")


func test_el_pulsador_tambien_con_el_rayo_y_el_gatillo_sin_arrancar_el_cronometro() -> void:
	_abrir()
	watch_signals(mesa)
	var desde := mesa.punto_pulsador() + Vector3(0.0, 0.4, 0.6)
	var mira := Transform3D.IDENTITY.looking_at(mesa.punto_pulsador() - desde, Vector3.UP)
	mira.origin = desde
	mesa.procesar(DT, [EntradaMano.crear(&"izquierda", mira, 0.0, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"izquierda", mira, 0.0, 1.0)])
	assert_signal_emitted(mesa, "mezcla_reiniciada", "el rayo apuntando a la seta y el gatillo la pulsan")
	assert_false(mesa.copa().cronometro_corriendo, "ese gatillo no arranca el cronómetro")


func test_reiniciar_en_la_sesion_suma_lo_tirado_al_informe() -> void:
	var est := EstadoRutina.new()
	est.pedida = true
	est.reinicios = 2
	est.tirado_reinicio_ml = 180.0
	var lineas := "\n".join(est.lineas_informe())
	assert_string_contains(lineas, "tiraste 180 ml al reiniciar")
	var ahorro := ResumenAhorro.calcular(epoxi, 50.0, 60.0, ParametrosAhorro.por_defecto(), 180.0)
	var sin := ResumenAhorro.calcular(epoxi, 50.0, 60.0, ParametrosAhorro.por_defecto())
	assert_almost_eq(float(ahorro["pintura_real_ml"]) - float(sin["pintura_real_ml"]), 180.0, 0.001, "lo tirado cuenta como pintura gastada")
	assert_gt(float(ahorro["coste_eur"]), float(sin["coste_eur"]))
	assert_string_contains(ResumenAhorro.texto(ahorro), "tiraste 180 ml al reiniciar")


func test_el_puesto_esta_siempre_en_el_mismo_sitio_y_con_la_mano_solo_se_espeja_lo_de_la_mesa() -> void:
	mesa.colocar(Transform3D.IDENTITY, true)
	var centro_derecha := mesa.centro_mesa()
	var lata_derecha := mesa.pose_objeto(ControladorRutina.ID_LATA_BASE).origin
	var gancho_derecha := mesa.punto_gancho().global_position
	mesa.colocar(Transform3D.IDENTITY, false)
	assert_eq(mesa.centro_mesa(), centro_derecha, "la mesa no cambia de sitio con la mano de la pistola")
	assert_almost_eq(centro_derecha.y, cfg.altura_mesa_m, 0.0001)
	assert_almost_eq(mesa.pose_objeto(ControladorRutina.ID_LATA_BASE).origin.x, -lata_derecha.x, 0.0001, "el orden de los objetos se espeja")
	assert_almost_eq(mesa.punto_gancho().global_position.x, -gancho_derecha.x, 0.0001, "el gancho cambia de lado")
	assert_almost_eq(mesa.punto_gancho().global_position.y, gancho_derecha.y, 0.0001)


func test_el_gancho_esta_en_el_lado_de_la_pistola_y_la_mesa_se_oculta_con_cerrar() -> void:
	_abrir()
	assert_not_null(mesa.punto_gancho())
	assert_gt(mesa.punto_gancho().global_position.x, 0.0, "con la pistola a la derecha, el gancho está a la derecha")
	mesa.cerrar()
	assert_false(mesa.abierta)
	assert_false(mesa.visible)


# --- Ratón y mandos dan el mismo resultado --------------------------------------------------

func test_con_el_raton_sale_lo_mismo_que_con_los_mandos() -> void:
	# Se hace un gesto con las manos del ratón (ManosEscritorio: clic, rueda, mover) y se graban las EntradaMano que fabrican; luego se
	# repiten tal cual en otra mesa como si las diera un mando. La lógica es la misma, así que sale el mismo vaso.
	var vista := SubViewport.new()
	vista.size = Vector2i(1280, 720)
	add_child_autofree(vista)
	var camara := Camera3D.new()
	vista.add_child(camara)
	camara.position = Vector3(0.0, 1.5, 1.0)
	camara.look_at(Vector3(0.0, 0.9, 0.0), Vector3.UP)
	_abrir()
	var manos := ManosEscritorio.new(cfg)
	manos.activar(cfg.altura_mesa_m)
	manos.consulta_lleva = func(mano: StringName) -> bool: return mesa.objeto_llevado_por(mano)
	var grabadas: Array = []
	var fotograma := func(cursor: Vector2) -> void:
		var entrada := manos.entrada(&"derecha", camara, cursor, DT)
		var otra := manos.entrada(&"izquierda", camara, cursor, DT)
		grabadas.append([_copiar(entrada), _copiar(otra)])
		mesa.procesar(DT, [entrada, otra])
	# El cursor sobre la lata de la base (se proyecta su punto de agarre a la pantalla).
	var punto_lata := mesa.pose_objeto(ControladorRutina.ID_LATA_BASE) * mesa.objeto(ControladorRutina.ID_LATA_BASE).punto_agarre
	var cursor := camara.unproject_position(punto_lata)
	fotograma.call(cursor)
	manos.al_pulsar_raton(_clic())
	for k in 3:
		fotograma.call(cursor)
	assert_true(mesa.objeto_llevado_por(&"derecha"), "el clic cogió la lata")
	# Mayús + rueda sube la lata y la rueda sola la inclina (70°: 14 muescas de 5°).
	for k in 5:
		manos.al_pulsar_raton(_rueda(true, true))
		fotograma.call(cursor)
	for k in 14:
		manos.al_pulsar_raton(_rueda(true, false))
		fotograma.call(cursor)
	# Con la lata como está, se calcula dónde hay que llevar la mano para que el pico caiga sobre el vaso (en el plano de la mano).
	var lata := mesa.objeto(ControladorRutina.ID_LATA_BASE)
	var pico := Vertido.punto_pico(lata.pose, cfg.radio_lata_m, cfg.alto_lata_m)
	assert_eq(mesa.forma_recipiente(ControladorRutina.ID_LATA_BASE), Vector2(cfg.radio_lata_m, cfg.alto_lata_m))
	var mano_ahora := manos.entrada(&"derecha", camara, cursor, 0.0).pose.origin
	var hacia := mesa.centro_vaso() - Vector3(pico.x - mano_ahora.x, 0.0, pico.z - mano_ahora.z)
	hacia.y = mano_ahora.y
	var hacia_vaso := camara.unproject_position(hacia)
	for k in 20:
		fotograma.call(cursor.lerp(hacia_vaso, (k + 1) / 20.0))
	for k in roundi(2.0 / DT):
		fotograma.call(hacia_vaso)
	var con_raton := mesa.mezcla()
	# La misma secuencia con las entradas grabadas, como si fueran de un mando.
	var otra_mesa := ControladorRutina.new()
	add_child_autofree(otra_mesa)
	otra_mesa.colocar(Transform3D.IDENTITY, true)
	otra_mesa.abrir(epoxi, 20.0, false)
	for par: Array in grabadas:
		otra_mesa.procesar(DT, [_copiar(par[0]), _copiar(par[1])])
	var con_mando := otra_mesa.mezcla()
	gut.p("Con ratón: %s" % str(con_raton))
	assert_gt(float(con_raton["base"]), 5.0, "con el ratón se puede verter de verdad en el vaso")
	assert_eq(con_mando, con_raton, "mismo vaso con la entrada del mando y con la del ratón")


func test_con_el_raton_la_tecla_t_tapa_el_orificio_de_la_copa() -> void:
	_abrir({"base": 300.0, "endurecedor": 100.0})
	var manos := ManosEscritorio.new(cfg)
	manos.activar(cfg.altura_mesa_m)
	manos.consulta_orificio_copa = func() -> Vector3: return mesa.orificio_copa()
	var fotograma := func() -> void:
		mesa.procesar(DT, [manos.entrada(&"derecha", null, Vector2.ZERO, DT), manos.entrada(&"izquierda", null, Vector2.ZERO, DT)])
	fotograma.call()
	assert_false(mesa.copa().tapada)
	manos.alternar_tapar_copa()
	fotograma.call()
	assert_true(mesa.copa().tapada, "T pone la otra mano bajo el orificio: lo tapa como un mando")
	manos.alternar_tapar_copa()
	fotograma.call()
	assert_false(mesa.copa().tapada, "otra vez T: lo destapa")


func _copiar(e: EntradaMano) -> EntradaMano:
	return EntradaMano.crear(e.mano, e.pose, e.agarre, e.gatillo, e.velocidad, e.activa)


func _clic() -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	return e


func _rueda(arriba: bool, con_mayus: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP if arriba else MOUSE_BUTTON_WHEEL_DOWN
	e.pressed = true
	e.factor = 1.0
	e.shift_pressed = con_mayus
	return e


func test_con_el_raton_ctrl_mas_rueda_gira_lo_que_se_lleva_sobre_su_eje_y_el_vertido_sigue_igual() -> void:
	_abrir()
	var manos := ManosEscritorio.new(cfg)
	manos.activar(cfg.altura_mesa_m)
	var antes := manos.entrada(&"derecha", null, Vector2.ZERO, DT).pose.basis
	var rueda := _rueda(true, false)
	rueda.ctrl_pressed = true
	for k in 6:
		manos.al_pulsar_raton(rueda)
	assert_almost_eq(manos.giro_grados_vertical, 6.0 * cfg.escritorio_grados_giro_vertical_por_muesca, 0.0001, "Ctrl + rueda gira (15° por muesca)")
	var despues := manos.entrada(&"derecha", null, Vector2.ZERO, DT).pose.basis
	assert_almost_eq(despues.y.dot(antes.y), 1.0, 0.0001, "su eje no se inclina: solo gira sobre sí mismo")
	assert_lt(despues.x.dot(antes.x), 0.5, "y las escalas dan la vuelta (90° de 6 muescas de 15°)")
	manos.al_pulsar_raton(_rueda(true, false))
	assert_almost_eq(manos.inclinacion_grados, cfg.escritorio_grados_por_muesca, 0.0001, "la rueda sola sigue inclinando")
	assert_almost_eq(manos.entrada(&"derecha", null, Vector2.ZERO, 0.0).pose.basis.y.dot(Vector3.UP), cos(deg_to_rad(cfg.escritorio_grados_por_muesca)), 0.0001)
