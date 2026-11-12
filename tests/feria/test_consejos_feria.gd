extends GutTest
## ConsejosFeria (feria/consejos_feria.gd): los 2-3 consejos cortos salen de la evaluación que ya
## existe (Recomendaciones) y se dicen con los textos de data/feria/.

var _config: ConfiguracionFeria
var _criterios: CriteriosEvaluacion
var _pieza: FichaPieza
var _producto: FichaProducto


func before_each() -> void:
	_config = ConfiguracionFeria.por_defecto()
	_pieza = Fichas.pieza(_config.pieza_id)
	_producto = Fichas.producto(_config.producto_id)
	_criterios = Fichas.criterios_con_dificultad(_pieza.criterios_evaluacion_id, _config.dificultad_id)
	_criterios.velocidad_correcta_m_s = 0.4


## Un resultado correcto: nada que corregir.
func _bien() -> ResultadoEvaluacion:
	var r := ResultadoEvaluacion.new()
	r.nota = 8.5
	r.nota_maxima = 10.0
	r.espesor_medio_um = _pieza.objetivo_seco_um(_producto)
	r.distancia_media_m = (_criterios.distancia_optima_min_m + _criterios.distancia_optima_max_m) * 0.5
	r.distancia_desviacion_m = 0.0
	r.velocidad_media_m_s = _criterios.velocidad_correcta_m_s
	r.angulo_medio_grados = 0.0
	r.solape_medio_pct = _criterios.solape_objetivo_pct
	return r


func _consejos(r: ResultadoEvaluacion) -> PackedStringArray:
	return ConsejosFeria.para(r, _config, _criterios, _pieza, _producto)


func test_sin_fallos_un_consejo_de_animo() -> void:
	assert_eq(_consejos(_bien()), PackedStringArray([_config.consejo_todo_bien]))


func test_te_acercaste_demasiado() -> void:
	var r := _bien()
	r.distancia_media_m = _criterios.distancia_optima_min_m * 0.5
	assert_eq(_consejos(r)[0], _config.consejos["distancia_cerca"])


func test_demasiado_lejos() -> void:
	var r := _bien()
	r.distancia_media_m = _criterios.distancia_optima_max_m * 1.8
	assert_eq(_consejos(r)[0], _config.consejos["distancia_lejos"])


func test_pasadas_muy_rapidas_y_muy_lentas() -> void:
	var r := _bien()
	r.velocidad_media_m_s = _criterios.velocidad_optima_max_m_s * 2.0
	assert_eq(_consejos(r)[0], _config.consejos["velocidad_rapida"])
	r.velocidad_media_m_s = _criterios.velocidad_optima_min_m_s * 0.3
	assert_eq(_consejos(r)[0], _config.consejos["velocidad_lenta"])


func test_zonas_sin_cubrir_y_con_exceso() -> void:
	var r := _bien()
	r.porcentaje_sin_cubrir = 25.0
	assert_eq(_consejos(r)[0], _config.consejos["sin_cubrir"])
	r.porcentaje_sin_cubrir = 0.0
	r.porcentaje_sobrecargado = 25.0
	assert_eq(_consejos(r)[0], _config.consejos["exceso"])


func test_un_defecto_usa_su_texto_o_el_generico() -> void:
	var r := _bien()
	r.defectos = [{"tipo": "descuelgue", "causa": "te paraste", "severidad": 1.0}]
	assert_eq(_consejos(r)[0], _config.consejos["defecto_descuelgue"])
	r.defectos = [{"tipo": "piel_de_naranja", "causa": "lejos", "severidad": 1.0}]
	assert_eq(_consejos(r)[0], _config.consejos["defecto"], "sin texto propio, el de «defecto»")


func test_como_mucho_los_consejos_pedidos_y_lo_que_mas_fallo_primero() -> void:
	var r := _bien()
	r.distancia_media_m = _criterios.distancia_optima_min_m * 0.4
	r.velocidad_media_m_s = _criterios.velocidad_optima_max_m_s * 3.0
	r.porcentaje_sin_cubrir = 30.0
	r.porcentaje_sobrecargado = 12.0
	r.angulo_medio_grados = _criterios.angulo_maximo_grados * 3.0
	r.arranques_sobre_pieza = 4
	var consejos := _consejos(r)
	assert_eq(consejos.size(), _config.consejos_max)
	var recomendaciones := Recomendaciones.generar(r, _criterios, _pieza, _producto)
	assert_eq(consejos[0], ConsejosFeria.texto_de(str(recomendaciones[0]["clave"]), _config),
			"el primero es el más importante de la evaluación")
	for consejo in consejos:
		assert_false(consejo.is_empty())
	var vistos := {}
	for consejo in consejos:
		assert_false(vistos.has(consejo), "sin repetidos")
		vistos[consejo] = true


func test_si_casi_no_ha_pintado_un_solo_consejo() -> void:
	var r := _bien()
	r.nota = 0.2
	r.porcentaje_sin_cubrir = 100.0
	assert_eq(_consejos(r), PackedStringArray([_config.consejo_sin_pintar]))
	assert_eq(ConsejosFeria.para(null, _config, _criterios, _pieza, _producto), PackedStringArray([_config.consejo_sin_pintar]))


func test_nota_100() -> void:
	var r := ResultadoEvaluacion.new()
	r.nota = 7.26
	r.nota_maxima = 10.0
	assert_eq(ConsejosFeria.nota_100(r), 73)
	assert_eq(ConsejosFeria.nota_100(null), 0)
	r.nota_maxima = 0.0
	assert_eq(ConsejosFeria.nota_100(r), 0)


func test_la_clave_de_cada_recomendacion_viene_en_la_evaluacion() -> void:
	var r := _bien()
	r.distancia_media_m = _criterios.distancia_optima_min_m * 0.5
	for recomendacion in Recomendaciones.generar(r, _criterios, _pieza, _producto):
		assert_true(recomendacion.has("clave"))
		assert_false(str(recomendacion["clave"]).is_empty())
