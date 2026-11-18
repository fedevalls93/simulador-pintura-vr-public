extends GutTest
## El depósito de la pistola se llena a mano (arreglos de la mesa, 18 nov 2026, 2.ª tanda): el vaso de mezcla ya no pasa solo al depósito, se vierte
## en su boca con el mismo gesto que los demás pasos (inclinar la muñeca), con la pistola colgada del gancho o en la mano. Solo lo que llega a la
## taza es pintura disponible; lo que no cabe o cae fuera se derrama; lo que queda en el vaso se ve y se anota; y con el ratón sale lo mismo.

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


## El vaso con esa mezcla de la ficha (3 : 1) ya hecha.
func _con_mezcla(base: float, diluyente: float = 0.0) -> void:
	_abrir({"base": base, "endurecedor": base / 3.0, "diluyente": diluyente})


func _sobre_la_boca(altura: float = 0.04, desplazamiento := Vector3.ZERO) -> Vector3:
	return mesa.pose_boca_deposito().origin + Vector3(0.0, altura, 0.0) + desplazamiento


func test_el_vaso_ya_no_pasa_solo_al_deposito() -> void:
	_con_mezcla(240.0)
	assert_eq(mesa.deposito_ml(), 0.0, "mezclar no llena el depósito: hay que verterlo")
	mesa.procesar(5.0, [])
	assert_eq(mesa.deposito_ml(), 0.0)
	assert_almost_eq(float(mesa.contenido_vaso()["base"]), 240.0, 0.001)


func test_verter_el_vaso_sobre_la_boca_llena_el_deposito_y_vacia_el_vaso() -> void:
	_con_mezcla(240.0)
	watch_signals(mesa)
	var mano := GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 140.0, _sobre_la_boca(), 15.0)
	assert_almost_eq(mesa.deposito_ml(), 320.0, 0.05, "los 240 + 80 ml del vaso están en el depósito")
	assert_almost_eq(float(mesa.contenido_vaso()["base"]) + float(mesa.contenido_vaso()["endurecedor"]), 0.0, 0.05, "y el vaso, vacío")
	assert_eq(float(mesa.mezcla()["derramado"]), 0.0, "nada se derramó")
	assert_almost_eq(float(mesa.contenido_deposito()["base"]), 240.0, 0.05, "cada componente en su sitio")
	assert_almost_eq(float(mesa.contenido_deposito()["endurecedor"]), 80.0, 0.05)
	# Lo mezclado (lo que se evalúa) sigue siendo todo, esté donde esté.
	assert_almost_eq(float(mesa.mezcla()["base"]), 240.0, 0.05)
	assert_signal_emitted(mesa, "mezcla_cambiada")
	assert_signal_emitted(mesa, "recipientes_cambiados")
	var estado := mesa.estado_mesa()
	assert_true(estado.has("deposito") and estado.has("vaso"), "el estado de la mesa lleva el depósito y el vaso (para el informe y para volver a abrirla)")
	GestosMesa.soltar(mesa, &"derecha", mano)


func test_el_chorro_cae_hasta_el_nivel_del_deposito_y_con_el_mismo_tono_de_contraste() -> void:
	_con_mezcla(240.0)
	GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 140.0, _sobre_la_boca(), 2.0)
	var chorro := mesa.get_node("Chorro") as MeshInstance3D
	assert_true(chorro.visible, "se ve el chorro")
	assert_true((chorro.material_override as StandardMaterial3D).albedo_color.is_equal_approx(cfg.color_liquido), "con el tono de contraste, no el del producto")
	var abajo := chorro.global_position.y - chorro.scale.y * 0.5
	var nivel := mesa.pose_boca_deposito().origin.y - (cfg.alto_deposito_m - mesa.vaso().altura_de_ml(0.0)) * 1.0
	assert_lt(abajo, mesa.pose_boca_deposito().origin.y, "cae dentro de la taza")
	assert_gt(abajo, nivel - 0.001, "sin pasar del fondo")


func test_verter_fuera_de_la_boca_se_derrama_y_no_cuenta() -> void:
	_con_mezcla(240.0)
	GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 140.0, _sobre_la_boca(0.04, Vector3(0.0, 0.0, 0.2)), 5.0)
	assert_eq(mesa.deposito_ml(), 0.0, "a 20 cm de la boca no entra nada")
	assert_gt(float(mesa.mezcla()["derramado"]), 10.0, "lo que cae fuera cuenta como derrame")


func test_por_debajo_del_borde_de_la_taza_no_entra() -> void:
	_con_mezcla(240.0)
	GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 140.0, _sobre_la_boca(-0.06), 5.0)
	assert_eq(mesa.deposito_ml(), 0.0, "con el pico más bajo que el borde de la taza, el chorro no entra")


