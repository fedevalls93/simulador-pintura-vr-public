extends GutTest
## Depósito completo sobre una pieza (SuperficiePintable con el motor de CPU).
##
## Panel vertical de 1 × 0,5 m, pistola perpendicular a 15 cm. Con un mapa de
## lado impar el centro del panel cae justo en el centro de un texel.

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
const LADO := 65
const CENTRO := Vector3(0, 0, Ayudas.DISTANCIA_M)

var _malla: MeshInstance3D
var _superficie: SuperficiePintable


func _crear(lado: int = LADO, escuchar_bus: bool = false) -> SuperficiePintable:
	_malla = MeshInstance3D.new()
	_malla.mesh = Ayudas.malla_panel()
	_superficie = SuperficiePintable.new()
	_superficie.escuchar_bus = escuchar_bus
	_superficie.forzar_cpu = true
	_superficie.ajustes = Ayudas.ajustes()
	_malla.add_child(_superficie)
	add_child_autofree(_malla)
	if not escuchar_bus:
		assert_true(_superficie.inicializar(Ayudas.pieza(lado), Ayudas.producto(), Ayudas.pistola()))
	return _superficie


func _espesor() -> PackedFloat32Array:
	return _superficie.obtener_mapa_espesor().get_data().to_float32_array()


func test_pasada_perpendicular_a_15_cm_durante_1_s() -> void:
	_crear()
	assert_false(_superficie.usa_gpu())
	assert_eq(_superficie.resolucion(), Vector2i(LADO, LADO))
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 1.0)
	var espesor := _espesor()
	var esperado := Ayudas.tasa_centro_esperada(0.15, 0.65) * 1.0
	assert_almost_eq(espesor[Ayudas.texel_de(0, 0, LADO)], esperado, esperado * 1e-3,
			"espesor húmedo en el centro tras 1 s parado a 15 cm")


func test_simetria_del_abanico_en_el_mapa() -> void:
	_crear()
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 1.0)
	var espesor := _espesor()
	var c := (LADO - 1) / 2
	for k in [1, 2, 4, 6]:
		var i_izq: int = c * LADO + (c - k)
		var i_der: int = c * LADO + (c + k)
		assert_almost_eq(espesor[i_izq], espesor[i_der], maxf(espesor[i_der], 1.0) * 1e-4, "horizontal ±%d" % k)
	for k in [1, 4, 8, 12]:
		var i_arriba: int = (c - k) * LADO + c
		var i_abajo: int = (c + k) * LADO + c
		assert_almost_eq(espesor[i_arriba], espesor[i_abajo], maxf(espesor[i_abajo], 1.0) * 1e-4, "vertical ±%d" % k)
	assert_gt(espesor[(c - 8) * LADO + c], 0.0, "el abanico vertical llega 8 texels (6 cm) arriba")
	assert_eq(espesor[c * LADO + c - 8], 0.0, "pero no 8 texels (12 cm) a los lados")


func test_pasada_horizontal_a_velocidad_constante() -> void:
	_crear()
	var v := 0.45
	Ayudas.pasada(_superficie, Vector3(-0.45, 0, 0.15), Vector3(0.45, 0, 0.15), v)
	var espesor := _espesor()
	# Espesor de una pasada en su línea central: integral en el tiempo de la
	# tasa a lo largo del eje menor del abanico.
	#   caudal · eficiencia / 60 · J / (π · masa · σ_mayor · v)
	# con J = ∫ exp(-ρ²/2) · ventana(ρ) dρ y masa = ∫ exp(-ρ²/2) · ventana(ρ) · ρ dρ.
	var p := Ayudas.pistola()
	var sigma_mayor := Ayudas.sigma_mayor_m(0.15)
	var j := Ayudas.integral_hasta_el_borde(func(rho: float) -> float: return exp(-0.5 * rho * rho) * Ayudas.ventana(rho))
	var masa := Ayudas.integral_hasta_el_borde(func(rho: float) -> float: return exp(-0.5 * rho * rho) * Ayudas.ventana(rho) * rho)
	var esperado := p.caudal_maximo_ml_min * p.eficiencia_transferencia_base / 60.0 * j \
			/ (PI * masa * sigma_mayor * v)
	for x: float in [-0.2, 0.0, 0.2]:
		assert_almost_eq(espesor[Ayudas.texel_de(x, 0, LADO)], esperado, esperado * 0.02, "x = %s" % x)
	# Unos 47 µm húmedos ≈ 16 µm secos de imprimación por pasada.
	assert_between(esperado, 40.0, 60.0)


