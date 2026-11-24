extends GutTest
## «Antes de pintar» (ui/menu/pantalla_equipo.gd): la rutina previa en pasos numerados con los datos de la
## ficha, las marcas verde / aviso, la lista de «hecho» (limpiar la pistola, drenar el filtro), la práctica
## rápida (no la pide), el examen (sin pistas) y, entre capas de un sistema, «Preparar el equipo» (cambiar de
## boquilla o de color antes de la capa siguiente).

const ESCENA_PISTOLA := preload("res://gun/pistola.tscn")
const RUTA_HISTORIAL := "user://tests/historial_antes_de_pintar.json"

var _pistola: Pistola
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
	_pistola = ESCENA_PISTOLA.instantiate() as Pistola
	add_child_autofree(_pistola)
	_pistola.set_physics_process(false)
	var vista := SubViewport.new()
	vista.size = Vector2i(1408, 1011)
	add_child_autofree(vista)
	_menu = MenuSesion.new()
	_menu.pistola = _pistola
	vista.add_child(_menu)
	_menu.size = Vector2(1408, 1011)


func after_each() -> void:
	GestorSesion.configuracion.rutina_fisica_activa = true
	GestorSesion.restablecer()


func _al_equipo(pieza_id: String = "panel_plano", producto_id: String = "imprimacion_epoxi") -> PantallaEquipo:
	assert_true(GestorSesion.establecer_alumno("Alumno Equipo"))
	EventBus.pieza_seleccionada.emit(Fichas.pieza(pieza_id))
	assert_true(GestorSesion.seleccionar_producto(producto_id))
	_menu.mostrar_equipo()
	return _menu.pantalla_actual as PantallaEquipo


func _marca(pantalla: PantallaEquipo, paso: StringName) -> String:
	return (pantalla.botones_paso[paso] as Button).text.left(1)


# --- Pasos numerados ---------------------------------------------------------------------------

func test_son_siete_pasos_numerados_en_el_orden_del_libro() -> void:
	var pantalla := _al_equipo()
	assert_eq(pantalla.etiqueta_titulo.text, "Antes de pintar · Imprimación epoxi 2K")
	assert_eq(pantalla.botones_paso.size(), 7)
	# Fase 3d: la mezcla y la viscosidad (con la copa) se hacen con las manos en la mesa.
	var esperado := ["LEE LA FICHA", "BOQUILLA", "MEZCLA", "VISCOSIDAD", "PRESIÓN DE AIRE", "ABANICO", "MANO Y COLOR"]
	for k in RutinaPrevia.PASOS.size():
		var texto := (pantalla.botones_paso[RutinaPrevia.PASOS[k]] as Button).text
		assert_string_contains(texto, "%d  %s" % [k + 1, esperado[k]])
	assert_eq(pantalla.paso_actual, RutinaPrevia.PASO_FICHA, "se empieza leyendo la ficha")


func test_el_paso_que_se_elige_es_el_unico_que_se_ve() -> void:
	var pantalla := _al_equipo()
	for paso: StringName in RutinaPrevia.PASOS:
		pantalla.mostrar_paso(paso)
		assert_eq(pantalla.paso_actual, paso)
		assert_true((pantalla.botones_paso[paso] as Button).button_pressed)
		var marcados := 0
		for b: Button in pantalla.botones_paso.values():
			marcados += 1 if b.button_pressed else 0
		assert_eq(marcados, 1, "solo el paso que se ve está marcado en la lista")
		for otro: StringName in RutinaPrevia.PASOS:
			assert_eq(pantalla._paginas[otro].visible, otro == paso, "%s con el paso %s" % [otro, paso])


func test_siguiente_paso_recorre_la_rutina_y_acaba_en_el_ultimo() -> void:
	var pantalla := _al_equipo()
	for k in range(1, RutinaPrevia.PASOS.size()):
		assert_false(pantalla.boton_siguiente_paso.disabled)
		pantalla.boton_siguiente_paso.pressed.emit()
		assert_eq(pantalla.paso_actual, RutinaPrevia.PASOS[k])
	assert_true(pantalla.boton_siguiente_paso.disabled, "tras el último no hay otro")


