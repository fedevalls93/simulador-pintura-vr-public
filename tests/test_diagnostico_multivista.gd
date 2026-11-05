extends GutTest
## Diagnóstico del error de render multivista de las gafas
## (core/calidad/diagnostico_multivista.gd y biseccion_ajustes.gd) y comprobación
## de que en la escena principal nada que no sea la vista de las gafas se dibuja en
## multivista (ningún SubViewport con use_xr).

const ESCENA := preload("res://core/principal.tscn")
const TEXTO_MULTIVISTA := "Layers of our texture doesn't match view count for this framebuffer"

## Errores "salidos" hasta ahora (lo que contaría el registro).
var _errores: int = 0
## Qué sospechosos están quitados ahora.
var _quitados := {}
## Llamadas a quitar/poner, en orden: "-foveado", "+foveado"…
var _llamadas := PackedStringArray()


func before_each() -> void:
	_errores = 0
	_quitados.clear()
	_llamadas.clear()


func _sospechoso(nombre: String) -> Dictionary:
	var quitar := func() -> void:
		_quitados[nombre] = true
		_llamadas.append("-" + nombre)
	var poner := func() -> void:
		_quitados.erase(nombre)
		_llamadas.append("+" + nombre)
	return {"nombre": nombre, "quitar": quitar, "poner": poner}


## Avanza la bisección frame a frame; en cada frame sale el error salvo que esté
## quitado el culpable. Devuelve los frames que ha tardado.
func _ejecutar(biseccion: BiseccionAjustes, culpable: String, max_frames: int = 1000) -> int:
	for frame: int in max_frames:
		if biseccion.paso():
			return frame + 1
		if culpable.is_empty() or not _quitados.has(culpable):
			_errores += 1
	return -1


func _biseccion(nombres: Array[String]) -> BiseccionAjustes:
	var sospechosos: Array[Dictionary] = []
	for nombre: String in nombres:
		sospechosos.append(_sospechoso(nombre))
	return BiseccionAjustes.new(sospechosos, func() -> int: return _errores, 3, 10)


func test_encuentra_el_culpable_y_lo_deja_quitado() -> void:
	var b := _biseccion(["foveado", "MSAA", "paneles"])
	assert_gt(_ejecutar(b, "MSAA"), 0, "termina")
	assert_eq(b.estado, BiseccionAjustes.ESTADO_ENCONTRADO)
	assert_eq(b.culpable, "MSAA")
	assert_eq(_llamadas, PackedStringArray(["-foveado", "+foveado", "-MSAA"]),
		"el foveado se vuelve a poner; el MSAA se queda quitado; los paneles no se tocan")
	assert_eq(b.informe.size(), 3, "base + dos pruebas")
	assert_string_contains(b.informe[2], "sin MSAA: no sale")


func test_si_no_es_ninguno_lo_deja_todo_como_estaba() -> void:
	var b := _biseccion(["foveado", "MSAA"])
	_ejecutar(b, "")
	assert_eq(b.estado, BiseccionAjustes.ESTADO_NINGUNO)
	assert_eq(b.culpable, "")
	assert_true(_quitados.is_empty(), "todo vuelve a estar puesto")
	assert_eq(_llamadas, PackedStringArray(["-foveado", "+foveado", "-MSAA", "+MSAA"]))


func test_error_intermitente_no_toca_nada() -> void:
	var b := _biseccion(["foveado"])
	# El error ya no sale: durante la base no se cuenta ninguno.
	for frame: int in 100:
		if b.paso():
			break
	assert_eq(b.estado, BiseccionAjustes.ESTADO_INTERMITENTE)
	assert_true(_llamadas.is_empty(), "no se ha quitado nada")


func test_dura_poco() -> void:
	# Base 30 frames + (10 + 30) por sospechoso: con 4 sospechosos, menos de 3 s a 72 Hz.
	var sospechosos: Array[Dictionary] = []
	for nombre: String in ["a", "b", "c", "d"]:
		sospechosos.append(_sospechoso(nombre))
	var b := BiseccionAjustes.new(sospechosos, func() -> int: return _errores,
		DiagnosticoMultivista.FRAMES_ASENTAR, DiagnosticoMultivista.FRAMES_MEDIDA)
	var frames := _ejecutar(b, "")
	assert_lt(frames, 72 * 3)


