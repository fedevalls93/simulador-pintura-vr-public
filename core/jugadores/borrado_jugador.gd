class_name BorradoJugador
extends RefCounted
## Borra del disco TODOS los datos guardados con un nombre (la opción «Todos sus datos» del paso «Nombre»):
##   - su carpeta de informes (<carpeta_informes>/<nombre>/: los JSON, CSV y PNG de cada intento y de cada
##     sistema, su historial.csv y las repeticiones .repeticion, que se guardan junto a cada informe), en cada
##     carpeta de informes que usan los criterios de las piezas y de los sistemas (data/evaluacion*/);
##   - los informes y repeticiones que apunte el historial de intentos aunque estén en otra carpeta;
##   - su progreso del tutorial (FichaTutorial.ruta_progreso).
## Lo que hay en memoria (los intentos del historial, el intento a medias que se podía recuperar y la lista de
## nombres) lo quita GestorSesion.borrar_jugador(), que es quien llama aquí.

const RUTA_TUTORIAL := "res://data/tutorial/por_defecto.tres"


## Borra los ficheros. Devuelve cuántos ficheros se han borrado.
static func borrar_ficheros(nombre: String, carpetas_informes: PackedStringArray, rutas_informes: PackedStringArray,
		ruta_progreso_tutorial: String) -> int:
	var borrados := 0
	for ruta in rutas_informes:
		if ruta.is_empty():
			continue
		for fichero in [ruta, ruta.get_basename() + ".csv", ruta.get_basename() + ".png", GrabacionRepeticion.ruta_junto_a_informe(ruta)]:
			if FileAccess.file_exists(fichero) and DirAccess.remove_absolute(fichero) == OK:
				borrados += 1
	var vistas := PackedStringArray()
	for carpeta_raiz in carpetas_informes:
		if carpeta_raiz.is_empty():
			continue
		var carpeta := ExportadorInforme.carpeta_alumno(carpeta_raiz, nombre)
		if vistas.has(carpeta):
			continue
		vistas.append(carpeta)
		borrados += _borrar_carpeta(carpeta)
	if not ruta_progreso_tutorial.is_empty() and FileAccess.file_exists(ruta_progreso_tutorial):
		var progreso := ProgresoTutorial.new(ruta_progreso_tutorial)
		if progreso.datos.has(ProgresoTutorial.clave(nombre)):
			progreso.reiniciar_alumno(nombre)
	return borrados


## Las carpetas de informes de los criterios de todas las piezas y de los sistemas (sin repetir).
static func carpetas_informes() -> PackedStringArray:
	var salida := PackedStringArray()
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var pieza := Fichas.pieza(id)
		if pieza == null or not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_EVALUACION, pieza.criterios_evaluacion_id)):
			continue
		var criterios := Fichas.criterios(pieza.criterios_evaluacion_id)
		if criterios != null and not salida.has(criterios.carpeta_informes):
			salida.append(criterios.carpeta_informes)
	for id in Fichas.listar(Fichas.CARPETA_EVALUACION_SISTEMAS):
		var cs := Fichas.criterios_sistema(id)
		if cs != null and not salida.has(cs.carpeta_informes):
			salida.append(cs.carpeta_informes)
	return salida


## Dónde guarda el tutorial el progreso de cada alumno ("" si no hay tutorial).
static func ruta_progreso_tutorial() -> String:
	if not ResourceLoader.exists(RUTA_TUTORIAL):
		return ""
	var ficha: Resource = load(RUTA_TUTORIAL)
	return str(ficha.get(&"ruta_progreso")) if ficha != null and ficha.get(&"ruta_progreso") != null else ""


## Borra una carpeta con todo lo que tenga dentro. Devuelve cuántos ficheros había.
static func _borrar_carpeta(carpeta: String) -> int:
	var dir := DirAccess.open(carpeta)
	if dir == null:
		return 0
	var borrados := 0
	for sub in dir.get_directories():
		borrados += _borrar_carpeta(carpeta.path_join(sub))
	for fichero in dir.get_files():
		if DirAccess.remove_absolute(carpeta.path_join(fichero)) == OK:
			borrados += 1
	DirAccess.remove_absolute(carpeta)
	return borrados
