extends GutTest
## Medir la viscosidad con la copa (fase 3d): llenado, chorro que dura la viscosidad de la mezcla, cronómetro con el gatillo de la
## otra mano, medida válida o no, y temperatura.

const DT := 1.0 / 72.0

var cfg: ConfiguracionRutina
var copa: CopaViscosidad
var vaso := Vector3(0.0, 0.9, 0.0)
## Superficie del líquido (m, global) con unos 260 ml en el vaso.
var nivel: float
var medidas: Array = []


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	copa = CopaViscosidad.new(cfg)
	nivel = vaso.y + 260.0e-6 / (PI * cfg.radio_vaso_m * cfg.radio_vaso_m)
	medidas = []
	copa.medida_hecha.connect(func(medido: float, real: float, valida: bool, motivo: String) -> void:
			medidas.append({"medido": medido, "real": real, "valida": valida, "motivo": motivo}))


func _avanzar(segundos: float, fondo: Vector3, viscosidad: float, eje := Vector3.UP, gatillo_en_el_primero := false) -> void:
	var n := roundi(segundos / DT)
	for k in n:
		copa.actualizar(DT, fondo, eje, vaso, nivel, viscosidad, gatillo_en_el_primero and k == 0)


func _sumergida() -> Vector3:
	return Vector3(0.0, vaso.y + 0.002, 0.0)


func _sacada() -> Vector3:
	return Vector3(0.0, nivel + 0.03, 0.0)


func test_sumergida_el_tiempo_justo_se_llena_y_menos_no() -> void:
	_avanzar(cfg.segundos_llenado * 0.5, _sumergida(), 14.0)
	assert_false(copa.esta_llena(), "con la mitad del tiempo no se llena")
	_avanzar(cfg.segundos_llenado * 0.7, _sumergida(), 14.0)
	assert_true(copa.esta_llena())


func test_si_se_saca_antes_de_llenarse_no_hay_chorro() -> void:
	_avanzar(cfg.segundos_llenado * 0.5, _sumergida(), 14.0)
	_avanzar(0.5, _sacada(), 14.0)
	assert_false(copa.chorro_visible, "no estaba llena: no sale nada")


func test_fuera_del_vaso_no_se_llena() -> void:
	_avanzar(cfg.segundos_llenado * 2.0, Vector3(0.3, vaso.y + 0.002, 0.0), 14.0)
	assert_false(copa.esta_llena())


func test_con_poco_liquido_no_se_puede_llenar() -> void:
	nivel = vaso.y + 0.01
	_avanzar(cfg.segundos_llenado * 3.0, _sumergida(), 14.0)
	assert_false(copa.esta_llena(), "la copa no queda bajo el líquido")


func test_al_sacar_la_copa_empieza_un_chorro_que_dura_la_viscosidad_de_la_mezcla() -> void:
	_avanzar(cfg.segundos_llenado + 0.2, _sumergida(), 11.2)
	_avanzar(DT * 2.0, _sacada(), 11.2)
	assert_true(copa.chorro_visible)
	assert_eq(copa.duracion_chorro_s, 11.2, "el chorro dura los segundos de la mezcla")
	_avanzar(11.0, _sacada(), 11.2)
	assert_true(copa.chorro_visible, "a los 11,0 s sigue")
	_avanzar(0.4, _sacada(), 11.2)
	assert_false(copa.chorro_visible, "a los 11,2 s se corta")
	assert_true(copa.gotas_visibles, "y pasa a gotas")
	_avanzar(cfg.segundos_gotas + 0.1, _sacada(), 11.2)
	assert_false(copa.gotas_visibles)


