extends SceneTree
## Arranque de tools/comprobar_menus.sh: carga cada menú con el tamaño de panel de las
## Pico y comprueba que nada se corta (ver comprobar_menus.gd). Como los arranques de
## tests/capturas/: se compila antes que los autoloads, así que carga el trabajo después.


func _initialize() -> void:
	_empezar.call_deferred()


func _empezar() -> void:
	var trabajo: Node = load("res://tests/ui/comprobar_menus.gd").new()
	trabajo.name = "ComprobarMenus"
	root.add_child(trabajo)
