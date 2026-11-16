extends GutTest
## Paso 3 del menú, «¿Qué trabajo vas a hacer?» (ui/menu/pantalla_trabajo.gd, data/trabajos/), con los
## menús reales (MenuSesion + GestorSesion): solo salen los trabajos que admite la pieza, el que pide
## la pieza va el primero de su columna, elegir un trabajo le dice a GestorSesion si es un producto
## suelto o un sistema, el modo y la dificultad (franja de abajo) se conservan con Atrás y Aceptar, y
## nada técnico va en el código (los espesores de los botones salen de data/).
## Que quepa sin desplazar con CADA pieza lo comprueba aquí; que se lea (mínimos de data/legibilidad/)
## y que quepa en su panel, tests/ui/test_sin_desplazar_menus.gd y tools/comprobar_menus.sh con las
## piezas que más fondos y más acabados ofrecen.

const Encaje := preload("res://tests/ui/encaje_menus.gd")

const RUTA_HISTORIAL := "user://tests/historial_pantalla_trabajo.json"

var _menu: MenuSesion


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_menu = MenuSesion.new()
	_menu.size = Vector2(1408, 1011)
	add_child_autofree(_menu)


func _pantalla() -> Control:
	return _menu.pantalla_actual


## Nombre → pieza → paso del trabajo, con los botones de verdad.
func _llegar(pieza_id: String) -> PantallaTrabajo:
	var alumno := _pantalla() as PantallaAlumno
	alumno.campo.text = "Eva Ruiz"
	alumno.campo.text_changed.emit("Eva Ruiz")
	alumno.boton_siguiente.pressed.emit()
	var pieza := _pantalla() as PantallaPieza
	(pieza.botones_pieza[pieza_id] as Button).pressed.emit()
	pieza.boton_siguiente.pressed.emit()
	return _pantalla() as PantallaTrabajo


## Ids de los trabajos de una columna, de arriba abajo.
func _ids_de(pantalla: PantallaTrabajo, columna: String) -> Array:
	var ids := []
	var caja := pantalla.find_child(columna, true, false)
	if caja == null:
		return ids
	for hijo in caja.get_children():
		for id: String in pantalla.botones_trabajo:
			if pantalla.botones_trabajo[id] == hijo:
				ids.append(id)
	return ids


func test_las_fichas_de_trabajo_son_validas_y_estan_en_su_orden() -> void:
	var trabajos := Fichas.trabajos()
	assert_eq(trabajos.size(), Fichas.listar(Fichas.CARPETA_TRABAJOS).size())
	var ids := []
	for ficha in trabajos:
		ids.append(ficha.id)
		assert_eq(ficha.validar(), PackedStringArray(), "%s: ficha incorrecta" % ficha.id)
	assert_eq(ids, ["anclaje", "imprimacion_epoxi", "aparejo", "acabado_monocapa", "bicapa", "tricapa", "aeronautico"],
			"fondos primero y acabados después, cada grupo en su orden")


func test_el_aparejo_es_un_fondo_aunque_su_producto_diga_acabado() -> void:
	assert_eq(Fichas.producto("aparejo_2k").tipo, "acabado", "aparejo_2k.tres no se cambia")
	assert_eq(Fichas.trabajo("aparejo").grupo, FichaTrabajo.GRUPO_FONDO, "el grupo lo da la ficha del trabajo")


func test_una_ficha_de_trabajo_incoherente_se_detecta() -> void:
	var ficha := FichaTrabajo.new()
	assert_gt(ficha.validar().size(), 0, "vacía")
	ficha.id = "x"
	ficha.nombre = "X"
	ficha.producto_id = "imprimacion_epoxi"
	ficha.sistema_id = "bicapa"
	assert_true("Tiene que apuntar a un producto o a un sistema (uno solo)." in ficha.validar(), "los dos a la vez")
	ficha.sistema_id = ""
	assert_eq(ficha.validar(), PackedStringArray(), "producto suelto correcto")
	ficha.producto_id = "no_existe"
	assert_gt(ficha.validar().size(), 0, "producto que no existe")
	ficha.producto_id = "imprimacion_epoxi"
	ficha.grupo = "otro"
	assert_gt(ficha.validar().size(), 0, "grupo desconocido")


func test_cada_pieza_ofrece_solo_sus_trabajos_con_el_suyo_primero() -> void:
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var pieza := Fichas.pieza(id)
		var lista := Fichas.trabajos_de_pieza(pieza)
		assert_gt(lista.size(), 0, "%s: sin trabajos" % id)
		assert_true(lista[0].es_el_que_pide(pieza), "%s: el que pide la pieza (%s) debe ir el primero" % [id, pieza.producto_id])
		for ficha in lista:
			assert_true(ficha.admite(pieza), "%s: ofrece %s sin admitirlo" % [id, ficha.id])
		for ficha in Fichas.trabajos():
			assert_eq(lista.has(ficha), ficha.admite(pieza), "%s: %s" % [id, ficha.id])


