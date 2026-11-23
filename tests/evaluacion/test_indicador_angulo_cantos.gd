extends GutTest
## El indicador de ángulo en directo (ui/MonitorEnVivo) y la evaluación (MetricasTecnica) juzgan
## el ángulo con la misma regla (evaluation/CantosMapa), también en los cantos: a menos de
## distancia_canto_m del borde se admiten angulo_extra_canto_grados más.
##
## Criterios de data/evaluacion/ (incluidos CA-04 y CA-05); los ángulos y distancias que se
## prueban se calculan a partir de ellos.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")

var _criterios: CriteriosEvaluacion
var _mapa: MapaEspesor


func before_each() -> void:
	_criterios = Fichas.criterios("por_defecto")
	_mapa = Fabrica.mapa_uniforme(20.0)


## Monitor con el mapa ya dado y una lectura: punto (x, y) m del panel, ángulo en grados.
func _monitor(x: float, y: float, angulo: float) -> MonitorEnVivo:
	var monitor := MonitorEnVivo.new(_criterios)
	monitor.fijar_mapa_cantos(_mapa)
	monitor.registrar_telemetria(Fabrica.muestra(0.0, x, y, 0.15, Vector3(0.45, 0, 0), true, angulo))
	return monitor


## Mismo punto y ángulo visto por la evaluación: ¿cuenta como ángulo correcto?
func _evaluacion_dice_correcto(x: float, y: float, angulo: float) -> bool:
	var una: Array[TelemetriaPistola] = [Fabrica.muestra(0.0, x, y, 0.15, Vector3(0.45, 0, 0), true, angulo),
			Fabrica.muestra(0.1, x, y, 0.15, Vector3(0.45, 0, 0), true, angulo)]
	var en_canto := CantosMapa.muestras_en_canto(_mapa, una, _criterios.distancia_canto_m)
	var resumen: Dictionary = MetricasTecnica.calcular(una, MetricasTecnica.duraciones(una, _criterios), _criterios,
			Fabrica.pistola(), en_canto)["resumen"]
	return float(resumen["angulo_pct_correcto"]) > 99.0


func test_45_grados_en_el_canto_sale_verde() -> void:
	assert_eq(_monitor(0.5, 0.004, 45.0).estado_angulo(), MonitorEnVivo.OPTIMO)


func test_60_grados_en_el_canto_sale_rojo() -> void:
	assert_eq(_monitor(0.5, 0.004, 60.0).estado_angulo(), MonitorEnVivo.FUERA)


func test_45_grados_fuera_del_canto_sigue_rojo() -> void:
	assert_eq(_monitor(0.5, 0.25, 45.0).estado_angulo(), MonitorEnVivo.FUERA)


func test_en_el_canto_el_maximo_rotulado_es_el_ampliado() -> void:
	var en_canto := _monitor(0.5, 0.004, 45.0)
	assert_true(en_canto.en_canto)
	assert_almost_eq(en_canto.angulo_maximo_vigente_grados(),
			_criterios.angulo_maximo_grados + _criterios.angulo_extra_canto_grados, 1e-6)
	var en_cara := _monitor(0.5, 0.25, 5.0)
	assert_false(en_cara.en_canto)
	assert_almost_eq(en_cara.angulo_maximo_vigente_grados(), _criterios.angulo_maximo_grados, 1e-6)


func test_sin_mapa_el_indicador_usa_la_tolerancia_normal() -> void:
	var monitor := MonitorEnVivo.new(_criterios)
	monitor.registrar_telemetria(Fabrica.muestra(0.0, 0.5, 0.004, 0.15, Vector3(0.45, 0, 0), true, 45.0))
	assert_eq(monitor.estado_angulo(), MonitorEnVivo.FUERA)


## Indicador y evaluación dan el mismo veredicto (verde ⇔ ángulo correcto) para ángulos y
## distancias al borde en ambos lados del umbral y de los límites de tolerancia.
func test_indicador_y_evaluacion_coinciden() -> void:
	var umbral := _criterios.distancia_canto_m
	var maximo := _criterios.angulo_maximo_grados
	var extra := _criterios.angulo_extra_canto_grados
	var angulos := [0.0, maximo - 0.5, maximo + 0.5, extra, extra + maximo - 0.5, extra + maximo + 0.5, 60.0, 80.0]
	# Distancias al borde de abajo (y, m): pegado, justo dentro del umbral, justo fuera, centro.
	var alturas := [0.002, umbral - 0.004, umbral + 0.02, 0.25]
	var comprobados := 0
	for y: float in alturas:
		for a: float in angulos:
			var indicador := _monitor(0.5, y, a).estado_angulo() == MonitorEnVivo.OPTIMO
			assert_eq(indicador, _evaluacion_dice_correcto(0.5, y, a), "y=%.3f m, ángulo=%.1f°" % [y, a])
			comprobados += 1
	assert_eq(comprobados, alturas.size() * angulos.size())
