extends SceneTree
## Arranque de tools/capturas.sh. Este guion se compila antes de que existan los
## autoloads (EventBus, GestorSesion…), así que no usa ninguna clase del
## proyecto: espera a que todo esté en marcha y carga capturas_documentacion.gd.


func _initialize() -> void:
	_empezar.call_deferred()


func _empezar() -> void:
	var trabajo: Node = load("res://tests/capturas/capturas_documentacion.gd").new()
	trabajo.name = "CapturasDocumentacion"
	root.add_child(trabajo)
