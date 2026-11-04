extends GutTest
## Test trivial (GUT funciona en headless) y configuración básica del proyecto.
## project.godot se lee como fichero porque los tests se lanzan con
## --xr-mode off, que puede alterar los ajustes de XR en tiempo de ejecución.

var _proyecto := ConfigFile.new()


func before_all() -> void:
	_proyecto.load("res://project.godot")


func test_el_framework_de_tests_funciona() -> void:
	assert_eq(1 + 1, 2, "GUT debería poder ejecutar una comparación simple.")


func test_openxr_activado_en_el_proyecto() -> void:
	assert_eq(_proyecto.get_value("xr", "openxr/enabled", false), true, "OpenXR debe estar activado.")
	assert_eq(_proyecto.get_value("xr", "shaders/enabled", false), true, "Los shaders XR deben estar activados.")


func test_renderer_por_plataforma() -> void:
	assert_eq(_proyecto.get_value("rendering", "renderer/rendering_method", ""), "forward_plus", "PC: Forward+")
	assert_eq(_proyecto.get_value("rendering", "renderer/rendering_method.mobile", ""), "mobile", "Android: Mobile")
