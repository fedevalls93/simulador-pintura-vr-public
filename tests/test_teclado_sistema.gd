extends GutTest
## Ningún campo de texto abre el teclado del sistema. En las Pico, el teclado de
## Android tapa la escena y deja el simulador bloqueado (primera prueba con gafas):
## en VR se escribe siempre con el teclado propio (TecladoVirtual).

const RUTA_HISTORIAL := "user://tests/historial_teclado_sistema.json"
## Carpetas con código o escenas de la aplicación (no los addons ni los tests).
const CARPETAS := ["res://audio", "res://booth", "res://core", "res://evaluation", "res://gun",
	"res://paint", "res://pieces", "res://replay", "res://tutorial", "res://ui", "res://xr"]


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)


func after_all() -> void:
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func _ficheros(carpeta: String, extensiones: Array) -> PackedStringArray:
	var resultado := PackedStringArray()
	var dir := DirAccess.open(carpeta)
	if dir == null:
		return resultado
	for sub: String in dir.get_directories():
		resultado.append_array(_ficheros(carpeta.path_join(sub), extensiones))
	for fichero: String in dir.get_files():
		if fichero.get_extension() in extensiones:
			resultado.append(carpeta.path_join(fichero))
	return resultado


func test_el_campo_de_texto_comun_no_abre_el_teclado_del_sistema() -> void:
	var campo := ComponentesUI.campo_texto("Nombre")
	assert_false(campo.virtual_keyboard_enabled)
	assert_eq(campo.placeholder_text, "Nombre")
	campo.free()


func test_los_campos_se_crean_siempre_con_campo_texto() -> void:
	var malos := PackedStringArray()
	for carpeta: String in CARPETAS:
		for ruta: String in _ficheros(carpeta, ["gd"]):
			if ruta == "res://ui/comun/componentes.gd":
				continue
			var codigo := FileAccess.get_file_as_string(ruta)
			if codigo.contains("LineEdit.new(") or codigo.contains("TextEdit.new("):
				malos.append(ruta)
		for ruta: String in _ficheros(carpeta, ["tscn"]):
			var escena := FileAccess.get_file_as_string(ruta)
			if (escena.contains("type=\"LineEdit\"") or escena.contains("type=\"TextEdit\"")) \
					and not escena.contains("virtual_keyboard_enabled = false"):
				malos.append(ruta)
	assert_eq(malos, PackedStringArray(),
		"crear los campos con ComponentesUI.campo_texto() (o virtual_keyboard_enabled = false en el .tscn)")


func test_el_nombre_del_alumno_no_abre_el_teclado_del_sistema() -> void:
	GestorSesion.restablecer()
	var menu := MenuSesion.new()
	menu.size = Vector2(1280, 800)
	add_child_autofree(menu)
	var asistente := menu.pantalla_actual as AsistentePasos
	assert_not_null(asistente)
	asistente.paso_actual.call(&"mostrar", &"teclado")
	var campo := asistente.paso_actual.get(&"campo") as LineEdit
	assert_not_null(campo, "el nombre nuevo se escribe en un campo")
	assert_false(campo.virtual_keyboard_enabled)
	menu.preparar_tutorial()
	var alumno := menu.pantalla_actual as PantallaAlumno
	if alumno != null:
		assert_false(alumno.campo.virtual_keyboard_enabled, "tampoco el del tutorial")
	for nodo: Node in menu.find_children("*", "LineEdit", true, false):
		assert_false((nodo as LineEdit).virtual_keyboard_enabled, str(menu.get_path_to(nodo)))


func test_el_panel_3d_quita_el_teclado_a_los_campos_que_aparezcan() -> void:
	var panel := PanelMenu3D.new()
	add_child_autofree(panel)
	var contenido := VBoxContainer.new()
	var campo_inicial := LineEdit.new()
	contenido.add_child(campo_inicial)
	panel.establecer_contenido(contenido)
	assert_false(campo_inicial.virtual_keyboard_enabled, "campo que ya estaba al poner el contenido")
	var campo_nuevo := LineEdit.new()
	var texto_nuevo := TextEdit.new()
	contenido.add_child(campo_nuevo)
	contenido.add_child(texto_nuevo)
	assert_false(campo_nuevo.virtual_keyboard_enabled, "LineEdit añadido después (cambio de pantalla)")
	assert_false(texto_nuevo.virtual_keyboard_enabled, "TextEdit añadido después")
	var fuera := LineEdit.new()
	add_child_autofree(fuera)
	assert_true(fuera.virtual_keyboard_enabled, "fuera del panel no se toca nada")
