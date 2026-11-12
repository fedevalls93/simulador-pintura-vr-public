extends GutTest
## La escena de la pistola (gun/pistola.tscn) publica la telemetría por
## EventBus, calcula caudal y velocidad, mide la pieza con un rayo y graba
## la sesión. La entrada se simula con una fuente falsa (sin xr/).

const ESCENA := preload("res://gun/pistola.tscn")
const DT := 1.0 / 90.0


class FuenteFalsa:
	extends RefCounted
	signal ajuste_pedido(parametro: StringName, pasos: int)
	signal visualizacion_cono_alternada
	var apertura: float = 0.0
	var vibraciones: Array[float] = []

	func obtener_apertura_gatillo() -> float:
		return apertura

	func vibrar(amplitud: float) -> void:
		vibraciones.append(amplitud)


var _pistola: Pistola
var _fuente: FuenteFalsa


func _ficha(caudal_maximo: float = 200.0) -> FichaPistola:
	var ficha := FichaPistola.new()
	ficha.id = "prueba"
	ficha.caudal_maximo_ml_min = caudal_maximo
	ficha.distancia_referencia_m = 0.15
	ficha.anchura_abanico_m = 0.2
	ficha.relacion_aspecto_abanico = 0.25
	return ficha


func _ajustes() -> AjustesPistola:
	var ajustes := AjustesPistola.new()
	ajustes.umbral_apertura_pintura = 0.1
	ajustes.regulacion_caudal_inicial = 1.0
	ajustes.regulacion_caudal_minima = 0.2
	ajustes.regulacion_caudal_maxima = 1.0
	ajustes.paso_regulacion_caudal = 0.1
	ajustes.regulacion_abanico_inicial = 1.0
	ajustes.regulacion_abanico_minima = 0.3
	ajustes.regulacion_abanico_maxima = 1.0
	ajustes.paso_regulacion_abanico = 0.1
	ajustes.amplitud_vibracion_maxima = 0.4
	ajustes.alcance_rayo_m = 1.0
	return ajustes


func before_each() -> void:
	_pistola = ESCENA.instantiate() as Pistola
	_pistola.ficha_pistola = _ficha()
	_pistola.ajustes = _ajustes()
	add_child_autofree(_pistola)
	# Los tests llaman a procesar_muestra() a mano, con tiempos conocidos.
	_pistola.set_physics_process(false)
	_fuente = FuenteFalsa.new()
	_pistola.establecer_fuente_entrada(_fuente)
	watch_signals(EventBus)


func _anadir_panel(posicion: Vector3, capa: int) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = capa
	cuerpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.0, 1.0, 0.02)
	forma.shape = caja
	cuerpo.add_child(forma)
	add_child_autofree(cuerpo)
	cuerpo.global_position = posicion
	return cuerpo


func test_emite_una_telemetria_por_muestra() -> void:
	for i in 3:
		_pistola.procesar_muestra(DT)
	assert_signal_emit_count(EventBus, "telemetria_pistola_actualizada", 3)
	var m: Variant = get_signal_parameters(EventBus, "telemetria_pistola_actualizada")[0]
	assert_true(m is TelemetriaPistola, "el bus recibe una TelemetriaPistola")
	assert_eq(m, _pistola.obtener_ultima_telemetria())


func test_posicion_y_ejes_salen_de_la_punta_de_la_boquilla() -> void:
	_pistola.global_position = Vector3(1.0, 2.0, 3.0)
	var m := _pistola.procesar_muestra(DT)
	var punta := (_pistola.get_node("PuntaBoquilla") as Node3D).global_position
	assert_almost_eq(m.posicion_boquilla_m.distance_to(punta), 0.0, 0.00001)
	assert_almost_eq(m.direccion.distance_to(Vector3.FORWARD), 0.0, 0.00001)
	assert_almost_eq(m.eje_abanico.distance_to(Vector3.UP), 0.0, 0.00001,
			"con la pistola derecha el abanico sale vertical (pasadas horizontales)")
	# Girada 90° a la izquierda, pulveriza hacia -X.
	_pistola.rotate_y(PI * 0.5)
	m = _pistola.procesar_muestra(DT)
	assert_almost_eq(m.direccion.distance_to(Vector3.LEFT), 0.0, 0.00001)


func test_velocidad_de_la_boquilla() -> void:
	for i in 20:
		_pistola.global_position = Vector3(0.4 * i * DT, 1.5, 0.0)
		_pistola.procesar_muestra(DT)
	var m := _pistola.obtener_ultima_telemetria()
	assert_almost_eq(m.velocidad_m_s.x, 0.4, 0.001)
	assert_almost_eq(m.rapidez_m_s(), 0.4, 0.001)


func test_el_tiempo_avanza_con_cada_muestra() -> void:
	var t1 := _pistola.procesar_muestra(0.01).tiempo_s
	var t2 := _pistola.procesar_muestra(0.02).tiempo_s
	assert_almost_eq(t2 - t1, 0.02, 0.000001)


