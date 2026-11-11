extends GutTest
## Preparación del equipo antes de pintar (ui/menu/pantalla_equipo.gd) con los mismos
## valores que el menú de mano: boquilla (más caudal y, si no es del producto, chorrea
## antes), presión con manómetro (rango del producto), abanico y color de data/colores/.

const ESCENA_PISTOLA := preload("res://gun/pistola.tscn")
const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")


class FuenteFalsa:
	extends RefCounted
	var apertura: float = 1.0

	func obtener_apertura_gatillo() -> float:
		return apertura


var _pistola: Pistola
var _vista: SubViewport
var _menu: MenuSesion


func before_each() -> void:
	GestorSesion.restablecer()
	_pistola = ESCENA_PISTOLA.instantiate() as Pistola
	add_child_autofree(_pistola)
	_pistola.set_physics_process(false)


func after_each() -> void:
	GestorSesion.restablecer()


func _menu_en_equipo(pieza_id: String = "panel_plano") -> PantallaEquipo:
	assert_true(GestorSesion.establecer_alumno("Alumno Equipo"))
	EventBus.pieza_seleccionada.emit(Fichas.pieza(pieza_id))
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 800)
	add_child_autofree(_vista)
	_menu = MenuSesion.new()
	_menu.pistola = _pistola
	_vista.add_child(_menu)
	_menu.size = Vector2(1280, 800)
	_menu.ir_a_paso(MenuSesion.PASO_EQUIPO)
	return _menu.pantalla_actual as PantallaEquipo


# --- Datos --------------------------------------------------------------------------

func test_las_fichas_traen_boquillas_presion_precio_y_cov() -> void:
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		var producto := Fichas.producto(id)
		assert_eq(producto.validar(), PackedStringArray(), "%s es correcto" % id)
		assert_false(producto.boquillas_adecuadas_mm.is_empty(), "%s dice qué boquillas admite" % id)
		assert_gt(producto.presion_maxima_bar, producto.presion_minima_bar, "%s tiene rango de presión" % id)
		assert_gt(producto.precio_eur_litro, 0.0)
		assert_gt(producto.cov_g_l, 0.0)
	var pistola := Fichas.pistola("hvlp_gravedad_1_3")
	assert_eq(pistola.validar(), PackedStringArray())
	assert_gt(pistola.boquillas().size(), 2, "varias boquillas para elegir")
	assert_true(pistola.boquillas().has(pistola.diametro_boquilla_mm), "con la de serie")


func test_boquilla_mas_grande_mas_caudal() -> void:
	var ficha := Fichas.pistola("hvlp_gravedad_1_3")
	var ajustes := AjustesPistola.new()
	ajustes.umbral_apertura_pintura = 0.1
	var serie := CalculosPistola.caudal_ml_min(ficha, ajustes, 1.0, 1.0, 1.3)
	var grande := CalculosPistola.caudal_ml_min(ficha, ajustes, 1.0, 1.0, 1.7)
	assert_almost_eq(serie, ficha.caudal_maximo_ml_min, 0.01)
	assert_almost_eq(grande / serie, pow(1.7 / 1.3, ficha.exponente_caudal_boquilla), 0.001, "crece con la sección")
	assert_lt(CalculosPistola.caudal_ml_min(ficha, ajustes, 1.0, 1.0, 1.0), serie)


func test_la_pistola_cambia_de_boquilla_y_lo_avisa() -> void:
	assert_almost_eq(_pistola.obtener_boquilla_mm(), 1.3, 0.001, "empieza con la de serie")
	watch_signals(EventBus)
	_pistola.establecer_boquilla(1.7)
	assert_almost_eq(_pistola.obtener_boquilla_mm(), 1.7, 0.001)
	assert_signal_emitted_with_parameters(EventBus, "boquilla_cambiada", [1.7])
	_pistola.ajustar(Pistola.AJUSTE_BOQUILLA, 1)
	assert_almost_eq(_pistola.obtener_boquilla_mm(), 2.0, 0.001, "el joystick pasa a la siguiente")
	_pistola.ajustar(Pistola.AJUSTE_BOQUILLA, 5)
	assert_almost_eq(_pistola.obtener_boquilla_mm(), 2.0, 0.001, "sin salirse de la lista")
	var fuente := FuenteFalsa.new()
	_pistola.establecer_fuente_entrada(fuente)
	var m := _pistola.procesar_muestra(1.0 / 72.0)
	var ficha := _pistola.ficha_pistola
	assert_almost_eq(m.caudal_ml_min, ficha.caudal_maximo_ml_min * ficha.factor_caudal_boquilla(2.0), 0.5,
			"la telemetría lleva el caudal de la boquilla")
	_pistola.reiniciar_reguladores()
	assert_almost_eq(_pistola.obtener_boquilla_mm(), 1.3, 0.001, "alumno nuevo: la de serie")


