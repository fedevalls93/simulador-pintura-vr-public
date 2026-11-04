extends GutTest
## Métricas de resultado del mapa de espesor (evaluation/metricas_espesor.gd)
## con un mapa fabricado con zonas de espesor conocido.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")

var _mapa: MapaEspesorEvaluacion
var _metricas: Dictionary
var _umbrales: Dictionary
var _categorias: PackedByteArray


## Panel a 20 µm secos (en tolerancia) con cuatro manchas en la zona general:
##   10 × 10 texels a 5 µm  (bajo)          = 100 texels
##   10 × 5  texels a 0 µm  (sin cubrir)    =  50 texels
##   10 × 10 texels a 30 µm (sobrecargado)  = 100 texels
##   5 × 5   texels a 45 µm (descuelgue)    =  25 texels
func before_each() -> void:
	_mapa = Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(_mapa, Rect2i(10, 10, 10, 10), 5.0)
	Fabrica.rellenar(_mapa, Rect2i(30, 10, 10, 5), 0.0)
	Fabrica.rellenar(_mapa, Rect2i(50, 10, 10, 10), 30.0)
	Fabrica.rellenar(_mapa, Rect2i(70, 10, 5, 5), 45.0)
	var producto := Fabrica.producto()
	_umbrales = MetricasEspesor.umbrales(Fabrica.pieza(), producto, Fabrica.criterios())
	var seco := MetricasEspesor.espesor_seco(_mapa, producto)
	_categorias = MetricasEspesor.clasificar(_mapa, seco, _umbrales)
	_metricas = MetricasEspesor.calcular(_mapa, seco, _categorias, Fabrica.config())


func test_umbrales_salen_de_las_fichas() -> void:
	assert_almost_eq(float(_umbrales["objetivo"]), 20.0, 0.001)
	assert_almost_eq(float(_umbrales["minimo"]), 15.0, 0.001)
	assert_almost_eq(float(_umbrales["maximo"]), 25.0, 0.001)
	assert_almost_eq(float(_umbrales["sin_cubrir"]), 2.0, 0.001, "10 % del objetivo")
	assert_almost_eq(float(_umbrales["descuelgue"]), 40.0, 0.001, "2 × objetivo")


func test_convierte_humedo_a_seco() -> void:
	# Sólidos al 50 %: el mapa guarda 40 µm húmedos donde hay 20 secos.
	assert_almost_eq(_mapa.humedo_um[0], 40.0, 0.001)
	var seco := MetricasEspesor.espesor_seco(_mapa, Fabrica.producto())
	assert_almost_eq(seco[0], 20.0, 0.001)


func test_porcentajes_totales() -> void:
	var total: Dictionary = _metricas["total"]
	assert_eq(int(total["texels"]), 5000)
	assert_almost_eq(float(total["bajo_pct"]), 2.0, 0.001)
	assert_almost_eq(float(total["sin_cubrir_pct"]), 1.0, 0.001)
	assert_almost_eq(float(total["sobrecargado_pct"]), 2.5, 0.001, "sobrecargado incluye el descuelgue")
	assert_almost_eq(float(total["descuelgue_pct"]), 0.5, 0.001)
	assert_almost_eq(float(total["en_tolerancia_pct"]), 94.5, 0.001)


func test_estadisticas_totales() -> void:
	var total: Dictionary = _metricas["total"]
	var media := (20.0 * 4725 + 5.0 * 100 + 0.0 * 50 + 30.0 * 100 + 45.0 * 25) / 5000.0
	assert_almost_eq(float(total["medio_um"]), media, 0.001)
	assert_almost_eq(float(total["minimo_um"]), 0.0, 0.001)
	assert_almost_eq(float(total["maximo_um"]), 45.0, 0.001)
	var suma2 := 400.0 * 4725 + 25.0 * 100 + 900.0 * 100 + 2025.0 * 25
	var desviacion := sqrt(suma2 / 5000.0 - media * media)
	assert_almost_eq(float(total["desviacion_um"]), desviacion, 0.001)