func test_la_ficha_enseña_los_datos_del_producto() -> void:
	var pantalla := _al_equipo()
	var texto := ""
	for etiqueta in pantalla._paginas[RutinaPrevia.PASO_FICHA].find_children("*", "Label", true, false):
		texto += (etiqueta as Label).text + "\n"
	var p := GestorSesion.producto
	assert_string_contains(texto, "20 µm", "el espesor seco")
	assert_string_contains(texto, "15–23 µm", "con su tolerancia")
	assert_string_contains(texto, "10 min", "el oreo entre manos")
	assert_string_contains(texto, p.texto_boquillas(), "las boquillas")
	assert_string_contains(texto, "2,0–2,5 bar", "la presión")
	assert_string_contains(texto, "14 s en copa Ford 4", "la viscosidad")
	assert_string_contains(texto, "Repintado")


# --- Verde y aviso -------------------------------------------------------------------------------

func test_lo_que_cumple_la_ficha_sale_en_verde_y_lo_que_no_avisa() -> void:
	var pantalla := _al_equipo()
	_pistola.establecer_boquilla(1.3)
	_pistola.establecer_presion(2.0)
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_BOQUILLA), "✓")
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_VISCOSIDAD), "·", "con la rutina, la viscosidad se marca cuando se mide con la copa")
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_MEZCLA), "·", "y la mezcla, cuando se mezcla")
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_PRESION), "✓")
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_FICHA), "·", "leer la ficha no se comprueba")
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_ABANICO), "·")
	var verde: Color = (pantalla.botones_paso[RutinaPrevia.PASO_BOQUILLA] as Button).get_theme_color("font_color")
	assert_eq(verde, TemaIndustrial.BIEN)
	_pistola.establecer_boquilla(2.0)
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_BOQUILLA), "⚠")
	assert_eq((pantalla.botones_paso[RutinaPrevia.PASO_BOQUILLA] as Button).get_theme_color("font_color"), TemaIndustrial.AVISO)
	_pistola.establecer_presion(GestorSesion.producto.presion_maxima_bar + 0.5)
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_PRESION), "⚠")
	assert_string_contains(pantalla._aviso.text, "Boquilla no adecuada")
	assert_string_contains(pantalla._aviso.text, "presión fuera de rango")
	assert_string_contains(pantalla._aviso.text, "se puede pintar igual")
	assert_false(pantalla.boton_empezar.disabled, "con el equipo mal se puede pintar igual")


func test_las_boquillas_que_no_son_de_la_ficha_dicen_descuelga_antes() -> void:
	var pantalla := _al_equipo()
	var detalle := func(clave: String) -> String:
		return ((pantalla.botones_boquilla[clave] as Button).find_child("Detalle", true, false) as Label).text
	assert_eq(detalle.call("1.3"), "Es la de la ficha")
	assert_eq(detalle.call("2.0"), "Descuelga antes")
	assert_false("horre" in detalle.call("2.0").to_lower(), "el libro dice descuelgue, no chorrea")
	_pistola.establecer_boquilla(2.0)
	assert_string_contains(pantalla.etiqueta_estado_boquilla.text, "descuelga antes")


func test_la_presion_fuera_de_rango_dice_su_defecto() -> void:
	var pantalla := _al_equipo()
	_pistola.establecer_presion(GestorSesion.producto.presion_maxima_bar + 0.5)
	assert_string_contains(pantalla.etiqueta_rango_presion.text, "pulverizado seco")
	_pistola.establecer_presion(GestorSesion.producto.presion_minima_bar - 0.5)
	assert_string_contains(pantalla.etiqueta_rango_presion.text, "piel de naranja")