func test_lo_que_no_cabe_se_derrama_y_el_deposito_se_ve_lleno() -> void:
	# Un vaso lleno (750 ml) sobre un depósito de 600: sobran 150 ml, que se derraman.
	_abrir({"mesa": {"vaso": {ModeloMezcla.BASE: 560.0, ModeloMezcla.ENDURECEDOR: 190.0}}})
	GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 150.0, _sobre_la_boca(), 40.0)
	assert_almost_eq(mesa.deposito_ml(), cfg.capacidad_deposito_ml, 0.05, "el depósito se llena hasta su capacidad")
	assert_true(mesa.deposito_lleno())
	assert_almost_eq(float(mesa.mezcla()["derramado"]), 750.0 - cfg.capacidad_deposito_ml, 0.5, "lo que no cabe se derrama")
	mesa.procesar(0.2, [])
	assert_true(mesa.estado_visual()["deposito_lleno"], "la marca de «lleno» (anillo en la boca) cambia de color")


func test_al_rellenar_pintando_solo_cabe_lo_que_falta() -> void:
	_abrir({"deposito_previo_ml": 500.0, "mesa": {"vaso": {ModeloMezcla.BASE: 225.0, ModeloMezcla.ENDURECEDOR: 75.0}}})
	assert_eq(mesa.deposito_ml(), 500.0, "la pistola ya llevaba 500 ml")
	GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 140.0, _sobre_la_boca(), 20.0)
	assert_almost_eq(mesa.deposito_ml(), cfg.capacidad_deposito_ml, 0.05, "se llena hasta arriba")
	assert_almost_eq(float(mesa.contenido_deposito()["total"]), 100.0, 0.05, "lo vertido ahora son solo los 100 ml que faltaban")
	assert_almost_eq(float(mesa.mezcla()["derramado"]), 200.0, 0.5, "el resto del vaso se derrama")


func test_lo_vertido_se_recuerda_al_volver_a_abrir_la_mesa_y_reiniciar_lo_tira() -> void:
	_con_mezcla(240.0)
	GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 140.0, _sobre_la_boca(), 15.0)
	var estado := mesa.estado_mesa()
	var mezcla := mesa.mezcla()
	mesa.cerrar()
	mesa.abrir(epoxi, 20.0, false, {"base": mezcla["base"], "endurecedor": mezcla["endurecedor"], "diluyente": mezcla["diluyente"],
			"derramado": mezcla["derramado"], "mesa": estado})
	assert_almost_eq(mesa.deposito_ml(), 320.0, 0.1, "se vuelve a «Antes de pintar» y el depósito sigue como estaba")
	assert_eq(mesa.mezcla()["base"], mezcla["base"])
	# «Empezar la mezcla de nuevo» tira también lo del depósito (todo lo que se había sacado de los botes).
	var tirado := mesa.reiniciar_mezcla()
	assert_almost_eq(tirado, 320.0, 0.2)
	assert_eq(mesa.deposito_ml(), 0.0)


func test_con_la_pistola_en_la_mano_la_boca_sigue_a_la_pistola_y_se_vierte_igual() -> void:
	_con_mezcla(120.0)
	# La mano de la pistola (derecha) coge la pistola del gancho; la pistola (gun/) manda su telemetría: boquilla hacia −Z, a 1,2 m de altura.
	var pistola := mesa.objeto(ControladorRutina.ID_PISTOLA)
	var mano_pistola := Transform3D(Basis.IDENTITY, pistola.punto_agarre_global())
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano_pistola, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano_pistola, 1.0)])
	assert_true(mesa.pistola_en_mano())
	var boquilla := Vector3(-0.1, 1.2, 0.5)
	mesa.procesar_pistola(GestosMesa.muestra_pistola(boquilla, Vector3(0, 0, -1), Vector3(1, 0, 0), 1.0))
	var boca := mesa.pose_boca_deposito().origin
	assert_almost_eq(boca.distance_to(boquilla + cfg.boca_deposito_desde_boquilla_m), 0.0, 0.0001, "la boca está donde dice la telemetría de la pistola")
	# La otra mano (izquierda) lleva el vaso y lo vierte sobre esa boca.
	var otra := [EntradaMano.crear(&"derecha", mano_pistola, 1.0)]
	GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 140.0, boca + Vector3(0.0, 0.04, 0.0), 10.0, &"izquierda", otra)
	assert_almost_eq(mesa.deposito_ml(), 160.0, 0.5, "con la pistola en la mano también se llena")