func test_metricas_por_zona() -> void:
	var zonas: Array = _metricas["zonas"]
	assert_eq(zonas.size(), 2, "general y borde")
	var borde: Dictionary = {}
	var general: Dictionary = {}
	for zona: Dictionary in zonas:
		if zona["nombre"] == "borde":
			borde = zona
		elif zona["nombre"] == "general":
			general = zona
	# Borde de 3 texels: 100 × 50 − 94 × 44 = 864 texels.
	assert_eq(int(borde["texels"]), 864)
	assert_true(bool(borde["critica"]), "el borde es zona crítica")
	assert_almost_eq(float(borde["peso"]), 2.0, 0.001)
	assert_almost_eq(float(borde["en_tolerancia_pct"]), 100.0, 0.001, "las manchas están fuera del borde")
	assert_eq(int(general["texels"]), 4136)
	assert_almost_eq(float(general["en_tolerancia_pct"]), 100.0 * (4136 - 275) / 4136.0, 0.001)


func test_tolerancia_ponderada_por_zonas() -> void:
	# Borde (peso 2) entero en tolerancia; general (peso 1) con 275 texels mal.
	var esperado := 100.0 * (2.0 * 864 + (4136 - 275)) / (2.0 * 864 + 4136)
	assert_almost_eq(float(_metricas["ponderado"]["en_tolerancia_pct"]), esperado, 0.001)


func test_un_fallo_en_el_borde_pesa_mas() -> void:
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(0, 20, 3, 10), 0.0)  # 30 texels sin cubrir en el borde
	var mapa2 := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa2, Rect2i(40, 20, 3, 10), 0.0)  # los mismos 30 en la zona general
	var tol_borde := _ponderado(mapa)
	var tol_general := _ponderado(mapa2)
	assert_lt(tol_borde, tol_general, "el mismo fallo en el borde debe bajar más la tolerancia ponderada")


func test_texels_fuera_de_la_pieza_no_cuentan() -> void:
	var mapa := Fabrica.mapa_uniforme(20.0)
	mapa.pintar_zona(MapaEspesorEvaluacion.SIN_PIEZA, Vector2i(0, 0), Vector2i(50, 50))
	Fabrica.rellenar(mapa, Rect2i(0, 0, 50, 50), 0.0)  # sin pintar, pero fuera de la pieza
	var seco := MetricasEspesor.espesor_seco(mapa, Fabrica.producto())
	var u := MetricasEspesor.umbrales(Fabrica.pieza(), Fabrica.producto(), Fabrica.criterios())
	var m := MetricasEspesor.calcular(mapa, seco, MetricasEspesor.clasificar(mapa, seco, u), Fabrica.config())
	assert_eq(int(m["total"]["texels"]), 2500)
	assert_almost_eq(float(m["total"]["sin_cubrir_pct"]), 0.0, 0.001)


func test_volumen_depositado_del_mapa() -> void:
	# 20 µm secos = 40 µm húmedos sobre 0,5 m²: 40 × 0,5 = 20 ml.
	var mapa := Fabrica.mapa_uniforme(20.0)
	assert_almost_eq(MetricasEspesor.volumen_humedo_ml(mapa), 20.0, 0.001)


func test_mapa_desde_imagen() -> void:
	var imagen := Image.create(4, 2, false, Image.FORMAT_RF)
	imagen.fill(Color(40.0, 0, 0))
	var mapa := MapaEspesorEvaluacion.desde_imagen(imagen, Vector2(0.4, 0.2))
	assert_eq(mapa.humedo_um.size(), 8)
	assert_almost_eq(mapa.humedo_um[7], 40.0, 0.001)
	assert_true(mapa.validar().is_empty())


func test_mapa_incoherente_no_valida() -> void:
	var mapa := MapaEspesorEvaluacion.crear(10, 10, Vector2.ZERO)
	mapa.humedo_um.resize(5)
	assert_eq(mapa.validar().size(), 2, "faltan valores y el tamaño real")


func _ponderado(mapa: MapaEspesorEvaluacion) -> float:
	var seco := MetricasEspesor.espesor_seco(mapa, Fabrica.producto())
	var u := MetricasEspesor.umbrales(Fabrica.pieza(), Fabrica.producto(), Fabrica.criterios())
	var m := MetricasEspesor.calcular(mapa, seco, MetricasEspesor.clasificar(mapa, seco, u), Fabrica.config())
	return float(m["ponderado"]["en_tolerancia_pct"])
