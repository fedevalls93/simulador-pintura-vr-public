extends GutTest
## Película húmeda: oreo, manos, descuelgues que caen poco a poco, pulverizado
## seco y exceso de humedad según la distancia, y presión de aire (motor de CPU).

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
const LADO := 65
const CENTRO := Vector3(0, 0, Ayudas.DISTANCIA_M)

var _malla: MeshInstance3D
var _superficie: SuperficiePintable


func _crear() -> SuperficiePintable:
	_malla = MeshInstance3D.new()
	_malla.mesh = Ayudas.malla_panel()
	add_child_autofree(_malla)
	_superficie = Ayudas.superficie_en(_malla, LADO, Ayudas.calidad())
	return _superficie


func _motor() -> MotorPinturaCPU:
	return _superficie._motor as MotorPinturaCPU


## Pasada horizontal a la altura y, a `distancia` de la pieza, empezando en t0.
func _pasada(t0: float, y: float, distancia: float = Ayudas.DISTANCIA_M, velocidad: float = 0.45) -> float:
	var desde := Vector3(-0.45, y, distancia)
	var hasta := Vector3(0.45, y, distancia)
	var muestras := roundi(desde.distance_to(hasta) / velocidad * 30.0)
	var t := t0
	for i in muestras + 1:
		t = t0 + i / 30.0
		var m := Ayudas.telemetria(t, desde.lerp(hasta, float(i) / muestras))
		m.distancia_superficie_m = distancia
		m.velocidad_m_s = Vector3(velocidad, 0, 0)
		_superficie.depositar(m)
	# Se suelta el gatillo al acabar (si no, la muestra siguiente pintaría el salto).
	t += 1.0 / 30.0
	_superficie.depositar(Ayudas.telemetria(t, hasta, Vector3.FORWARD, false))
	return t


## Una mano corta en el centro: gatillo suelto justo antes, `duracion_s` pulsado y
## suelto justo después (unos 80 µm húmedos en el centro con 2/30 s).
func _mano(t0: float, duracion_s: float = 2.0 / 30.0) -> void:
	_superficie.depositar(Ayudas.telemetria(t0 - 1.0 / 30.0, CENTRO, Vector3.FORWARD, false))
	Ayudas.pulverizar_quieta(_superficie, CENTRO, duracion_s, 30.0, t0)
	_superficie.depositar(Ayudas.telemetria(t0 + duracion_s + 1.0 / 30.0, CENTRO, Vector3.FORWARD, false))


# --- Fórmulas -------------------------------------------------------------------

func test_integral_del_exceso_coincide_con_la_numerica() -> void:
	var f := 300.0
	var u := 114.0
	var tau := 200.0
	for dt: float in [0.01, 1.0, 30.0, 1e6]:
		var numerica := 0.0
		var n := 20000
		var fin := minf(dt, tau * log(f / u))
		var h := fin / n
		for k in n:
			var exceso := f * exp(-(k + 0.5) * h / tau) - u
			numerica += exceso * exceso * h
		assert_almost_eq(PeliculaHumeda.integral_exceso2(f, u, tau, dt), numerica, numerica * 1e-4 + 1e-9, "dt = %s" % dt)
	assert_eq(PeliculaHumeda.integral_exceso2(100.0, 114.0, tau, 10.0), 0.0, "por debajo del umbral no cae")
	assert_eq(PeliculaHumeda.integral_exceso2(300.0, 0.0, tau, 10.0), 0.0, "sin umbral no hay descuelgues")


func test_el_descuelgue_no_depende_de_cada_cuanto_se_calcule() -> void:
	var c := Ayudas.configuracion()
	var f := 300.0
	var de_golpe := PeliculaHumeda.longitud_tras(f, 0.0, 1000.0, 20.0, 1.0, c)
	var l := 0.0
	var fluido := f
	for k in 40:
		l = PeliculaHumeda.longitud_tras(fluido, l, 1000.0, 0.5, 1.0, c)
		fluido = PeliculaHumeda.fluido_tras(fluido, 0.5, c.constante_fluidez_s)
	assert_gt(de_golpe, 0.0)
	assert_almost_eq(l, de_golpe, de_golpe * 1e-4, "a pasos de 0,5 s o de golpe, cae lo mismo")