func test_la_pantalla_ensena_los_trabajos_de_la_pieza_en_dos_columnas() -> void:
	var paso := _llegar("panel_plano")
	assert_eq(paso.botones_trabajo.keys().size(), 5, "el panel plano admite 5 trabajos")
	# El que pide la pieza (imprimación epoxi) va el primero de Fondos, antes que Anclaje.
	assert_eq(_ids_de(paso, "ColumnaFondo"), ["imprimacion_epoxi", "anclaje", "aparejo"])
	assert_eq(_ids_de(paso, "ColumnaAcabado"), ["acabado_monocapa", "aeronautico"])
	assert_false(paso.botones_trabajo.has("bicapa"), "no admite el barniz")
	assert_false(paso.botones_trabajo.has("tricapa"))


func _comprobar_bicapa_y_tricapa(pieza_id: String) -> void:
	var paso := _llegar(pieza_id)
	assert_eq(_ids_de(paso, "ColumnaFondo"), ["imprimacion_epoxi"], pieza_id)
	assert_eq(_ids_de(paso, "ColumnaAcabado"), ["acabado_monocapa", "bicapa", "tricapa"], pieza_id)


func test_el_aleron_ofrece_bicapa_y_tricapa() -> void:
	_comprobar_bicapa_y_tricapa("aleron")


func test_el_panel_curvo_de_carenado_ofrece_bicapa_y_tricapa() -> void:
	_comprobar_bicapa_y_tricapa("panel_carenado")


func test_no_se_ofrece_el_sistema_de_dos_capas_ni_cuatricapa() -> void:
	for id in Fichas.listar(Fichas.CARPETA_TRABAJOS):
		assert_ne(Fichas.trabajo(id).sistema_id, "monocapa", "el sistema de 2 capas no sale como trabajo")
		assert_false("cuatricapa" in id)


func test_al_llegar_esta_elegido_el_trabajo_que_pide_la_pieza() -> void:
	var paso := _llegar("panel_plano")
	assert_eq(paso.trabajo_elegido().id, "imprimacion_epoxi")
	assert_true((paso.botones_trabajo["imprimacion_epoxi"] as Button).button_pressed)
	assert_eq(GestorSesion.producto.id, "imprimacion_epoxi")
	assert_null(GestorSesion.sistema)
	assert_false(paso.boton_siguiente.disabled, "se puede seguir sin tocar nada")
	assert_string_contains((paso.botones_trabajo["imprimacion_epoxi"].find_child("Detalle", true, false) as Label).text,
			"Lo que pide la pieza")


func test_elegir_un_trabajo_de_una_capa_o_un_sistema() -> void:
	var paso := _llegar("panel_plano")
	(paso.botones_trabajo["aeronautico"] as Button).pressed.emit()
	assert_eq(GestorSesion.sistema.id, "aeronautico")
	assert_eq(GestorSesion.sistema.numero_capas(), 4, "las 4 capas")
	assert_eq(GestorSesion.producto.id, "anclaje_wash_primer", "mientras no se pinta, el de la primera capa")
	(paso.botones_trabajo["aparejo"] as Button).pressed.emit()
	assert_null(GestorSesion.sistema, "un trabajo de una capa quita el sistema")
	assert_eq(GestorSesion.producto.id, "aparejo_2k")
	(paso.botones_trabajo["acabado_monocapa"] as Button).pressed.emit()
	assert_eq(GestorSesion.producto.id, "acabado_poliuretano", "monocapa = solo el esmalte, una capa")
	assert_null(GestorSesion.sistema)
	assert_eq(paso.trabajo_elegido().id, "acabado_monocapa")


func test_un_sistema_que_la_pieza_no_admite_se_cambia_por_el_que_pide_la_pieza() -> void:
	# El alumno eligió el sistema aeronáutico y luego cambia a una pieza que no lo admite.
	var paso := _llegar("panel_plano")
	(paso.botones_trabajo["aeronautico"] as Button).pressed.emit()
	paso.atras()
	var pieza := _pantalla() as PantallaPieza
	(pieza.botones_pieza["aleron"] as Button).pressed.emit()
	pieza.boton_siguiente.pressed.emit()
	var nuevo := _pantalla() as PantallaTrabajo
	assert_eq(nuevo.trabajo_elegido().id, "acabado_monocapa", "el que pide el alerón")
	assert_null(GestorSesion.sistema)
	assert_eq(GestorSesion.producto.id, "acabado_poliuretano")
	assert_false(nuevo.boton_siguiente.disabled)


func test_el_sistema_de_dos_capas_de_una_practica_anterior_tampoco_se_deja_elegido() -> void:
	var alumno := _pantalla() as PantallaAlumno
	alumno.campo.text = "Eva Ruiz"
	alumno.campo.text_changed.emit("Eva Ruiz")
	alumno.boton_siguiente.pressed.emit()
	var pieza := _pantalla() as PantallaPieza
	(pieza.botones_pieza["panel_plano"] as Button).pressed.emit()
	assert_true(GestorSesion.seleccionar_sistema("monocapa"))
	pieza.boton_siguiente.pressed.emit()
	var paso := _pantalla() as PantallaTrabajo
	assert_eq(paso.trabajo_elegido().id, "imprimacion_epoxi", "no es ningún trabajo de la lista: se elige el que pide la pieza")
	assert_null(GestorSesion.sistema)


