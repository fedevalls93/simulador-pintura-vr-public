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
	_superficie.calidad = Ayudas.calidad()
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
	var mapa := _superficie.obtener_mapa(32)
	assert_almost_eq(mapa.volumen_humedo_ml(), cuentas["pintura_depositada_ml"], cuentas["pintura_depositada_ml"] * 1e-3)
	assert_almost_eq(mapa.volumen_emitido_ml, cuentas["pintura_emitida_ml"], 1e-9, "el mapa lleva la pintura emitida")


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


func test_mapa_reducido_para_evaluacion() -> void:
	_crear()
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 0.5)
	var completo := _superficie.obtener_mapa_espesor()
	var reducido := _superficie.obtener_mapa(16)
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
	assert_almost_eq(reducido.espesor_seco_um(centro), reducido.humedo_um[centro] * 0.35, 1e-4)
	var imagen := reducido.imagen_espesor_humedo()
	assert_eq(imagen.get_size(), Vector2i(reducido.ancho, reducido.alto))
	# Panel de 1 × 0,5 m con UV completas: el cuadrado UV mide 1 × 0,5 m.
	assert_almost_eq(reducido.tamano_m, Vector2(1.0, 0.5), Vector2.ONE * 1e-4)
	assert_true(reducido.validar().is_empty(), " ".join(reducido.validar()))
	# Cada celda sabe dónde está en la pieza: un punto del panel se proyecta a su UV.
	var uv := reducido.proyectar(Vector3(0.25, -0.125, 0.0))
	assert_almost_eq(uv, Vector2(0.75, 0.75), Vector2.ONE * (1.0 / 16.0))
	assert_eq(reducido.proyectar(Vector3(0.0, 0.0, 0.5)), MapaEspesor.UV_INVALIDA, "lejos de la pieza no hay UV")


func test_mapa_completo_coincide_con_el_motor() -> void:
	_crear()
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 0.2)
	var mapa := _superficie.obtener_mapa()
	assert_eq(Vector2i(mapa.ancho, mapa.alto), _superficie.resolucion())
	assert_eq(mapa.humedo_um, _espesor())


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
	motor.actualizar_acabado(0.5 + 10.0 * motor.configuracion.constante_fluidez_s)
	assert_lt(motor.datos_acabado()[centro * 4 + 1], 1e-3, "seco")


func test_pone_el_material_de_acabado() -> void:
	_crear()
	var material := _malla.get_surface_override_material(0) as ShaderMaterial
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
	# El mapa se publica unos frames después (se agrupa en otro hilo), a la
	# resolución de evaluación.
	assert_signal_not_emitted(EventBus, "mapa_espesor_listo")
	await wait_for_signal(EventBus.mapa_espesor_listo, 10.0)
	assert_signal_emitted(EventBus, "mapa_espesor_listo")
	var publicado: Array = get_signal_parameters(EventBus, "mapa_espesor_listo")
	assert_eq(publicado[0], "prueba")
	var mapa := publicado[1] as MapaEspesor
	assert_not_null(mapa)
	assert_almost_eq(mapa.volumen_emitido_ml, 2 * 200.0 / 60.0 / 90.0, 1e-6)


func test_cancelada_no_publica_el_mapa() -> void:
	_crear(33, true)
	watch_signals(EventBus)
	EventBus.sesion_iniciada.emit("prueba", Ayudas.pieza(33), Ayudas.producto(), Ayudas.pistola())
	EventBus.sesion_terminada.emit("prueba", &"cancelada")
	await wait_process_frames(3)
	assert_signal_not_emitted(EventBus, "mapa_espesor_listo")


func test_material_solo_en_la_cara_pintable() -> void:
	# Malla con dos superficies como las de pieces/: la 1 tiene UV = (-1, -1).
	var malla := Ayudas.malla_panel()
	var arrays := malla.surface_get_arrays(0)
	var uvs := PackedVector2Array()
	uvs.resize((arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size())
	uvs.fill(Vector2(-1, -1))
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var trasera := StandardMaterial3D.new()
	_malla = MeshInstance3D.new()
	_malla.mesh = malla
	_malla.set_surface_override_material(1, trasera)
	_superficie = SuperficiePintable.new()
	_superficie.escuchar_bus = false
	_superficie.forzar_cpu = true
	_superficie.ajustes = Ayudas.ajustes()
	_superficie.calidad = Ayudas.calidad()
	_malla.add_child(_superficie)
	add_child_autofree(_malla)
	assert_true(_superficie.inicializar(Ayudas.pieza(LADO), Ayudas.producto(), Ayudas.pistola()))
	assert_is(_malla.get_surface_override_material(0), ShaderMaterial, "la cara pintable lleva el acabado")
	assert_same(_malla.get_surface_override_material(1), trasera, "la trasera conserva su material")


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



## Pieza girada después de hornearla (soporte giratorio): pintar la pieza girada con la
## pistola girada igual debe dejar exactamente la misma pintura que sin girar nada.
func test_pieza_girada_tras_hornear_pinta_en_el_mismo_sitio() -> void:
	_crear()
	Ayudas.pasada(_superficie, Vector3(-0.3, 0.05, 0.15), Vector3(0.3, -0.05, 0.15), 0.45)
	var sin_girar := _espesor()
	_superficie.reiniciar()
	var giro := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(70.0)), Vector3(0.0, 0.1, -0.05))
	_malla.global_transform = giro * _malla.global_transform
	var duracion := Vector3(-0.3, 0.05, 0.15).distance_to(Vector3(0.3, -0.05, 0.15)) / 0.45
	var muestras := roundi(duracion * Ayudas.FRECUENCIA_HZ)
	for i in muestras + 1:
		var f := float(i) / muestras
		var t := Ayudas.telemetria(i / Ayudas.FRECUENCIA_HZ, Vector3(-0.3, 0.05, 0.15).lerp(Vector3(0.3, -0.05, 0.15), f))
		t.velocidad_m_s = (Vector3(0.3, -0.05, 0.15) - Vector3(-0.3, 0.05, 0.15)).normalized() * 0.45
		t.posicion_boquilla_m = giro * t.posicion_boquilla_m
		t.direccion = giro.basis * t.direccion
		t.eje_abanico = giro.basis * t.eje_abanico
		t.velocidad_m_s = giro.basis * t.velocidad_m_s
		_superficie.depositar(t)
	var girada := _espesor()
	var maximo := 0.0
	for i in sin_girar.size():
		maximo = maxf(maximo, absf(sin_girar[i] - girada[i]))
	assert_gt(Array(sin_girar).max(), 10.0, "la pasada ha pintado")
	assert_lt(maximo, 0.01, "misma pintura texel a texel (diferencia máxima %.4f µm)" % maximo)
