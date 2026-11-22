extends GutTest
## EleccionPractica (core/eleccion/): lo que se elige en el asistente de la práctica, coherente tras cada cambio,
## lo que se recuerda de cada alumno y lo que se entrega a GestorSesion y a la pistola al empezar.

const RUTA_HISTORIAL := "user://tests/historial_eleccion.json"
const RUTA_JUGADORES := "user://tests/jugadores_eleccion.json"

var _e: EleccionPractica


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.ruta_jugadores = RUTA_JUGADORES
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_JUGADORES)
	GestorSesion.inicializar(config)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_JUGADORES)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_e = EleccionPractica.para_practica(FichaAsistente.cargar("practica"), GestorSesion)


func _color(nombre: String) -> int:
	return _e.paleta.nombres.find(nombre)


func test_de_partida_dificultad_y_equipo_ya_elegidos() -> void:
	assert_eq(_e.dificultad, GestorSesion.configuracion.dificultad_por_defecto)
	assert_eq(_e.modo, &"aprendizaje")
	assert_eq(_e.pistola_id, GestorSesion.configuracion.pistola_id)
	assert_almost_eq(_e.boquilla_mm, Fichas.pistola(_e.pistola_id).diametro_boquilla_mm, 0.001, "la boquilla de serie")
	assert_true(_e.dificultad_lista() and _e.equipo_listo(), "con valor por defecto razonable")
	assert_false(_e.pieza_lista() or _e.pintura_lista() or _e.productos_listos(), "pieza, pintura y productos, sin elegir")


func test_productos_por_capas_para_1_2_3_y_4_capas() -> void:
	for caso: Array in [["panel_plano", "capa_unica", 1], ["aleron", "bicapa", 2], ["aleron", "tricapa", 3], ["panel_plano", "aeronautico", 4]]:
		_e.elegir_pieza(caso[0])
		_e.elegir_sistema(caso[1])
		assert_eq(_e.numero_capas(), caso[2], caso[1])
		assert_eq(_e.productos.size(), caso[2], "%s: un producto por capa" % caso[1])
		for k in _e.numero_capas():
			assert_false(_e.productos_de_capa(k).is_empty(), "%s, capa %d: hay productos que valen" % [caso[1], k + 1])
		for k in _e.numero_capas():
			if _e.lleva_color(k):
				for c in _e.colores_de_capa(k):
					if _e.elegir_color(k, c):
						break
		for k in _e.numero_capas():
			if _e.producto_de(k).is_empty():
				for p in _e.productos_de_capa(k):
					if _e.elegir_producto(k, p.id):
						break
		assert_true(_e.productos_listos(), "%s: todas las capas con producto" % caso[1])


func test_una_capa_con_un_solo_producto_ya_sale_elegida() -> void:
	_e.elegir_pieza("aleron")
	_e.elegir_sistema("bicapa")
	assert_eq(_e.producto_de(1), "barniz_2k", "el barniz es el único de su capa")
	_e.elegir_sistema("capa_unica")
	assert_eq(_e.producto_de(0), "", "con varios, no se elige solo")


func test_cambiar_la_pieza_quita_lo_que_ya_no_vale() -> void:
	_e.elegir_pieza("panel_plano")
	_e.elegir_sistema("aeronautico")
	assert_eq(_e.sistema_id, "aeronautico")
	_e.elegir_pieza("aleron")
	assert_eq(_e.sistema_id, "", "el alerón no admite el sistema aeronáutico")
	assert_true(_e.colores.is_empty() and _e.productos.is_empty())


func test_el_color_decide_que_productos_valen() -> void:
	_e.elegir_pieza("panel_plano")
	_e.elegir_sistema("capa_unica")
	# Rojo: solo de acabado (el esmalte o el aparejo; la imprimación y el anclaje, no).
	assert_true(_e.elegir_color(0, _color("Rojo")))
	var estado := _e.estado_producto(0, Fichas.producto("imprimacion_epoxi"))
	assert_false(bool(estado["elegible"]))
	assert_eq(estado["motivo"], OpcionesPintura.MOTIVO_NO_ADMITE_COLOR)
	assert_false(_e.elegir_producto(0, "imprimacion_epoxi"))
	assert_true(_e.elegir_producto(0, "acabado_poliuretano"))
	# Otro color que no admite el producto elegido: el producto se quita.
	assert_true(_e.elegir_color(0, _color("Verde epoxi")))
	assert_eq(_e.producto_de(0), "", "el esmalte no admite el verde epoxi")