func test_una_boquilla_inadecuada_chorrea_antes() -> void:
	var malla := MeshInstance3D.new()
	malla.mesh = Ayudas.malla_panel()
	add_child_autofree(malla)
	var superficie := Ayudas.superficie_en(malla, 33, Ayudas.calidad())
	superficie.producto.boquillas_adecuadas_mm = PackedFloat32Array([1.3, 1.4])
	var normal: float = superficie._configuracion.umbral_descuelgue_um
	superficie.establecer_boquilla(1.4)
	assert_almost_eq(superficie._configuracion.umbral_descuelgue_um, normal, 0.001, "la del producto: igual")
	superficie.establecer_boquilla(2.0)
	assert_almost_eq(superficie._configuracion.umbral_descuelgue_um,
			normal * superficie.ajustes.factor_descuelgue_boquilla_inadecuada, 0.001, "otra: descuelga antes")
	assert_lt(superficie.ajustes.factor_descuelgue_boquilla_inadecuada, 1.0)


# --- Pantalla del equipo ------------------------------------------------------------

func test_el_paso_del_equipo_va_tras_el_producto() -> void:
	var pantalla := _menu_en_equipo()
	assert_not_null(pantalla, "cuarto paso: equipo")
	assert_eq(MenuSesion.NOMBRES_PASOS[MenuSesion.PASO_EQUIPO], "Equipo")
	assert_false(pantalla.boton_empezar.disabled)
	assert_eq(pantalla.botones_boquilla.size(), _pistola.boquillas_disponibles().size())


func test_la_pantalla_y_el_menu_de_mano_usan_los_mismos_valores() -> void:
	var pantalla := _menu_en_equipo()
	var mano := MenuMano.new()
	add_child_autofree(mano)
	mano.establecer_pistola(_pistola)
	# Boquilla.
	(pantalla.botones_boquilla["1.7"] as Button).pressed.emit()
	assert_almost_eq(_pistola.obtener_boquilla_mm(), 1.7, 0.001)
	assert_true((pantalla.botones_boquilla["1.7"] as Button).button_pressed)
	# Presión: el + de la pantalla sube la de la pistola y el menú de mano la enseña igual.
	var antes := _pistola.obtener_presion_bar()
	pantalla.botones_presion[1].pressed.emit()
	assert_almost_eq(_pistola.obtener_presion_bar(), antes + _pistola.ajustes.paso_presion_bar, 0.001)
	assert_eq(pantalla.etiqueta_presion.text, mano.etiqueta_presion.text, "mismo valor en los dos sitios")
	assert_almost_eq(pantalla.manometro.valor_bar, _pistola.obtener_presion_bar(), 0.001)
	assert_almost_eq(pantalla.manometro.minimo_producto_bar, GestorSesion.producto.presion_minima_bar, 0.001,
			"el manómetro marca el rango del producto")
	assert_almost_eq(mano.manometro.maximo_producto_bar, GestorSesion.producto.presion_maxima_bar, 0.001)
	# Abanico.
	pantalla.botones_abanico[0].pressed.emit()
	assert_almost_eq(_pistola.obtener_regulacion_abanico(), 1.0 - _pistola.ajustes.paso_regulacion_abanico, 0.001)
	assert_string_contains(mano.etiqueta_abanico.text, pantalla.etiqueta_abanico.text.left(4))
	# Lo que se ha preparado se ve en la práctica rápida.
	assert_string_contains(PantallaPracticaRapida.texto_equipo(_pistola), "1,7 mm")


func test_presion_fuera_del_rango_del_producto_avisa() -> void:
	var pantalla := _menu_en_equipo()
	_pistola.establecer_presion(GestorSesion.producto.presion_maxima_bar + 0.5)
	assert_string_contains(pantalla.etiqueta_rango_presion.text, "pulverizado seco")
	_pistola.establecer_presion(GestorSesion.producto.presion_minima_bar - 0.5)
	assert_string_contains(pantalla.etiqueta_rango_presion.text, "piel de naranja")


func test_colores_en_la_preparacion() -> void:
	var pantalla := _menu_en_equipo()
	var paleta := GestorSesion.paleta
	var validos := paleta.indices_para(GestorSesion.producto)
	assert_eq(pantalla.botones_color.size(), validos.size() + 1, "los del producto y «el del producto»")
	var k := validos[0]
	(pantalla.botones_color[k] as Button).pressed.emit()
	assert_eq(GestorSesion.color_indice, k)
	assert_eq(GestorSesion.producto_de_sesion().color, paleta.colores[k], "se pinta con ese color")
	(pantalla.botones_color[-1] as Button).pressed.emit()
	assert_eq(GestorSesion.color_indice, -1)


