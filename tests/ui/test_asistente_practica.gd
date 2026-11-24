extends GutTest
## Asistente de la práctica (ui/asistente/, data/asistente/practica.tres) con el menú de verdad (MenuSesion):
## orden de los pasos, Siguiente/Atrás, salir con doble confirmación, lo elegido se conserva al ir atrás y adelante
## y se recuerda entre sesiones, la lista de nombres (orden, pulsación larga y borrado), los productos por capas, la
## regla de contraste en pantalla y lo que entrega el resumen al empezar.

const Conductor := preload("res://tests/ui/conductor_asistente.gd")
const RUTA_HISTORIAL := "user://tests/historial_asistente.json"
const RUTA_JUGADORES := "user://tests/jugadores_asistente.json"

var _menu: MenuSesion
var _salidas := 0


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.ruta_jugadores = RUTA_JUGADORES
	config.practica_rapida = false
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_JUGADORES)
	GestorSesion.inicializar(config)
	EventBus.menu_principal_pedido.connect(_al_pedir_menu_principal)


func after_all() -> void:
	EventBus.menu_principal_pedido.disconnect(_al_pedir_menu_principal)
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_JUGADORES)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_salidas = 0
	_menu = _nuevo_menu()


func _al_pedir_menu_principal() -> void:
	_salidas += 1


func _nuevo_menu() -> MenuSesion:
	var menu := MenuSesion.new()
	menu.size = Vector2(1408, 1011)
	add_child_autofree(menu)
	return menu


func _asistente() -> AsistentePasos:
	return Conductor.asistente(_menu)


func _paso() -> PasoAsistente:
	return Conductor.paso(_menu)


func _siguiente() -> void:
	_asistente().boton_aceptar.pressed.emit()


func _ir(id: String) -> void:
	_asistente().ir_a(_menu.ficha_asistente.indice(id))


# --- Orden y navegación ---------------------------------------------------------------------

func test_los_pasos_van_en_el_orden_de_data() -> void:
	var ficha := FichaAsistente.cargar("practica")
	var ids := PackedStringArray()
	for p in ficha.pasos:
		ids.append(p.id)
	assert_eq(ids, PackedStringArray(["nombre", "dificultad", "pieza", "pintura", "producto", "equipo", "preparacion", "resumen"]))
	assert_true(Conductor.elegir_todo(_menu, "Orden Prueba", "aleron", "bicapa"))
	_ir("nombre")
	for k in ids.size():
		assert_eq(_asistente().id_actual(), ids[k], "paso %d" % (k + 1))
		assert_eq(_asistente().etiqueta_progreso.text, "PASO %d DE 8" % (k + 1))
		assert_eq(_asistente().etiqueta_titulo.text, ficha.paso(k).titulo)
		if k < ids.size() - 1:
			assert_eq(_asistente().boton_aceptar.text, "SIGUIENTE")
			_siguiente()
	assert_eq(_asistente().boton_aceptar.text, "EMPEZAR", "en el resumen, Empezar")


func test_en_el_primer_paso_no_hay_atras() -> void:
	assert_eq(_asistente().id_actual(), "nombre")
	assert_false(_asistente().boton_atras.visible)
	assert_false(_asistente().atras(), "ni B ni Esc hacen nada")
	assert_true(Conductor.elegir_todo(_menu, "Atrás Prueba", "aleron"))
	for id in ["dificultad", "pieza", "pintura", "producto", "equipo", "preparacion", "resumen"]:
		_ir(id)
		assert_true(_asistente().boton_atras.visible, "%s tiene Atrás" % id)