func test_sin_rutina_la_viscosidad_enseña_la_de_la_ficha_y_esta_bien() -> void:
	# Sin la rutina física (desactivada, práctica rápida, feria o tutorial) el producto sale mezclado con la viscosidad de la ficha.
	GestorSesion.configuracion.rutina_fisica_activa = false
	var pantalla := _al_equipo()
	assert_string_contains(pantalla.etiqueta_viscosidad.text, "14 s")
	assert_string_contains(pantalla.etiqueta_estado_viscosidad.text, "viscosidad de la ficha")
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_VISCOSIDAD), "✓")
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_MEZCLA), "·")
	assert_string_contains(pantalla.etiqueta_mezcla_ficha.text, "ya mezclado")
	GestorSesion.configuracion.rutina_fisica_activa = true


func test_con_la_rutina_la_viscosidad_dice_lo_que_pide_la_ficha_y_la_mezcla_tambien() -> void:
	var pantalla := _al_equipo()
	assert_true(GestorSesion.rutina_pedida())
	assert_string_contains(pantalla.etiqueta_viscosidad.text, "12–16 s")
	assert_string_contains(pantalla.etiqueta_mezcla_ficha.text, "3 : 1 (base : endurecedor)")
	assert_string_contains(pantalla.etiqueta_mezcla_ficha.text, "0–10 % de diluyente")
	assert_true(GestorSesion.mesa_visible(), "la mesa se ve mientras la pantalla está abierta")


func test_las_marcas_de_mezcla_y_viscosidad_salen_cuando_el_simulador_ve_el_paso_hecho() -> void:
	var pantalla := _al_equipo()
	GestorSesion.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	await get_tree().process_frame
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_MEZCLA), "✓")
	assert_eq((pantalla.botones_paso[RutinaPrevia.PASO_MEZCLA] as Button).get_theme_color("font_color"), TemaIndustrial.BIEN)
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_VISCOSIDAD), "·")
	GestorSesion.registrar_medida(14.0, 14.0, true, "")
	await get_tree().process_frame
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_VISCOSIDAD), "✓")
	pantalla.mostrar_paso(RutinaPrevia.PASO_VISCOSIDAD)
	assert_string_contains(pantalla.etiqueta_estado_viscosidad.text, "Última medida: 14,0 s")
	GestorSesion.registrar_medida(20.0, 14.0, false, "copa inclinada 18°")
	await get_tree().process_frame
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_VISCOSIDAD), "·", "una medida que no vale no marca el paso")


func test_las_ayudas_de_la_mezcla_solo_salen_en_facil_y_en_examen_no_hay_marcas() -> void:
	GestorSesion.establecer_dificultad("medio")
	var pantalla := _al_equipo()
	GestorSesion.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	await get_tree().process_frame
	assert_eq(pantalla.etiqueta_mezcla_vaso.text, "", "en Medio, sin ayuda: solo las marcas del vaso")
	GestorSesion.establecer_dificultad("facil")
	_menu.ir_a_paso(MenuSesion.PASO_ALUMNO)
	pantalla = _al_equipo()
	pantalla.mostrar_paso(RutinaPrevia.PASO_MEZCLA)
	GestorSesion.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	await get_tree().process_frame
	assert_string_contains(pantalla.etiqueta_mezcla_vaso.text, "base 240 ml", "con la página a la vista, en el fotograma")
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	pantalla.refrescar()
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_MEZCLA), "·", "en examen, sin marcas")
	assert_eq(pantalla.etiqueta_mezcla_vaso.text, "", "en examen, ni la cifra del vaso")
	assert_string_contains(pantalla.etiqueta_mezcla_ficha.text, "La ficha pide", "la ficha se ve también en examen")