func test_la_lista_de_colores_es_coherente() -> void:
	var paleta := PaletaColores.por_defecto()
	assert_eq(paleta.validar(), PackedStringArray())
	var nombres := {}
	for nombre in paleta.nombres:
		assert_false(nombres.has(nombre), "«%s» no está repetido" % nombre)
		nombres[nombre] = true
	for tipo in ["imprimacion", "acabado"]:
		var producto := FichaProducto.new()
		producto.tipo = tipo
		assert_gte(paleta.indices_para(producto).size(), 3, "al menos tres colores de %s" % tipo)
	assert_eq(paleta.tipos.size(), paleta.cantidad(), "cada color dice para qué producto vale")


# --- Tipo de mano (Fase 2) -----------------------------------------------------------

func test_tipo_de_mano_normal_o_capa_fina_en_la_preparacion() -> void:
	var pantalla := _menu_en_equipo()
	var producto := GestorSesion.producto
	assert_true(producto.admite_capa_fina(), "la imprimación del panel plano admite capa fina")
	assert_eq(pantalla.botones_mano.size(), 2)
	assert_true((pantalla.botones_mano[CriteriosEvaluacion.MANO_NORMAL] as Button).button_pressed, "se empieza con mano normal")
	assert_string_contains(pantalla.etiqueta_mano.text, "Normal")
	var v_normal := GestorSesion.velocidad_correcta_m_s()
	(pantalla.botones_mano[CriteriosEvaluacion.MANO_CAPA_FINA] as Button).pressed.emit()
	assert_eq(GestorSesion.tipo_mano, CriteriosEvaluacion.MANO_CAPA_FINA)
	assert_eq(GestorSesion.criterios_practica().tipo_mano, CriteriosEvaluacion.MANO_CAPA_FINA, "se evalúa contra la capa fina")
	assert_string_contains(pantalla.etiqueta_mano.text, "Capa fina")
	assert_gt(GestorSesion.velocidad_correcta_m_s(), v_normal, "una capa fina se da más deprisa")
	assert_almost_eq(GestorSesion.criterios_practica().velocidad_correcta_m_s, GestorSesion.velocidad_correcta_m_s(), 1e-6)
	(pantalla.botones_mano[CriteriosEvaluacion.MANO_NORMAL] as Button).pressed.emit()
	assert_eq(GestorSesion.criterios_practica().tipo_mano, CriteriosEvaluacion.MANO_NORMAL)
	assert_almost_eq(GestorSesion.velocidad_correcta_m_s(), v_normal, 1e-6)


func test_un_producto_sin_capa_fina_solo_admite_mano_normal() -> void:
	var pantalla := _menu_en_equipo()
	assert_true(GestorSesion.establecer_tipo_mano(CriteriosEvaluacion.MANO_CAPA_FINA))
	# El wash primer ya es una mano fina: no se aplica en capa fina.
	assert_true(GestorSesion.seleccionar_producto("anclaje_wash_primer"))
	assert_eq(GestorSesion.tipo_mano, CriteriosEvaluacion.MANO_NORMAL, "al cambiar a un producto sin capa fina vuelve a normal")
	assert_false(GestorSesion.establecer_tipo_mano(CriteriosEvaluacion.MANO_CAPA_FINA))
	pantalla.refrescar()
	assert_true((pantalla.botones_mano[CriteriosEvaluacion.MANO_CAPA_FINA] as Button).disabled)
	assert_string_contains(pantalla.etiqueta_mano.text, "no se da en capa fina")


func test_el_tutorial_siempre_es_mano_normal_y_el_historial_guarda_la_mano() -> void:
	_menu_en_equipo()
	assert_true(GestorSesion.establecer_tipo_mano(CriteriosEvaluacion.MANO_CAPA_FINA))
	assert_true(GestorSesion.establecer_modo(GestorSesion.MODO_TUTORIAL))
	assert_eq(GestorSesion.tipo_mano_efectivo(), CriteriosEvaluacion.MANO_NORMAL)
	assert_eq(GestorSesion.criterios_practica().tipo_mano, CriteriosEvaluacion.MANO_NORMAL)
	assert_true(GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE))
	assert_eq(GestorSesion.criterios_practica().tipo_mano, CriteriosEvaluacion.MANO_CAPA_FINA)
	assert_eq(str(GestorSesion._resumen_intento(null, "sin_evaluacion")["tipo_mano"]), CriteriosEvaluacion.MANO_CAPA_FINA)