func test_siguiente_apagado_hasta_elegir() -> void:
	assert_true(_asistente().boton_aceptar.disabled, "sin nombre")
	assert_false(_asistente().pista.text.is_empty(), "y dice qué falta")
	_paso().mostrar(&"teclado")
	_paso().campo.text = "Nuevo Alumno"
	_paso().campo.text_changed.emit("Nuevo Alumno")
	assert_false(_asistente().boton_aceptar.disabled, "con un nombre escrito")
	_siguiente()
	assert_eq(_asistente().id_actual(), "dificultad")
	assert_false(_asistente().boton_aceptar.disabled, "la dificultad tiene valor por defecto")
	_siguiente()
	assert_eq(_asistente().id_actual(), "pieza")
	assert_true(_asistente().boton_aceptar.disabled, "sin pieza")
	(_paso().botones_pieza["aleron"] as Button).pressed.emit()
	assert_false(_asistente().boton_aceptar.disabled)
	assert_eq(GestorSesion.pieza.id, "aleron", "se monta en el caballete al elegirla")
	_siguiente()
	assert_eq(_asistente().id_actual(), "pintura")
	assert_true(_asistente().boton_aceptar.disabled, "sin sistema")
	(_paso().botones_sistema["bicapa"] as Button).pressed.emit()
	assert_true(_asistente().boton_aceptar.disabled, "falta el color de la base")
	var azul := _menu.eleccion.paleta.nombres.find("Azul marino")
	(_paso().botones_color[0][azul] as Button).pressed.emit()
	assert_false(_asistente().boton_aceptar.disabled)
	_siguiente()
	assert_eq(_asistente().id_actual(), "producto")
	assert_eq(_paso().zonas.size(), 2, "bicapa: dos mitades")
	assert_false(_asistente().boton_aceptar.disabled, "cada capa tiene un solo producto: ya elegidos")
	_siguiente()
	assert_eq(_asistente().id_actual(), "equipo")
	assert_false(_asistente().boton_aceptar.disabled, "el equipo de serie ya vale")
	_siguiente()
	assert_eq(_asistente().id_actual(), "preparacion")
	assert_false(_asistente().boton_aceptar.disabled, "la preparación sale elegida (la de partida o la recordada)")
	_siguiente()
	assert_eq(_asistente().id_actual(), "resumen")
	assert_false(_asistente().boton_aceptar.disabled)


func test_atras_y_adelante_conserva_lo_elegido() -> void:
	assert_true(Conductor.elegir_todo(_menu, "Lucía Pérez", "aleron", "tricapa"))
	var antes := _menu.eleccion.a_diccionario()
	for k in 7:
		_asistente().anterior()
	assert_eq(_asistente().id_actual(), "nombre")
	for k in 7:
		_siguiente()
	assert_eq(_asistente().id_actual(), "resumen")
	assert_eq(_menu.eleccion.a_diccionario(), antes, "nada se ha perdido")
	assert_eq(_menu.eleccion.nombre, "Lucía Pérez")
	_ir("pieza")
	assert_true((_paso().botones_pieza["aleron"] as Button).button_pressed, "la pieza sale marcada")


func test_salir_al_menu_principal_con_doble_confirmacion() -> void:
	assert_true(Conductor.elegir_todo(_menu, "Salir Prueba", "aleron"))
	_ir("pintura")
	# Primer paso: pregunta y avisa de que se pierde lo elegido. No sale.
	_asistente().boton_salir.pressed.emit()
	assert_true(_asistente().confirmando_salida)
	assert_eq(_salidas, 0, "el primer toque no sale")
	assert_false(_paso().visible, "la pregunta tapa el paso")
	var etiquetas := (_asistente().contenido.get_node("ConfirmarSalida") as Control).find_children("*", "Label", true, false)
	var texto := etiquetas.map(func(l: Label) -> String: return l.text)
	assert_true(" ".join(texto).contains("se pierde"), "el texto avisa de que se pierde lo elegido")
	# «Seguir aquí» (Atrás) vuelve al paso sin perder nada.
	_asistente().boton_atras.pressed.emit()
	assert_false(_asistente().confirmando_salida)
	assert_eq(_asistente().id_actual(), "pintura")
	assert_eq(_menu.eleccion.pieza_id, "aleron")
	# Segundo paso: «Sí, salir» sale y olvida lo elegido.
	_asistente().boton_salir.pressed.emit()
	_asistente().boton_aceptar.pressed.emit()
	assert_eq(_salidas, 1, "sale al menú principal")
	assert_null(_menu.eleccion, "se pierde lo elegido")


