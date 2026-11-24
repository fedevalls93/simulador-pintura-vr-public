extends GutTest
## La guía del cuadro de la mesa (arreglos de la mesa, 18 nov 2026, 2.ª tanda): no es una lista de casillas. Dice en qué paso estás y qué toca (título y
## una línea de qué hacer), deduciéndolo de lo que ya se ha hecho (sin pulsar nada), sin bloquear ni obligar a un orden. Fácil: guía completa; Medio: solo
## el título del paso; Difícil y examen: sin guía. Los textos están en data/rutina/.

const DT := 1.0 / 72.0

var cfg: ConfiguracionRutina
var epoxi: FichaProducto


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	epoxi = Fichas.producto("imprimacion_epoxi")


func _hechos(extra := {}) -> Dictionary:
	var h := {"base_ml": 0.0, "endurecedor_ml": 0.0, "diluyente_ml": 0.0, "medida_valida": false, "medida_real_s": 0.0, "viscosidad_s": 14.0,
			"deposito_ml": 0.0, "purga_buena": false, "probeta_veces": 0, "probeta_torcida": false, "boquilla_limpia": false, "con_pistola": true}
	h.merge(extra, true)
	return h


func test_el_paso_actual_es_el_primero_que_falta_y_avanza_con_lo_hecho() -> void:
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, _hechos()), GuiaRutina.PASO_MEZCLAR, "sin hacer nada: mezclar")
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, _hechos({"base_ml": 240.0})), GuiaRutina.PASO_MEZCLAR, "la base sola no es la mezcla (falta el endurecedor)")
	var mezclado := {"base_ml": 240.0, "endurecedor_ml": 80.0}
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, _hechos(mezclado)), GuiaRutina.PASO_VISCOSIDAD)
	mezclado["medida_valida"] = true
	mezclado["medida_real_s"] = 14.0
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, _hechos(mezclado)), GuiaRutina.PASO_LLENAR)
	mezclado["deposito_ml"] = 320.0
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, _hechos(mezclado)), GuiaRutina.PASO_PURGAR)
	mezclado["purga_buena"] = true
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, _hechos(mezclado)), GuiaRutina.PASO_ABANICO)
	mezclado["probeta_veces"] = 1
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, _hechos(mezclado)), GuiaRutina.PASO_ANTIESTATICO, "el último paso: el trapo antiestático")
	mezclado["antiestatico_hecho"] = true
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, _hechos(mezclado)), GuiaRutina.PASO_LISTO, "todo hecho: listo")


func test_sin_endurecedor_en_la_ficha_la_mezcla_se_da_por_hecha_con_la_base() -> void:
	var bicapa := Fichas.producto("base_bicapa")
	assert_eq(GuiaRutina.paso_actual(cfg, bicapa, _hechos({"base_ml": 240.0})), GuiaRutina.PASO_VISCOSIDAD)


func test_si_la_medida_sale_fuera_de_la_ficha_y_la_mezcla_sigue_mal_toca_ajustar() -> void:
	var h := _hechos({"base_ml": 240.0, "endurecedor_ml": 80.0, "medida_valida": true, "medida_real_s": 19.0, "viscosidad_s": 19.0})
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, h), GuiaRutina.PASO_AJUSTAR, "19 s con una ficha de 12–16 s: ajusta")
	# Al añadir diluyente la mezcla del vaso entra en rango: se sigue (sin tener que volver a medir).
	h["viscosidad_s"] = 14.5
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, h), GuiaRutina.PASO_LLENAR)
	# Una medida buena dentro de la ficha no pide ajustar.
	h = _hechos({"base_ml": 240.0, "endurecedor_ml": 80.0, "medida_valida": true, "medida_real_s": 14.0, "viscosidad_s": 14.0})
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, h), GuiaRutina.PASO_LLENAR)


func test_con_el_deposito_casi_vacio_sigue_tocando_llenarlo() -> void:
	var h := _hechos({"base_ml": 240.0, "endurecedor_ml": 80.0, "medida_valida": true, "medida_real_s": 14.0})
	h["deposito_ml"] = cfg.fraccion_deposito_minima * cfg.capacidad_deposito_ml - 1.0
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, h), GuiaRutina.PASO_LLENAR, "con menos del 30 % de la capacidad, casi vacío")
	h["deposito_ml"] = cfg.fraccion_deposito_minima * cfg.capacidad_deposito_ml
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, h), GuiaRutina.PASO_PURGAR)


func test_una_mancha_torcida_pide_limpiar_la_boquilla_hasta_que_se_limpia() -> void:
	var h := _hechos({"base_ml": 240.0, "endurecedor_ml": 80.0, "medida_valida": true, "medida_real_s": 14.0, "deposito_ml": 320.0, "purga_buena": true,
			"probeta_veces": 1, "probeta_torcida": true, "antiestatico_hecho": true})
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, h), GuiaRutina.PASO_LIMPIAR)
	h["boquilla_limpia"] = true
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, h), GuiaRutina.PASO_LISTO)


func test_rellenando_pintando_no_se_guia_la_purga_ni_el_carton_ni_el_trapo() -> void:
	var h := _hechos({"base_ml": 240.0, "endurecedor_ml": 80.0, "medida_valida": true, "medida_real_s": 14.0, "deposito_ml": 320.0, "con_pistola": false})
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, h), GuiaRutina.PASO_LISTO, "la pistola no se puede coger: esos pasos no tocan")


