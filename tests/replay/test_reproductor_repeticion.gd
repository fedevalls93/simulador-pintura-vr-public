extends GutTest
## El reloj de la repetición (ReproductorRepeticion): reproducir, pausa, velocidad,
## saltos, ir a un defecto y parar en su momento, y qué muestras hay que pintar
## (todas las pasadas, en orden; al ir hacia atrás se empieza de cero).

const Ayudas := preload("res://tests/replay/ayudas_repeticion.gd")

var _g: GrabacionRepeticion
var _r: ReproductorRepeticion
var _reinicios := 0
var _marcas_alcanzadas: Array[int] = []
var _finales := 0
## Índices de las muestras pintadas, en el orden en que se han pintado.
var _pintadas: Array[int] = []


func before_each() -> void:
	var muestras := Ayudas.recorrido_tipico(Transform3D.IDENTITY, Fichas.pistola("hvlp_gravedad_1_3"))
	_g = Ayudas.grabacion(muestras)
	_g.anadir_resultado(Ayudas.resultado("sesion_prueba", 3.0))
	_r = ReproductorRepeticion.new()
	_reinicios = 0
	_finales = 0
	_marcas_alcanzadas.clear()
	_pintadas.clear()
	_r.pintura_reiniciada.connect(func() -> void:
		_reinicios += 1
		_pintadas.clear())
	_r.marca_alcanzada.connect(func(k: int) -> void: _marcas_alcanzadas.append(k))
	_r.fin_alcanzado.connect(func() -> void: _finales += 1)
	_r.cargar(_g)


## Lo que hace el nodo Repeticion en cada frame (sin escena): avanzar y pintar lo pendiente.
func _frame(delta: float, maximo_por_frame: int = 100000) -> void:
	_r.avanzar(delta)
	var rango := _r.tomar_pendientes(maximo_por_frame)
	for i in range(rango.x, rango.y):
		_pintadas.append(i)


func _pintadas_en_orden_hasta(n: int) -> bool:
	if _pintadas.size() != n:
		return false
	for i in n:
		if _pintadas[i] != i:
			return false
	return true


func test_al_cargar_empieza_en_pausa_al_principio() -> void:
	assert_true(_r.esta_cargada())
	assert_false(_r.reproduciendo)
	assert_eq(_r.tiempo_s, _g.inicio_s())
	assert_eq(_reinicios, 1, "la pieza empieza limpia")
	assert_eq(_r.pendientes(), 1, "solo la primera muestra")
	_frame(1.0)
	assert_eq(_r.tiempo_s, _g.inicio_s(), "en pausa el tiempo no avanza")


func test_reproduce_y_pinta_todas_las_muestras_en_orden() -> void:
	_r.reproducir()
	var frames := 0
	while _r.reproduciendo and frames < 10000:
		_frame(1.0 / 72.0)
		frames += 1
	assert_eq(_r.tiempo_s, _g.fin_s(), "llega al final")
	assert_false(_r.reproduciendo, "y se para")
	assert_eq(_finales, 1)
	assert_true(_pintadas_en_orden_hasta(_g.tamano()), "cada muestra una vez y en orden")
	assert_almost_eq(frames / 72.0, _g.duracion_s(), 0.05, "a velocidad 1 dura lo mismo que la práctica")
	# Reproducir otra vez empieza desde el principio, con la pieza limpia.
	_r.reproducir()
	assert_eq(_r.tiempo_s, _g.inicio_s())
	assert_eq(_reinicios, 2)


func test_velocidad() -> void:
	_r.establecer_velocidad(4.0)
	_r.reproducir()
	_frame(0.25)
	assert_almost_eq(_r.tiempo_s - _g.inicio_s(), 1.0, 1e-6, "a 4× un cuarto de segundo son 1 s de práctica")
	_r.establecer_velocidad(0.25)
	_frame(1.0)
	assert_almost_eq(_r.tiempo_s - _g.inicio_s(), 1.25, 1e-6)
	_r.establecer_velocidad(-1.0)
	assert_eq(_r.velocidad, 0.25, "una velocidad no válida no cambia nada")


func test_pausa() -> void:
	_r.reproducir()
	_frame(0.5)
	_r.pausar()
	var t := _r.tiempo_s
	_frame(1.0)
	assert_eq(_r.tiempo_s, t)
	_r.alternar()
	assert_true(_r.reproduciendo)