func test_desde_el_resumen_una_linea_lleva_a_su_paso_y_vuelve() -> void:
	assert_true(Conductor.elegir_todo(_menu, "Resumen Prueba", "aleron", "bicapa"))
	var resumen := _paso()
	for id in ["nombre", "dificultad", "pieza", "pintura", "producto", "equipo"]:
		assert_true(resumen.lineas.has(id), "línea de %s" % id)
	assert_string_contains((resumen.lineas["pieza"] as Button).text, "Alerón")
	assert_string_contains((resumen.lineas["pintura"] as Button).text, "Bicapa")
	(resumen.lineas["dificultad"] as Button).pressed.emit()
	assert_eq(_asistente().id_actual(), "dificultad")
	assert_eq(_asistente().boton_aceptar.text, "AL RESUMEN")
	(_paso().botones_nivel["dificil"] as Button).pressed.emit()
	_siguiente()
	assert_eq(_asistente().id_actual(), "resumen", "vuelve al resumen")
	assert_string_contains((_paso().lineas["dificultad"] as Button).text, "Difícil")
	# Si el cambio deja un paso por completar (otra pieza quita la pintura), lleva a él antes del resumen.
	(_paso().lineas["pieza"] as Button).pressed.emit()
	(_paso().botones_pieza["panel_plano"] as Button).pressed.emit()
	_siguiente()
	assert_eq(_asistente().id_actual(), "pintura", "el panel plano no admite bicapa: a elegir la pintura")


# --- Nombre ----------------------------------------------------------------------------------

func test_la_lista_de_nombres_en_orden_alfabetico_y_elegir_uno() -> void:
	for nombre in ["Marc Soler", "álvaro Nebot", "Carla Vicent"]:
		GestorSesion.jugadores.anadir(nombre)
	_menu = _nuevo_menu()
	var paso := _paso()
	assert_eq(paso.vista, &"lista")
	var orden: Array = paso.botones_nombre.keys()
	assert_eq(orden, ["álvaro Nebot", "Carla Vicent", "Marc Soler"])
	var b: Button = paso.botones_nombre["Carla Vicent"]
	b.button_down.emit()
	paso.avanzar(0.3)
	b.button_up.emit()
	b.pressed.emit()
	assert_eq(_menu.eleccion.nombre, "Carla Vicent", "una pulsación corta lo elige")
	assert_eq(paso.vista, &"lista")


func test_pulsacion_larga_abre_el_borrado_y_cancelar_no_cambia_nada() -> void:
	GestorSesion.jugadores.anadir("Iker Bou")
	GestorSesion.establecer_alumno("Iker Bou")
	GestorSesion.historial.append({"alumno": "Iker Bou", "id_sesion": "x"})
	GestorSesion.alumno = ""
	_menu = _nuevo_menu()
	var paso := _paso()
	var b: Button = paso.botones_nombre["Iker Bou"]
	b.button_down.emit()
	paso.avanzar(_menu.ficha_asistente.segundos_pulsacion_larga * 0.5)
	assert_eq(paso.vista, &"lista", "aún no")
	paso.avanzar(_menu.ficha_asistente.segundos_pulsacion_larga * 0.6)
	assert_eq(paso.vista, &"borrar", "mantenido el tiempo de data/asistente/: pregunta qué borrar")
	assert_true(_asistente().boton_aceptar.disabled, "con la pregunta abierta no se sigue")
	for boton: Button in [paso.boton_borrar_lista, paso.boton_borrar_todo, paso.boton_cancelar]:
		assert_true(boton.visible)
	assert_string_contains((paso.boton_borrar_todo.find_child("Detalle", true, false) as Label).text, "informes")
	assert_string_contains((paso.boton_borrar_todo.find_child("Detalle", true, false) as Label).text, "repeticiones")
	assert_string_contains((paso.boton_borrar_todo.find_child("Detalle", true, false) as Label).text, "historial")
	paso.boton_cancelar.pressed.emit()
	assert_eq(paso.vista, &"lista")
	assert_true(GestorSesion.jugadores.contiene("Iker Bou"), "Cancelar no borra nada")
	assert_eq(GestorSesion.intentos_de("Iker Bou").size(), 1)