func test_gatillo_controla_caudal_y_avisa_al_cambiar() -> void:
	var m := _pistola.procesar_muestra(DT)
	assert_false(m.gatillo_pulsado)
	assert_eq(m.caudal_ml_min, 0.0)
	_fuente.apertura = 0.05
	m = _pistola.procesar_muestra(DT)
	assert_false(m.gatillo_pulsado, "en la zona de solo aire no sale pintura")
	_fuente.apertura = 1.0
	m = _pistola.procesar_muestra(DT)
	assert_true(m.gatillo_pulsado)
	assert_almost_eq(m.caudal_ml_min, 200.0, 0.001)
	assert_almost_eq(m.apertura_gatillo, 1.0, 0.0001)
	_pistola.procesar_muestra(DT)
	_fuente.apertura = 0.0
	_pistola.procesar_muestra(DT)
	assert_signal_emit_count(EventBus, "gatillo_cambiado", 2, "solo al empezar y al terminar de salir pintura")
	assert_eq(get_signal_parameters(EventBus, "gatillo_cambiado", 0)[0], true)
	assert_eq(get_signal_parameters(EventBus, "gatillo_cambiado", 1)[0], false)


func test_apertura_fuera_de_rango_se_limita() -> void:
	_fuente.apertura = 1.7
	assert_eq(_pistola.procesar_muestra(DT).apertura_gatillo, 1.0)
	_fuente.apertura = -0.3
	assert_eq(_pistola.procesar_muestra(DT).apertura_gatillo, 0.0)


func test_sin_fuente_de_entrada_no_pinta() -> void:
	_pistola.establecer_fuente_entrada(null)
	var m := _pistola.procesar_muestra(DT)
	assert_eq(m.apertura_gatillo, 0.0)
	assert_false(m.gatillo_pulsado)


func test_reguladores_desde_la_fuente_de_entrada() -> void:
	watch_signals(_pistola)
	_fuente.ajuste_pedido.emit(Pistola.AJUSTE_CAUDAL, -2)
	_fuente.ajuste_pedido.emit(Pistola.AJUSTE_ABANICO, -5)
	assert_almost_eq(_pistola.obtener_regulacion_caudal(), 0.8, 0.00001)
	assert_almost_eq(_pistola.obtener_regulacion_abanico(), 0.5, 0.00001)
	assert_signal_emit_count(_pistola, "reguladores_cambiados", 2)
	_fuente.apertura = 1.0
	var m := _pistola.procesar_muestra(DT)
	assert_almost_eq(m.caudal_ml_min, 160.0, 0.001)
	assert_almost_eq(m.regulacion_caudal, 0.8, 0.00001)
	assert_almost_eq(m.anchura_abanico_m, 0.1, 0.00001)
	assert_almost_eq(m.alto_abanico_m, 0.05, 0.00001)


func test_reguladores_no_salen_de_sus_limites() -> void:
	_pistola.ajustar(Pistola.AJUSTE_CAUDAL, -100)
	_pistola.ajustar(Pistola.AJUSTE_ABANICO, 100)
	assert_almost_eq(_pistola.obtener_regulacion_caudal(), 0.2, 0.00001)
	assert_almost_eq(_pistola.obtener_regulacion_abanico(), 1.0, 0.00001)


func test_vibracion_proporcional_al_gatillo() -> void:
	_fuente.apertura = 0.5
	_pistola.procesar_muestra(DT)
	assert_almost_eq(_fuente.vibraciones[-1], 0.2, 0.00001)
	_fuente.apertura = 0.0
	_pistola.procesar_muestra(DT)
	assert_eq(_fuente.vibraciones[-1], 0.0)


func test_cono_se_puede_ocultar() -> void:
	var cono := _pistola.get_node("PuntaBoquilla/Cono") as Node3D
	assert_true(cono.visible)
	_fuente.visualizacion_cono_alternada.emit()
	assert_false(_pistola.mostrar_cono)
	assert_false(cono.visible)
	_pistola.establecer_cono_visible(true)
	assert_true(cono.visible)


func test_sin_ayudas_el_cono_no_se_puede_encender() -> void:
	var cono := _pistola.get_node("PuntaBoquilla/Cono") as Node3D
	_pistola.establecer_ayudas_permitidas(false)
	assert_false(cono.visible, "al quitar las ayudas el cono se apaga")
	_fuente.visualizacion_cono_alternada.emit()
	assert_false(_pistola.mostrar_cono, "el botón del mando no lo enciende")
	_pistola.establecer_cono_visible(true)
	assert_false(cono.visible, "ni encenderlo desde código")
	_pistola.establecer_ayudas_permitidas(true)
	_pistola.establecer_cono_visible(true)
	assert_true(cono.visible, "con ayudas vuelve a funcionar")


