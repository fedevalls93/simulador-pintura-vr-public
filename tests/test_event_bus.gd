extends GutTest
## El bus de eventos declara las señales acordadas entre módulos.

const SENALES := [
	"sesion_iniciada",
	"sesion_terminada",
	"gatillo_cambiado",
	"pieza_seleccionada",
	"telemetria_pistola_actualizada",
	"pintura_aplicada",
	"evaluacion_lista",
	"boton_pulsado",
]

var _bus: Node


func before_each() -> void:
	_bus = autofree(load("res://core/event_bus.gd").new())


func test_esta_registrado_como_autoload() -> void:
	assert_eq(ProjectSettings.get_setting("autoload/EventBus", ""), "*res://core/event_bus.gd")


func test_declara_todas_las_senales() -> void:
	for senal: String in SENALES:
		assert_has_signal(_bus, senal)


func test_evaluacion_lista_transporta_el_resultado() -> void:
	watch_signals(_bus)
	var resultado := ResultadoEvaluacion.new()
	resultado.nota = 7.5
	_bus.emit_signal("evaluacion_lista", resultado)
	assert_signal_emitted_with_parameters(_bus, "evaluacion_lista", [resultado])
