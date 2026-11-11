extends SceneTree
## Arranque de las capturas de todos los menús (docs/capturas/menus/). Como los otros
## arranques de capturas: se compila antes que los autoloads y carga el trabajo después.
##
## Uso: tools/capturas.sh navegacion   (necesita pantalla; en Linux sin pantalla, Xvfb).


func _initialize() -> void:
	_empezar.call_deferred()


func _empezar() -> void:
	var trabajo: Node = load("res://tests/capturas/capturas_navegacion.gd").new()
	trabajo.name = "CapturasNavegacion"
	root.add_child(trabajo)
