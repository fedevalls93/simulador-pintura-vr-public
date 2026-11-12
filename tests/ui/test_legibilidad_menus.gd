extends GutTest
## Legibilidad de TODOS los menús en las gafas (tests/ui/recorrido_menus.gd: pasos del menú,
## práctica rápida, resultados, tutorial, pausa, menú de mano y portada): con la distancia
## real de cada panel a los ojos, el texto, los títulos y los botones cumplen los mínimos de
## data/legibilidad/por_defecto.tres, ningún texto se corta y hay un 5 % de aire hasta el
## borde de su cuadro. Lo mismo, con tabla, en tools/comprobar_menus.sh.

const Recorrido := preload("res://tests/ui/recorrido_menus.gd")
const Legibilidad := preload("res://tests/ui/legibilidad_menus.gd")
const Encaje := preload("res://tests/ui/encaje_menus.gd")

var _recorrido: Node = null
var _criterios: ConfiguracionLegibilidad = null


func before_all() -> void:
	_criterios = ConfiguracionLegibilidad.por_defecto()
	_recorrido = Recorrido.new()
	add_child(_recorrido)
	await _recorrido.montar()


func after_all() -> void:
	_recorrido.desmontar()
	remove_child(_recorrido)
	_recorrido.queue_free()
	_recorrido = null


func test_los_minimos_de_data_son_validos() -> void:
	assert_eq(_criterios.validar(), PackedStringArray())
	assert_eq(_criterios.texto_min_grados, 1.0, "texto normal: 1°")
	assert_eq(_criterios.titulo_min_grados, 1.5, "títulos: 1,5°")
	assert_eq(_criterios.boton_alto_min_grados, 2.5, "botones: 2,5°")
	assert_eq(_criterios.margen_texto_min_fraccion, 0.05, "aire hasta el borde: 5 %")


func test_el_angulo_visual_es_el_de_la_geometria() -> void:
	# 1 cm visto a 57,3 cm son ≈ 1°.
	assert_almost_eq(ConfiguracionLegibilidad.angulo_grados(0.01, 0.573), 1.0, 0.01)


func test_todos_los_menus_cumplen_los_minimos_de_legibilidad() -> void:
	var comprobados := 0
	for id in Recorrido.ids():
		var m: Dictionary = await _recorrido.mostrar(id)
		var panel: PanelMenu3D = m["panel"]
		var distancia := Legibilidad.distancia_ojos_m(id, panel, _recorrido.principal, _criterios)
		var problemas := Legibilidad.problemas(m["raiz"], panel, distancia, _criterios)
		assert_eq(problemas, PackedStringArray(), "%s (a %.2f m)" % [m["nombre"], distancia])
		var filas := Legibilidad.medir(m["raiz"], panel, distancia, _criterios)
		assert_gt(filas.size(), 2, "%s: se han medido sus textos y botones" % m["nombre"])
		comprobados += 1
	assert_eq(comprobados, Recorrido.ids().size(), "todos los menús")


## Si algo no cumpliera, el comprobador lo diría: un texto diminuto o un botón bajo se detectan.
func test_el_comprobador_detecta_un_texto_pequeno_y_un_boton_bajo() -> void:
	var m: Dictionary = await _recorrido.mostrar(&"pausa_inicio")
	var panel: PanelMenu3D = m["panel"]
	var raiz: Control = m["raiz"]
	var distancia := Legibilidad.distancia_ojos_m(&"pausa_inicio", panel, _recorrido.principal, _criterios)
	var etiqueta := Label.new()
	etiqueta.text = "Texto diminuto"
	etiqueta.add_theme_font_size_override("font_size", 8)
	var boton := Button.new()
	boton.text = "Bajo"
	boton.add_theme_font_size_override("font_size", 10)
	boton.custom_minimum_size = Vector2(200.0, 20.0)
	for estado in ["normal", "hover", "pressed", "disabled"]:
		boton.add_theme_stylebox_override(estado, TemaIndustrial.caja(Color.GRAY, Color.TRANSPARENT, 0, 2, 0.0, 0.0))
	var caja := VBoxContainer.new()
	caja.add_child(etiqueta)
	caja.add_child(boton)
	m["marco"].contenido.add_child(caja)
	await get_tree().process_frame
	await get_tree().process_frame
	var problemas := Legibilidad.problemas(raiz, panel, distancia, _criterios)
	caja.queue_free()
	var texto := "\n".join(problemas)
	assert_string_contains(texto, "Texto diminuto", "se ve el texto pequeño")
	assert_string_contains(texto, "alto del botón", "se ve el botón bajo")


func test_el_comprobador_detecta_texto_pegado_al_borde() -> void:
	var m: Dictionary = await _recorrido.mostrar(&"pausa_inicio")
	var panel: PanelMenu3D = m["panel"]
	var distancia := Legibilidad.distancia_ojos_m(&"pausa_inicio", panel, _recorrido.principal, _criterios)
	var tarjeta := PanelContainer.new()
	tarjeta.add_theme_stylebox_override("panel", TemaIndustrial.caja(TemaIndustrial.SUPERFICIE, Color.TRANSPARENT, 0, 4, 0.0, 0.0))
	tarjeta.custom_minimum_size = Vector2(300.0, 200.0)
	var etiqueta := ComponentesUI.etiqueta("Pegado al borde", "")
	tarjeta.add_child(etiqueta)
	m["marco"].contenido.add_child(tarjeta)
	await get_tree().process_frame
	await get_tree().process_frame
	var problemas := Legibilidad.problemas(m["raiz"], panel, distancia, _criterios)
	tarjeta.queue_free()
	assert_string_contains("\n".join(problemas), "Pegado al borde", "el texto sin aire se detecta")