func test_saltar_adelante_solo_pinta_lo_que_falta() -> void:
	_frame(0.0)
	var antes := _pintadas.size()
	_r.saltar(0.3)
	_frame(0.0)
	assert_eq(_reinicios, 1, "hacia delante no se limpia la pieza")
	assert_true(_pintadas_en_orden_hasta(_g.muestras_hasta(_r.tiempo_s)))
	assert_gt(_pintadas.size(), antes)


func test_saltar_atras_limpia_y_repinta_desde_el_principio() -> void:
	_r.saltar_a(3.0)
	_frame(0.0)
	assert_true(_pintadas_en_orden_hasta(_g.muestras_hasta(3.0)))
	_r.saltar(-1.0)
	assert_eq(_reinicios, 2, "hacia atrás no se puede despintar: la pieza se limpia")
	_frame(0.0)
	assert_true(_pintadas_en_orden_hasta(_g.muestras_hasta(2.0)), "y se pinta otra vez hasta el nuevo instante")
	_r.saltar_a(-50.0)
	assert_eq(_r.tiempo_s, _g.inicio_s(), "no se sale de la grabación")
	_r.saltar_a(500.0)
	assert_eq(_r.tiempo_s, _g.fin_s())


func test_tras_un_salto_largo_espera_a_repintar() -> void:
	_r.reproducir()
	_r.saltar_a(_g.fin_s() - 0.5)
	assert_true(_r.reconstruyendo(), "faltan muchas muestras por pintar")
	var t := _r.tiempo_s
	_frame(0.1, 50)
	assert_eq(_r.tiempo_s, t, "mientras repinta, el reloj no avanza")
	assert_between(_r.progreso_reconstruccion(), 0.01, 0.99)
	while _r.reconstruyendo():
		_frame(0.1, 50)
	assert_true(_pintadas_en_orden_hasta(_g.muestras_hasta(t)))
	_frame(0.1, 50)
	assert_almost_eq(_r.tiempo_s, t + 0.1, 1e-6, "al terminar de repintar sigue reproduciendo")


func test_ir_a_un_defecto_para_en_su_momento() -> void:
	assert_true(_r.ir_a_marca(0, 2.0, true))
	assert_almost_eq(_r.tiempo_s, 1.0, 1e-9, "empieza 2 s antes del momento (3 s)")
	assert_true(_r.reproduciendo)
	assert_eq(_r.marca_seleccionada, 0)
	var frames := 0
	while _r.reproduciendo and frames < 1000:
		_frame(1.0 / 90.0)
		frames += 1
	assert_eq(_r.tiempo_s, 3.0, "se para justo en el momento del defecto")
	assert_eq(_marcas_alcanzadas, [0] as Array[int])
	assert_true(_pintadas_en_orden_hasta(_g.muestras_hasta(3.0)), "con la pintura de hasta ese momento")
	# Sin parar en la marca: sigue reproduciendo.
	assert_true(_r.ir_a_marca(0, 0.5, false))
	assert_true(_r.reproduciendo)
	assert_eq(_r.marca_pendiente, -1)
	# Sin antelación: se queda parado en el momento.
	assert_true(_r.ir_a_marca(0, 0.0, true))
	assert_false(_r.reproduciendo)
	assert_eq(_r.tiempo_s, 3.0)


func test_defecto_sin_momento_o_inexistente() -> void:
	assert_false(_r.ir_a_marca(1, 2.0, true), "no se sabe cuándo se produjo")
	assert_false(_r.ir_a_marca(9, 2.0, true))
	assert_eq(_r.marca_seleccionada, -1)


func test_un_salto_a_mano_anula_la_parada_en_el_defecto() -> void:
	_r.ir_a_marca(0, 2.0, true)
	_r.saltar(0.1)
	assert_eq(_r.marca_pendiente, -1)
	for i in 300:
		_frame(1.0 / 90.0)
	assert_true(_marcas_alcanzadas.is_empty())


func test_muestra_actual() -> void:
	_r.saltar_a(2.0)
	var m := _r.muestra_actual()
	assert_almost_eq(m.tiempo_s, 2.0, 1e-9)
	var r_vacio := ReproductorRepeticion.new()
	assert_null(r_vacio.muestra_actual())
	r_vacio.reproducir()
	assert_false(r_vacio.reproduciendo, "sin grabación no hay nada que reproducir")
