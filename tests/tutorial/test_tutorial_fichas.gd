extends GutTest
## La ficha del tutorial de data/ (data/tutorial/por_defecto.tres) y la
## validación de los tipos de tutorial/tipos/.

const F := preload("res://tests/tutorial/fabrica_tutorial.gd")
const RUTA := "res://data/tutorial/por_defecto.tres"


func test_la_ficha_por_defecto_carga_y_es_correcta() -> void:
	var ficha := load(RUTA) as FichaTutorial
	assert_not_null(ficha)
	assert_eq(ficha.id, "por_defecto", "el id coincide con el nombre del fichero")
	assert_eq(ficha.validar(), PackedStringArray())
	var tipos := []
	for paso: PasoTutorial in ficha.pasos:
		tipos.append(paso.tipo())
	assert_eq(tipos, [&"distancia", &"pasada", &"solape", &"pieza", &"bordes"], "los cinco pasos, en orden")
	assert_true(ficha.exigir_orden)
	assert_true(ficha.ruta_progreso.begins_with("user://"))


func test_las_piezas_productos_y_criterios_de_los_pasos_existen() -> void:
	var ficha := load(RUTA) as FichaTutorial
	for paso: PasoTutorial in ficha.pasos:
		var pieza := Fichas.pieza(paso.pieza_id)
		assert_not_null(pieza, "pieza del paso '%s'" % paso.id)
		if pieza == null:
			continue
		assert_not_null(Fichas.criterios(pieza.criterios_evaluacion_id), "criterios de '%s'" % paso.id)
		var producto_id := paso.producto_id if not paso.producto_id.is_empty() else pieza.producto_id
		assert_true(pieza.admite_producto(producto_id), "producto del paso '%s'" % paso.id)
		assert_false(PantallasTutorial.texto_objetivo(paso).is_empty(), "texto de objetivo del paso '%s'" % paso.id)


func test_los_umbrales_estan_marcados_pendientes_de_validar() -> void:
	var texto := FileAccess.get_file_as_string(RUTA)
	for campo in ["segundos_seguidos", "pasadas_buenas_seguidas", "variacion_velocidad_maxima_pct",
			"desviacion_lateral_maxima_m", "pares_buenos_seguidos", "nota_minima", "porcentaje_en_tolerancia_minimo"]:
		var linea := texto.find("\n%s = " % campo)
		assert_gt(linea, 0, "está el campo %s" % campo)
		assert_string_contains(_comentario_encima(texto, linea), "PENDIENTE VALIDAR (Fede)",
			"el campo %s lleva la marca encima" % campo)


## Las líneas de comentario (";") seguidas justo encima de la posición dada.
func _comentario_encima(texto: String, posicion: int) -> String:
	var comentario := ""
	var fin := posicion
	while fin > 0:
		var inicio := texto.rfind("\n", fin - 1)
		var linea := texto.substr(inicio + 1, fin - inicio - 1)
		if not linea.begins_with(";"):
			break
		comentario = linea + "\n" + comentario
		fin = inicio
	return comentario


func test_las_guias_de_cada_paso() -> void:
	var ficha := load(RUTA) as FichaTutorial
	var distancia := ficha.pasos[0]
	assert_true(distancia.guia_distancia)
	assert_eq(distancia.linea_guia, PasoTutorial.LINEA_NINGUNA, "el paso 1 es solo apuntar")
	assert_eq(ficha.pasos[1].linea_guia, PasoTutorial.LINEA_CENTRO)
	assert_true(ficha.pasos[1].guia_ritmo)
	assert_eq(ficha.pasos[2].linea_guia, PasoTutorial.LINEA_SIGUIENTE)
	assert_eq(ficha.pasos[3].linea_guia, PasoTutorial.LINEA_SIGUIENTE)


func test_la_validacion_encuentra_los_errores() -> void:
	var ficha := F.ficha("user://tests/tutorial_validacion.json")
	assert_eq(ficha.validar(), PackedStringArray(), "la ficha de prueba es correcta")

	var vacia := F.ficha("")
	vacia.pasos = [] as Array[PasoTutorial]
	var errores := "\n".join(vacia.validar())
	assert_string_contains(errores, "no tiene pasos")
	assert_string_contains(errores, "ruta_progreso")

	var repetida := F.ficha("user://x.json")
	repetida.pasos[1].id = repetida.pasos[0].id
	assert_string_contains("\n".join(repetida.validar()), "repetido")

	var mal := F.ficha("user://x.json")
	(mal.pasos[0] as PasoTutorialDistancia).segundos_seguidos = 0.0
	(mal.pasos[1] as PasoTutorialPasada).fraccion_minima_ancho_pieza = 1.5
	(mal.pasos[2] as PasoTutorialSolape).pares_buenos_seguidos = 0
	(mal.pasos[3] as PasoTutorialPieza).porcentaje_sin_cubrir_maximo = 120.0
	mal.pasos[0].guia_ritmo = true
	mal.fraccion_abanico_primera_pasada = 2.0
	errores = "\n".join(mal.validar())
	for texto in ["segundos_seguidos", "fraccion_minima_ancho_pieza", "pares_buenos_seguidos",
			"porcentaje_sin_cubrir_maximo", "ritmo necesita una línea", "fraccion_abanico_primera_pasada"]:
		assert_string_contains(errores, texto)

	var generico := PasoTutorial.new()
	generico.id = "x"
	generico.titulo = "X"
	generico.pieza_id = "panel_plano"
	assert_string_contains("\n".join(generico.validar()), "tipo de paso concreto")
	assert_eq(ficha.indice_de("solape"), 2)
	assert_eq(ficha.indice_de("no_existe"), -1)