func test_en_el_pie_avisa_de_que_no_se_ha_mezclado_nada_solo_con_ayudas() -> void:
	var pantalla := _al_equipo()
	assert_string_contains(pantalla._aviso.text, "Aún no has mezclado nada")
	assert_false(pantalla.boton_empezar.disabled, "la rutina nunca bloquea Empezar")
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	pantalla.refrescar()
	assert_false("mezclado" in pantalla._aviso.text, "en examen, sin pistas")


func test_cada_producto_marca_en_verde_su_equipo_de_serie_o_avisa() -> void:
	# Con otro producto cambian las marcas (la boquilla de 1,3 mm no es del aparejo, que pide 1,4).
	var pantalla := _al_equipo("panel_plano", "aparejo_2k")
	_pistola.establecer_boquilla(1.3)
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_BOQUILLA), "⚠", "el aparejo no pide 1,3 mm")
	_pistola.establecer_boquilla(GestorSesion.producto.boquillas_adecuadas_mm[0])
	assert_eq(_marca(pantalla, RutinaPrevia.PASO_BOQUILLA), "✓")


# --- Examen: sin pistas ----------------------------------------------------------------------------

func test_en_examen_se_ve_la_ficha_pero_no_las_marcas_ni_los_avisos() -> void:
	assert_true(GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN))
	var pantalla := _al_equipo()
	_pistola.establecer_boquilla(2.0)
	_pistola.establecer_presion(GestorSesion.producto.presion_maxima_bar + 0.5)
	for paso: StringName in RutinaPrevia.PASOS:
		assert_eq(_marca(pantalla, paso), "·", "%s sin marca" % paso)
	var detalle := (pantalla.botones_boquilla["2.0"].find_child("Detalle", true, false) as Label).text
	assert_eq(detalle, "", "la boquilla no dice si descuelga")
	assert_false("Fuera de rango" in pantalla.etiqueta_rango_presion.text)
	assert_string_contains(pantalla.etiqueta_rango_presion.text, "pide 2,0–2,5 bar", "la ficha sí se ve")
	assert_string_contains(pantalla.etiqueta_ficha_boquilla.text, GestorSesion.producto.texto_boquillas())
	assert_eq(pantalla.etiqueta_estado_boquilla.text, "")
	assert_false("se puede pintar igual" in pantalla._aviso.text, "el pie no da pistas")
	assert_false(pantalla.boton_empezar.disabled)


# --- «Hecho» ---------------------------------------------------------------------------------------

func test_limpiar_la_pistola_drenar_el_filtro_y_el_trapo_antiestatico_son_una_lista_de_hecho() -> void:
	# Sin rutina física (con ella, «limpiar la pistola» lo ve el simulador: tests/rutina/test_limpieza.gd).
	GestorSesion.configuracion.rutina_fisica_activa = false
	var pantalla := _al_equipo()
	# Con algo mezclado (sin mezcla, el pie avisa antes de que no saldrá pintura: ver test_en_el_pie_avisa_de_que_no_se_ha_mezclado_nada…).
	GestorSesion.registrar_mezcla(240.0, 80.0, 0.0, 0.0)
	await get_tree().process_frame
	assert_eq(pantalla.botones_hecho.size(), 3)
	assert_string_contains((pantalla.botones_hecho[RutinaPrevia.HECHO_ANTIESTATICO] as Button).text, "TRAPO ANTIESTÁTICO", "el último paso antes de pintar")
	assert_string_contains((pantalla.botones_hecho[RutinaPrevia.HECHO_LIMPIAR_PISTOLA] as Button).text, "LIMPIAR LA PISTOLA")
	assert_string_contains((pantalla.botones_hecho[RutinaPrevia.HECHO_DRENAR_FILTRO] as Button).text, "DRENAR EL FILTRO DE AIRE")
	assert_string_contains(pantalla._aviso.text, "Falta marcar", "en aprendizaje se recuerda lo que falta")
	(pantalla.botones_hecho[RutinaPrevia.HECHO_LIMPIAR_PISTOLA] as Button).button_pressed = true
	await get_tree().process_frame
	assert_true(GestorSesion.esta_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA))
	assert_string_contains((pantalla.botones_hecho[RutinaPrevia.HECHO_LIMPIAR_PISTOLA] as Button).text, "✓")
	assert_false("limpiar" in pantalla._aviso.text, "lo marcado ya no se recuerda")
	assert_string_contains(pantalla._aviso.text, "drenar el filtro de aire")
	(pantalla.botones_hecho[RutinaPrevia.HECHO_DRENAR_FILTRO] as Button).button_pressed = true
	await get_tree().process_frame
	assert_string_contains(pantalla._aviso.text, "trapo antiestático")
	(pantalla.botones_hecho[RutinaPrevia.HECHO_ANTIESTATICO] as Button).button_pressed = true
	await get_tree().process_frame
	assert_false("Falta marcar" in pantalla._aviso.text)
	(pantalla.botones_hecho[RutinaPrevia.HECHO_DRENAR_FILTRO] as Button).button_pressed = false
	await get_tree().process_frame
	assert_false(GestorSesion.esta_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO), "se puede desmarcar")