func test_en_una_superficie_tumbada_hace_falta_mas_pelicula_para_descolgar() -> void:
	var c := Ayudas.configuracion()
	var e := c.exponente_pendiente_descuelgue
	assert_gt(e, 0.0, "data/ajustes_pintura/ trae el exponente de la pendiente")
	assert_eq(PeliculaHumeda.umbral_en_pendiente(80.0, 1.0, e), 80.0, "en vertical, el umbral tal cual")
	assert_almost_eq(PeliculaHumeda.umbral_en_pendiente(80.0, 0.5, e), 80.0 / pow(0.5, e), 1e-4)
	assert_eq(PeliculaHumeda.umbral_en_pendiente(80.0, 0.0, e), INF, "en horizontal no descuelga")
	# La misma película fluida cae más en vertical que tumbada, y algo más que solo por la pendiente.
	var f := c.umbral_descuelgue_um * 1.6
	var vertical := PeliculaHumeda.longitud_tras(f, 0.0, 1000.0, 2.0, 1.0, c)
	var tumbada := PeliculaHumeda.longitud_tras(f, 0.0, 1000.0, 2.0, 0.6, c)
	assert_gt(vertical, 0.0)
	assert_lt(tumbada, 0.6 * vertical, "tumbada cae menos que solo por ir más despacio")


func test_umbral_de_descuelgue_por_mano() -> void:
	# Imprimación de prueba: 20 µm secos al 35 % = 57,1 µm húmedos; factor 2 y 1 mano.
	var ajustes := Ayudas.ajustes()
	var criterios := Fichas.criterios("por_defecto")
	var c := Ayudas.configuracion()
	var esperado := criterios.factor_descuelgue * 20.0 / 0.35 / Ayudas.producto().manos_recomendadas
	assert_almost_eq(c.umbral_descuelgue_um, esperado, 1e-3)
	# Constante de fluidez: al acabar el oreo del producto queda la fracción fijada.
	var espera := Ayudas.producto().tiempo_oreo_s
	assert_almost_eq(exp(-espera / c.constante_fluidez_s), ajustes.fraccion_fluida_tras_espera, 1e-6)


func test_humedad_de_llegada_segun_la_distancia() -> void:
	var modelo := Ayudas.modelo()
	var ajustes := Ayudas.ajustes()
	var c := modelo.condiciones(ajustes.presion_recomendada_bar)
	assert_eq(c.fraccion_seca(0.15), 0.0, "a 15 cm no llega nada seco")
	assert_eq(c.humedad_llegada(0.15), 1.0, "a 15 cm la humedad es la normal")
	assert_eq(c.fraccion_seca(ajustes.distancia_seco_total_m + 0.01), 1.0)
	assert_eq(c.humedad_llegada(ajustes.distancia_seco_total_m + 0.01), 0.0, "de muy lejos llega seca")
	assert_almost_eq(c.humedad_llegada(ajustes.distancia_muy_humeda_m), ajustes.humedad_maxima_cerca, 1e-6)
	assert_gt(c.fraccion_seca(0.35), 0.3)


func test_la_presion_cambia_eficiencia_abanico_y_pulverizado_seco() -> void:
	var modelo := Ayudas.modelo()
	var ajustes := Ayudas.ajustes()
	var normal := modelo.condiciones(ajustes.presion_recomendada_bar)
	assert_eq(normal.factor_eficiencia, 1.0)
	assert_eq(normal.factor_abanico, 1.0)
	assert_eq(normal.factor_humedad, 1.0)
	var alta := modelo.condiciones(ajustes.presion_recomendada_bar * 1.5)
	var baja := modelo.condiciones(ajustes.presion_recomendada_bar * 0.5)
	assert_lt(alta.factor_eficiencia, 1.0, "más aire, más rebote")
	assert_gt(alta.factor_abanico, 1.0, "más aire, abanico más abierto")
	assert_lt(alta.inicio_seco_m, normal.inicio_seco_m, "más aire: el pulverizado seco empieza más cerca")
	assert_gt(alta.fraccion_seca(0.24), 0.0)
	assert_eq(normal.fraccion_seca(0.24), 0.0)
	assert_gt(baja.factor_humedad, 1.0, "poco aire: gotas más húmedas")
	assert_gt(baja.factor_piel_naranja, 1.0, "poco aire: más piel de naranja")
	var fuera := modelo.condiciones(1000.0)
	assert_eq(fuera.presion_bar, ajustes.presion_maxima_bar, "se recorta al rango admitido")


