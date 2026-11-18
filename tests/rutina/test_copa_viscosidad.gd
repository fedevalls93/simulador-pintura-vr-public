extends GutTest
## Medir la viscosidad con la copa Ford 4 sobre su trípode (fase 3d): el orificio se tapa con la mano, se llena la copa hasta que rebosa,
## se suelta y el hilo dura la viscosidad de la mezcla que tiene; el cronómetro es el gatillo de la otra mano. La medida vale si rebosó,
## el orificio estuvo tapado ≥ 1 s antes de soltar, no se siguió vertiendo y se paró tras el corte. El cálculo de la viscosidad y la
## temperatura no cambia.

const DT := 1.0 / 72.0

var cfg: ConfiguracionRutina
var copa: CopaViscosidad
var medidas: Array = []
var salido_ml: float = 0.0


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	copa = CopaViscosidad.new(cfg)
	medidas = []
	salido_ml = 0.0
	copa.medida_hecha.connect(func(medido: float, real: float, valida: bool, motivo: String) -> void:
			medidas.append({"medido": medido, "real": real, "valida": valida, "motivo": motivo}))


## Avanza `segundos` con el orificio tapado o no, vertiendo `vierte_ml_s` (de una mezcla de 3 : 1) y con la viscosidad dada. El gatillo del
## cronómetro, en el primer fotograma si se pide.
func _avanzar(segundos: float, tapada: bool, viscosidad: float, vierte_ml_s := 0.0, gatillo_en_el_primero := false) -> void:
	for k in roundi(segundos / DT):
		if vierte_ml_s > 0.0:
			var ml := vierte_ml_s * DT
			copa.recibir({ModeloMezcla.BASE: ml * 0.75, ModeloMezcla.ENDURECEDOR: ml * 0.25})
		var sale := copa.actualizar(DT, tapada, viscosidad, gatillo_en_el_primero and k == 0)
		for c: StringName in sale:
			salido_ml += float(sale[c])


## Tapa, llena hasta rebosar (5 s a 25 ml/s: 125 ml) y espera tapada `tapada_s`.
func _llenar(tapada_s := 1.2, viscosidad := 14.0) -> void:
	_avanzar(5.0, true, viscosidad, 25.0)
	_avanzar(tapada_s, true, viscosidad)


func test_tapada_se_llena_hasta_rebosar_y_lo_que_sobra_cae_a_la_bandeja() -> void:
	_avanzar(2.0, true, 14.0, 25.0)
	assert_almost_eq(copa.nivel_ml(), 50.0, 0.5, "tapada, lo que entra se queda")
	assert_false(copa.esta_llena())
	assert_eq(copa.fase, CopaViscosidad.Fase.LLENANDO)
	_avanzar(3.0, true, 14.0, 25.0)
	assert_almost_eq(copa.nivel_ml(), cfg.capacidad_copa_ml, 0.01, "llena hasta el borde")
	assert_true(copa.esta_llena(), "ha rebosado: está llena")
	assert_almost_eq(copa.rebosado_ml, 25.0, 0.5, "lo que sobra rebosa por el canal")
	assert_eq(copa.fase, CopaViscosidad.Fase.LLENA)
	assert_eq(salido_ml, 0.0, "tapada no sale nada")


func test_destapada_mientras_se_vierte_la_copa_se_vacia_y_no_llena() -> void:
	_avanzar(3.0, false, 14.0, 5.0)
	assert_false(copa.esta_llena(), "destapada no se llena")
	assert_gt(salido_ml, 5.0, "lo que entra sale por el orificio")
	assert_true(copa.chorro_visible)


func test_al_soltar_el_hilo_dura_la_viscosidad_de_la_mezcla() -> void:
	_llenar(1.2, 11.2)
	_avanzar(11.0, false, 11.2)
	assert_true(copa.chorro_visible, "a los 11 s sigue el hilo")
	assert_eq(copa.fase, CopaViscosidad.Fase.CHORRO)
	_avanzar(0.4, false, 11.2)
	assert_false(copa.chorro_visible, "a los 11,4 s se ha cortado")
	assert_true(copa.gotas_visibles, "y caen gotas")
	assert_almost_eq(copa.tiempo_chorro_s, 11.2, 0.03)
	assert_almost_eq(salido_ml, cfg.capacidad_copa_ml, 0.01, "salen los 100 ml de la copa")
	assert_almost_eq(copa.nivel_ml(), 0.0, 0.0001)


func test_arrancar_y_parar_el_cronometro_en_el_momento_justo_da_error_casi_cero() -> void:
	_llenar()
	# Suelta y arranca el cronómetro a la vez; lo para justo tras el corte.
	_avanzar(DT, false, 14.0, 0.0, true)
	_avanzar(14.0, false, 14.0)
	_avanzar(DT, false, 14.0, 0.0, true)
	assert_eq(medidas.size(), 1)
	var m: Dictionary = medidas[0]
	assert_true(m["valida"], str(m))
	assert_almost_eq(float(m["real"]), 14.0, 0.02)
	assert_almost_eq(float(m["medido"]), float(m["real"]), 0.05)
	assert_true(copa.es_buena(m["medido"], m["real"]))


func test_con_retraso_el_error_es_el_retraso() -> void:
	_llenar()
	_avanzar(1.0, false, 14.0)
	_avanzar(DT, false, 14.0, 0.0, true)
	_avanzar(13.0, false, 14.0)
	_avanzar(DT, false, 14.0, 0.0, true)
	var m: Dictionary = medidas[0]
	assert_true(m["valida"])
	assert_almost_eq(float(m["real"]) - float(m["medido"]), 1.0, 0.05, "arrancó 1 s tarde: mide 1 s menos")
	assert_false(copa.es_buena(m["medido"], m["real"]))