func test_si_se_marca_en_el_gestor_la_pantalla_lo_enseña() -> void:
	var pantalla := _al_equipo()
	GestorSesion.marcar_hecho(RutinaPrevia.HECHO_DRENAR_FILTRO)
	await get_tree().process_frame
	assert_true((pantalla.botones_hecho[RutinaPrevia.HECHO_DRENAR_FILTRO] as Button).button_pressed)


func test_empezar_no_pide_la_rutina() -> void:
	var pantalla := _al_equipo()
	assert_false(pantalla.boton_empezar.disabled, "sin marcar nada se puede empezar")
	pantalla.boton_empezar.pressed.emit()
	assert_true(GestorSesion.practica_en_marcha() or GestorSesion.estado == GestorSesion.ESTADO_PINTANDO)


# --- Práctica rápida ---------------------------------------------------------------------------------

func test_la_practica_rapida_con_la_mesa_abre_antes_de_pintar_y_atras_vuelve() -> void:
	_al_equipo()
	GestorSesion.practica_rapida_activa = true
	_menu.ir_a_paso(MenuSesion.PASO_ALUMNO)
	GestorSesion.alumno = ""
	assert_true(GestorSesion.establecer_alumno("Otro alumno"))
	_menu.salir_de_equipo()
	var rapida := _menu.pantalla_actual as AsistentePasos
	assert_true(rapida != null and rapida.ficha.id == MenuSesion.ASISTENTE_PRACTICA_RAPIDA, "la práctica rápida es su asistente corto")
	_menu.eleccion_rapida.elegir_preparacion("mesa")
	assert_true(_menu.empezar_practica_rapida())
	var pantalla := _menu.pantalla_actual as PantallaEquipo
	assert_not_null(pantalla, "con «Mezclar en la mesa», «Antes de pintar»")
	assert_true(GestorSesion.mesa_visible(), "con la mesa")
	assert_false(pantalla.boton_empezar.disabled)
	pantalla.boton_atras.pressed.emit()
	assert_true(_menu.pantalla_actual is AsistentePasos, "Atrás vuelve a la práctica rápida")


func test_atras_va_al_asistente_y_lo_elegido_no_se_pierde() -> void:
	var pantalla := _al_equipo()
	_pistola.establecer_boquilla(1.4)
	pantalla.boton_atras.pressed.emit()
	assert_is(_menu.pantalla_actual, AsistentePasos)
	assert_almost_eq(_pistola.obtener_boquilla_mm(), 1.4, 0.001, "la boquilla se queda")


# --- Mano y color ------------------------------------------------------------------------------------

func test_en_un_sistema_cada_capa_se_da_con_mano_normal() -> void:
	var pantalla := _al_equipo()
	assert_true(GestorSesion.seleccionar_sistema("aeronautico"))
	pantalla.refrescar()
	assert_true((pantalla.botones_mano[CriteriosEvaluacion.MANO_CAPA_FINA] as Button).disabled)
	assert_string_contains(pantalla.etiqueta_mano.text, "cada capa se da con mano normal")