func test_arrancar_y_parar_el_cronometro_en_el_momento_justo_da_error_casi_cero() -> void:
	_avanzar(cfg.segundos_llenado + 0.2, _sumergida(), 14.0)
	# Se saca y se arranca el cronómetro en el mismo fotograma.
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	assert_true(copa.cronometro_corriendo)
	_avanzar(14.0 - DT, _sacada(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	assert_eq(medidas.size(), 1)
	assert_true(medidas[0]["valida"], str(medidas[0]))
	assert_almost_eq(float(medidas[0]["medido"]), 14.0, 0.05)
	assert_almost_eq(float(medidas[0]["real"]), 14.0, 0.001)
	assert_true(copa.es_buena(medidas[0]["medido"], medidas[0]["real"]))


func test_con_retraso_el_error_es_el_retraso() -> void:
	_avanzar(cfg.segundos_llenado + 0.2, _sumergida(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	_avanzar(14.0 + 1.5 - DT, _sacada(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	assert_eq(medidas.size(), 1)
	assert_almost_eq(float(medidas[0]["medido"]) - float(medidas[0]["real"]), 1.5, 0.05, "paró 1,5 s tarde")
	assert_false(copa.es_buena(medidas[0]["medido"], medidas[0]["real"]), "1,5 s de error no es una medida buena")


func test_copa_inclinada_la_medida_no_vale() -> void:
	_avanzar(cfg.segundos_llenado + 0.2, _sumergida(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	var inclinada := Vector3(sin(deg_to_rad(18.0)), cos(deg_to_rad(18.0)), 0.0)
	_avanzar(14.0, _sacada(), 14.0, inclinada)
	copa.actualizar(DT, _sacada(), inclinada, vaso, nivel, 14.0, true)
	assert_eq(medidas.size(), 1)
	assert_false(medidas[0]["valida"])
	assert_string_contains(medidas[0]["motivo"], "inclinada 18")


func test_copa_fuera_del_vaso_durante_el_chorro_no_vale() -> void:
	_avanzar(cfg.segundos_llenado + 0.2, _sumergida(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	_avanzar(2.0, _sacada() + Vector3(0.3, 0.0, 0.0), 14.0)
	_avanzar(12.0, _sacada(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	assert_false(medidas[0]["valida"])
	assert_string_contains(medidas[0]["motivo"], "salió")


func test_parar_antes_de_que_se_corte_el_chorro_no_vale() -> void:
	_avanzar(cfg.segundos_llenado + 0.2, _sumergida(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	_avanzar(5.0, _sacada(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	assert_false(medidas[0]["valida"])
	assert_string_contains(medidas[0]["motivo"], "antes")


func test_sin_chorro_el_cronometro_no_da_medida() -> void:
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	_avanzar(3.0, _sacada(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	assert_eq(medidas.size(), 0, "sin sacar la copa llena no hay nada que medir")


func test_despues_de_medir_hay_que_volver_a_llenar_la_copa() -> void:
	_avanzar(cfg.segundos_llenado + 0.2, _sumergida(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	_avanzar(14.0, _sacada(), 14.0)
	copa.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, 14.0, true)
	assert_eq(medidas.size(), 1)
	assert_false(copa.esta_llena())
	assert_false(copa.chorro_visible)


func test_la_viscosidad_que_dura_el_chorro_sale_de_la_mezcla_y_la_temperatura() -> void:
	# Más frío → más segundos: el chorro de la copa dura lo que dice ModeloMezcla (monótono con la temperatura).
	var p := Fichas.producto("imprimacion_epoxi")
	var duraciones: Array[float] = []
	for temperatura in [25.0, 20.0, 15.0]:
		var v := ModeloMezcla.viscosidad_s(p, cfg, 300.0, 100.0, 0.0, temperatura)
		var c := CopaViscosidad.new(cfg)
		for k in roundi((cfg.segundos_llenado + 0.2) / DT):
			c.actualizar(DT, _sumergida(), Vector3.UP, vaso, nivel, v, false)
		c.actualizar(DT, _sacada(), Vector3.UP, vaso, nivel, v, false)
		duraciones.append(c.duracion_chorro_s)
	assert_lt(duraciones[0], duraciones[1])
	assert_lt(duraciones[1], duraciones[2])
	assert_almost_eq(duraciones[1], 14.0, 0.001, "a 20 °C, la de la ficha")
