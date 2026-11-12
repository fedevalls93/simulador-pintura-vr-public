extends GutTest
## El rayo apunta donde se activa: para cada panel (todos los menús de tests/ui/recorrido_menus.gd,
## con los paneles flotantes a la resolución reducida de las Pico) se lanza un rayo oblicuo, como
## el de un mando, al centro de cada botón y se comprueba que el que se pulsa es ESE botón y no
## otro. Y el botón de menú y Atrás cierran la pausa sin apuntar. La pausa que se abre al quitarse
## las gafas está en tests/ui/test_pausa_gafas_puntero.gd.

const Recorrido := preload("res://tests/ui/recorrido_menus.gd")
## Desde dónde sale el rayo: delante del panel, algo a un lado y por encima (m).
const DESDE_M := Vector3(0.12, 0.08, 0.9)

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


func _interfaz() -> InterfazSesion:
	return _recorrido.interfaz


func _rig() -> RigAlumno:
	return _recorrido.principal.get("rig")


## Botones que se pueden apuntar: visibles, activos y con el centro a la vista (no tapado por
## el borde de una lista desplazable).
func _botones_apuntables(raiz: Control) -> Array[BaseButton]:
	var salida: Array[BaseButton] = []
	for nodo in raiz.find_children("*", "BaseButton", true, false):
		var boton := nodo as BaseButton
		if boton == null or not boton.is_visible_in_tree() or boton.disabled or boton.size.x < 1.0:
			continue
		var centro := boton.get_global_rect().get_center()
		var a_la_vista := true
		var padre := boton.get_parent()
		while padre != null and padre != raiz.get_parent():
			if padre is ScrollContainer and not (padre as ScrollContainer).get_global_rect().has_point(centro):
				a_la_vista = false
			padre = padre.get_parent()
		if a_la_vista:
			salida.append(boton)
	return salida


## Rayo desde delante del panel (oblicuo) al punto de la interfaz `centro` (px de la maqueta).
func _rayo_al_pixel(panel: PanelMenu3D, centro: Vector2) -> Array:
	var maqueta := Vector2(panel.tamano_maqueta())
	var local := Vector3((centro.x / maqueta.x - 0.5) * panel.tamano_m.x, (0.5 - centro.y / maqueta.y) * panel.tamano_m.y, 0.0)
	var objetivo := panel.global_transform * local
	var origen := panel.global_transform * (local + DESDE_M)
	return [origen, (objetivo - origen).normalized()]


## Botones que ya escuchan su «apretado» (button_down) -> se apuntan en _apretados.
var _escuchados: Dictionary = {}
var _apretados: Array[BaseButton] = []


func _escuchar(raiz: Control) -> void:
	for nodo in raiz.find_children("*", "BaseButton", true, false):
		var boton := nodo as BaseButton
		if boton != null and not _escuchados.has(boton.get_instance_id()):
			_escuchados[boton.get_instance_id()] = true
			boton.button_down.connect(func() -> void: _apretados.append(boton))


## Apunta al centro de cada botón del panel, aprieta, y mira qué botones han recibido el
## «apretado». Se suelta fuera para no activar nada. Devuelve cuántos botones se han probado.
func _pulsar_cada_boton(panel: PanelMenu3D, raiz: Control, nombre: String) -> int:
	var probados := 0
	_escuchar(raiz)
	for boton in _botones_apuntables(raiz):
		_apretados.clear()
		var rayo := _rayo_al_pixel(panel, boton.get_global_rect().get_center())
		var puntero := PunteroMenu.new()
		var impacto := puntero.actualizar(get_tree(), rayo[0], rayo[1])
		var texto := _texto(boton)
		assert_false(impacto.is_empty(), "%s: el rayo corta el panel (botón «%s»)" % [nombre, texto])
		if impacto.is_empty():
			continue
		assert_eq(puntero.panel, panel, "%s: el rayo llega a su panel y no a otro" % nombre)
		await get_tree().process_frame
		puntero.pulsar(true)
		# Se suelta fuera del botón (primero se arrastra fuera) para que no llegue a activarse.
		panel.enviar_movimiento(Vector2(-1000.0, -1000.0), true)
		panel.enviar_boton(Vector2(-1000.0, -1000.0), false)
		puntero.pulsado = false
		panel.enviar_salida()
		assert_eq(_apretados.size(), 1, "%s: el rayo al centro de «%s» aprieta un solo botón (apretados: %s)" % [
				nombre, texto, _apretados.map(func(b: BaseButton) -> String: return _texto(b))])
		if _apretados.size() == 1:
			assert_eq(_apretados[0], boton, "%s: se aprieta «%s» y no «%s»" % [nombre, texto, _texto(_apretados[0])])
		probados += 1
	return probados


