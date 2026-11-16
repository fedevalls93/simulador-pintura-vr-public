extends GutTest
## La mesa de preparación (fase 3d, PR 3d-1) con gestos sintéticos, sin gafas ni ratón: coger una lata, verterla en el vaso (o fuera:
## se derrama), llenar la copa, medir con el cronómetro de la otra mano; que con la mesa cerrada no se dibuja nada; y que con el ratón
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


## Pose de una lata inclinada `grados` hacia +X con el pico sobre el centro del vaso (o desplazado).
func _lata_sobre_el_vaso(grados: float, desplazamiento := Vector3.ZERO) -> Transform3D:
	var base := Basis(Vector3.BACK, -deg_to_rad(grados))
	var pico_local := Vertido.punto_pico(Transform3D(base, Vector3.ZERO), cfg.radio_lata_m, cfg.alto_lata_m)
	var objetivo_pico := mesa.centro_vaso() + Vector3(0.0, mesa_altura_pico(), 0.0) + desplazamiento
	return Transform3D(base, objetivo_pico - pico_local)


func mesa_altura_pico() -> float:
	return 0.12


func _verter(id: StringName, grados: float, segundos: float, desplazamiento := Vector3.ZERO) -> void:
	var mano0 := _coger(id)
	var objetivo := _lata_sobre_el_vaso(grados, desplazamiento)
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
	assert_lte(abierta.triangulos, 3000, "≤ 3.000 triángulos")
	assert_lte(abierta.materiales, 3, "pocos materiales")
	assert_eq(abierta.luces, 0, "sin luces")
	assert_eq(abierta.particulas, 0, "sin partículas")
	assert_eq(abierta.materiales_por_pixel, 0, "todo sin sombreado")
	mesa.cerrar()
	assert_eq(CosteEscena.contar(mesa).mallas, 0, "al cerrar, otra vez nada")


func test_abrir_deja_el_vaso_vacio_y_las_latas_llenas() -> void:
	_abrir()
	assert_true(mesa.abierta)
	assert_eq(mesa.mezcla(), {"base": 0.0, "endurecedor": 0.0, "diluyente": 0.0, "derramado": 0.0})
	for id in ControladorRutina.IDS_LATAS:
		assert_eq(mesa.restante_ml(id), cfg.volumen_lata_ml)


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
	var mano := _mano_para(id, mano0, _lata_sobre_el_vaso(150.0))
	for k in roundi(120.0 / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano, 1.0)])
	# El vaso tiene capacidad limitada: lo que no cabe se derrama; la lata acaba vacía.
	assert_lte(mesa.restante_ml(id), 0.001, "la lata se vacía")
	var m := mesa.mezcla()
	assert_almost_eq(float(m["base"]) + float(m["derramado"]), cfg.volumen_lata_ml, 0.5, "todo lo que salió está en el vaso o derramado")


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


# --- La copa --------------------------------------------------------------------------------

## Mide con la copa: la sumerge, la saca y arranca el cronómetro con la otra mano; para tras `parar_tras_s` desde que sale el chorro.
## Devuelve la medida que cuenta la mesa.
func _medir(previa: Dictionary, parar_tras_s: float, inclinacion_copa := 0.0) -> Dictionary:
	_abrir(previa)
	var medidas: Array = []
	mesa.medida_hecha.connect(func(medido: float, real: float, valida: bool, motivo: String) -> void:
			medidas.append({"medido": medido, "real": real, "valida": valida, "motivo": motivo}))
	var id := ControladorRutina.ID_COPA
	var mano0 := _coger(id, &"izquierda")
	var vaso := mesa.centro_vaso()
	var base_copa := Basis(Vector3.BACK, -deg_to_rad(inclinacion_copa))
	var mano_en := func(altura_fondo: float) -> Transform3D:
		return _mano_para(id, mano0, Transform3D(base_copa, Vector3(vaso.x, vaso.y + altura_fondo, vaso.z)))
	var izq := EntradaMano.crear(&"izquierda", mano_en.call(0.002), 1.0, 0.0)
	# Sumergida: dentro del vaso, con el fondo abajo.
	for k in roundi((cfg.segundos_llenado + 0.3) / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"izquierda", mano_en.call(0.002), 1.0, 0.0), EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0, 0.0)])
	# La saca y la otra mano (derecha) pulsa el gatillo: arranca el cronómetro.
	var alta: Transform3D = mano_en.call(mesa.nivel_liquido_y() - vaso.y + 0.03)
	mesa.procesar(DT, [EntradaMano.crear(&"izquierda", alta, 1.0, 0.0), EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0, 1.0)])
	for k in roundi(parar_tras_s / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"izquierda", alta, 1.0, 0.0), EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0, 0.0)])
	# Y la vuelve a pulsar: para.
	mesa.procesar(DT, [EntradaMano.crear(&"izquierda", alta, 1.0, 0.0), EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0, 1.0)])
	izq = null
	assert_eq(medidas.size(), 1, "una medida")
	return medidas[0] if not medidas.is_empty() else {}


func test_medir_en_el_momento_justo_da_la_viscosidad_de_la_mezcla() -> void:
	var previa := {"base": 200.0, "endurecedor": 66.7, "diluyente": 0.0, "derramado": 0.0}
	var m := await _medir(previa, 14.0)
	assert_true(m["valida"], str(m))
	assert_almost_eq(float(m["real"]), 14.0, 0.01, "a 20 °C la mezcla de la ficha tiene los segundos de la ficha")
	assert_almost_eq(float(m["medido"]), float(m["real"]), 0.1)


func test_con_el_taller_frio_el_chorro_dura_mas() -> void:
	mesa.abrir(epoxi, 14.0, false, {"base": 200.0, "endurecedor": 66.7})
	assert_eq(mesa.temperatura_c, 14.0)
	mesa.procesar(DT, [])
	assert_almost_eq(mesa.viscosidad_actual_s(), 16.3, 0.1, "la propuesta: a 14 °C, 16,3 s")


func test_la_copa_inclinada_da_una_medida_que_no_vale() -> void:
	var m := await _medir({"base": 200.0, "endurecedor": 66.7}, 14.0, 20.0)
	assert_false(m["valida"])
	assert_string_contains(m["motivo"], "inclinada")


func test_sin_liquido_suficiente_no_se_puede_llenar_la_copa() -> void:
	_abrir({"base": 60.0, "endurecedor": 20.0})
	var id := ControladorRutina.ID_COPA
	var mano0 := _coger(id, &"izquierda")
	var vaso := mesa.centro_vaso()
	var mano := _mano_para(id, mano0, Transform3D(Basis.IDENTITY, Vector3(vaso.x, vaso.y + 0.002, vaso.z)))
	for k in roundi(3.0 / DT):
		mesa.procesar(DT, [EntradaMano.crear(&"izquierda", mano, 1.0)])
	assert_false(mesa.copa().esta_llena(), "con 80 ml no queda la copa bajo el líquido")


func test_la_mesa_se_mira_en_el_lado_de_la_mano_libre_y_se_espeja() -> void:
	mesa.colocar(Transform3D.IDENTITY, true)
	var derecha := mesa.centro_mesa()
	mesa.colocar(Transform3D.IDENTITY, false)
	var izquierda := mesa.centro_mesa()
	assert_lt(derecha.x, 0.0, "pistola en la derecha: la mesa, a la izquierda")
	assert_gt(izquierda.x, 0.0, "pistola en la izquierda: la mesa, a la derecha")
	assert_almost_eq(derecha.x, -izquierda.x, 0.0001)
	assert_almost_eq(derecha.y, cfg.altura_mesa_m, 0.0001)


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
