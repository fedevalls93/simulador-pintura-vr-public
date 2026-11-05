extends GutTest
## Cómo suena la pistola según el gatillo y el caudal (audio/modelo_sonido_pistola.gd).
## Se usan ajustes propios (no los de data/) para que Fede pueda cambiar los de
## data/ sin romper estos tests.

const HZ := 90.0

var _ajustes: AjustesAudio
var _modelo: ModeloSonidoPistola


func before_each() -> void:
	_ajustes = AjustesAudio.new()
	_ajustes.apertura_aire_pleno = 0.1
	_ajustes.caudal_referencia_ml_min = 200.0
	_ajustes.exponente_volumen_pintura = 0.5
	_ajustes.atenuacion_aire_con_pintura_db = 2.0
	_ajustes.tono_aire_poco_abierto = 0.85
	_ajustes.tono_aire_abierto = 1.0
	_ajustes.tono_pintura_poco_caudal = 1.1
	_ajustes.tono_pintura_caudal_maximo = 0.95
	_ajustes.tiempo_subida_s = 0.03
	_ajustes.tiempo_bajada_s = 0.08
	_ajustes.volumen_golpe_aguja = 0.5
	_ajustes.duracion_golpe_aguja_s = 0.12
	_modelo = ModeloSonidoPistola.new(_ajustes)


## Mantiene el gatillo así durante `segundos` (frames de 1/90 s).
func _mantener(apertura: float, sale_pintura: bool, caudal: float, segundos: float = 1.0) -> void:
	for i in ceili(segundos * HZ):
		_modelo.actualizar(apertura, sale_pintura, caudal, 1.0 / HZ)


func test_gatillo_suelto_no_suena() -> void:
	_mantener(0.0, false, 0.0)
	assert_eq(_modelo.volumen_aire, 0.0)
	assert_eq(_modelo.volumen_pintura, 0.0)


func test_primer_tramo_del_gatillo_solo_aire() -> void:
	_mantener(0.05, false, 0.0)
	assert_almost_eq(_modelo.volumen_aire, 0.5, 0.01, "a mitad del tramo de aire, el aire a medias")
	assert_eq(_modelo.volumen_pintura, 0.0, "todavía no sale pintura")
	_mantener(0.1, false, 0.0)
	assert_almost_eq(_modelo.volumen_aire, 1.0, 0.01, "al final del tramo, el aire a tope")
	assert_eq(_modelo.volumen_pintura, 0.0)


func test_el_aire_crece_y_sube_de_tono_con_el_gatillo() -> void:
	var volumenes: Array[float] = []
	var tonos: Array[float] = []
	for apertura: float in [0.02, 0.05, 0.08]:
		_mantener(apertura, false, 0.0)
		volumenes.append(_modelo.volumen_aire)
		tonos.append(_modelo.tono_aire)
	assert_true(volumenes[0] < volumenes[1] and volumenes[1] < volumenes[2], "más gatillo, más aire: %s" % [volumenes])
	assert_true(tonos[0] < tonos[1] and tonos[1] < tonos[2], "y más agudo: %s" % [tonos])
	assert_between(tonos[0], 0.85, 1.0)


func test_con_pintura_suenan_las_dos_capas() -> void:
	_mantener(1.0, true, 200.0)
	assert_almost_eq(_modelo.volumen_pintura, 1.0, 0.01, "caudal máximo: pintura a su volumen normal")
	assert_almost_eq(_modelo.volumen_aire, db_to_linear(-2.0), 0.01, "el aire sigue, algo más apagado")
	assert_almost_eq(_modelo.tono_pintura, 0.95, 0.001, "a tope, la pintura en su tono más grave")


func test_mas_caudal_mas_fuerte_y_mas_grave() -> void:
	var volumenes: Array[float] = []
	var tonos: Array[float] = []
	for caudal: float in [20.0, 80.0, 160.0]:
		_mantener(0.6, true, caudal)
		volumenes.append(_modelo.volumen_pintura)
		tonos.append(_modelo.tono_pintura)
	assert_true(volumenes[0] < volumenes[1] and volumenes[1] < volumenes[2], "volumen: %s" % [volumenes])
	assert_true(tonos[0] > tonos[1] and tonos[1] > tonos[2], "tono: %s" % [tonos])
	assert_almost_eq(volumenes[1], sqrt(80.0 / 200.0), 0.01, "curva con exponente 0,5")


