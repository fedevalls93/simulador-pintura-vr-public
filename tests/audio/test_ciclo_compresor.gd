extends GutTest
## El compresor de calderín (audio/ciclo_compresor.gd): arranca al vaciarse el
## calderín por el aire que gasta la pistola, para al llenarlo y no arranca ni
## para en seco.

var _ajustes: AjustesAudio


func before_each() -> void:
	_ajustes = AjustesAudio.new()
	_ajustes.compresor_ciclico = true
	_ajustes.calderin_inicial = 0.0
	_ajustes.segundos_aire_hasta_arranque = 40.0
	_ajustes.segundos_llenado = 20.0
	_ajustes.segundos_arranque_motor = 1.0
	_ajustes.segundos_parada_motor = 2.0
	_ajustes.tono_motor_parado = 0.5


func _avanzar(c: CicloCompresor, consumo: float, segundos: float, paso: float = 0.1) -> void:
	for i in roundi(segundos / paso):
		c.actualizar(consumo, paso)


func test_con_el_calderin_vacio_arranca_al_abrir() -> void:
	var c := CicloCompresor.new(_ajustes)
	assert_true(c.en_marcha)
	assert_eq(c.velocidad_motor, 0.0, "el motor aún no gira")
	assert_eq(c.volumen(), 0.0)
	assert_eq(c.tono(), 0.5)
	_avanzar(c, 0.0, 0.5)
	assert_almost_eq(c.velocidad_motor, 0.5, 0.001, "coge velocidad en segundos_arranque_motor")
	assert_almost_eq(c.tono(), 0.75, 0.001, "y sube de tono")
	_avanzar(c, 0.0, 0.6)
	assert_eq(c.volumen(), 1.0, "a régimen")
	assert_eq(c.tono(), 1.0)


func test_para_al_llenar_el_calderin() -> void:
	var c := CicloCompresor.new(_ajustes)
	_avanzar(c, 0.0, 19.5)
	assert_true(c.en_marcha, "a los 19,5 s aún llenando")
	_avanzar(c, 0.0, 0.6)
	assert_false(c.en_marcha, "lleno a los 20 s: para")
	assert_eq(c.calderin, 1.0)
	assert_gt(c.velocidad_motor, 0.85, "no para en seco")
	_avanzar(c, 0.0, 1.0)
	assert_between(c.velocidad_motor, 0.35, 0.5, "se va parando poco a poco (en 2 s)")
	_avanzar(c, 0.0, 1.5)
	assert_eq(c.velocidad_motor, 0.0, "parado del todo")


func test_el_aire_de_la_pistola_lo_hace_arrancar() -> void:
	_ajustes.calderin_inicial = 1.0
	var c := CicloCompresor.new(_ajustes)
	assert_false(c.en_marcha, "calderín lleno: parado")
	_avanzar(c, 0.0, 60.0)
	assert_false(c.en_marcha, "sin gastar aire no arranca nunca")
	_avanzar(c, 1.0, 20.0)
	assert_almost_eq(c.calderin, 0.5, 0.01, "con el aire a tope, 20 s gastan medio calderín")
	assert_false(c.en_marcha)
	_avanzar(c, 0.5, 40.1)
	assert_true(c.en_marcha, "a medio gatillo de aire tarda el doble, pero acaba arrancando")


func test_mientras_se_gasta_aire_tarda_mas_en_llenar() -> void:
	var solo := CicloCompresor.new(_ajustes)
	var gastando := CicloCompresor.new(_ajustes)
	_avanzar(solo, 0.0, 15.0)
	_avanzar(gastando, 1.0, 15.0)
	assert_lt(gastando.calderin, solo.calderin)
	assert_gt(gastando.calderin, 0.0, "el compresor da más aire del que gasta la pistola")


func test_no_ciclico_siempre_en_marcha() -> void:
	_ajustes.compresor_ciclico = false
	_ajustes.calderin_inicial = 1.0
	var c := CicloCompresor.new(_ajustes)
	assert_true(c.en_marcha)
	_avanzar(c, 0.0, 120.0)
	assert_true(c.en_marcha)
	assert_eq(c.volumen(), 1.0)


func test_sin_tiempos_de_arranque_cambia_al_instante() -> void:
	_ajustes.segundos_arranque_motor = 0.0
	var c := CicloCompresor.new(_ajustes)
	c.actualizar(0.0, 0.01)
	assert_eq(c.velocidad_motor, 1.0)
	c.actualizar(0.0, 0.0)
	assert_eq(c.velocidad_motor, 1.0, "delta 0: no cambia nada")
