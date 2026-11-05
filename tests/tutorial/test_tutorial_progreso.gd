extends GutTest
## Progreso del tutorial por alumno, guardado en JSON (ProgresoTutorial).

const RUTA := "user://tests/tutorial_progreso.json"


func before_each() -> void:
	DirAccess.remove_absolute(RUTA)


func after_all() -> void:
	DirAccess.remove_absolute(RUTA)


func test_guarda_y_recupera_el_progreso() -> void:
	var progreso := ProgresoTutorial.new(RUTA)
	assert_false(progreso.superado("María López", "distancia"))
	assert_eq(progreso.intentos("María López", "distancia"), 0)
	progreso.registrar_intento("María López", "distancia", false, {"mejor_s": 1.2})
	progreso.registrar_intento("María López", "distancia", true, {"mejor_s": 3.0})
	assert_true(FileAccess.file_exists(RUTA))

	var leido := ProgresoTutorial.new(RUTA)
	assert_true(leido.superado("maría lópez ", "distancia"), "sin distinguir mayúsculas ni espacios")
	assert_eq(leido.intentos("María López", "distancia"), 2)
	assert_eq(float(leido.ultimo_intento("María López", "distancia")["mejor_s"]), 3.0)
	assert_false(leido.superado("María López", "pasada_recta"))
	assert_false(leido.superado("Otro Alumno", "distancia"))
	var datos: Dictionary = leido.datos["maría lópez"]
	assert_eq(datos["nombre"], "María López")
	assert_true(str(datos["pasos"]["distancia"].get("fecha_superado", "")).length() >= 19)


func test_un_paso_superado_sigue_superado() -> void:
	var progreso := ProgresoTutorial.new(RUTA)
	progreso.registrar_intento("Pau", "solape", true, {})
	progreso.registrar_intento("Pau", "solape", false, {})
	assert_true(progreso.superado("Pau", "solape"), "un intento malo después no lo quita")
	assert_false(bool(progreso.ultimo_intento("Pau", "solape")["superado"]), "pero el último intento sí queda como no superado")
	progreso.reiniciar_alumno("Pau")
	assert_false(ProgresoTutorial.new(RUTA).superado("Pau", "solape"))


func test_fichero_estropeado() -> void:
	var fichero := FileAccess.open(RUTA, FileAccess.WRITE)
	fichero.store_string("esto no es JSON")
	fichero.close()
	var progreso := ProgresoTutorial.new(RUTA)
	assert_push_warning("no es válido")
	assert_eq(progreso.datos, {})
	progreso.registrar_intento("Ona", "distancia", true, {})
	assert_true(ProgresoTutorial.new(RUTA).superado("Ona", "distancia"), "se empieza uno nuevo")


func test_sin_ruta_no_guarda_nada() -> void:
	var progreso := ProgresoTutorial.new("")
	progreso.registrar_intento("Ona", "distancia", true, {})
	assert_true(progreso.superado("Ona", "distancia"), "en memoria sí")
	assert_false(FileAccess.file_exists(RUTA))