# --- Sobre la pieza -------------------------------------------------------------

func test_el_descuelgue_cae_poco_a_poco() -> void:
	_crear()
	# 8/30 s parado: unos 210 µm húmedos en el centro, por encima del umbral (114 µm).
	Ayudas.pulverizar_quieta(_superficie, CENTRO, 8.0 / 30.0, 30.0)
	var t := 8.0 / 30.0
	var centro := Ayudas.texel_de(0, 0, LADO)
	_motor().actualizar_acabado(t)
	var al_principio: float = _motor().estado_pelicula()["longitud_m"][centro]
	_motor().actualizar_acabado(t + 0.5)
	var visual_pronto := _motor().espesor_visual()
	_motor().actualizar_acabado(t + 5.0)
	var a_los_5_s: float = _motor().estado_pelicula()["longitud_m"][centro]
	_motor().actualizar_acabado(t + 60.0)
	var al_minuto: float = _motor().estado_pelicula()["longitud_m"][centro]
	var visual_tarde := _motor().espesor_visual()
	assert_lt(al_principio, a_los_5_s, "el descuelgue sigue cayendo")
	assert_lt(a_los_5_s, al_minuto)
	var final_previsto: float = _superficie.obtener_capas()["descuelgue_m"][centro]
	assert_almost_eq(final_previsto, al_minuto, al_minuto * 0.05 + 1e-5, "se para cuando la película orea")
	assert_lte(al_minuto, Ayudas.ajustes().longitud_maxima_descuelgue_m + 1e-6)
	# El dibujo del descuelgue llega más abajo cuanto más ha caído.
	var debajo := Ayudas.texel_de(0, -0.055, LADO)
	assert_gt(visual_tarde[debajo], visual_pronto[debajo], "la cortina de pintura baja con el tiempo")


func test_segunda_mano_prematura_descuelga() -> void:
	# La misma pintura en tres manos: con 25 s entre manos la película no ha oreado
	# y descuelga; esperando la espera de la ficha, no.
	var espera := Ayudas.producto().tiempo_oreo_s
	var centro := Ayudas.texel_de(0, 0, LADO)
	var resultados := {}
	for entre_manos: float in [25.0, espera]:
		_crear()
		for mano in 3:
			_mano(1.0 + mano * entre_manos)
		var capas := _superficie.obtener_capas()
		resultados[entre_manos] = capas
		assert_eq(capas["manos"][centro], 3.0, "tres manos en el centro")
		_malla.queue_free()
	var pronto: Dictionary = resultados[25.0]
	var paciente: Dictionary = resultados[espera]
	assert_gt(pronto["fluido_previo_um"][centro], 40.0, "quedaba película fluida de la mano anterior")
	assert_lt(paciente["fluido_previo_um"][centro], 10.0, "la mano anterior ya había oreado")
	assert_gt(pronto["descuelgue_m"][centro], 0.005, "con prisas, descuelga")
	assert_eq(paciente["descuelgue_m"][centro], 0.0, "con la espera correcta, no")