func test_no_obliga_a_un_orden_lo_ya_hecho_se_deduce_aunque_se_haya_hecho_antes() -> void:
	# Se purga y se hace la prueba antes de mezclar: la guía solo orienta, empieza por lo primero que falta.
	var h := _hechos({"purga_buena": true, "probeta_veces": 1, "antiestatico_hecho": true})
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, h), GuiaRutina.PASO_MEZCLAR)
	h.merge({"base_ml": 240.0, "endurecedor_ml": 80.0, "medida_valida": true, "medida_real_s": 14.0, "deposito_ml": 320.0}, true)
	assert_eq(GuiaRutina.paso_actual(cfg, epoxi, h), GuiaRutina.PASO_LISTO, "y al hacer lo que faltaba, listo (sin repetir lo ya hecho)")


func test_los_textos_van_en_data_y_el_nivel_decide_cuanto_se_ve() -> void:
	for id in cfg.guia_orden:
		var completa := GuiaRutina.textos(cfg, StringName(id), ConfiguracionRutina.GUIA_COMPLETA)
		assert_ne(String(completa["titulo"]), "", "%s: título" % id)
		assert_ne(String(completa["texto"]), "", "%s: qué hacer" % id)
		var titulo := GuiaRutina.textos(cfg, StringName(id), ConfiguracionRutina.GUIA_TITULO)
		assert_eq(titulo["titulo"], completa["titulo"])
		assert_eq(titulo["texto"], "", "Medio: solo el título")
		var nada := GuiaRutina.textos(cfg, StringName(id), ConfiguracionRutina.GUIA_NINGUNA)
		assert_eq(nada, {"titulo": "", "texto": ""})
	assert_string_contains(String(GuiaRutina.textos(cfg, GuiaRutina.PASO_MEZCLAR, ConfiguracionRutina.GUIA_COMPLETA)["texto"]), "Vierte la base hasta la marca")
	assert_eq(cfg.modo_guia("facil", false), ConfiguracionRutina.GUIA_COMPLETA, "Fácil: guía completa")
	assert_eq(cfg.modo_guia("medio", false), ConfiguracionRutina.GUIA_TITULO, "Medio: solo el título")
	assert_eq(cfg.modo_guia("dificil", false), ConfiguracionRutina.GUIA_NINGUNA, "Difícil: sin guía")
	assert_eq(cfg.modo_guia("facil", true), ConfiguracionRutina.GUIA_NINGUNA, "examen: sin guía, ni con el nivel Fácil")


# --- En el cuadro de la mesa -------------------------------------------------------------------------------------

func _mesa(modo: int, previa := {}) -> ControladorRutina:
	var mesa := ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)
	mesa.modo_guia = modo
	mesa.abrir(epoxi, 20.0, modo == ConfiguracionRutina.GUIA_COMPLETA, previa)
	mesa.procesar(0.11, [])
	return mesa


func test_el_cuadro_enseña_titulo_y_texto_en_facil_solo_el_titulo_en_medio_y_nada_en_dificil() -> void:
	var facil := _mesa(ConfiguracionRutina.GUIA_COMPLETA)
	var titulo := facil.get_node("Mesa/Cuadro/GuiaTitulo") as Label3D
	var texto := facil.get_node("Mesa/Cuadro/GuiaTexto") as Label3D
	assert_true(titulo.visible and texto.visible)
	assert_eq(titulo.text, "MEZCLA")
	assert_string_contains(texto.text, "Vierte la base hasta la marca")
	var medio := _mesa(ConfiguracionRutina.GUIA_TITULO)
	assert_true((medio.get_node("Mesa/Cuadro/GuiaTitulo") as Label3D).visible)
	assert_false((medio.get_node("Mesa/Cuadro/GuiaTexto") as Label3D).visible, "Medio: solo el título")
	assert_eq((medio.get_node("Mesa/Cuadro/GuiaTitulo") as Label3D).text, "MEZCLA")
	var dificil := _mesa(ConfiguracionRutina.GUIA_NINGUNA)
	assert_false((dificil.get_node("Mesa/Cuadro/GuiaTitulo") as Label3D).visible, "Difícil: nada")
	assert_false((dificil.get_node("Mesa/Cuadro/GuiaTexto") as Label3D).visible)
	assert_eq(dificil.paso_guia(), &"")


func test_la_guia_sigue_lo_que_hace_el_alumno_con_las_manos_sin_pulsar_nada() -> void:
	var mesa := _mesa(ConfiguracionRutina.GUIA_COMPLETA)
	assert_eq(mesa.paso_guia(), GuiaRutina.PASO_MEZCLAR)
	# Echa la base y el endurecedor en el vaso: ahora toca medir la viscosidad.
	mesa.vaso().base_ml = 240.0
	mesa.vaso().endurecedor_ml = 80.0
	mesa.procesar(0.11, [])
	assert_eq(mesa.paso_guia(), GuiaRutina.PASO_VISCOSIDAD)
	assert_eq((mesa.get_node("Mesa/Cuadro/GuiaTitulo") as Label3D).text, "VISCOSIDAD")
	# Vierte el vaso en el depósito de la pistola (sin haber medido: no bloquea, pero la guía sigue pidiendo la medida).
	var boca := mesa.pose_boca_deposito().origin + Vector3(0.0, 0.04, 0.0)
	GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 140.0, boca, 20.0)
	mesa.procesar(0.11, [])
	assert_gt(mesa.deposito_ml(), 250.0, "se puede llenar el depósito antes de medir: la guía no obliga")
	assert_eq(mesa.paso_guia(), GuiaRutina.PASO_VISCOSIDAD, "pero sigue orientando hacia lo que falta")