func test_borrar_solo_de_la_lista_y_todos_sus_datos_desde_la_pantalla() -> void:
	for nombre in ["Noa Safont", "Rubén Tena"]:
		GestorSesion.jugadores.anadir(nombre)
		GestorSesion.historial.append({"alumno": nombre, "id_sesion": nombre})
	_menu = _nuevo_menu()
	var paso := _paso()
	paso.preguntar_borrar("Noa Safont")
	paso.boton_borrar_lista.pressed.emit()
	assert_false(GestorSesion.jugadores.contiene("Noa Safont"))
	assert_false(paso.botones_nombre.has("Noa Safont"), "ya no sale en la lista")
	assert_eq(GestorSesion.intentos_de("Noa Safont").size(), 1, "solo de la lista: sus datos se quedan")
	paso.preguntar_borrar("Rubén Tena")
	paso.boton_borrar_todo.pressed.emit()
	GestorSesion.esperar_guardados()
	assert_false(GestorSesion.jugadores.contiene("Rubén Tena"))
	assert_eq(GestorSesion.intentos_de("Rubén Tena").size(), 0, "todos sus datos: también el historial")


func test_se_recuerdan_las_elecciones_de_cada_alumno_entre_sesiones() -> void:
	assert_true(Conductor.elegir_todo(_menu, "Hugo Bellés", "aleron", "bicapa", PackedStringArray(), &"examen", "dificil"))
	_menu.eleccion.elegir_boquilla(1.5)
	Conductor.empezar(_menu)
	assert_eq(GestorSesion.sistema.id, "bicapa")
	# Otra sesión (otra vez la práctica desde la portada): el asistente empieza en el nombre.
	GestorSesion.restablecer()
	_menu = _nuevo_menu()
	assert_eq(_asistente().id_actual(), "nombre")
	(_paso().botones_nombre["Hugo Bellés"] as Button).pressed.emit()
	_siguiente()
	assert_eq(_asistente().id_actual(), "dificultad", "el alumno confirma cada pantalla")
	assert_true((_paso().botones_nivel["dificil"] as Button).button_pressed, "con su dificultad preseleccionada")
	assert_true((_paso().botones_modo[&"examen"] as Button).button_pressed)
	_siguiente()
	assert_true((_paso().botones_pieza["aleron"] as Button).button_pressed, "su pieza")
	_siguiente()
	assert_true((_paso().botones_sistema["bicapa"] as Button).button_pressed, "su pintura")
	assert_true(_menu.eleccion.color_de(0) >= 0, "y su color")
	_siguiente()
	_siguiente()
	assert_true((_paso().botones_boquilla["1.5"] as Button).button_pressed, "y su boquilla")
	# Otro alumno no hereda nada.
	_ir("nombre")
	_paso().mostrar(&"teclado")
	_paso().campo.text_changed.emit("Alguien Nuevo")
	_siguiente()
	assert_eq(_menu.eleccion.pieza_id, "", "un alumno nuevo empieza sin pieza")
	assert_eq(_menu.eleccion.dificultad, GestorSesion.configuracion.dificultad_por_defecto)


# --- Pintura y productos en pantalla ---------------------------------------------------------

func test_los_colores_sin_contraste_salen_apagados_con_su_nota() -> void:
	_menu.eleccion.preparar_para("Contraste", {})
	_menu.eleccion.elegir_pieza("aleron")
	_ir("pintura")
	(_paso().botones_sistema["bicapa"] as Button).pressed.emit()
	var blanco := _menu.eleccion.paleta.nombres.find("Blanco")
	var b: Button = _paso().botones_color[0][blanco]
	assert_true(b.visible, "no se oculta")
	assert_true(b.disabled, "apagado")
	assert_lt(b.modulate.a, 1.0, "atenuado")
	var nota: Label = _paso().notas[0]
	assert_true(nota.is_visible_in_tree())
	assert_string_contains(nota.text, "Sin contraste con la pieza")
	assert_string_contains(nota.text, "blanco")
	b.pressed.emit()
	assert_eq(_menu.eleccion.color_de(0), -1, "no se puede elegir")
	assert_eq(_paso().botones_color.size(), 1, "el barniz no lleva color")