func test_el_caudal_maximo_lo_da_la_ficha_de_la_practica() -> void:
	assert_eq(_modelo.caudal_maximo_ml_min(), 200.0, "antes de la práctica, el de referencia")
	_modelo.configurar_caudal_maximo(400.0)
	assert_eq(_modelo.caudal_maximo_ml_min(), 400.0)
	_mantener(1.0, true, 200.0)
	assert_almost_eq(_modelo.volumen_pintura, sqrt(0.5), 0.01, "200 de 400 ml/min es medio caudal")
	_modelo.configurar_caudal_maximo(0.0)
	assert_eq(_modelo.caudal_maximo_ml_min(), 400.0, "un caudal no válido no cambia nada")


func test_los_cambios_se_suavizan_y_se_apaga_al_soltar() -> void:
	_modelo.actualizar(1.0, false, 0.0, 1.0 / HZ)
	assert_between(_modelo.volumen_aire, 0.2, 0.5, "un frame después aún no está a tope (no hay escalón)")
	_mantener(1.0, false, 0.0, 0.3)
	assert_almost_eq(_modelo.volumen_aire, 1.0, 0.01)
	_modelo.actualizar(0.0, false, 0.0, 1.0 / HZ)
	var tras_un_frame := _modelo.volumen_aire
	assert_between(tras_un_frame, 0.8, 0.95, "al soltar, el aire que queda tarda en salir")
	_mantener(0.0, false, 0.0, 1.5)
	assert_eq(_modelo.volumen_aire, 0.0, "y acaba en silencio del todo")
	assert_eq(_modelo.fraccion_aire, 0.0)


func test_bajar_es_mas_lento_que_subir() -> void:
	_modelo.actualizar(1.0, false, 0.0, 0.03)
	var subida := _modelo.volumen_aire
	_mantener(1.0, false, 0.0)
	_modelo.actualizar(0.0, false, 0.0, 0.03)
	var bajada := 1.0 - _modelo.volumen_aire
	assert_gt(subida, bajada, "sube en 30 ms y baja en 80 ms")


func test_golpe_de_la_aguja_al_empezar_a_salir_pintura() -> void:
	_mantener(0.1, false, 0.0, 0.5)
	_modelo.al_cambiar_gatillo(true)
	# Justo al cruzar el umbral el caudal es casi 0: lo que suena es el golpe.
	_modelo.actualizar(0.11, true, 0.5, 1.0 / HZ)
	var golpe := _modelo.volumen_pintura
	assert_between(golpe, 0.35, 0.5, "golpe con volumen_golpe_aguja")
	_mantener(0.11, true, 0.5, 0.2)
	assert_lt(_modelo.volumen_pintura, 0.2, "el golpe se apaga en duracion_golpe_aguja_s")
	assert_eq(_modelo.volumen_golpe(), 0.0)


func test_sin_golpe_si_esta_desactivado_o_al_soltar() -> void:
	_modelo.al_cambiar_gatillo(true)
	_modelo.al_cambiar_gatillo(false)
	assert_eq(_modelo.volumen_golpe(), 0.0, "soltar corta el golpe")
	_ajustes.volumen_golpe_aguja = 0.0
	_modelo.al_cambiar_gatillo(true)
	assert_eq(_modelo.volumen_golpe(), 0.0, "volumen_golpe_aguja = 0: sin golpe")


func test_umbral_de_aire_y_pintura() -> void:
	assert_eq(_modelo.objetivo_aire(0.0, false), 0.0)
	assert_eq(_modelo.objetivo_aire(0.2, false), 1.0, "pasado el tramo de aire, aire a tope")
	assert_eq(_modelo.objetivo_aire(0.05, true), 1.0, "si sale pintura, el aire está a tope")
	assert_eq(_modelo.objetivo_caudal(false, 150.0), 0.0, "sin pintura no cuenta el caudal")
	assert_eq(_modelo.objetivo_caudal(true, 500.0), 1.0, "limitado a 1")


func test_sin_suavizado_sigue_al_instante() -> void:
	_ajustes.tiempo_subida_s = 0.0
	_ajustes.tiempo_bajada_s = 0.0
	_modelo.actualizar(1.0, false, 0.0, 1.0 / HZ)
	assert_eq(_modelo.volumen_aire, 1.0)
	_modelo.actualizar(0.0, false, 0.0, 1.0 / HZ)
	assert_eq(_modelo.volumen_aire, 0.0)