func test_modo_y_dificultad_se_conservan_al_ir_atras_y_volver() -> void:
	var paso := _llegar("aleron")
	(paso.botones_trabajo["tricapa"] as Button).pressed.emit()
	(paso.botones_modo[GestorSesion.MODO_EXAMEN] as Button).pressed.emit()
	(paso.botones_dificultad["dificil"] as Button).pressed.emit()
	assert_eq(GestorSesion.modo, GestorSesion.MODO_EXAMEN)
	assert_eq(GestorSesion.dificultad, "dificil")
	paso.atras()
	assert_is(_pantalla(), PantallaPieza, "Atrás vuelve a la pieza")
	(_pantalla() as PantallaPieza).boton_siguiente.pressed.emit()
	var otra := _pantalla() as PantallaTrabajo
	assert_eq(otra.trabajo_elegido().id, "tricapa", "sin perder lo elegido")
	assert_true((otra.botones_modo[GestorSesion.MODO_EXAMEN] as Button).button_pressed)
	assert_true((otra.botones_dificultad["dificil"] as Button).button_pressed)
	otra.aceptar()
	assert_is(_pantalla(), PantallaEquipo, "Aceptar: a la preparación del equipo")


func test_la_franja_describe_el_modo_y_el_nivel_elegidos() -> void:
	var paso := _llegar("panel_plano")
	var franja := paso.find_child("Franja", true, false)
	var etiquetas := franja.find_children("*", "Label", true, false).filter(
			func(nodo: Node) -> bool: return (nodo as Label).text.length() > 20)
	assert_eq(etiquetas.size(), 2, "una descripción para el modo y otra para el nivel")
	(paso.botones_dificultad["facil"] as Button).pressed.emit()
	assert_string_contains((etiquetas[1] as Label).text, Fichas.dificultad("facil").descripcion)
	(paso.botones_dificultad["dificil"] as Button).pressed.emit()
	assert_string_contains((etiquetas[1] as Label).text, Fichas.dificultad("dificil").descripcion)
	(paso.botones_modo[GestorSesion.MODO_EXAMEN] as Button).pressed.emit()
	assert_string_contains((etiquetas[0] as Label).text, "sin ayudas")
	(paso.botones_modo[GestorSesion.MODO_APRENDIZAJE] as Button).pressed.emit()
	assert_string_contains((etiquetas[0] as Label).text, "con ayudas")


func test_los_espesores_de_los_botones_salen_de_data() -> void:
	var paso := _llegar("aleron")
	var epoxi := Fichas.producto("imprimacion_epoxi")
	var detalle := (paso.botones_trabajo["imprimacion_epoxi"].find_child("Detalle", true, false) as Label).text
	assert_string_contains(detalle, "%d µm seco (%d–%d µm)" % [epoxi.espesor_seco_objetivo_um,
			epoxi.espesor_seco_min_um, epoxi.espesor_seco_max_um])
	var bicapa := Fichas.sistema("bicapa")
	detalle = (paso.botones_trabajo["bicapa"].find_child("Detalle", true, false) as Label).text
	assert_string_contains(detalle, "2 capas")
	assert_string_contains(detalle, "72,5 µm", "17,5 + 55 µm: el total de las capas, con su decimal")
	assert_eq(bicapa.espesor_total_objetivo(), 72.5)


func test_una_pieza_sin_ningun_trabajo_no_deja_seguir() -> void:
	# Una pieza de prueba que solo admite el barniz: ningún trabajo la usa suelta ni en sistema completo.
	var ficha := Fichas.pieza("panel_plano").duplicate() as FichaPieza
	ficha.producto_id = "barniz_2k"
	ficha.productos_permitidos = PackedStringArray(["barniz_2k"])
	assert_eq(Fichas.trabajos_de_pieza(ficha).size(), 0)
	var alumno := _pantalla() as PantallaAlumno
	alumno.campo.text = "Eva Ruiz"
	alumno.campo.text_changed.emit("Eva Ruiz")
	alumno.boton_siguiente.pressed.emit()
	EventBus.pieza_seleccionada.emit(ficha)
	_menu.ir_a_paso(MenuSesion.PASO_TRABAJO)
	var paso := _pantalla() as PantallaTrabajo
	assert_true(paso.boton_siguiente.disabled)
	assert_null(paso.trabajo_elegido())


func test_con_cada_pieza_el_paso_cabe_sin_desplazar() -> void:
	_llegar("panel_plano")
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		EventBus.pieza_seleccionada.emit(Fichas.pieza(id))
		_menu.ir_a_paso(MenuSesion.PASO_PIEZA)
		_menu.ir_a_paso(MenuSesion.PASO_TRABAJO)
		await wait_process_frames(3)
		assert_is(_pantalla(), PantallaTrabajo)
		assert_eq(Encaje.problemas_de_desplazamiento(_pantalla(), &""), PackedStringArray(),
				"%s: el paso del trabajo se ve entero, sin desplazar" % id)