func _texto(boton: BaseButton) -> String:
	return (boton as Button).text if boton is Button else String(boton.name)


func test_el_rayo_al_centro_de_cada_boton_aprieta_ese_boton_en_todos_los_menus() -> void:
	var total := 0
	for id in Recorrido.ids():
		var m: Dictionary = await _recorrido.mostrar(id)
		var panel: PanelMenu3D = m["panel"]
		# La portada se coloca lejos y con animación de entrada: se la deja visible y quieta.
		panel.interactivo = true
		var n := await _pulsar_cada_boton(panel, m["raiz"], m["nombre"])
		assert_gt(n, 0, "%s: se ha probado algún botón" % m["nombre"])
		total += n
	assert_gt(total, 60, "se han probado muchos botones")


## Los paneles flotantes se dibujan con el 75 % de los píxeles (Pico): el rayo tiene que
## acertar igual que a resolución completa (antes caía al 75 % del sitio).
func test_la_pausa_acierta_con_la_resolucion_reducida_y_con_la_completa() -> void:
	for escala in [0.75, 1.0]:
		var m: Dictionary = await _recorrido.mostrar(&"pausa_inicio")
		var panel: PanelMenu3D = m["panel"]
		var maqueta := panel.tamano_maqueta()
		panel.establecer_resolucion(Vector2i(roundi(maqueta.x * escala), roundi(maqueta.y * escala)))
		await get_tree().process_frame
		var n := await _pulsar_cada_boton(panel, m["raiz"], "Pausa a %d %%" % roundi(escala * 100.0))
		assert_gte(n, 5, "pausa a %d %%: botones probados" % roundi(escala * 100.0))
	# Se deja como en las Pico, para los demás tests.
	var pausa := _interfaz().panel_pausa
	pausa.establecer_resolucion(Vector2i(roundi(pausa.tamano_maqueta().x * 0.75), roundi(pausa.tamano_maqueta().y * 0.75)))


# --- Red de seguridad: cerrar la pausa sin apuntar ----------------------------------------------

func test_el_boton_de_menu_y_atras_cierran_la_pausa_sin_apuntar() -> void:
	for cerrar in ["menu", "atras"]:
		await _recorrido.mostrar(&"pausa_inicio")
		assert_true(_interfaz().pausa_abierta())
		if cerrar == "menu":
			_interfaz().alternar_pausa()
		else:
			assert_true(_interfaz().atras(), "Atrás (B del mando) actúa en la pausa")
		assert_false(_interfaz().pausa_abierta(), "«%s» cierra la pausa (Continuar)" % cerrar)
		assert_false(GestorSesion.en_pausa(), "y la práctica sigue (motivos: %s)" % GestorSesion.motivo_pausa())


## El botón de menú del mando izquierdo llega a la pausa por el mapa de controles
## (data/controles/): lo mismo que hace el mando.
func test_el_boton_de_menu_del_mando_llega_a_la_pausa_por_el_mapa_de_controles() -> void:
	await _recorrido.mostrar(&"pausa_inicio")
	_recorrido.principal.call("_al_pedir_accion", MapaControles.ACCION_PAUSA)
	assert_false(_interfaz().pausa_abierta(), "el botón de menú cierra la pausa abierta")
	_recorrido.principal.call("_al_pedir_accion", MapaControles.ACCION_PAUSA)
	assert_true(_interfaz().pausa_abierta(), "y la abre")
	_recorrido.principal.call("_al_pedir_accion", MapaControles.ACCION_ATRAS)
	assert_false(_interfaz().pausa_abierta(), "Atrás en la pantalla de inicio de la pausa es Continuar")


## Aunque la pausa esté en Ajustes o en «¿Seguro?», el botón de menú la cierra del todo.
func test_el_boton_de_menu_cierra_la_pausa_desde_cualquier_pantalla() -> void:
	for id in [&"pausa_ajustes", &"pausa_confirmar"]:
		await _recorrido.mostrar(id)
		_interfaz().alternar_pausa()
		assert_false(_interfaz().pausa_abierta(), "%s: el botón de menú cierra la pausa" % id)
