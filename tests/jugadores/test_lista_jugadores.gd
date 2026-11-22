extends GutTest
## ListaJugadores y BorradoJugador (core/jugadores/), y GestorSesion.borrar_jugador(): la lista de nombres del
## asistente en orden alfabético, lo que se recuerda de cada uno y el borrado «solo de la lista» (sus datos se
## quedan) o «todos sus datos» (informes, repeticiones, historial y tutorial).

const CARPETA := "user://tests/jugadores"
const RUTA := CARPETA + "/jugadores.json"
const RUTA_HISTORIAL := CARPETA + "/historial.json"


func before_each() -> void:
	_borrar_carpeta(CARPETA)
	DirAccess.make_dir_recursive_absolute(CARPETA)


func after_all() -> void:
	_borrar_carpeta(CARPETA)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func test_orden_alfabetico_sin_mayusculas_ni_tildes() -> void:
	var lista := ListaJugadores.new(RUTA)
	for nombre in ["marc Soler", "Álvaro Nebot", "Zoe", "Ñuria", "Nuria", "aitana Gil"]:
		lista.anadir(nombre)
	assert_eq(lista.listar(), PackedStringArray(["aitana Gil", "Álvaro Nebot", "marc Soler", "Nuria", "Ñuria", "Zoe"]))
	assert_true(lista.contiene("ÁLVARO NEBOT".to_lower()), "sin distinguir mayúsculas")
	lista.anadir("  zoe ")
	assert_eq(lista.cantidad(), 6, "un nombre repetido no se añade dos veces")
	assert_false(lista.anadir("   "), "vacío, no")


func test_se_guarda_y_se_vuelve_a_leer() -> void:
	var lista := ListaJugadores.new(RUTA)
	lista.anadir("Lucía Pérez")
	lista.recordar("Lucía Pérez", {"pieza_id": "aleron"})
	var otra := ListaJugadores.new(RUTA)
	assert_eq(otra.listar(), PackedStringArray(["Lucía Pérez"]))
	assert_eq(otra.recuerdo("lucía pérez"), {"pieza_id": "aleron"})
	assert_eq(otra.recuerdo("Nadie"), {})


func test_la_primera_vez_empieza_con_los_nombres_del_historial() -> void:
	var lista := ListaJugadores.new(RUTA, PackedStringArray(["Joan", "Ana"]))
	assert_eq(lista.listar(), PackedStringArray(["Ana", "Joan"]))
	# La segunda vez manda el fichero (un nombre borrado de la lista no vuelve por estar en el historial).
	lista.borrar("Joan")
	var otra := ListaJugadores.new(RUTA, PackedStringArray(["Joan", "Ana"]))
	assert_eq(otra.listar(), PackedStringArray(["Ana"]))


func test_un_fichero_roto_se_aparta_y_se_empieza_de_cero() -> void:
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	f.store_string("{esto no es json")
	f.close()
	var lista := ListaJugadores.new(RUTA)
	assert_eq(lista.cantidad(), 0)
	assert_push_warning("no se puede leer")


