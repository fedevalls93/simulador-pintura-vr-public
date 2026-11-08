extends GutTest
## Al elegir una pieza en el menú, su malla se genera en otro hilo (pieces/puesto_pieza.gd):
## la imagen no se para, la cuenta atrás espera (EventBus.preparacion_pintura) y, si se
## empieza a pintar antes de que acabe, se espera a la pieza.

var _puesto: PuestoPieza
var _preparando: Dictionary = {}


func before_each() -> void:
	PuestoPieza.en_segundo_plano_sin_pantalla = true
	_preparando.clear()
	EventBus.preparacion_pintura.connect(_al_preparar)
	_puesto = PuestoPieza.new()
	add_child_autofree(_puesto)


func after_each() -> void:
	PuestoPieza.en_segundo_plano_sin_pantalla = false
	EventBus.preparacion_pintura.disconnect(_al_preparar)
	TareaSegundoPlano.esperar_todas()


func _al_preparar(id: int, preparando: bool) -> void:
	if id == _puesto.get_instance_id():
		_preparando[id] = preparando


func test_genera_en_otro_hilo_y_avisa() -> void:
	var ficha := Fichas.pieza("panel_plano")
	var inicio := Time.get_ticks_usec()
	EventBus.pieza_seleccionada.emit(ficha)
	var ms := (Time.get_ticks_usec() - inicio) / 1000.0
	gut.p("Elegir la pieza: %.2f ms en el hilo principal." % ms)
	assert_true(_puesto.generando_pieza(), "la malla se genera en otro hilo")
	assert_true(bool(_preparando.get(_puesto.get_instance_id(), false)), "avisa de que prepara la pieza")
	await wait_until(func() -> bool: return not _puesto.generando_pieza(), 30.0)
	assert_not_null(_puesto.obtener_pieza())
	assert_eq(_puesto.obtener_pieza().ficha.id, "panel_plano")
	assert_false(bool(_preparando.get(_puesto.get_instance_id(), true)), "y de que ha acabado")


func test_si_se_empieza_a_pintar_antes_espera_a_la_pieza() -> void:
	var ficha := Fichas.pieza("panel_plano")
	EventBus.pieza_seleccionada.emit(ficha)
	EventBus.sesion_iniciada.emit("s_espera", ficha, Fichas.producto(ficha.producto_id), Fichas.pistola("hvlp_gravedad_1_3"))
	assert_false(_puesto.generando_pieza())
	assert_not_null(_puesto.obtener_pieza(), "al empezar ya está montada")
	assert_eq(_puesto.obtener_pieza().ficha.id, "panel_plano")


func test_elegir_otra_mientras_se_genera_se_queda_con_la_ultima() -> void:
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_carenado"))
	await wait_until(func() -> bool: return not _puesto.generando_pieza(), 30.0)
	await wait_process_frames(2)
	assert_eq(_puesto.obtener_pieza().ficha.id, "panel_carenado")