func test_graba_solo_durante_la_sesion() -> void:
	_pistola.procesar_muestra(DT)
	assert_false(_pistola.esta_grabando())
	assert_eq(_pistola.obtener_grabacion().tamano(), 0, "sin sesión no se graba")

	EventBus.sesion_iniciada.emit("s1", null, null, _ficha(100.0))
	assert_true(_pistola.esta_grabando())
	_fuente.apertura = 1.0
	for i in 5:
		_pistola.procesar_muestra(DT)
	var grabacion := _pistola.obtener_grabacion()
	assert_eq(grabacion.tamano(), 5)
	assert_almost_eq(grabacion.muestra(0).tiempo_s, DT, 0.000001, "el tiempo empieza con la sesión")
	assert_almost_eq(grabacion.duracion_s(), 4 * DT, 0.000001)
	assert_almost_eq(grabacion.muestra(4).caudal_ml_min, 100.0, 0.001, "usa la ficha de la sesión")

	EventBus.sesion_terminada.emit("s1", &"completada")
	_pistola.procesar_muestra(DT)
	assert_false(_pistola.esta_grabando())
	assert_eq(grabacion.tamano(), 5, "al terminar deja de grabar")

	EventBus.sesion_iniciada.emit("s2", null, null, null)
	assert_ne(_pistola.obtener_grabacion(), grabacion, "cada sesión tiene su grabación")
	assert_eq(grabacion.tamano(), 5, "la grabación anterior no se toca")
	assert_almost_eq(_pistola.ficha_pistola.caudal_maximo_ml_min, 100.0, 0.001,
			"sin ficha en la sesión se conserva la que había")


## Los pomos se ajustan antes de pintar (menú de mano): una sesión nueva no los toca.
## Vuelven a como empiezan con reiniciar_reguladores() (alumno nuevo).
func test_nueva_sesion_conserva_los_pomos_y_se_reinician_a_mano() -> void:
	_pistola.ajustar(Pistola.AJUSTE_CAUDAL, -3)
	EventBus.sesion_iniciada.emit("s", null, null, null)
	assert_almost_eq(_pistola.obtener_regulacion_caudal(), 0.7, 0.00001)
	_pistola.reiniciar_reguladores()
	assert_almost_eq(_pistola.obtener_regulacion_caudal(), 1.0, 0.00001)


func test_presion_dentro_del_rango_de_pintura_y_avisa_por_el_bus() -> void:
	var rango := _pistola.rango_presion_bar()
	assert_lt(rango.x, rango.y)
	watch_signals(EventBus)
	var inicial := _pistola.obtener_presion_bar()
	_pistola.ajustar(Pistola.AJUSTE_PRESION, 1)
	assert_almost_eq(_pistola.obtener_presion_bar(), inicial + _pistola.ajustes.paso_presion_bar, 0.0001)
	assert_signal_emitted_with_parameters(EventBus, "presion_aire_cambiada", [_pistola.obtener_presion_bar()])
	_pistola.ajustar(Pistola.AJUSTE_PRESION, 1000)
	assert_almost_eq(_pistola.obtener_presion_bar(), rango.y, 0.0001, "no pasa del máximo")
	_pistola.ajustar(Pistola.AJUSTE_PRESION, -1000)
	assert_almost_eq(_pistola.obtener_presion_bar(), rango.x, 0.0001, "ni baja del mínimo")


func test_en_pausa_no_corre_el_reloj_ni_se_publica() -> void:
	_pistola.procesar_muestra(0.5)
	var antes := _pistola.obtener_ultima_telemetria().tiempo_s
	var publicadas := [0]
	var contar := func(_t: TelemetriaPistola) -> void: publicadas[0] += 1
	EventBus.telemetria_pistola_actualizada.connect(contar)
	_pistola.establecer_bloqueada(true)
	_pistola.procesar_muestra(3.0)
	EventBus.telemetria_pistola_actualizada.disconnect(contar)
	assert_eq(publicadas[0], 0, "en pausa no sale telemetría")
	_pistola.establecer_bloqueada(false)
	var despues := _pistola.procesar_muestra(0.5)
	assert_almost_eq(despues.tiempo_s, antes + 0.5, 0.0001, "los 3 s de pausa no cuentan")


func test_rayo_mide_distancia_y_angulo_a_la_pieza() -> void:
	_anadir_panel(Vector3(0.0, 0.0, -0.5), 2)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var m := _pistola.procesar_muestra(DT)
	assert_true(m.apunta_a_pieza)
	# Cara del panel en z = -0,49; la punta está donde la pone el modelo (data/modelo_pistola/).
	var punta_z := _pistola.posicion_boquilla_local().z
	assert_almost_eq(m.distancia_superficie_m, 0.49 + punta_z, 0.001)
	assert_almost_eq(m.angulo_normal_grados, 0.0, 0.01)
	assert_almost_eq(m.normal_superficie.distance_to(Vector3.BACK), 0.0, 0.001)
	assert_almost_eq(m.punto_impacto_m.z, -0.49, 0.001)

	_pistola.rotate_x(deg_to_rad(20.0))
	m = _pistola.procesar_muestra(DT)
	assert_true(m.apunta_a_pieza)
	assert_almost_eq(m.angulo_normal_grados, 20.0, 0.01)


func test_el_rayo_ignora_lo_que_no_es_pieza() -> void:
	_anadir_panel(Vector3(0.0, 0.0, -0.5), 1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var m := _pistola.procesar_muestra(DT)
	assert_false(m.apunta_a_pieza, "un objeto fuera de la capa de piezas no cuenta")
	assert_eq(m.distancia_superficie_m, 0.0)
