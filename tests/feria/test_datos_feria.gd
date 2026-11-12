extends GutTest
## data/feria/por_defecto.tres: la ficha del modo feria es coherente y apunta a fichas que existen.
## Todo lo configurable (duraciones, pieza, producto, consejos, umbral de celebración y combinación
## de salida) está en la ficha y lleva la marca PENDIENTE VALIDAR (Fede).

const RUTA := "res://data/feria/por_defecto.tres"


func test_la_ficha_es_valida() -> void:
	var config := ConfiguracionFeria.por_defecto()
	assert_not_null(config)
	assert_eq(config.validar(), PackedStringArray())
	assert_eq(config.id, "por_defecto")


func test_trae_las_duraciones_pedidas() -> void:
	var config := ConfiguracionFeria.por_defecto()
	assert_almost_eq(config.segundos_tutorial, 45.0, 10.0, "tutorial de unos 45 s")
	assert_almost_eq(config.segundos_reto, 90.0, 20.0, "reto de unos 90 s")
	assert_gt(config.segundos_gafas_quitadas, 0.0)
	assert_lt(config.segundos_gafas_quitadas, 15.0, "«unos segundos»")


func test_el_reto_usa_una_pieza_sencilla_con_el_esmalte_monocapa_en_facil() -> void:
	var config := ConfiguracionFeria.por_defecto()
	var pieza := Fichas.pieza(config.pieza_id)
	assert_not_null(pieza, "la pieza existe")
	assert_true(pieza.admite_producto(config.producto_id), "la pieza admite el producto")
	assert_not_null(Fichas.producto(config.producto_id))
	assert_eq(config.producto_id, "acabado_poliuretano", "esmalte monocapa")
	assert_true(ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_DIFICULTAD, config.dificultad_id)))
	assert_eq(config.dificultad_id, "facil")


func test_hay_texto_para_todas_las_claves_de_los_consejos() -> void:
	var config := ConfiguracionFeria.por_defecto()
	var claves := ["distancia_cerca", "distancia_lejos", "distancia_variable", "velocidad_rapida", "velocidad_lenta",
			"angulo", "solape_escaso", "solape_excesivo", "sin_cubrir", "exceso", "gatillo_arranque", "gatillo_parada",
			"capa_fina", "capa_gruesa", "defecto"]
	for clave in claves:
		assert_false(ConsejosFeria.texto_de(clave, config).is_empty(), "consejo para «%s»" % clave)
	assert_eq(ConsejosFeria.texto_de("bien", config), "")
	assert_eq(ConsejosFeria.texto_de("zona", config), "")


func test_la_combinacion_de_salida_necesita_varios_botones_y_unos_segundos() -> void:
	var config := ConfiguracionFeria.por_defecto()
	assert_gte(config.combinacion_salida_vr.size(), 3)
	assert_gte(config.segundos_salida, 3.0)


func test_los_botones_de_salida_existen_en_el_mapa_de_controles() -> void:
	var entradas := PackedStringArray()
	for a: AsignacionControl in ConfiguracionControles.por_defecto().asignaciones:
		entradas.append(String(a.entrada_xr))
	for elemento in ConfiguracionFeria.por_defecto().combinacion_salida_vr:
		assert_true(entradas.has(elemento.split(":")[1]), "«%s» es un botón de data/controles/" % elemento)


func test_todo_valor_lleva_la_marca_pendiente_validar() -> void:
	var texto := FileAccess.get_file_as_string(RUTA)
	assert_true(texto.contains("PENDIENTE VALIDAR (Fede)"))
	for bloque in ["Duraciones", "Reto", "Resultado", "Salida del modo feria"]:
		assert_true(texto.contains(bloque), "el bloque «%s» está explicado" % bloque)


func test_un_dato_roto_se_detecta() -> void:
	var config := ConfiguracionFeria.por_defecto().duplicate() as ConfiguracionFeria
	config.combinacion_salida_vr = PackedStringArray(["izquierda:grip_click"])
	assert_false(config.validar().is_empty(), "una sola tecla se haría sin querer")
	config = ConfiguracionFeria.por_defecto().duplicate() as ConfiguracionFeria
	config.segundos_salida = 0.5
	assert_false(config.validar().is_empty())
	config = ConfiguracionFeria.por_defecto().duplicate() as ConfiguracionFeria
	config.pasos_tutorial = []
	assert_false(config.validar().is_empty())
