extends GutTest
## El cartel de titulaciones de la pared izquierda de la cabina (booth/cartel_titulaciones.gd, data/cabina/cartel.tres): existe, su texto
## sale de data/, es UNA sola malla fusionada con material sin sombreado ni transparencia (sin luces ni sombras), se lee a 3 m con los
## mínimos de data/legibilidad/ calculados con la distancia real, tiene contraste alto y no tapa la puerta de personal, el panel de mandos ni
## el manómetro. Con la cabina sola (booth/cabina.tscn); el cartel en el modo feria está en tests/test_colocacion_cabina.gd.

const ESCENA_CABINA := preload("res://booth/cabina.tscn")
## Color aproximado de la pared de la cabina (chapa blanca horneada): contra él se mide el contraste cuando no hay tablero.
const PARED_CLARA := Color(0.8, 0.8, 0.8)

var _cabina: Cabina
var _cartel: CartelTitulaciones
var _ficha: FichaCartel
var _ficha_cabina: FichaCabina


func before_each() -> void:
	_cabina = ESCENA_CABINA.instantiate()
	add_child_autofree(_cabina)
	_cartel = _cabina.get_node("Cartel") as CartelTitulaciones
	_ficha = _cartel.ficha
	_ficha_cabina = FichaCabina.por_defecto()


func test_la_ficha_del_cartel_es_valida_y_cabe_en_su_pared() -> void:
	assert_eq(_ficha.validar(_ficha_cabina), PackedStringArray(), "dentro de la pared recta, sin tapar la puerta ni los mandos")


func test_el_cartel_existe_en_la_cabina_y_su_texto_sale_de_data() -> void:
	assert_not_null(_cartel, "la cabina lleva el cartel")
	var esperado: Array[String] = [_ficha.titulo]
	for titulacion in _ficha.titulaciones:
		esperado.append_array(titulacion.split("\n"))
	var dibujado: Array[String] = []
	for linea in _cartel.lineas_dibujadas:
		dibujado.append(String(linea["texto"]))
	assert_eq(dibujado, esperado, "una línea dibujada por cada línea de data/cabina/cartel.tres")
	assert_eq(_ficha.titulo, "IES la Vall d'Alba - Aeropuerto de Castellón")
	assert_eq(_ficha.titulaciones.size(), 4, "un ciclo de grado medio y tres de grado superior")
	assert_true(_ficha.titulaciones.has("GS Mantenimiento de Sistemas Electrónicos y Aviónicos de Aeronaves"))


func test_cambiar_los_textos_de_la_ficha_cambia_el_cartel() -> void:
	var otra := _ficha.duplicate() as FichaCartel
	otra.titulo = "OTRO CENTRO"
	otra.titulaciones = PackedStringArray(["UNA SOLA"])
	_cartel.ficha = otra
	_cartel.construir()
	var textos: Array[String] = []
	for linea in _cartel.lineas_dibujadas:
		textos.append(String(linea["texto"]))
	assert_eq(textos, ["OTRO CENTRO", "UNA SOLA"])