func test_un_color_sin_contraste_no_se_puede_elegir() -> void:
	_e.elegir_pieza("aleron")
	_e.elegir_sistema("bicapa")
	assert_false(_e.elegir_color(0, _color("Blanco")), "blanco sobre aluminio")
	assert_eq(_e.color_de(0), -1)
	assert_true(_e.colores_de_capa(0).has(_color("Blanco")), "pero sigue en la lista (apagado)")


func test_cambiar_un_color_de_abajo_quita_el_de_encima_si_se_queda_sin_contraste() -> void:
	_e.elegir_pieza("panel_plano")
	_e.elegir_sistema("aeronautico")
	assert_true(_e.elegir_color(0, _color("Amarillo cromato")))
	assert_true(_e.elegir_color(1, _color("Gris imprimación")))
	# Busca un color a para la capa 3 (aparejo), uno b para la 4 (esmalte) que contraste con a y otro a2 para la 3
	# con el que b ya no contraste: al cambiar a por a2, b se quita.
	var probado := false
	for a in _e.colores_de_capa(2):
		for a2 in _e.colores_de_capa(2):
			for b in _e.colores_de_capa(3):
				if probado or a == a2 or not _e.elegir_color(2, a) or not _e.elegir_color(3, b):
					continue
				if not _e.elegir_color(2, a2):
					continue
				if not ContrasteColores.hay_contraste(_e.paleta.colores[b], _e.paleta.colores[a2], _e.contraste):
					assert_eq(_e.color_de(3), -1, "%s sobre %s: el de encima se quita" % [_e.paleta.nombres[b], _e.paleta.nombres[a2]])
					probado = true
	assert_true(probado, "hay un caso que probar con los colores de data/colores/")


func test_recordar_y_volver_a_preseleccionar() -> void:
	_e.preparar_para("Lucía Pérez", {})
	_e.elegir_dificultad("dificil")
	_e.elegir_modo(&"examen")
	_e.elegir_pieza("aleron")
	_e.elegir_sistema("bicapa")
	assert_true(_e.elegir_color(0, _color("Azul marino")))
	assert_true(_e.elegir_producto(0, "base_bicapa"))
	_e.elegir_boquilla(1.5)
	_e.elegir_presion(2.4)
	var guardado := _e.a_diccionario()
	var otra := EleccionPractica.para_practica(FichaAsistente.cargar("practica"), GestorSesion)
	otra.preparar_para("Lucía Pérez", guardado)
	assert_eq(otra.dificultad, "dificil")
	assert_eq(otra.modo, &"examen")
	assert_eq(otra.pieza_id, "aleron")
	assert_eq(otra.sistema_id, "bicapa")
	assert_eq(otra.color_de(0), _color("Azul marino"))
	assert_eq(otra.productos, PackedStringArray(["base_bicapa", "barniz_2k"]))
	assert_almost_eq(otra.boquilla_mm, 1.5, 0.001)
	assert_almost_eq(otra.presion_bar, 2.4, 0.001)
	# Otro alumno sin nada recordado: lo de partida.
	otra.preparar_para("Marc Soler", {})
	assert_eq(otra.pieza_id, "")
	assert_eq(otra.dificultad, GestorSesion.configuracion.dificultad_por_defecto)


func test_lo_recordado_que_ya_no_vale_se_queda_sin_elegir() -> void:
	_e.preparar_para("Ana", {"pieza_id": "no_existe", "sistema_id": "bicapa", "colores": ["Blanco"], "dificultad": "imposible"})
	assert_eq(_e.pieza_id, "")
	assert_eq(_e.sistema_id, "")
	assert_eq(_e.dificultad, GestorSesion.configuracion.dificultad_por_defecto)