func test_productos_por_capas_en_pantalla_para_1_2_3_y_4_capas() -> void:
	for caso: Array in [["panel_plano", "capa_unica", 1], ["aleron", "bicapa", 2], ["aleron", "tricapa", 3], ["panel_plano", "aeronautico", 4]]:
		assert_true(Conductor.elegir_todo(_menu, "Capas Prueba", caso[0], caso[1]), caso[1])
		_ir("producto")
		var paso := _paso()
		assert_eq(paso.zonas.size(), caso[2], "%s: una zona por capa" % caso[1])
		assert_eq(paso.botones_producto.size(), caso[2])
		assert_false(_asistente().boton_aceptar.disabled, "%s: con un producto en cada capa" % caso[1])
		# Quitar el producto de una capa apaga Siguiente.
		_menu.eleccion.productos[0] = ""
		paso.avisar_cambio()
		if _menu.eleccion.productos_de_capa(0).size() > 1:
			assert_true(_asistente().boton_aceptar.disabled, "%s: falta el producto de la capa 1" % caso[1])


func test_un_producto_que_no_admite_el_color_sale_apagado_con_el_motivo() -> void:
	_menu.eleccion.preparar_para("Producto Prueba", {})
	_menu.eleccion.elegir_pieza("panel_plano")
	_menu.eleccion.elegir_sistema("capa_unica")
	assert_true(_menu.eleccion.elegir_color(0, _menu.eleccion.paleta.nombres.find("Rojo")))
	_ir("producto")
	var epoxi: Button = _paso().botones_producto[0]["imprimacion_epoxi"]
	assert_true(epoxi.disabled)
	assert_eq((epoxi.find_child("Detalle", true, false) as Label).text, _menu.ficha_asistente.texto("no_admite_color"))
	var esmalte: Button = _paso().botones_producto[0]["acabado_poliuretano"]
	assert_false(esmalte.disabled)
	assert_string_contains((_paso().botones_producto[0]["imprimacion_epoxi"].find_child("Titulo", true, false) as Label).text, "Imprimación")
	assert_eq((_paso().botones_producto[0][Fichas.pieza("panel_plano").producto_id].get_meta(&"detalle_fijo")), "Lo pide la pieza")


# --- Equipo y empezar --------------------------------------------------------------------------

func test_empezar_entrega_lo_elegido_y_entra_al_flujo_de_siempre() -> void:
	assert_true(Conductor.elegir_todo(_menu, "Empezar Prueba", "panel_plano", "aeronautico", PackedStringArray(), &"aprendizaje", "medio"))
	_ir("equipo")
	(_paso().botones_pistola["hvlp_gravedad_economica_1_3"] as Button).pressed.emit()
	(_paso().botones_boquilla["1.4"] as Button).pressed.emit()
	_paso().boton_mas.pressed.emit()
	var presion := _menu.eleccion.presion_bar
	Conductor.empezar(_menu)
	assert_eq(GestorSesion.alumno, "Empezar Prueba")
	assert_eq(GestorSesion.dificultad, "medio")
	assert_eq(GestorSesion.pieza.id, "panel_plano")
	assert_eq(GestorSesion.sistema.id, "aeronautico")
	assert_eq(GestorSesion.colores_capas, _menu.eleccion.colores)
	assert_eq(GestorSesion.pistola.id, "hvlp_gravedad_economica_1_3")
	assert_almost_eq(_menu.eleccion.boquilla_mm, 1.4, 0.001)
	assert_gt(presion, AjustesPintura.por_defecto().presion_admitida(AjustesPintura.por_defecto().presion_aire_bar) - 0.001)
	# Al flujo de juego de siempre: «Antes de pintar»; Atrás vuelve al resumen.
	assert_is(_menu.pantalla_actual, PantallaEquipo)
	(_menu.pantalla_actual as PantallaEquipo).boton_atras.pressed.emit()
	assert_is(_menu.pantalla_actual, AsistentePasos)
	assert_eq(_asistente().id_actual(), "resumen")
	assert_true(GestorSesion.jugadores.recuerdo("Empezar Prueba").has("pieza_id"), "se recuerda lo elegido")


# --- Paso «Preparación» --------------------------------------------------------------------------