# --- Entre capas: «Preparar el equipo» --------------------------------------------------------------

func _entre_capas(sistema_id: String = "aeronautico", modo: StringName = GestorSesion.MODO_APRENDIZAJE) -> PantallaEntreCapas:
	assert_true(GestorSesion.establecer_alumno("Alumno Capas"))
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	assert_true(GestorSesion.seleccionar_sistema(sistema_id))
	assert_true(GestorSesion.establecer_modo(modo))
	assert_true(GestorSesion.iniciar_sesion())
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_ENTRE_CAPAS)
	return _menu.pantalla_actual as PantallaEntreCapas


func test_entre_capas_se_puede_preparar_el_equipo_de_la_capa_elegida() -> void:
	var entre := _entre_capas()
	assert_not_null(entre, "entre capas")
	assert_false(entre.boton_equipo.disabled, "en aprendizaje ya viene elegida la que toca")
	entre.elegir(2)
	entre.boton_equipo.pressed.emit()
	var equipo := _menu.pantalla_actual as PantallaEquipo
	assert_not_null(equipo, "se abre «Antes de pintar»")
	assert_eq(equipo.capa, 2)
	var capa := GestorSesion.sistema.capa(2)
	assert_eq(equipo.producto().id, capa.producto_id, "con el producto de esa capa, no el de la anterior")
	assert_string_contains(equipo.etiqueta_titulo.text, "capa 3 de 4")
	assert_string_contains(equipo.etiqueta_titulo.text, capa.nombre_mostrado())
	assert_eq(equipo.boton_empezar.text, "LISTO")


func test_entre_capas_se_cambia_la_boquilla_y_se_vuelve_con_la_capa_elegida() -> void:
	var entre := _entre_capas()
	entre.elegir(2)
	entre.boton_equipo.pressed.emit()
	var equipo := _menu.pantalla_actual as PantallaEquipo
	# La capa pide su boquilla (el aparejo, 1,4 mm): se cambia entre capa y capa.
	var pide := equipo.producto().boquillas_adecuadas_mm[0]
	_pistola.establecer_boquilla(1.7 if not is_equal_approx(pide, 1.7) else 2.0)
	assert_eq(_marca(equipo, RutinaPrevia.PASO_BOQUILLA), "⚠")
	(equipo.botones_boquilla[String.num(pide, 1)] as Button).pressed.emit()
	assert_almost_eq(_pistola.obtener_boquilla_mm(), pide, 0.001, "la pistola monta la boquilla elegida")
	assert_eq(_marca(equipo, RutinaPrevia.PASO_BOQUILLA), "✓")
	assert_almost_eq(GestorSesion._equipo.boquilla_mm, pide, 0.001, "GestorSesion la sabe para la velocidad correcta")
	equipo.boton_empezar.pressed.emit()
	var vuelta := _menu.pantalla_actual as PantallaEntreCapas
	assert_not_null(vuelta, "«Listo» vuelve a las capas")
	assert_eq(vuelta.capa_elegida, 2, "con la misma capa elegida")
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_ENTRE_CAPAS)
	assert_true(GestorSesion.empezar_capa(2))
	assert_almost_eq(_pistola.obtener_boquilla_mm(), pide, 0.001, "y se pinta con ella")


func test_entre_capas_atras_no_abandona_el_sistema() -> void:
	var entre := _entre_capas()
	entre.elegir(1)
	entre.boton_equipo.pressed.emit()
	(_menu.pantalla_actual as PantallaEquipo).boton_atras.pressed.emit()
	assert_is(_menu.pantalla_actual, PantallaEntreCapas)
	assert_true(GestorSesion.sistema_en_marcha(), "el sistema sigue en marcha")
	assert_eq((_menu.pantalla_actual as PantallaEntreCapas).capa_elegida, 1)


