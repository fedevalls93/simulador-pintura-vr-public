extends GutTest
## Los ajustes de sonido de data/audio/ cargan, son coherentes y validar() detecta
## los errores. No se comprueban los valores exactos: Fede puede cambiarlos.


func test_los_de_data_cargan_y_son_coherentes() -> void:
	var ajustes := AjustesAudio.por_defecto()
	assert_not_null(ajustes, "data/audio/por_defecto.tres es un AjustesAudio")
	if ajustes == null:
		return
	var errores := ajustes.validar()
	assert_true(errores.is_empty(), " ".join(errores))


func test_el_aire_esta_a_tope_antes_de_que_salga_pintura() -> void:
	# Como en una pistola real: primero se abre del todo el aire y luego la aguja.
	var audio := AjustesAudio.por_defecto()
	var pistola := load("res://data/ajustes_pistola/por_defecto.tres") as AjustesPistola
	assert_lte(audio.apertura_aire_pleno, pistola.umbral_apertura_pintura + 0.0001,
			"apertura_aire_pleno (audio) no debe pasar de umbral_apertura_pintura (gun)")


func test_la_pistola_suena_mas_que_el_fondo() -> void:
	var a := AjustesAudio.por_defecto()
	var pistola := a.volumen_pistola * a.volumen_aire
	assert_gt(pistola, a.volumen_ambiente * a.volumen_compresor, "el compresor es de fondo")
	assert_gt(pistola, a.volumen_ambiente * a.volumen_extraccion, "la extracción es de fondo")


func test_por_defecto_sin_sonidos_grabados() -> void:
	var a := AjustesAudio.por_defecto()
	for campo: String in ["sonido_aire", "sonido_pintura", "sonido_compresor", "sonido_extraccion", "sonido_clic"]:
		assert_null(a.get(campo), "%s vacío: se usa el generado por código" % campo)


func test_validar_detecta_errores() -> void:
	var a := AjustesAudio.new()
	assert_true(a.validar().is_empty(), "los valores del script son válidos")
	a.volumen_aire = -1.0
	a.volumen_general = 5.0
	a.apertura_aire_pleno = 0.0
	a.caudal_referencia_ml_min = 0.0
	a.exponente_volumen_pintura = 0.0
	a.tono_pintura_poco_caudal = 0.0
	a.tiempo_bajada_s = -0.1
	a.distancia_referencia_m = 0.0
	a.segundos_llenado = 0.0
	a.segundos_parada_motor = -1.0
	var errores := " ".join(a.validar())
	for texto: String in ["volumen_aire", "volumen_general", "apertura_aire_pleno", "caudal_referencia",
			"exponente", "tonos", "tiempos de respuesta", "distancia_referencia_m", "llenado", "arranque y parada"]:
		assert_string_contains(errores, texto)


func test_distancias_del_sonido_3d() -> void:
	var a := AjustesAudio.new()
	a.distancia_referencia_m = 1.0
	a.distancia_maxima_m = 0.5
	assert_string_contains(" ".join(a.validar()), "distancia_maxima_m")
	a.distancia_maxima_m = 10.0
	a.refuerzo_maximo_cerca_db = 30.0
	assert_string_contains(" ".join(a.validar()), "refuerzo_maximo_cerca_db")