func test_el_paso_preparacion_va_entre_equipo_y_resumen_con_dos_botones_grandes() -> void:
	var ficha := FichaAsistente.cargar("practica")
	assert_eq(ficha.indice("preparacion"), ficha.indice("equipo") + 1, "después de «Equipo»")
	assert_eq(ficha.indice("resumen"), ficha.indice("preparacion") + 1, "y antes de «Resumen»")
	assert_true(Conductor.elegir_todo(_menu, "Preparación Prueba", "aleron"))
	_ir("preparacion")
	var botones: Dictionary = _paso().get(&"botones")
	assert_eq(botones.size(), 2)
	assert_eq(((botones["mesa"] as Button).find_child("Titulo", true, false) as Label).text, "Mezclar en la mesa")
	assert_eq(((botones["preparada"] as Button).find_child("Titulo", true, false) as Label).text, "Ya preparada")
	assert_true((botones["mesa"] as Button).button_pressed, "un alumno nuevo: la de partida de data/ («mesa»)")
	(botones["preparada"] as Button).pressed.emit()
	assert_eq(_menu.eleccion.preparacion, "preparada")
	_siguiente()
	var resumen := _paso()
	assert_string_contains((resumen.get(&"lineas")["preparacion"] as Button).text, "Ya preparada")


func test_la_preparacion_se_recuerda_y_se_preselecciona() -> void:
	assert_true(Conductor.elegir_todo(_menu, "Recuerdo Preparación", "aleron"))
	_menu.eleccion.elegir_preparacion("preparada")
	Conductor.empezar(_menu)
	assert_eq(GestorSesion.preparacion, GestorSesion.PREPARACION_YA_PREPARADA, "pasa a GestorSesion")
	assert_eq(GestorSesion.jugadores.recuerdo("Recuerdo Preparación").get("preparacion"), "preparada", "se recuerda")
	GestorSesion.forzar_menu()
	GestorSesion.siguiente_alumno()
	var otro := _nuevo_menu()
	var e := otro.eleccion if otro.eleccion != null else EleccionPractica.para_practica(otro.ficha_asistente, GestorSesion)
	e.preparar_para("Recuerdo Preparación", GestorSesion.jugadores.recuerdo("Recuerdo Preparación"))
	assert_eq(e.preparacion, "preparada", "la próxima vez sale elegida la última")
	e.preparar_para("Alumno Nuevo", {})
	assert_eq(e.preparacion, "mesa", "un alumno nuevo: la de partida")


func test_con_ya_preparada_antes_de_pintar_no_abre_la_mesa() -> void:
	assert_true(Conductor.elegir_todo(_menu, "Sin Mesa", "panel_plano"))
	_menu.eleccion.elegir_preparacion("preparada")
	Conductor.empezar(_menu)
	assert_is(_menu.pantalla_actual, PantallaEquipo, "sigue pasando por «Antes de pintar» (boquilla, presión…)")
	assert_false(GestorSesion.mesa_visible(), "sin mesa")
	var antes := _menu.pantalla_actual as PantallaEquipo
	assert_eq(antes.estado_paso(RutinaPrevia.PASO_MEZCLA), RutinaPrevia.Estado.BIEN, "la mezcla, hecha")
	assert_eq(antes.estado_paso(RutinaPrevia.PASO_VISCOSIDAD), RutinaPrevia.Estado.BIEN, "la viscosidad, medida")
	assert_true(GestorSesion.esta_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA), "pistola limpia y purgada")
	assert_true(GestorSesion.esta_hecho(RutinaPrevia.HECHO_ANTIESTATICO), "y el trapo antiestático, dado por hecho")


func test_la_feria_no_tiene_el_paso_preparacion() -> void:
	# El modo feria no usa el asistente (feria/: espera → reto → nota) ni la preparación.
	for ruta in DirAccess.get_files_at("res://data/feria"):
		var texto := FileAccess.get_file_as_string("res://data/feria/" + ruta)
		assert_false(texto.contains("preparacion"), "data/feria/%s no lleva el paso «Preparación»" % ruta)
	GestorSesion.en_feria = true
	assert_false(GestorSesion.rutina_pedida(), "en la feria no hay preparación")
	assert_false(GestorSesion.mesa_pedida())
	GestorSesion.en_feria = false

