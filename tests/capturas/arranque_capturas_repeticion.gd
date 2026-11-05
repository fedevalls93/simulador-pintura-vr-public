extends SceneTree
## Arranque de las capturas de la repetición (docs/capturas/repeticion-*.png).
## Como arranque_capturas.gd: se compila antes de que existan los autoloads, así
## que espera a que todo esté en marcha y carga capturas_repeticion.gd.
##
## Uso (necesita pantalla; en Linux sin pantalla, Xvfb y Vulkan por software):
##   tools/bin/godot --path . --xr-mode off --resolution 1600x900 \
##       -s res://tests/capturas/arranque_capturas_repeticion.gd


func _initialize() -> void:
	_empezar.call_deferred()


func _empezar() -> void:
	var trabajo: Node = load("res://tests/capturas/capturas_repeticion.gd").new()
	trabajo.name = "CapturasRepeticion"
	root.add_child(trabajo)