func test_sin_gafas_solo_describe_el_render() -> void:
	var registro := RegistroErrores.new()
	var diagnostico := DiagnosticoMultivista.new()
	diagnostico.buscar_culpable = true
	add_child_autofree(diagnostico)
	diagnostico.usar_registro(registro)
	registro.registrar("framebuffer_create_multipass", "rendering_device.cpp", 3682, TEXTO_MULTIVISTA)
	registro.procesar(0)
	assert_false(diagnostico.en_marcha(), "sin gafas (use_xr apagado) no se quita nada")


func test_otros_errores_no_lo_disparan() -> void:
	var registro := RegistroErrores.new()
	var diagnostico := DiagnosticoMultivista.new()
	diagnostico.buscar_culpable = true
	add_child_autofree(diagnostico)
	diagnostico.usar_registro(registro)
	registro.registrar("f", "x.cpp", 1, "otro error cualquiera")
	registro.procesar(0)
	assert_false(diagnostico.en_marcha())


func test_describe_la_escena_principal_y_sus_subviewports() -> void:
	var principal: Node = ESCENA.instantiate()
	(principal.get_node("InterfazSesion") as InterfazSesion).mostrar_panel_profesor = false
	add_child_autofree(principal)
	await wait_physics_frames(3)
	var diagnostico: DiagnosticoMultivista = Calidad.diagnostico_multivista()
	assert_not_null(diagnostico)
	var texto := diagnostico.estado_render()
	assert_string_contains(texto, "gafas: no")
	assert_string_contains(texto, "ventana: use_xr false")
	assert_string_contains(texto, "SubViewport", "los paneles de menú salen en la lista")
	var nombres := PackedStringArray()
	for s: Dictionary in diagnostico.sospechosos_actuales():
		nombres.append(s["nombre"])
	assert_has(nombres, "paneles de menú y otras vistas (SubViewport)")


func test_en_la_escena_principal_solo_la_ventana_usa_la_vista_de_las_gafas() -> void:
	# Lo único que se dibuja en multivista (los dos ojos a la vez) es la ventana
	# principal cuando hay gafas. Paneles de menú, ventana del profesor y cualquier
	# otra vista se dibujan en una sola vista, sin 3D si no lo necesitan y sin
	# sombreado variable (VRS).
	var principal: Node = ESCENA.instantiate()
	add_child_autofree(principal)
	await wait_physics_frames(3)
	var vistas := get_tree().root.find_children("*", "SubViewport", true, false)
	assert_gt(vistas.size(), 0)
	for nodo: Node in vistas:
		var vista := nodo as SubViewport
		var ruta := str(get_tree().root.get_path_to(vista))
		assert_false(vista.use_xr, "%s no debe dibujarse en multivista" % ruta)
		assert_eq(vista.vrs_mode, Viewport.VRS_DISABLED, "%s sin VRS" % ruta)
	for panel: Node in get_tree().get_nodes_in_group(PanelMenu3D.GRUPO):
		assert_true((panel as PanelMenu3D).viewport.disable_3d, "los paneles de menú son solo 2D")
	assert_false(get_viewport().use_xr, "sin gafas, tampoco la ventana")


func test_pausar_el_redibujado_del_panel() -> void:
	var panel := PanelMenu3D.new()
	add_child_autofree(panel)
	panel.establecer_frecuencia_redibujado(36.0)
	panel.pausar_redibujado(true)
	assert_true(panel.redibujado_pausado())
	assert_eq(panel.viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED)
	panel.enviar_movimiento(Vector2(10, 10), false)
	assert_eq(panel.viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED,
		"un evento del puntero no lo despierta mientras está en pausa")
	panel.pausar_redibujado(false)
	assert_eq(panel.viewport.render_target_update_mode, SubViewport.UPDATE_ONCE,
		"vuelve a su frecuencia de redibujado")