## El resumen entrega al flujo de juego exactamente lo elegido.
func test_aplicar_entrega_exactamente_lo_elegido_con_un_sistema() -> void:
	_e.preparar_para("Joan Ribes", {})
	_e.elegir_dificultad("medio")
	_e.elegir_modo(&"examen")
	_e.elegir_pieza("aleron")
	_e.elegir_sistema("tricapa")
	assert_true(_e.elegir_color(0, _color("Rojo")))
	for k in 3:
		if _e.producto_de(k).is_empty():
			assert_true(_e.elegir_producto(k, _e.productos_de_capa(k)[0].id))
	_e.elegir_pistola("hvlp_gravedad_economica_1_3")
	_e.elegir_boquilla(1.4)
	_e.elegir_presion(2.2)
	assert_true(_e.aplicar(GestorSesion))
	assert_eq(GestorSesion.alumno, "Joan Ribes")
	assert_eq(GestorSesion.dificultad, "medio")
	assert_eq(GestorSesion.modo, GestorSesion.MODO_EXAMEN)
	assert_eq(GestorSesion.pieza.id, "aleron")
	assert_eq(GestorSesion.sistema.id, "tricapa")
	var productos := PackedStringArray()
	for c in GestorSesion.sistema.capas:
		productos.append(c.producto_id)
	assert_eq(productos, _e.productos)
	assert_eq(GestorSesion.colores_capas, _e.colores)
	assert_eq(GestorSesion.pistola.id, "hvlp_gravedad_economica_1_3")
	assert_eq(GestorSesion.pistola_id(), "hvlp_gravedad_economica_1_3")
	# Y en la pistola de la escena (gun/): la ficha, la boquilla y la presión.
	var pistola := (load("res://gun/pistola.tscn") as PackedScene).instantiate() as Pistola
	add_child_autofree(pistola)
	_e.aplicar_a_pistola(pistola)
	assert_eq(pistola.ficha_pistola.id, "hvlp_gravedad_economica_1_3")
	assert_almost_eq(pistola.obtener_boquilla_mm(), 1.4, 0.001)
	assert_almost_eq(pistola.obtener_presion_bar(), 2.2, 0.001)
	# La base se pinta con el color elegido.
	assert_true(GestorSesion.iniciar_sesion())
	assert_true(GestorSesion.empezar_capa(0))
	assert_eq(GestorSesion.producto_de_sesion().color, _e.paleta.colores[_color("Rojo")])
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)


func test_aplicar_con_una_capa_es_un_producto_suelto() -> void:
	_e.preparar_para("Sara Monfort", {})
	_e.elegir_pieza("panel_plano")
	_e.elegir_sistema("capa_unica")
	assert_true(_e.elegir_color(0, _color("Amarillo cromato")))
	assert_true(_e.elegir_producto(0, "imprimacion_epoxi"))
	assert_true(_e.aplicar(GestorSesion))
	assert_null(GestorSesion.sistema, "una sola capa: sin sistema")
	assert_eq(GestorSesion.producto.id, "imprimacion_epoxi")
	assert_eq(GestorSesion.color_indice, _color("Amarillo cromato"))


func test_aplicar_no_hace_nada_si_falta_algo() -> void:
	_e.preparar_para("Pau", {})
	_e.elegir_pieza("aleron")
	assert_false(_e.aplicar(GestorSesion), "sin pintura no se empieza")
	assert_eq(GestorSesion.alumno, "", "ni se pone el nombre")


func test_otro_producto_en_una_capa_pide_el_espesor_de_su_ficha() -> void:
	var sistema := Fichas.sistema("capa_unica")
	var con_epoxi := sistema.con_productos(PackedStringArray(["imprimacion_epoxi"]))
	assert_ne(con_epoxi, sistema)
	var epoxi := Fichas.producto("imprimacion_epoxi")
	assert_eq(con_epoxi.capa(0).producto_id, "imprimacion_epoxi")
	assert_eq(con_epoxi.capa(0).espesor_seco_objetivo_um, epoxi.espesor_seco_objetivo_um)
	assert_eq(con_epoxi.validar(), PackedStringArray())
	assert_eq(sistema.con_productos(PackedStringArray([""])), sistema, "sin cambios, el mismo")
	assert_null(sistema.con_productos(PackedStringArray(["barniz_2k"])), "un producto que no es de la capa no vale")