func test_es_una_sola_malla_sin_sombreado_ni_transparencia_ni_luces() -> void:
	var mallas := _cartel.find_children("*", "MeshInstance3D", true, false)
	assert_eq(mallas.size(), 1, "una sola malla fusionada")
	var malla := mallas[0] as MeshInstance3D
	assert_eq((malla.mesh as ArrayMesh).get_surface_count(), 1, "con una sola superficie")
	var material := malla.material_override as StandardMaterial3D
	assert_not_null(material)
	assert_eq(material.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED, "sin sombreado")
	assert_eq(material.transparency, BaseMaterial3D.TRANSPARENCY_DISABLED, "sin transparencia")
	assert_eq(malla.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no proyecta sombra")
	assert_eq(_cartel.find_children("*", "Light3D", true, false).size(), 0, "ni una luz")
	assert_eq(_cartel.find_children("*", "Label3D", true, false).size(), 0, "ni textos 3D que dibujar aparte")
	assert_lte(CosteEscena.contar(_cartel).triangulos, _ficha.triangulos_max, "dentro del presupuesto de triángulos")


func test_esta_en_la_pared_izquierda_la_contraria_a_la_de_los_menus() -> void:
	var interior := _cabina.obtener_aabb_interior()
	var punto := _cabina.obtener_punto_cartel()
	var pie := _cabina.obtener_punto_alumno()
	var izquierda := CalculoAnclaje.direccion_pared(pie, CalculoAnclaje.PARED_IZQUIERDA)
	var derecha := CalculoAnclaje.direccion_pared(pie, ConfiguracionAnclajes.por_defecto().pared_por_defecto)
	assert_gt(izquierda.dot(derecha), -1.001)
	assert_almost_eq(izquierda.dot(derecha), -1.0, 0.001, "los menús van en la pared contraria")
	var hacia_cartel := punto.origin - pie.origin
	hacia_cartel.y = 0.0
	assert_gt(hacia_cartel.normalized().dot(izquierda), 0.95, "desde donde empieza el alumno, el cartel queda a su izquierda")
	assert_almost_eq(punto.origin.z, interior.position.z, 0.001, "sobre el plano de la pared")
	assert_gt(punto.basis.z.dot(-izquierda), 0.999, "mira hacia el interior de la cabina")
	assert_almost_eq(punto.origin.y, _ficha.altura_centro_m, 0.001)
	assert_eq(_cabina.obtener_tamano_cartel_m(), _ficha.tamano_m)


func test_la_malla_cabe_en_el_tablero_y_pegada_a_la_pared() -> void:
	var caja := (_cartel.malla().mesh as ArrayMesh).get_aabb()
	var tablero := Rect2(-_ficha.tamano_m * 0.5, _ficha.tamano_m)
	assert_true(tablero.grow(0.0001).encloses(Rect2(Vector2(caja.position.x, caja.position.y), Vector2(caja.size.x, caja.size.y))),
			"las letras y la banda no se salen del tablero")
	assert_gte(caja.position.z, _ficha.separacion_pared_m - 0.0001, "no atraviesa la pared")
	assert_lte(caja.end.z, _ficha.separacion_pared_m + _ficha.grosor_m + 0.01, "casi plano")
	for linea in _cartel.lineas_dibujadas:
		assert_lte(float(linea["ancho_m"]), _ficha.tamano_m.x - 2.0 * _ficha.margen_m + 0.0001, "«%s» cabe a lo ancho con su margen" % linea["texto"])


func test_se_lee_a_la_distancia_real_y_a_3_m_con_los_minimos_de_legibilidad() -> void:
	var minimos := ConfiguracionLegibilidad.por_defecto()
	var ojos := _cabina.obtener_punto_alumno().origin + Vector3.UP * 1.6
	var centro := _cabina.obtener_punto_cartel().origin
	var real := ojos.distance_to(centro)
	var distancia := maxf(real, _ficha.distancia_lectura_max_m)
	gut.p("Cartel: %.2f m de los ojos del alumno (donde empieza) al centro; se comprueba a %.2f m." % [real, distancia])
	assert_gt(real, 1.5, "la pared está a unos 2 m")
	assert_lte(real, _ficha.distancia_lectura_max_m, "lo más lejos que se pide leerlo es a 3 m")
	for linea in _cartel.lineas_dibujadas:
		var minimo := minimos.titulo_min_grados if linea["es_titulo"] else minimos.texto_min_grados
		var angulo := ConfiguracionLegibilidad.angulo_grados(float(linea["alto_m"]), distancia)
		assert_gte(angulo, minimo, "«%s»: mayúsculas de %.1f cm a %.1f m = %.2f° (mínimo %.1f°)" % [linea["texto"], float(linea["alto_m"]) * 100.0, distancia, angulo, minimo])


func test_el_contraste_es_alto_y_los_colores_son_los_de_los_menus() -> void:
	# Sin tablero las letras van sobre la pared de la cabina (clara); con él, sobre su fondo.
	var fondo := _ficha.color_fondo if _ficha.mostrar_tablero else PARED_CLARA
	assert_gte(_contraste(_ficha.color_texto, fondo), 7.0, "letras y fondo con mucho contraste (WCAG AAA)")
	assert_gte(_contraste(_ficha.color_titulo, fondo), 7.0, "el título también")
	assert_true(_ficha.color_texto.is_equal_approx(TemaIndustrial.FONDO), "letras en el azul marino de los menús")
	assert_true(_ficha.color_titulo.is_equal_approx(TemaIndustrial.FONDO), "el título también")
	assert_true(_ficha.color_acento.is_equal_approx(TemaIndustrial.FONDO), "y la banda")
	assert_false(_ficha.mostrar_tablero, "sin tablero: directamente sobre la pared")


func test_los_ciclos_van_justificados_a_la_izquierda_y_el_titulo_centrado() -> void:
	assert_true(_ficha.ciclos_a_la_izquierda)
	var izquierda := -(_ficha.tamano_m.x * 0.5 - _ficha.margen_m)
	# El borde izquierdo de la tinta de cada ciclo: x del mínimo de la malla de su línea.
	var cartel := CartelTitulaciones.new()
	cartel.ficha = _ficha
	add_child_autofree(cartel)
	cartel.construir()
	var minimos: Array[float] = []
	var centro_titulo := INF
	for parte: Dictionary in cartel.partes():
		var malla := parte["malla"] as Mesh
		if malla is TextMesh:
			var caja := (parte["pose"] as Transform3D) * (malla as TextMesh).get_aabb()
			minimos.append(caja.position.x)
			if is_inf(centro_titulo):
				centro_titulo = caja.get_center().x
	assert_eq(minimos.size(), 5, "título y cuatro ciclos")
	assert_almost_eq(centro_titulo, 0.0, 0.01, "el título sigue centrado")
	for k in range(1, minimos.size()):
		assert_almost_eq(minimos[k], izquierda, 0.01, "el ciclo %d empieza en el borde izquierdo" % k)
	var centrado := _ficha.duplicate() as FichaCartel
	centrado.ciclos_a_la_izquierda = false
	cartel.ficha = centrado
	cartel.construir()
	var centros: Array[float] = []
	for parte: Dictionary in cartel.partes():
		if parte["malla"] is TextMesh:
			centros.append(((parte["pose"] as Transform3D) * (parte["malla"] as TextMesh).get_aabb()).get_center().x)
	for c in centros:
		assert_almost_eq(c, 0.0, 0.01, "con la opción apagada, todo centrado")


func test_es_negrita() -> void:
	assert_string_contains(_ficha.ruta_fuente, "700", "Barlow Condensed 700 (negrita), la de los títulos de los menús")
	assert_true(ResourceLoader.exists(_ficha.ruta_fuente))


func test_las_zonas_ocupadas_de_la_pared_quedan_fuera_del_cartel() -> void:
	var cartel := _ficha.huella()
	var puerta := _ficha_cabina.huella_puerta_personal()
	var mandos := _ficha_cabina.huella_panel_mandos()
	assert_false(cartel.intersects(puerta), "no tapa la puerta de personal")
	assert_false(cartel.intersects(mandos), "no tapa el panel de mandos ni el manómetro")
	assert_gte(cartel.position.x - mandos.end.x, 0.2, "con holgura al lado del panel de mandos")
	assert_lte(cartel.end.y, _ficha_cabina.altura_chaflan_m, "bajo el chaflán del techo")


## Contraste WCAG entre dos colores (relación de luminancias relativas).
func _contraste(a: Color, b: Color) -> float:
	var la := _luminancia(a)
	var lb := _luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _luminancia(c: Color) -> float:
	var canal := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(canal.call(c.r)) + 0.7152 * float(canal.call(c.g)) + 0.0722 * float(canal.call(c.b))
