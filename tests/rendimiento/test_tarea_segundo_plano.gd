extends GutTest
## TareaSegundoPlano: el trabajo se hace en otro hilo, el resultado llega en el
## hilo principal, los carriles van en orden y nada se queda colgado.


func after_each() -> void:
	TareaSegundoPlano.esperar_todas()


static func _trabajo_hilo() -> Callable:
	return func() -> int:
		return OS.get_thread_caller_id()


static func _trabajo_lento(ms: int, valor: Variant) -> Callable:
	return func() -> Variant:
		OS.delay_msec(ms)
		return valor


func test_trabaja_en_otro_hilo_y_avisa_en_el_principal() -> void:
	var principal := OS.get_thread_caller_id()
	var tarea := TareaSegundoPlano.lanzar(_trabajo_hilo(), "prueba")
	var avisos: Array = []
	tarea.terminada.connect(func(resultado: Variant) -> void:
		avisos.append([resultado, OS.get_thread_caller_id()]))
	assert_false(tarea.esta_terminada(), "no espera: vuelve enseguida")
	await wait_until(func() -> bool: return tarea.esta_terminada(), 5.0)
	assert_eq(avisos.size(), 1, "avisa una vez")
	if avisos.size() == 1:
		assert_ne(avisos[0][0], principal, "el trabajo se hizo en otro hilo")
		assert_eq(avisos[0][1], principal, "el aviso llega en el hilo principal")
	assert_eq(TareaSegundoPlano.pendientes(), 0)


func test_no_bloquea_el_hilo_principal() -> void:
	var inicio := Time.get_ticks_usec()
	var tarea := TareaSegundoPlano.lanzar(_trabajo_lento(200, 1), "lenta")
	var ms := (Time.get_ticks_usec() - inicio) / 1000.0
	assert_lt(ms, 20.0, "lanzar una tarea de 200 ms no debe parar el frame (%.1f ms)" % ms)
	assert_eq(tarea.esperar(), 1)
	assert_gt(tarea.duracion_ms, 150.0, "duracion_ms es lo que tardó en su hilo")


func test_los_carriles_van_en_orden() -> void:
	var orden: Array = []
	var tareas: Array[TareaSegundoPlano] = []
	for k in 4:
		# La primera es la más lenta: sin carril acabaría la última.
		var tarea := TareaSegundoPlano.lanzar(_trabajo_lento(60 - k * 15, k), "carril %d" % k, "carril_prueba")
		tarea.terminada.connect(func(valor: Variant) -> void: orden.append(valor))
		tareas.append(tarea)
	TareaSegundoPlano.esperar_todas()
	assert_eq(orden, [0, 1, 2, 3], "mismo carril: una detrás de otra y en orden")
	for tarea in tareas:
		assert_true(tarea.esta_terminada())


func test_esperar_una_tarea_en_cola() -> void:
	var primera := TareaSegundoPlano.lanzar(_trabajo_lento(50, "a"), "a", "carril_espera")
	var segunda := TareaSegundoPlano.lanzar(_trabajo_lento(1, "b"), "b", "carril_espera")
	var tercera := TareaSegundoPlano.lanzar(_trabajo_lento(1, "c"), "c", "carril_espera")
	assert_eq(tercera.esperar(), "c", "esperar la última de la cola espera a las de delante")
	assert_true(primera.esta_terminada())
	assert_true(segunda.esta_terminada())


func test_un_trabajo_que_falla_no_se_queda_colgado() -> void:
	var tarea := TareaSegundoPlano.lanzar(Callable(), "inválida")
	assert_null(tarea.esperar(), "sin trabajo válido acaba con resultado null")
	assert_true(tarea.esta_terminada())
	assert_eq(TareaSegundoPlano.pendientes(), 0)
