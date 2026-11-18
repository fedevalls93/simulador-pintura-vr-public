extends GutTest
## Coste de hilo principal de la mesa de preparación mientras se coge y se vierte (fase 3d; Fede notó que «al coger botes y verter bajan
## muchísimo los FPS» en las Pico). Monta la escena principal entera con el preset de las Pico y «Antes de pintar» abierto (Fácil: el
## peor caso, con cifras y columna iluminada), coge la lata de la base con gestos sintéticos, la vierte en el vaso, coge el vaso y lo
## vierte en la copa, y mide lo que tarda cada fotograma: la mesa (ControladorRutina.procesar, con todo lo que cuelga de sus señales:
## GestorSesion y el panel de «Antes de pintar») y el fotograma entero del árbol (tiempo de pared de un fotograma al siguiente, que incluye el
## panel de la interfaz al recolocar sus textos).
##
## Sin GPU: no mide el dibujo, solo la CPU. Los topes son holgados para máquinas lentas (una CPU de PC es unas 3–4 veces más rápida que
## la de las Pico: 1 ms aquí son ~3–4 ms allí, de los 13,9 ms de un fotograma a 72 Hz). Las cifras salen en el registro de GUT y se
## copian en docs/rendimiento.md («Mesa: coger y verter»).

const ESCENA := preload("res://core/principal.tscn")
const DT := 1.0 / 72.0
## Topes de la mesa por fotograma vertiendo (ms, CPU de PC): la media, el 95 % de los fotogramas y el peor (holgado: un fotograma suelto
## puede pararse por el sistema). Antes de los arreglos (18 nov 2026): media 3,1 ms, peor 10–11 ms.
const TOPE_MEDIA_MS := 0.5
const TOPE_P95_MS := 1.0
const TOPE_PEOR_MS := 6.0
## Tope del fotograma entero del árbol vertiendo, por encima del de estar quieto (ms).
const TOPE_FOTOGRAMA_EXTRA_MS := 1.5

var _preset_original: PresetCalidad


func before_all() -> void:
	_preset_original = Calidad.preset_actual


func after_all() -> void:
	Calidad.aplicar(_preset_original)
	GestorSesion.restablecer()


func _montar() -> Node3D:
	Calidad.aplicar(Calidad.cargar_preset(Calidad.PRESET_PICO))
	var vista := SubViewport.new()
	vista.size = Vector2i(320, 180)
	add_child_autofree(vista)
	var principal := ESCENA.instantiate()
	(principal.get_node("InterfazSesion") as InterfazSesion).mostrar_panel_profesor = false
	vista.add_child(principal)
	await get_tree().process_frame
	await get_tree().process_frame
	GestorSesion.descartar_intento_recuperable()
	GestorSesion.restablecer()
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.seleccionar_producto("imprimacion_epoxi")
	GestorSesion.establecer_dificultad("facil")
	(principal.get("interfaz") as InterfazSesion).menu.ir_a_paso(MenuSesion.PASO_EQUIPO)
	await get_tree().process_frame
	await get_tree().process_frame
	return principal


## Un fotograma: la mesa con las manos dadas (medida) y un fotograma del árbol (tiempo de pared hasta el siguiente fotograma: incluye el
## panel de la interfaz al recolocar sus textos). Devuelve [ms de la mesa, ms del fotograma].
func _fotograma(mesa: ControladorRutina, entradas: Array) -> Array:
	var inicio := Time.get_ticks_usec()
	mesa.procesar(DT, entradas)
	var ms_mesa := (Time.get_ticks_usec() - inicio) / 1000.0
	await get_tree().process_frame
	return [ms_mesa, (Time.get_ticks_usec() - inicio) / 1000.0]


## Lleva un objeto cogido con la mano derecha a una pose (la del objeto) y lo mantiene `segundos`. Devuelve los costes de cada fotograma.
func _llevar(mesa: ControladorRutina, id: StringName, objetivo: Transform3D, segundos: float) -> Array:
	var desfase := mesa.objeto(id).desfase
	var mano := objetivo * desfase.affine_inverse()
	var costes: Array = []
	for k in roundi(segundos / DT):
		costes.append(await _fotograma(mesa, [EntradaMano.crear(&"derecha", mano, 1.0), EntradaMano.crear(&"izquierda", Transform3D.IDENTITY)]))
	return costes


func _coger(mesa: ControladorRutina, id: StringName) -> void:
	var punto := mesa.pose_objeto(id) * mesa.objeto(id).punto_agarre
	var pose := Transform3D(Basis.IDENTITY, punto)
	await _fotograma(mesa, [EntradaMano.crear(&"derecha", pose, 0.0)])
	await _fotograma(mesa, [EntradaMano.crear(&"derecha", pose, 1.0)])


