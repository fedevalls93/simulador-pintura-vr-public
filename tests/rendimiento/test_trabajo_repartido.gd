extends GutTest
## TrabajoRepartido: reparte un trabajo del hilo principal entre frames sin pasar
## del presupuesto, en orden, y se puede cancelar.


func test_respeta_el_presupuesto_por_frame() -> void:
	var hechos: Array[int] = []
	var trabajo := TrabajoRepartido.new("prueba", 50, func(i: int) -> void:
		OS.delay_usec(1000)
		hechos.append(i), 3.0)
	var inicio := Time.get_ticks_usec()
	assert_true(trabajo.avanzar_frame(), "queda trabajo")
	var ms := (Time.get_ticks_usec() - inicio) / 1000.0
	assert_lt(ms, 3.0 + 1.5, "un frame no se pasa del presupuesto más un paso (%.1f ms)" % ms)
	assert_between(hechos.size(), 2, 5, "hace los pasos que caben en 3 ms")
	trabajo.completar_ya()
	assert_eq(hechos.size(), 50)
	var en_orden := true
	for k in hechos.size():
		en_orden = en_orden and hechos[k] == k
	assert_true(en_orden, "los pasos van en orden")
	assert_true(trabajo.esta_terminado())


func test_limite_de_pasos_por_frame() -> void:
	var trabajo := TrabajoRepartido.new("prueba", 10, func(_i: int) -> void: pass, 1000.0)
	trabajo.maximo_pasos_por_frame = 4
	trabajo.avanzar_frame()
	assert_eq(trabajo.pasos_hechos(), 4)


func test_avanza_solo_en_cada_frame_y_avisa() -> void:
	var hechos := [0]
	var trabajo := TrabajoRepartido.new("prueba", 30, func(_i: int) -> void: hechos[0] += 1, 1000.0)
	trabajo.maximo_pasos_por_frame = 10
	watch_signals(trabajo)
	trabajo.iniciar()
	assert_eq(TrabajoRepartido.en_marcha(), 1)
	await wait_until(func() -> bool: return trabajo.esta_terminado(), 5.0)
	assert_eq(hechos[0], 30)
	assert_signal_emitted(trabajo, "terminado")
	assert_signal_emit_count(trabajo, "progreso", 3, "un aviso de progreso por frame")
	assert_eq(TrabajoRepartido.en_marcha(), 0, "al acabar no queda nada conectado")


func test_cancelar_para_y_no_avisa() -> void:
	var trabajo := TrabajoRepartido.new("prueba", 1000, func(_i: int) -> void: pass, 1000.0)
	trabajo.maximo_pasos_por_frame = 1
	watch_signals(trabajo)
	trabajo.iniciar()
	await wait_process_frames(3)
	trabajo.cancelar()
	var hechos := trabajo.pasos_hechos()
	await wait_process_frames(3)
	assert_eq(trabajo.pasos_hechos(), hechos, "cancelado ya no avanza")
	assert_signal_not_emitted(trabajo, "terminado")
	assert_eq(TrabajoRepartido.en_marcha(), 0)


func test_sin_pasos_termina_al_iniciar() -> void:
	var trabajo := TrabajoRepartido.new("vacío", 0, func(_i: int) -> void: pass)
	watch_signals(trabajo)
	trabajo.iniciar()
	assert_signal_emitted(trabajo, "terminado")
	assert_eq(TrabajoRepartido.en_marcha(), 0)
