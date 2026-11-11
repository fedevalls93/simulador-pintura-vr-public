extends Node
## Capturas de todos los menús con la navegación común (Atrás, Aceptar, contenido que se
## desplaza), en modo escritorio y con la escena principal de verdad: una imagen por menú
## en docs/capturas/menus/<id>.png, del panel tal cual (con la maqueta de las Pico).
## No es un test: lo lanza tools/capturas.sh navegacion. Los menús los pone
## tests/ui/recorrido_menus.gd (el mismo recorrido que comprueba que nada se corta).

const Recorrido := preload("res://tests/ui/recorrido_menus.gd")
const CARPETA := "res://docs/capturas/menus"


func _ready() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	root_calidad_sin_monitor()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA))
	var recorrido: Node = Recorrido.new()
	add_child(recorrido)
	await recorrido.montar()
	for id in Recorrido.ids():
		var m: Dictionary = await recorrido.mostrar(id)
		var panel: PanelMenu3D = m["panel"]
		# Las capturas, con la resolución de la maqueta (más nítidas que las de las Pico).
		panel.establecer_resolucion(panel.tamano_maqueta())
		panel.establecer_frecuencia_redibujado(0.0)
		for k in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var imagen := panel.viewport.get_texture().get_image()
		var ruta := ProjectSettings.globalize_path(CARPETA.path_join("%s.png" % id))
		if imagen != null and imagen.save_png(ruta) == OK:
			print("[capturas] %s → %s" % [m["nombre"], ruta])
		else:
			push_error("[capturas] No se ha podido guardar %s." % ruta)
	recorrido.desmontar()
	print("[capturas] Hecho.")
	get_tree().quit()


func root_calidad_sin_monitor() -> void:
	var calidad := get_tree().root.get_node_or_null(^"Calidad")
	if calidad != null and calidad.has_method(&"mostrar_monitor"):
		calidad.call(&"mostrar_monitor", false)
