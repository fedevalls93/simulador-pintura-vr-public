extends SceneTree
## Genera las imágenes PNG que salen del logotipo (portada/logotipo/logotipo.svg):
##   portada/logotipo/icono.png     icono del programa (ventana, Windows, lanzador de las Pico)
##   portada/logotipo/arranque.png  imagen de la pantalla de arranque (antes de la portada)
## Solo hace falta volver a ejecutarlo si se cambia el logotipo:
##   tools/bin/godot --headless --path . -s res://tools/generar_imagenes_portada.gd

const SVG := "res://portada/logotipo/logotipo.svg"
const SALIDAS := {
	"res://portada/logotipo/icono.png": 256,
	"res://portada/logotipo/arranque.png": 320,
}


func _initialize() -> void:
	var texto := FileAccess.get_file_as_string(SVG)
	if texto.is_empty():
		push_error("No se puede leer %s" % SVG)
		quit(1)
		return
	for ruta: String in SALIDAS:
		var lado: int = SALIDAS[ruta]
		var imagen := Image.new()
		var error := imagen.load_svg_from_string(texto, lado / 512.0)
		if error != OK:
			push_error("No se puede dibujar el logotipo (error %d)." % error)
			quit(1)
			return
		imagen.save_png(ProjectSettings.globalize_path(ruta))
		print("Guardado %s (%d × %d px)" % [ruta, imagen.get_width(), imagen.get_height()])
	quit(0)