func test_con_la_pistola_inclinada_en_la_mano_la_boca_sigue_su_eje() -> void:
	_con_mezcla(120.0)
	var pistola := mesa.objeto(ControladorRutina.ID_PISTOLA)
	var mano_pistola := Transform3D(Basis.IDENTITY, pistola.punto_agarre_global())
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano_pistola, 0.0)])
	mesa.procesar(DT, [EntradaMano.crear(&"derecha", mano_pistola, 1.0)])
	# Pistola girada 90° sobre su eje (mirando −Z): lo que era «arriba» (la taza) pasa a la derecha.
	var base := Basis(Vector3(0, 0, -1), deg_to_rad(-90.0))
	var arriba := base * Vector3.UP
	mesa.procesar_pistola(GestosMesa.muestra_pistola(Vector3.ZERO, Vector3(0, 0, -1), base * Vector3.RIGHT, 1.0))
	var boca := mesa.pose_boca_deposito()
	assert_almost_eq(boca.basis.y.dot(arriba), 1.0, 0.0001, "los ejes de la pistola salen de la telemetría (hacia dónde mira y su eje del abanico)")
	assert_almost_eq(boca.origin.distance_to(base * cfg.boca_deposito_desde_boquilla_m), 0.0, 0.0001)


# --- Con el ratón ----------------------------------------------------------------------------------------------

func test_con_el_raton_clic_en_el_vaso_y_la_rueda_para_inclinarlo_sobre_el_deposito() -> void:
	var vista := SubViewport.new()
	vista.size = Vector2i(1280, 720)
	add_child_autofree(vista)
	var camara := Camera3D.new()
	vista.add_child(camara)
	camara.position = Vector3(0.2, 1.9, 1.4)
	camara.look_at(Vector3(0.1, 1.0, 0.0), Vector3.UP)
	_con_mezcla(240.0)
	var manos := ManosEscritorio.new(cfg)
	manos.activar(cfg.altura_mesa_m)
	manos.consulta_lleva = func(mano: StringName) -> bool: return mesa.objeto_llevado_por(mano)
	var fotograma := func(cursor: Vector2) -> void:
		mesa.procesar(DT, [manos.entrada(&"derecha", camara, cursor, DT), manos.entrada(&"izquierda", camara, cursor, DT)])
	var punto_vaso := mesa.pose_objeto(ControladorRutina.ID_VASO) * mesa.objeto(ControladorRutina.ID_VASO).punto_agarre
	var cursor := camara.unproject_position(punto_vaso)
	fotograma.call(cursor)
	manos.al_pulsar_raton(_clic())
	for k in 3:
		fotograma.call(cursor)
	assert_true(mesa.objeto_llevado_por(&"derecha"), "el clic cogió el vaso")
	# Mayús + rueda sube la mano hasta la boca del depósito y la rueda inclina el vaso (hasta 120°).
	for k in 24:
		manos.al_pulsar_raton(_rueda(true, true))
		fotograma.call(cursor)
	for k in 24:
		manos.al_pulsar_raton(_rueda(true, false))
		fotograma.call(cursor)
	# Se lleva la mano para que el pico quede sobre la boca (en el plano de la mano).
	var vaso_objeto := mesa.objeto(ControladorRutina.ID_VASO)
	var forma := mesa.forma_recipiente(ControladorRutina.ID_VASO)
	var pico := Vertido.punto_pico(vaso_objeto.pose, forma.x, forma.y)
	var mano_ahora := manos.entrada(&"derecha", camara, cursor, 0.0).pose.origin
	var boca := mesa.pose_boca_deposito().origin
	var hacia := Vector3(mano_ahora.x + boca.x - pico.x, mano_ahora.y, mano_ahora.z + boca.z - pico.z)
	var hacia_boca := camara.unproject_position(hacia)
	for k in 20:
		fotograma.call(cursor.lerp(hacia_boca, (k + 1) / 20.0))
	assert_gte(Vertido.punto_pico(vaso_objeto.pose, forma.x, forma.y).y, boca.y - 0.005, "con la mano subida, el pico queda por encima del borde de la taza")
	for k in roundi(10.0 / DT):
		fotograma.call(hacia_boca)
	gut.p("Con ratón: depósito %s ml, vaso %s" % [str(mesa.deposito_ml()), str(mesa.contenido_vaso())])
	assert_gt(mesa.deposito_ml(), 50.0, "con el ratón se llena el depósito de la pistola de verdad")
	# El controlador no sabe de dónde vienen las manos: con un mando sale lo mismo (lo comprueban los gestos sintéticos de arriba, con la misma lógica).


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
