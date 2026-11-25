extends GutTest
## Verter una lata (fase 3d, paso «Mezclar»): cuánto cae depende del ángulo y del tiempo, como con una lata de verdad.

var cfg: ConfiguracionRutina


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()


func test_derecha_no_cae_nada() -> void:
	assert_eq(Vertido.caudal_ml_s(cfg, 0.0, 1.0), 0.0)
	assert_eq(Vertido.caudal_ml_s(cfg, cfg.inclinacion_lata_llena_grados - 1.0, 1.0), 0.0, "por debajo del umbral, nada")


func test_con_mas_inclinacion_cae_mas_hasta_el_maximo() -> void:
	var umbral := cfg.inclinacion_lata_llena_grados
	var q1 := Vertido.caudal_ml_s(cfg, umbral + 10.0, 1.0)
	var q2 := Vertido.caudal_ml_s(cfg, umbral + 20.0, 1.0)
	assert_gt(q1, 0.0)
	assert_gt(q2, q1, "más inclinada, más cae")
	assert_almost_eq(Vertido.caudal_ml_s(cfg, umbral + cfg.rango_inclinacion_grados, 1.0), cfg.caudal_vertido_max_ml_s, 0.001)
	assert_almost_eq(Vertido.caudal_ml_s(cfg, 180.0, 1.0), cfg.caudal_vertido_max_ml_s, 0.001, "no pasa del máximo")


func test_una_lata_mas_vacia_pide_mas_inclinacion() -> void:
	var lleno := Vertido.umbral_grados(cfg, 1.0)
	var mitad := Vertido.umbral_grados(cfg, 0.5)
	var casi_vacia := Vertido.umbral_grados(cfg, 0.05)
	assert_lt(lleno, mitad)
	assert_lt(mitad, casi_vacia)
	assert_eq(Vertido.caudal_ml_s(cfg, lleno + 5.0, 0.0), 0.0, "una lata vacía no da nada")
	# Con la misma inclinación, la lata llena vierte y la casi vacía, no.
	assert_gt(Vertido.caudal_ml_s(cfg, lleno + 10.0, 1.0), 0.0)
	assert_eq(Vertido.caudal_ml_s(cfg, lleno + 10.0, 0.05), 0.0)


func test_la_inclinacion_sale_del_eje_de_la_lata() -> void:
	assert_almost_eq(Vertido.inclinacion_grados(Vector3.UP), 0.0, 0.01)
	assert_almost_eq(Vertido.inclinacion_grados(Vector3.RIGHT), 90.0, 0.01)
	assert_almost_eq(Vertido.inclinacion_grados(Vector3.DOWN), 180.0, 0.01)
	assert_almost_eq(Vertido.inclinacion_grados(Vector3(1.0, 1.0, 0.0)), 45.0, 0.01)


func test_el_pico_es_el_punto_mas_bajo_de_la_boca() -> void:
	# Lata inclinada 60° hacia +X: el borde más bajo está del lado de +X y por debajo del centro de la boca.
	var pose := Transform3D(Basis(Vector3.BACK, -deg_to_rad(60.0)), Vector3.ZERO)
	var centro := pose * Vector3(0.0, cfg.alto_lata_m, 0.0)
	var pico := Vertido.punto_pico(pose, cfg.radio_lata_m, cfg.alto_lata_m)
	assert_gt(pico.x, centro.x, "el pico sale del lado al que se inclina")
	assert_lt(pico.y, centro.y, "y más bajo que el centro de la boca")
	# Derecha: sin punto más bajo, el centro de la boca.
	assert_eq(Vertido.punto_pico(Transform3D.IDENTITY, cfg.radio_lata_m, cfg.alto_lata_m), Vector3(0.0, cfg.alto_lata_m, 0.0))


func test_el_volumen_es_el_caudal_por_el_tiempo() -> void:
	var inclinacion := cfg.inclinacion_lata_llena_grados + 20.0
	var q := Vertido.caudal_ml_s(cfg, inclinacion, 1.0)
	var vaso := VasoMezcla.medidor(cfg, Fichas.ficha(FichaVasoMedidor.CARPETA, "vaso_3_1") as FichaVasoMedidor)
	for k in 72:
		vaso.anadir(ModeloMezcla.BASE, q / 72.0)
	assert_almost_eq(vaso.base_ml, q, 0.001, "un segundo a 72 fotogramas por segundo")