func _resumen(costes: Array) -> Dictionary:
	var mesa_total := 0.0
	var mesa_peor := 0.0
	var arbol_total := 0.0
	for c: Array in costes:
		mesa_total += float(c[0])
		mesa_peor = maxf(mesa_peor, float(c[0]))
		arbol_total += float(c[1])
	var n := maxf(costes.size(), 1)
	var mesa := []
	for c: Array in costes:
		mesa.append(float(c[0]))
	mesa.sort()
	var p95: float = mesa[mini(int(mesa.size() * 0.95), mesa.size() - 1)] if not mesa.is_empty() else 0.0
	return {"mesa_media_ms": mesa_total / n, "mesa_p95_ms": p95, "mesa_peor_ms": mesa_peor, "fotograma_medio_ms": arbol_total / n}


func test_coger_y_verter_no_dispara_el_coste_del_fotograma() -> void:
	var principal := await _montar()
	var mesa := principal.get("rutina") as ControladorRutina
	assert_true(mesa.abierta, "«Antes de pintar» enseña la mesa")
	if not mesa.abierta:
		return
	var cfg := mesa.configuracion
	# Las manos las dan los gestos sintéticos de este test (no las del rig, que la mesa también leería cada fotograma).
	mesa.establecer_fuente_manos(null)
	# Quieto: la referencia.
	var quieto: Array = []
	for k in 60:
		quieto.append(await _fotograma(mesa, [EntradaMano.crear(&"derecha", Transform3D.IDENTITY), EntradaMano.crear(&"izquierda", Transform3D.IDENTITY)]))
	# Coger la lata de la base y verterla en el vaso (2 s a 80°).
	var id := ControladorRutina.ID_LATA_BASE
	await _coger(mesa, id)
	var lata := mesa.objeto(id)
	var inclinada := Basis(Vector3.BACK, -deg_to_rad(80.0))
	var forma := mesa.forma_recipiente(id)
	var pico := Vertido.punto_pico(Transform3D(inclinada, Vector3.ZERO), forma.x, forma.y)
	var vertiendo := await _llevar(mesa, id, Transform3D(inclinada, mesa.centro_vaso() + Vector3(0.0, 0.16, 0.0) - pico), 2.0)
	assert_gt(float(mesa.mezcla()["base"]), 20.0, "se ha vertido de verdad")
	var q := _resumen(quieto)
	var v := _resumen(vertiendo)
	gut.p("Quieto: %s" % str(q))
	gut.p("Vertiendo la lata: %s" % str(v))
	assert_lt(v.mesa_media_ms, TOPE_MEDIA_MS, "la mesa vertiendo, de media")
	assert_lt(v.mesa_p95_ms, TOPE_P95_MS, "la mesa vertiendo, el 95 % de los fotogramas")
	assert_lt(v.mesa_peor_ms, TOPE_PEOR_MS, "la mesa vertiendo, el peor fotograma")
	assert_lt(v.fotograma_medio_ms - q.fotograma_medio_ms, TOPE_FOTOGRAMA_EXTRA_MS, "verter no sube el fotograma entero")
	# Suelta la lata (vuelve a su sitio) y espera.
	for k in roundi((cfg.segundos_volver_al_sitio + 0.1) / DT):
		await _fotograma(mesa, [EntradaMano.crear(&"derecha", Transform3D.IDENTITY, 0.0)])
	# Tapa el orificio de la copa con la izquierda, coge el vaso y viértelo en la copa (otra vez el sistema de vertido).
	var vaso_id := ControladorRutina.ID_VASO
	await _coger(mesa, vaso_id)
	var forma_vaso := mesa.forma_recipiente(vaso_id)
	var inclinado := Basis(Vector3.BACK, -deg_to_rad(130.0))
	var pico_vaso := Vertido.punto_pico(Transform3D(inclinado, Vector3.ZERO), forma_vaso.x, forma_vaso.y)
	var mano_vaso := Transform3D(inclinado, mesa.boca_copa() + Vector3(0.0, 0.05, 0.0) - pico_vaso) * mesa.objeto(vaso_id).desfase.affine_inverse()
	var tapando := Transform3D(Basis.IDENTITY, mesa.orificio_copa())
	var copa: Array = []
	for k in roundi(2.0 / DT):
		copa.append(await _fotograma(mesa, [EntradaMano.crear(&"derecha", mano_vaso, 1.0), EntradaMano.crear(&"izquierda", tapando)]))
	var c := _resumen(copa)
	gut.p("Vertiendo el vaso en la copa: %s · en la copa %.0f ml" % [str(c), mesa.copa().nivel_ml()])
	assert_gt(mesa.copa().nivel_ml(), 5.0, "el vaso vierte en la copa")
	assert_lt(c.mesa_media_ms, TOPE_MEDIA_MS)
	assert_lt(c.mesa_p95_ms, TOPE_P95_MS)
	assert_lt(c.mesa_peor_ms, TOPE_PEOR_MS)
	assert_lt(c.fotograma_medio_ms - q.fotograma_medio_ms, TOPE_FOTOGRAMA_EXTRA_MS)