## «Solo de la lista» conserva sus datos; «Todos sus datos» los borra; el resto de alumnos no se toca.
func test_borrar_solo_de_la_lista_o_todos_sus_datos() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.ruta_jugadores = RUTA
	GestorSesion.inicializar(config)
	GestorSesion.restablecer()
	var carpetas := BorradoJugador.carpetas_informes()
	assert_false(carpetas.is_empty(), "hay carpetas de informes en data/evaluacion*/")
	# Dos alumnos con informe, repetición, fila de historial y progreso del tutorial.
	var datos := {}
	for nombre in ["Prueba Borrar Uno", "Prueba Borrar Dos"]:
		GestorSesion.establecer_alumno(nombre)
		datos[nombre] = _fabricar_datos(nombre, carpetas[0])
	GestorSesion.esperar_guardados()
	assert_eq(GestorSesion.jugadores.listar(), PackedStringArray(["Prueba Borrar Dos", "Prueba Borrar Uno"]))

	# Solo de la lista: sale de la lista y sus datos se quedan.
	assert_true(GestorSesion.borrar_jugador("Prueba Borrar Uno", false))
	assert_false(GestorSesion.jugadores.contiene("Prueba Borrar Uno"))
	assert_eq(GestorSesion.intentos_de("Prueba Borrar Uno").size(), 1, "su historial se queda")
	for ruta: String in datos["Prueba Borrar Uno"]:
		assert_true(FileAccess.file_exists(ruta), "se queda %s" % ruta)
	assert_true(_progreso().datos.has("prueba borrar uno"), "su progreso del tutorial se queda")

	# Todos sus datos: informes, repeticiones, historial y tutorial.
	GestorSesion.jugadores.anadir("Prueba Borrar Uno")
	assert_true(GestorSesion.borrar_jugador("Prueba Borrar Uno", true))
	GestorSesion.esperar_guardados()
	assert_false(GestorSesion.jugadores.contiene("Prueba Borrar Uno"))
	assert_eq(GestorSesion.intentos_de("Prueba Borrar Uno").size(), 0, "sin intentos en el historial")
	for ruta: String in datos["Prueba Borrar Uno"]:
		assert_false(FileAccess.file_exists(ruta), "borrado %s" % ruta)
	assert_false(DirAccess.dir_exists_absolute(ExportadorInforme.carpeta_alumno(carpetas[0], "Prueba Borrar Uno")), "ni su carpeta")
	assert_false(_progreso().datos.has("prueba borrar uno"), "ni su progreso del tutorial")
	var guardado: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA_HISTORIAL))
	assert_eq((guardado as Array).filter(func(i: Dictionary) -> bool: return i["alumno"] == "Prueba Borrar Uno").size(), 0,
			"ni en el fichero del historial")

	# El otro alumno, intacto.
	assert_true(GestorSesion.jugadores.contiene("Prueba Borrar Dos"))
	assert_eq(GestorSesion.intentos_de("Prueba Borrar Dos").size(), 1)
	for ruta: String in datos["Prueba Borrar Dos"]:
		assert_true(FileAccess.file_exists(ruta), "del otro se queda %s" % ruta)
	assert_true(_progreso().datos.has("prueba borrar dos"))
	# Limpieza de lo que queda en las carpetas de verdad.
	GestorSesion.borrar_jugador("Prueba Borrar Dos", true)
	GestorSesion.esperar_guardados()


## Un informe, su CSV, su PNG y su repetición en la carpeta del alumno, una fila en el historial y el tutorial.
func _fabricar_datos(nombre: String, carpeta_raiz: String) -> PackedStringArray:
	var carpeta := ExportadorInforme.carpeta_alumno(carpeta_raiz, nombre)
	DirAccess.make_dir_recursive_absolute(carpeta)
	var informe := carpeta.path_join("intento_001_panel_plano_20261122.json")
	var rutas := PackedStringArray([informe, informe.get_basename() + ".csv", informe.get_basename() + ".png",
			GrabacionRepeticion.ruta_junto_a_informe(informe), carpeta.path_join(ExportadorInforme.NOMBRE_HISTORIAL)])
	for ruta in rutas:
		var f := FileAccess.open(ruta, FileAccess.WRITE)
		f.store_string("prueba")
		f.close()
	GestorSesion.historial.append({"alumno": nombre, "id_sesion": "prueba_%s" % nombre, "informe": informe})
	GestorSesion._guardar_historial()
	_progreso().registrar_intento(nombre, "distancia", true, {})
	return rutas


func _progreso() -> ProgresoTutorial:
	return ProgresoTutorial.new(BorradoJugador.ruta_progreso_tutorial())


static func _borrar_carpeta(carpeta: String) -> void:
	var dir := DirAccess.open(carpeta)
	if dir == null:
		return
	for fichero in dir.get_files():
		DirAccess.remove_absolute(carpeta.path_join(fichero))
	DirAccess.remove_absolute(carpeta)
