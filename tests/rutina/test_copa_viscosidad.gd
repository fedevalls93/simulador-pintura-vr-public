extends GutTest
## Medir la viscosidad con la copa Ford 4 sobre su trípode (fase 3d) con el cronómetro AUTOMÁTICO: el orificio se tapa con la mano, se
## llena la copa hasta que rebosa y se SUELTA: el cronómetro arranca solo y se para solo cuando la copa se vacía. Soltar sin llenarla no
## mide (aviso); volver a tapar mientras mide la anula (aviso). El gatillo no interviene en nada (la máquina de estados ni lo recibe; en la
## mesa, test_controlador_rutina.gd comprueba que pulsarlo no cambia la medida). El cálculo de la viscosidad y la temperatura no cambia.

const DT := 1.0 / 72.0

var cfg: ConfiguracionRutina
var copa: CopaViscosidad
var medidas: Array = []
var avisos: Array = []
var salido_ml: float = 0.0


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	copa = CopaViscosidad.new(cfg)
	medidas = []
	avisos = []
	salido_ml = 0.0
	copa.medida_hecha.connect(func(medido: float, real: float, valida: bool, motivo: String) -> void:
			medidas.append({"medido": medido, "real": real, "valida": valida, "motivo": motivo}))
	copa.aviso_pedido.connect(func(clave: String) -> void: avisos.append(clave))


## Avanza `segundos` con el orificio tapado o no, vertiendo `vierte_ml_s` (de una mezcla de 3 : 1) y con la viscosidad dada.
func _avanzar(segundos: float, tapada: bool, viscosidad: float, vierte_ml_s := 0.0) -> void:
	for k in roundi(segundos / DT):
		if vierte_ml_s > 0.0:
			var ml := vierte_ml_s * DT
			copa.recibir({ModeloMezcla.BASE: ml * 0.75, ModeloMezcla.ENDURECEDOR: ml * 0.25})
		var sale := copa.actualizar(DT, tapada, viscosidad)
		for c: StringName in sale:
			salido_ml += float(sale[c])


## Tapa y llena hasta rebosar (5 s a 25 ml/s: 125 ml).
func _llenar(viscosidad := 14.0) -> void:
	_avanzar(5.0, true, viscosidad, 25.0)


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
	assert_false(copa.cronometro_corriendo, "llenando, el cronómetro no corre")


func test_destapada_mientras_se_vierte_la_copa_se_vacia_y_no_llena() -> void:
	_avanzar(3.0, false, 14.0, 5.0)
	assert_false(copa.esta_llena(), "destapada no se llena")
	assert_gt(salido_ml, 5.0, "lo que entra sale por el orificio")
	assert_true(copa.chorro_visible)
	assert_eq(medidas.size(), 0)


## Estados: llena → soltar → corre → vacía (para solo).
func test_llena_soltar_arranca_solo_y_se_para_solo_al_vaciarse() -> void:
	_llenar(11.2)
	_avanzar(DT, false, 11.2)
	assert_true(copa.midiendo(), "al soltar la copa llena, el cronómetro arranca solo")
	assert_true(copa.cronometro_corriendo)
	_avanzar(11.0, false, 11.2)
	assert_true(copa.cronometro_corriendo, "a los 11 s sigue corriendo")
	assert_almost_eq(copa.cronometro_s, 11.0 + DT, 0.03, "lleva el tiempo del hilo")
	assert_eq(copa.fase, CopaViscosidad.Fase.CHORRO)
	_avanzar(0.4, false, 11.2)
	assert_false(copa.cronometro_corriendo, "se para solo al vaciarse la copa")
	assert_false(copa.chorro_visible, "a los 11,4 s se ha cortado")
	assert_true(copa.gotas_visibles, "y caen gotas")
	assert_eq(medidas.size(), 1)
	var m: Dictionary = medidas[0]
	assert_true(m["valida"], str(m))
	assert_almost_eq(float(m["real"]), 11.2, 0.03, "lo que dura el hilo es la viscosidad de la mezcla")
	assert_almost_eq(float(m["medido"]), float(m["real"]), 0.0001, "automático: el cronómetro mide justo lo que dura el hilo")
	assert_almost_eq(copa.cronometro_s, 11.2, 0.03, "el cronómetro se queda con lo medido")
	assert_almost_eq(salido_ml, cfg.capacidad_copa_ml, 0.01, "salen los 100 ml de la copa")
	assert_true(avisos.is_empty(), "una medida bien hecha no avisa de nada")