func test_toda_la_pintura_cae_en_la_pieza_salvo_la_eficiencia() -> void:
	_crear(129)
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 1.0, 10.0)
	var cuentas := _superficie.contabilidad()
	assert_almost_eq(cuentas["pintura_emitida_ml"], 200.0 / 60.0, 1e-3)
	assert_almost_eq(cuentas["eficiencia_transferencia"], 0.65, 0.65 * 0.02)
	assert_almost_eq(cuentas["overspray_ml"], cuentas["pintura_emitida_ml"] - cuentas["pintura_depositada_ml"], 1e-6)
	# La contabilidad coincide con el volumen que hay en el mapa (la fuente de verdad).
	var datos := _superficie.obtener_datos_espesor(32)
	assert_almost_eq(datos.volumen_humedo_ml(), cuentas["pintura_depositada_ml"], cuentas["pintura_depositada_ml"] * 1e-3)


func test_apuntando_al_borde_la_mitad_es_overspray() -> void:
	_crear(129)
	Ayudas.pulverizar_quieta(_superficie, Vector3(-0.5, 0, 0.15), 1.0, 10.0)
	assert_almost_eq(_superficie.eficiencia_transferencia(), 0.65 * 0.5, 0.65 * 0.5 * 0.05)


func test_con_el_gatillo_suelto_no_se_pinta() -> void:
	_crear()
	for i in 20:
		_superficie.depositar(Ayudas.telemetria(i / 90.0, CENTRO, Vector3.FORWARD, false))
	assert_eq(_superficie.contabilidad()["pintura_emitida_ml"], 0.0)
	assert_eq(_espesor()[Ayudas.texel_de(0, 0, LADO)], 0.0)


func test_reiniciar_deja_la_pieza_limpia() -> void:
	_crear()
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 0.2)
	watch_signals(_superficie)
	_superficie.reiniciar()
	assert_signal_emitted(_superficie, "reiniciada")
	var cuentas := _superficie.contabilidad()
	assert_eq(cuentas["pintura_emitida_ml"], 0.0)
	assert_eq(cuentas["pintura_depositada_ml"], 0.0)
	for valor in _espesor():
		if valor != 0.0:
			fail_test("queda pintura tras reiniciar")
			return
	pass_test("mapa a cero")


func test_guardar_y_cargar_estado() -> void:
	_crear()
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 0.5)
	var antes := _espesor()
	var cuentas := _superficie.contabilidad()
	var ruta := "user://test_estado_pintura.bin"
	assert_eq(_superficie.guardar_estado(ruta), OK)
	_superficie.reiniciar()
	assert_eq(_superficie.cargar_estado(ruta), OK)
	assert_eq(_espesor(), antes)
	var despues := _superficie.contabilidad()
	assert_almost_eq(despues["pintura_emitida_ml"], cuentas["pintura_emitida_ml"], 1e-9)
	assert_almost_eq(despues["pintura_depositada_ml"], cuentas["pintura_depositada_ml"], cuentas["pintura_depositada_ml"] * 1e-4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))


func test_cargar_estado_de_otra_resolucion_falla() -> void:
	_crear(33)
	var ruta := "user://test_estado_otra_resolucion.bin"
	assert_eq(_superficie.guardar_estado(ruta), OK)
	_malla.queue_free()
	_crear(LADO)
	assert_eq(_superficie.cargar_estado(ruta), ERR_INVALID_DATA)
	assert_push_error("otra resolución")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))


