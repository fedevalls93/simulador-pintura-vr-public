extends SceneTree
## Arranque de las capturas de la portada y de los menús de pausa y de mano
## (docs/capturas/portada-*.png, pausa-*.png, mano-*.png, repetir-sesiones.png).
## Como arranque_capturas.gd: se compila antes de que existan los autoloads, así
## que espera a que todo esté en marcha y carga capturas_menus.gd.
##
## Uso: tools/capturas.sh menus   (necesita pantalla; en Linux sin pantalla, Xvfb y
## Vulkan por software).


func _initialize() -> void:
	_empezar.call_deferred()


func _empezar() -> void:
	var trabajo: Node = load("res://tests/capturas/capturas_menus.gd").new()
	trabajo.name = "CapturasMenus"
	root.add_child(trabajo)