## Estado: soltar a medias (sin llenar hasta el borde): no mide y avisa.
func test_soltar_sin_llenar_hasta_rebosar_no_mide_y_avisa() -> void:
	_avanzar(3.0, true, 14.0, 25.0)
	assert_false(copa.esta_llena())
	_avanzar(DT, false, 14.0)
	assert_false(copa.midiendo(), "a medias no empieza la medición")
	assert_false(copa.cronometro_corriendo)
	assert_eq(avisos, ["copa_llena_rebosar"], "avisa: «Llena la copa hasta que rebose»")
	assert_eq(cfg.texto("copa_llena_rebosar"), "Llena la copa hasta que rebose")
	_avanzar(14.0, false, 14.0)
	assert_eq(medidas.size(), 0, "se vacía sin dar medida")
	assert_eq(copa.cronometro_s, 0.0)


## Estado: tapar a mitad de la medición: se anula con aviso y hay que volver a llenar.
func test_volver_a_tapar_a_mitad_anula_la_medicion() -> void:
	_llenar()
	_avanzar(DT, false, 14.0)
	_avanzar(4.0, false, 14.0)
	assert_true(copa.midiendo())
	_avanzar(DT, true, 14.0)
	assert_false(copa.midiendo(), "volver a tapar la anula")
	assert_false(copa.cronometro_corriendo)
	assert_eq(copa.cronometro_s, 0.0, "el cronómetro vuelve a cero")
	assert_eq(avisos, ["copa_medicion_anulada"], "avisa: «Medición anulada, vuelve a llenar»")
	assert_eq(cfg.texto("copa_medicion_anulada"), "Medición anulada, vuelve a llenar")
	# Destapar otra vez con lo que queda (ya no está llena hasta el borde): no mide.
	_avanzar(DT, false, 14.0)
	assert_false(copa.midiendo())
	assert_eq(avisos[-1], "copa_llena_rebosar")
	_avanzar(14.0, false, 14.0)
	assert_eq(medidas.size(), 0, "la medición anulada no da medida")
	# Vuelve a llenar hasta rebosar y suelta: ahora sí.
	_llenar()
	_avanzar(15.0, false, 14.0)
	assert_eq(medidas.size(), 1)
	assert_true(medidas[0]["valida"])


func test_seguir_vertiendo_durante_la_medida_no_vale() -> void:
	_llenar()
	_avanzar(DT, false, 14.0)
	_avanzar(2.0, false, 14.0, 10.0)
	_avanzar(20.0, false, 14.0)
	assert_eq(medidas.size(), 1)
	assert_false(medidas[0]["valida"])
	assert_string_contains(medidas[0]["motivo"], "vertiendo")


func test_sin_soltar_no_hay_medida() -> void:
	_llenar()
	_avanzar(5.0, true, 14.0)
	assert_eq(medidas.size(), 0, "sin soltar la copa no hay nada que medir")
	assert_eq(copa.cronometro_s, 0.0)
	assert_false(copa.cronometro_corriendo)


func test_despues_de_medir_hay_que_volver_a_tapar_y_llenar() -> void:
	_llenar()
	_avanzar(14.5, false, 14.0)
	assert_eq(medidas.size(), 1)
	assert_false(copa.esta_llena())
	assert_eq(copa.fase, CopaViscosidad.Fase.GOTAS if copa.gotas_visibles else CopaViscosidad.Fase.VACIA)
	_llenar()
	assert_true(copa.esta_llena(), "se puede volver a medir")
	_avanzar(15.0, false, 14.0)
	assert_eq(medidas.size(), 2, "otra medida")


func test_reiniciar_deja_la_copa_vacia_y_el_cronometro_a_cero() -> void:
	_llenar()
	_avanzar(2.0, false, 14.0)
	copa.reiniciar()
	assert_eq(copa.nivel_ml(), 0.0)
	assert_eq(copa.cronometro_s, 0.0)
	assert_false(copa.cronometro_corriendo)
	assert_false(copa.midiendo())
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
	_llenar(a14)
	_avanzar(30.0, false, a14)
	assert_almost_eq(copa.tiempo_chorro_s, a14, 0.03, "el hilo dura la viscosidad de la mezcla")
	assert_almost_eq(float(medidas[0]["medido"]), a14, 0.03, "y es lo que marca el cronómetro")