func test_datos_reducidos_para_evaluacion() -> void:
	_crear()
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 0.5)
	var completo := _superficie.obtener_mapa_espesor()
	var reducido := _superficie.obtener_datos_espesor(16)
	assert_lte(maxi(reducido.ancho, reducido.alto), 16)
	assert_almost_eq(reducido.area_total_m2(), 0.5, 1e-4)
	var areas := _superficie.obtener_mapa_area().get_data().to_float32_array()
	var valores := completo.get_data().to_float32_array()
	var volumen := 0.0
	for i in valores.size():
		volumen += valores[i] * areas[i]
	assert_almost_eq(reducido.volumen_humedo_ml(), volumen, volumen * 1e-4, "agrupar no cambia el volumen")
	assert_almost_eq(reducido.fraccion_solidos, 0.35, 1e-6)
	assert_almost_eq(reducido.espesor_humedo_medio_um(), volumen / 0.5, volumen * 1e-3)
	var centro := reducido.indice(reducido.ancho / 2, reducido.alto / 2)
	assert_true(reducido.pertenece_a_pieza(centro))
	assert_almost_eq(reducido.espesor_seco_um(centro), reducido.espesor_humedo_um[centro] * 0.35, 1e-4)
	var imagen := reducido.imagen_espesor_humedo()
	assert_eq(imagen.get_size(), Vector2i(reducido.ancho, reducido.alto))


func test_descuelgue_hacia_abajo() -> void:
	_crear()
	# 3 s parado: muy por encima del umbral (2 × 57 µm húmedos).
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 3.0, 30.0)
	_superficie.actualizar_acabado_ahora()
	var motor := _superficie._motor as MotorPinturaCPU
	var visual := motor.espesor_visual()
	var espesor := _espesor()
	var abajo := Ayudas.texel_de(0, -0.13, LADO)
	var arriba := Ayudas.texel_de(0, 0.13, LADO)
	assert_almost_eq(espesor[abajo], espesor[arriba], 1e-3, "el espesor real es simétrico")
	assert_gt(visual[abajo], espesor[abajo] + 100.0, "la pintura cuelga hacia abajo")
	assert_almost_eq(visual[arriba], espesor[arriba], 1e-3, "y no hacia arriba")


func test_aspecto_humedo_se_pierde_con_el_tiempo() -> void:
	_crear()
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 0.5)
	var motor := _superficie._motor as MotorPinturaCPU
	var centro := Ayudas.texel_de(0, 0, LADO)
	motor.actualizar_acabado(0.5)
	assert_almost_eq(motor.datos_acabado()[centro * 4 + 1], 1.0, 1e-3, "recién pintado")
	motor.actualizar_acabado(0.5 + 10.0 * motor.tiempo_oreo_s)
	assert_lt(motor.datos_acabado()[centro * 4 + 1], 1e-3, "seco")


func test_pone_el_material_de_acabado() -> void:
	_crear()
	var material := _malla.material_override as ShaderMaterial
	assert_not_null(material)
	assert_eq(material.shader, SuperficiePintable.SHADER_ACABADO)
	assert_eq(material.get_shader_parameter("textura_acabado"), _superficie.obtener_textura_acabado())
	assert_almost_eq(float(material.get_shader_parameter("fraccion_solidos")), 0.35, 1e-6)


func test_funciona_con_el_bus_de_eventos() -> void:
	_crear(33, true)
	watch_signals(EventBus)
	EventBus.sesion_iniciada.emit("prueba", Ayudas.pieza(33), Ayudas.producto(), Ayudas.pistola())
	assert_true(_superficie.esta_lista())
	for i in 3:
		EventBus.telemetria_pistola_actualizada.emit(Ayudas.telemetria(i / 90.0, CENTRO))
	assert_signal_emit_count(EventBus, "pintura_aplicada", 2)
	var parametros: Array = get_signal_parameters(EventBus, "pintura_aplicada")
	assert_almost_eq(float(parametros[1]), 200.0 / 60.0 / 90.0, 1e-6, "volumen emitido en un frame")
	assert_gt(float(parametros[2]), 0.0, "volumen depositado")
	EventBus.sesion_terminada.emit("prueba", &"completada")
	EventBus.telemetria_pistola_actualizada.emit(Ayudas.telemetria(4 / 90.0, CENTRO))
	assert_signal_emit_count(EventBus, "pintura_aplicada", 2, "tras terminar la sesión no se pinta")


func test_fichas_incorrectas() -> void:
	_malla = MeshInstance3D.new()
	_malla.mesh = Ayudas.malla_panel()
	_superficie = SuperficiePintable.new()
	_superficie.escuchar_bus = false
	_malla.add_child(_superficie)
	add_child_autofree(_malla)
	assert_false(_superficie.inicializar(Ayudas.pieza(33), FichaProducto.new(), Ayudas.pistola()))
	assert_push_error("ficha de producto incorrecta")
	assert_false(_superficie.esta_lista())