func test_entre_capas_se_puede_cambiar_de_color_y_de_presion() -> void:
	var entre := _entre_capas()
	var recomendada := entre.capa_elegida
	entre.elegir(recomendada)
	entre.boton_equipo.pressed.emit()
	var equipo := _menu.pantalla_actual as PantallaEquipo
	var validos := GestorSesion.paleta.indices_para(equipo.producto())
	if not validos.is_empty():
		(equipo.botones_color[validos[0]] as Button).pressed.emit()
		assert_eq(GestorSesion.color_indice, validos[0], "entre capas el color se cambia")
	var antes := _pistola.obtener_presion_bar()
	equipo.botones_presion[1].pressed.emit()
	assert_gt(_pistola.obtener_presion_bar(), antes - 0.001)


func test_en_examen_hay_que_elegir_capa_antes_de_preparar_el_equipo() -> void:
	var entre := _entre_capas("tricapa", GestorSesion.MODO_EXAMEN)
	assert_eq(entre.capa_elegida, -1, "en examen no se elige sola")
	assert_true(entre.boton_equipo.disabled)
	entre.elegir(0)
	assert_false(entre.boton_equipo.disabled)


func test_la_rutina_de_la_capa_pide_limpiar_la_pistola_otra_vez() -> void:
	GestorSesion.configuracion.rutina_fisica_activa = false
	var entre := _entre_capas()
	entre.elegir(0)
	GestorSesion.marcar_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA)
	assert_true(GestorSesion.empezar_capa(0))
	GestorSesion.avanzar(1.0)
	GestorSesion.terminar_sesion()
	for k in 10:
		if GestorSesion.estado == GestorSesion.ESTADO_ENTRE_CAPAS:
			break
		GestorSesion.avanzar(0.05)
		await get_tree().process_frame
	assert_false(GestorSesion.esta_hecho(RutinaPrevia.HECHO_LIMPIAR_PISTOLA), "la capa siguiente la pide otra vez")


# --- Ayuda de oreo en el panel de la práctica -----------------------------------------------------------

func _pintando_con_mano_terminada(modo: StringName) -> PantallaPintando:
	assert_true(GestorSesion.establecer_alumno("Alumno Oreo"))
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	assert_true(GestorSesion.seleccionar_producto("imprimacion_epoxi"))
	assert_true(GestorSesion.establecer_modo(modo))
	assert_true(GestorSesion.iniciar_sesion())
	var pantalla := _menu.pantalla_actual as PantallaPintando
	var m := TelemetriaPistola.new()
	m.gatillo_pulsado = true
	m.apunta_a_pieza = true
	m.caudal_ml_min = 100.0
	EventBus.telemetria_pistola_actualizada.emit(m)
	GestorSesion.avanzar(AjustesPintura.por_defecto().separacion_manos_s + 1.0)
	return pantalla


func test_pintando_en_aprendizaje_avisa_de_la_mano_humeda_con_el_oreo_de_la_ficha() -> void:
	var pantalla := _pintando_con_mano_terminada(GestorSesion.MODO_APRENDIZAJE)
	assert_not_null(pantalla.aviso_oreo)
	pantalla._refrescar_aviso_oreo()
	assert_string_contains(pantalla.aviso_oreo.text, "espera 10\u00a0min antes de repasar", "«10 min» no se parte en dos líneas")
	GestorSesion.dejar_secar(GestorSesion.producto.tiempo_oreo_s)
	pantalla._refrescar_aviso_oreo()
	assert_eq(pantalla.aviso_oreo.text, "", "cuando ha oreado, no hay nada que esperar")


func test_pintando_en_examen_no_hay_ayuda_de_oreo() -> void:
	var pantalla := _pintando_con_mano_terminada(GestorSesion.MODO_EXAMEN)
	assert_null(pantalla.aviso_oreo)