func test_sin_llenar_hasta_rebosar_la_medida_no_vale() -> void:
	_avanzar(3.0, true, 14.0, 25.0)
	_avanzar(1.5, true, 14.0)
	_avanzar(DT, false, 14.0, 0.0, true)
	_avanzar(14.0, false, 14.0)
	_avanzar(DT, false, 14.0, 0.0, true)
	assert_false(medidas[0]["valida"])
	assert_string_contains(medidas[0]["motivo"], "no estaba llena")
	assert_lt(float(medidas[0]["real"]), 14.0 * 0.8, "con 75 ml el hilo dura menos")


func test_tapada_menos_de_un_segundo_antes_de_soltar_no_vale() -> void:
	# Se llena con 5 s tapada, pero el último trozo (al rebosar) se queda tapado menos de 1 s: hay que destapar y volver a tapar.
	_avanzar(5.0, true, 14.0, 25.0)
	_avanzar(DT, false, 14.0)
	_avanzar(0.2, true, 14.0, 25.0)
	_avanzar(0.3, true, 14.0)
	_avanzar(DT, false, 14.0, 0.0, true)
	_avanzar(14.0, false, 14.0)
	_avanzar(DT, false, 14.0, 0.0, true)
	assert_eq(medidas.size(), 1)
	assert_false(medidas[0]["valida"])
	assert_string_contains(medidas[0]["motivo"], "tapado")


func test_seguir_vertiendo_durante_la_medida_no_vale() -> void:
	_llenar()
	_avanzar(DT, false, 14.0, 0.0, true)
	_avanzar(2.0, false, 14.0, 10.0)
	_avanzar(20.0, false, 14.0)
	_avanzar(DT, false, 14.0, 0.0, true)
	assert_false(medidas[0]["valida"])
	assert_string_contains(medidas[0]["motivo"], "vertiendo")


func test_parar_antes_de_que_se_corte_el_hilo_no_vale() -> void:
	_llenar()
	_avanzar(DT, false, 14.0, 0.0, true)
	_avanzar(10.0, false, 14.0)
	_avanzar(DT, false, 14.0, 0.0, true)
	assert_false(medidas[0]["valida"])
	assert_string_contains(medidas[0]["motivo"], "antes de que se cortara")


func test_sin_hilo_el_cronometro_no_da_medida() -> void:
	_avanzar(DT, true, 14.0, 0.0, true)
	_avanzar(2.0, true, 14.0)
	_avanzar(DT, true, 14.0, 0.0, true)
	assert_eq(medidas.size(), 0, "sin soltar la copa no hay nada que medir")
	assert_eq(copa.cronometro_s, 0.0)


func test_despues_de_medir_hay_que_volver_a_tapar_y_llenar() -> void:
	_llenar()
	_avanzar(DT, false, 14.0, 0.0, true)
	_avanzar(14.5, false, 14.0)
	_avanzar(DT, false, 14.0, 0.0, true)
	assert_eq(medidas.size(), 1)
	assert_false(copa.esta_llena())
	assert_eq(copa.fase, CopaViscosidad.Fase.GOTAS if copa.gotas_visibles else CopaViscosidad.Fase.VACIA)
	_llenar()
	assert_true(copa.esta_llena(), "se puede volver a medir")


func test_reiniciar_deja_la_copa_vacia_y_el_cronometro_a_cero() -> void:
	_llenar()
	_avanzar(DT, false, 14.0, 0.0, true)
	_avanzar(2.0, false, 14.0)
	copa.reiniciar()
	assert_eq(copa.nivel_ml(), 0.0)
	assert_eq(copa.cronometro_s, 0.0)
	assert_false(copa.cronometro_corriendo)
	assert_eq(copa.rebosado_ml, 0.0)


func test_la_forma_de_la_copa_da_sus_100_ml() -> void:
	assert_almost_eq(cfg.volumen_copa_ml(), cfg.capacidad_copa_ml, 1.0, "cono hasta el orificio de 4 mm más cilindro")
	var contenido := VasoMezcla.copa(cfg)
	assert_almost_eq(contenido.altura_de_ml(cfg.capacidad_copa_ml), cfg.alto_cono_copa_m + cfg.alto_cilindro_copa_m, 0.0005)
	assert_almost_eq(contenido.volumen_hasta_ml(cfg.alto_cono_copa_m), ConfiguracionRutina.volumen_tronco_cono_ml(
			cfg.diametro_orificio_copa_m * 0.5, cfg.radio_copa_m, cfg.alto_cono_copa_m), 0.01)


func test_la_viscosidad_que_dura_el_hilo_sale_de_la_mezcla_y_la_temperatura() -> void:
	var epoxi := Fichas.producto("imprimacion_epoxi")
	var a20 := ModeloMezcla.viscosidad_s(epoxi, cfg, 300.0, 100.0, 0.0, 20.0)
	var a14 := ModeloMezcla.viscosidad_s(epoxi, cfg, 300.0, 100.0, 0.0, 14.0)
	assert_almost_eq(a20, epoxi.viscosidad_ficha_s(), 0.001, "a 20 °C, la de la ficha")
	assert_gt(a14, a20, "más frío, más segundos")
	_llenar(1.2, a14)
	_avanzar(30.0, false, a14)
	assert_almost_eq(copa.tiempo_chorro_s, a14, 0.03, "el hilo dura la viscosidad de la mezcla")