func test_reloj_acelerado_la_pelicula_orea_igual_de_rapido() -> void:
	# Sistemas de pintado (modo aprendizaje): con el reloj de espera acelerado, paint/ adelanta
	# su reloj (EventBus.secado_adelantado). Tres manos a 25 s reales, pero con el oreo de la
	# ficha adelantado entre manos: es como haber esperado y no descuelga (sin texturas nuevas).
	var espera := Ayudas.producto().tiempo_oreo_s
	var centro := Ayudas.texel_de(0, 0, LADO)
	_crear()
	for mano in 3:
		_mano(1.0 + mano * 25.0)
		_superficie.adelantar_secado(espera)
	var capas := _superficie.obtener_capas()
	assert_eq(capas["manos"][centro], 3.0, "tres manos en el centro")
	assert_lt(capas["fluido_previo_um"][centro], 10.0, "la mano anterior ya había oreado")
	assert_eq(capas["descuelgue_m"][centro], 0.0, "no descuelga")


func test_pasadas_de_la_misma_mano_no_son_otra_mano() -> void:
	_crear()
	var t := _pasada(0.0, 0.0)
	_pasada(t + 2.0, -0.04)
	var centro := Ayudas.texel_de(0, -0.02, LADO)
	assert_eq(_superficie.obtener_capas()["manos"][centro], 1.0, "dos pasadas solapadas a 2 s son la misma mano")


func test_pulverizado_seco_de_lejos() -> void:
	_crear()
	# Pasadas separadas para que el abanico de la lejana (muy ancho) no llegue a la cercana.
	_pasada(0.0, 0.2, 0.40)
	_pasada(10.0, -0.2, 0.15)
	var capas := _superficie.obtener_capas()
	var espesor := _superficie.obtener_mapa_espesor().get_data().to_float32_array()
	var lejos := Ayudas.texel_de(0, 0.2, LADO)
	var cerca := Ayudas.texel_de(0, -0.2, LADO)
	var esperada := _superficie.condiciones_pulverizado().fraccion_seca(0.40)
	assert_almost_eq(capas["pulverizado_seco_um"][lejos] / espesor[lejos], esperada, 0.05, "a 40 cm llega casi toda seca")
	assert_lt(capas["pulverizado_seco_um"][cerca] / espesor[cerca], 0.01, "a 15 cm, nada")
	# El material lo recibe en la textura de aplicación.
	_superficie.actualizar_acabado_ahora()
	assert_almost_eq(_motor().datos_aplicacion()[lejos], capas["pulverizado_seco_um"][lejos] / espesor[lejos], 1e-4)


func test_muy_cerca_la_pelicula_es_mas_fluida() -> void:
	_crear()
	var cerca := Vector3(0, 0, 0.08)
	for i in 4:
		var m := Ayudas.telemetria(i / 30.0, cerca)
		m.distancia_superficie_m = 0.08
		_superficie.depositar(m)
	var centro := Ayudas.texel_de(0, 0, LADO)
	var fluido: float = _motor().estado_pelicula()["fluido_um"][centro]
	var espesor := _superficie.obtener_mapa_espesor().get_data().to_float32_array()[centro]
	var esperada := _superficie.condiciones_pulverizado().humedad_llegada(0.08)
	assert_gt(esperada, 1.2)
	assert_almost_eq(fluido / espesor, esperada, 0.01, "lo aplicado de cerca cuenta más como película fluida")


func test_mas_presion_menos_eficiencia() -> void:
	var eficiencias := []
	for factor: float in [1.0, 1.5]:
		_crear()
		_superficie.establecer_presion_aire(Ayudas.ajustes().presion_recomendada_bar * factor)
		Ayudas.pulverizar_quieta(_superficie, CENTRO, 0.5, 10.0)
		eficiencias.append(_superficie.eficiencia_transferencia())
		_malla.queue_free()
	var esperado := pow(1.0 / 1.5, Ayudas.ajustes().exponente_presion_eficiencia)
	assert_almost_eq(eficiencias[1] / eficiencias[0], esperado, 0.03)


func test_la_presion_se_recorta_al_rango() -> void:
	_crear()
	_superficie.establecer_presion_aire(99.0)
	assert_eq(_superficie.presion_aire_bar(), Ayudas.ajustes().presion_maxima_bar)
	_superficie.establecer_presion_aire(0.0)
	assert_eq(_superficie.presion_aire_bar(), Ayudas.ajustes().presion_minima_bar)
