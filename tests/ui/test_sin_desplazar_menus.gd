extends GutTest
## Ninguna pantalla debe necesitar desplazarse: cada menú se ve entero, a la vez, en su panel
## (tools/comprobar_menus.sh lo imprime). Las pocas que no caben ni a 60° × 45° están en
## Encaje.NO_CABEN con su motivo; el desplazamiento solo queda como red de seguridad.
## Cada panel cabe en 60° de ancho × 45° de alto a su distancia (más no se ve sin girar la cabeza).

const Recorrido := preload("res://tests/ui/recorrido_menus.gd")
const Encaje := preload("res://tests/ui/encaje_menus.gd")
const Legibilidad := preload("res://tests/ui/legibilidad_menus.gd")

## Lo máximo que puede ocupar un panel en la vista del alumno (°).
const ANCHO_MAX_GRADOS := 60.0
const ALTO_MAX_GRADOS := 45.0

var _recorrido: Node = null


func before_all() -> void:
	_recorrido = Recorrido.new()
	add_child(_recorrido)
	await _recorrido.montar()


func after_all() -> void:
	_recorrido.desmontar()
	remove_child(_recorrido)
	_recorrido.queue_free()
	_recorrido = null


func test_ninguna_pantalla_necesita_desplazarse() -> void:
	for id in Recorrido.ids():
		var m: Dictionary = await _recorrido.mostrar(id)
		assert_eq(Encaje.problemas_de_desplazamiento(m["raiz"], id), PackedStringArray(),
				"%s se ve entera, sin desplazar" % m["nombre"])


func test_las_pantallas_que_no_caben_estan_documentadas() -> void:
	for id: StringName in Encaje.NO_CABEN:
		assert_true(Recorrido.MENUS.has(id), "«%s» existe en el recorrido" % id)
		assert_gt(String(Encaje.NO_CABEN[id]).length(), 20, "«%s» dice qué contiene" % id)
	assert_lt(Encaje.NO_CABEN.size(), Recorrido.MENUS.size() / 2, "son la excepción, no la regla")


func test_cada_panel_cabe_en_60_por_45_grados_a_su_distancia() -> void:
	var criterios := ConfiguracionLegibilidad.por_defecto()
	for id in Recorrido.ids():
		var m: Dictionary = await _recorrido.mostrar(id)
		var panel: PanelMenu3D = m["panel"]
		var distancia := Legibilidad.distancia_ojos_m(id, panel, _recorrido.principal, criterios)
		var escala := panel.global_transform.basis.x.length()
		var ancho := ConfiguracionLegibilidad.angulo_grados(panel.tamano_m.x * escala, distancia)
		var alto := ConfiguracionLegibilidad.angulo_grados(panel.tamano_m.y * escala, distancia)
		assert_lte(ancho, ANCHO_MAX_GRADOS + 0.01, "%s: %.1f° de ancho a %.2f m" % [m["nombre"], ancho, distancia])
		assert_lte(alto, ALTO_MAX_GRADOS + 0.01, "%s: %.1f° de alto a %.2f m" % [m["nombre"], alto, distancia])


func test_el_comprobador_detecta_una_pantalla_que_necesita_desplazarse() -> void:
	var marco := MarcoMenu.new("Prueba")
	marco.theme = TemaIndustrial.tema()
	marco.custom_minimum_size = Vector2(600.0, 400.0)
	marco.size = Vector2(600.0, 400.0)
	add_child_autofree(marco)
	for k in 20:
		marco.contenido.add_child(ComponentesUI.boton("Botón %d" % k))
	await wait_process_frames(3)
	var faltas := Encaje.problemas_de_desplazamiento(marco, &"")
	assert_gt(faltas.size(), 0, "veinte botones no caben en 400 px: tiene que avisar")
	assert_string_contains(faltas[0], "necesita desplazarse")


func test_una_pantalla_que_cabe_no_da_aviso() -> void:
	var marco := MarcoMenu.new("Prueba")
	marco.theme = TemaIndustrial.tema()
	marco.size = Vector2(600.0, 700.0)
	add_child_autofree(marco)
	marco.contenido.add_child(ComponentesUI.boton("Uno"))
	await wait_process_frames(3)
	assert_eq(Encaje.problemas_de_desplazamiento(marco, &""), PackedStringArray())


func test_una_excepcion_que_ya_cabe_hay_que_quitarla() -> void:
	var marco := MarcoMenu.new("Prueba")
	marco.theme = TemaIndustrial.tema()
	marco.size = Vector2(600.0, 700.0)
	add_child_autofree(marco)
	marco.contenido.add_child(ComponentesUI.boton("Uno"))
	await wait_process_frames(3)
	var faltas := Encaje.problemas_de_desplazamiento(marco, &"resultados")
	assert_gt(faltas.size(), 0, "«resultados» está en NO_CABEN: si cupiera, el comprobador lo dice")
