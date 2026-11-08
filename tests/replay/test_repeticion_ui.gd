extends GutTest
## Los controles de la repetición (PanelRepeticion) y su enganche en la pantalla
## de resultados: cada defecto lleva al momento en que se produjo, el botón
## "Repetición" la abre desde el principio y, mientras está abierta, sus controles
## ocupan el sitio de los resultados. Se pulsan los botones de verdad, dentro de
## un panel del tamaño del de VR (1280 × 800 px).

const Ayudas := preload("res://tests/replay/ayudas_repeticion.gd")
const RESOLUCION_CPU := 16

var _mundo: SubViewport
var _vista: SubViewport
var _repeticion: Repeticion
var _grabacion: GrabacionRepeticion
var _resultado: ResultadoEvaluacionCompleto
var _resolucion_cpu := 0
## Se retiene el recurso de ajustes: si nadie lo usa, Godot lo descarga y al volver a
## cargarlo tendría otra vez la resolución de data/ (lenta en CPU).
var _ajustes_pintura: AjustesPintura


func before_all() -> void:
	_ajustes_pintura = AjustesPintura.por_defecto()
	_resolucion_cpu = _ajustes_pintura.resolucion_maxima_cpu
	_ajustes_pintura.resolucion_maxima_cpu = RESOLUCION_CPU


func after_all() -> void:
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	_ajustes_pintura = null
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_mundo = SubViewport.new()
	_mundo.own_world_3d = true
	add_child_autofree(_mundo)
	_repeticion = Repeticion.new()
	_mundo.add_child(_repeticion)
	var pistola := Fichas.pistola("hvlp_gravedad_1_3")
	var sitio := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 0.0))
	_grabacion = Ayudas.grabacion(Ayudas.recorrido_tipico(sitio, pistola), "panel_plano", sitio)
	_resultado = Ayudas.resultado(_grabacion.id_sesion, 3.0)
	_grabacion.anadir_resultado(_resultado)
	# Como si la práctica se acabara de grabar.
	_repeticion.grabador.ultima = _grabacion
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 800)
	add_child_autofree(_vista)


func after_each() -> void:
	if is_instance_valid(_repeticion):
		_repeticion.cerrar()


func _panel_suelto() -> PanelRepeticion:
	var raiz := Control.new()
	raiz.theme = TemaIndustrial.tema()
	raiz.size = Vector2(_vista.size)
	_vista.add_child(raiz)
	var panel := PanelRepeticion.new(_repeticion)
	raiz.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return panel


## Resultados en el menú de VR de verdad (MenuSesion), con este resultado.
func _menu_en_resultados() -> MenuSesion:
	GestorSesion.ultimo_resultado = _resultado
	var menu := MenuSesion.new()
	menu.size = Vector2(_vista.size)
	_vista.add_child(menu)
	GestorSesion.estado = GestorSesion.ESTADO_RESULTADOS
	GestorSesion.estado_cambiado.emit(GestorSesion.estado)
	return menu


func _cabe(control: Control) -> bool:
	return Rect2(Vector2.ZERO, Vector2(_vista.size)).encloses(control.get_global_rect())


func test_formatos() -> void:
	assert_eq(PanelRepeticion.texto_velocidad(0.25), "0,25×")
	assert_eq(PanelRepeticion.texto_velocidad(0.5), "0,5×")
	assert_eq(PanelRepeticion.texto_velocidad(1.0), "1×")
	assert_eq(PanelRepeticion.texto_velocidad(4.0), "4×")
	assert_eq(PanelRepeticion.reloj_decimas(83.27), "01:23,2")
	assert_eq(PanelRepeticion.reloj_decimas(-1.0), "00:00,0")


func test_controles_sin_repeticion_abierta() -> void:
	var panel := _panel_suelto()
	assert_true(panel.boton_reproducir.disabled)
	assert_eq(panel.botones_marca.size(), 0)
	assert_eq(panel.texto_estado(), "No hay ninguna repetición abierta.")


func test_controles_de_la_repeticion() -> void:
	var panel := _panel_suelto()
	assert_true(_repeticion.abrir(_grabacion))
	await wait_process_frames(2)
	var r := _repeticion.reproductor
	assert_false(panel.boton_reproducir.disabled)
	assert_string_contains(panel.etiqueta_titulo.text, "Alumna de Prueba")
	assert_string_contains(panel.etiqueta_titulo.text, "nota 6,4 / 10")
	assert_eq(panel.botones_velocidad.size(), _repeticion.ajustes.velocidades.size())
	assert_true((panel.botones_velocidad[1.0] as Button).button_pressed, "empieza a 1×")
	# Reproducir / pausa.
	panel.boton_reproducir.pressed.emit()
	assert_true(r.reproduciendo)
	assert_eq(panel.boton_reproducir.text, "PAUSA")
	panel.boton_reproducir.pressed.emit()
	assert_false(r.reproduciendo)
	assert_eq(panel.boton_reproducir.text, "REPRODUCIR")
	# Velocidad.
	(panel.botones_velocidad[2.0] as Button).pressed.emit()
	assert_eq(r.velocidad, 2.0)
	assert_true((panel.botones_velocidad[2.0] as Button).button_pressed)
	assert_false((panel.botones_velocidad[1.0] as Button).button_pressed)
	# Saltos.
	var salto := _repeticion.ajustes.salto_s
	panel.boton_adelante.pressed.emit()
	assert_almost_eq(r.tiempo_s, minf(r.inicio_s() + salto, r.fin_s()), 1e-6)
	panel.boton_atras.pressed.emit()
	assert_almost_eq(r.tiempo_s, r.inicio_s(), 1e-6)
	r.saltar_a(2.0)
	panel.boton_inicio.pressed.emit()
	assert_eq(r.tiempo_s, r.inicio_s())
	# Defectos: el que tiene momento lleva a él; el otro está desactivado.
	assert_eq(panel.botones_marca.size(), 2)
	assert_false(panel.botones_marca[0].disabled)
	assert_true(panel.botones_marca[1].disabled, "sin momento conocido no se puede ir")
	assert_string_contains((panel.botones_marca[0].find_child("Titulo", true, false) as Label).text, "1 · Descuelgue")
	panel.botones_marca[0].pressed.emit()
	assert_eq(r.marca_seleccionada, 0)
	assert_true(r.reproduciendo)
	assert_true(panel.botones_marca[0].button_pressed)
	# La línea de tiempo: pulsar en medio salta a la mitad de la práctica.
	var linea := panel.linea_tiempo
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = Vector2(linea.size.x / 2.0, linea.size.y / 2.0)
	linea._gui_input(clic)
	assert_almost_eq(r.tiempo_s, (r.inicio_s() + r.fin_s()) / 2.0, 0.05)
	var arrastre := InputEventMouseMotion.new()
	arrastre.button_mask = MOUSE_BUTTON_MASK_LEFT
	arrastre.position = Vector2(linea.size.x - linea.margen_px, 0.0)
	linea._gui_input(arrastre)
	assert_almost_eq(r.tiempo_s, r.fin_s(), 0.01, "arrastrando también")
	# Todo cabe en el panel de VR.
	for boton: Button in [panel.boton_cerrar, panel.boton_inicio, panel.boton_atras, panel.boton_reproducir,
			panel.boton_adelante] + panel.botones_velocidad.values():
		assert_true(_cabe(boton), "el botón '%s' cabe en el panel (%s)" % [boton.text, boton.get_global_rect()])
	# Cerrar.
	panel.boton_cerrar.pressed.emit()
	assert_false(_repeticion.esta_abierta())
	assert_true(panel.boton_reproducir.disabled)


func test_resultados_defecto_lleva_a_su_momento() -> void:
	var menu := _menu_en_resultados()
	await wait_process_frames(3)
	var pantalla := menu.pantalla_actual as PantallaResultados
	if pantalla != null:
		pantalla.completar_construccion()
	assert_not_null(pantalla)
	if pantalla == null:
		return
	assert_true(pantalla.boton_repeticion.visible)
	assert_false(pantalla.boton_repeticion.disabled, "hay grabación de esta práctica")
	assert_eq(pantalla.botones_defecto.size(), 2, "un botón por defecto")
	assert_false(pantalla.botones_defecto[0].disabled)
	assert_true(pantalla.botones_defecto[1].disabled, "sin momento conocido")
	for boton: Button in [pantalla.boton_repetir, pantalla.boton_espesor, pantalla.boton_repeticion]:
		assert_true(_cabe(boton), "el botón '%s' cabe en el panel (%s)" % [boton.text, boton.get_global_rect()])
	# Pulsar el defecto abre la repetición en su momento (unos segundos antes).
	pantalla.botones_defecto[0].pressed.emit()
	assert_true(_repeticion.esta_abierta())
	assert_eq(_repeticion.reproductor.marca_seleccionada, 0)
	assert_almost_eq(_repeticion.reproductor.tiempo_s,
			maxf(3.0 - _repeticion.ajustes.antelacion_defecto_s, _grabacion.inicio_s()), 1e-6)
	assert_true(pantalla.panel_repeticion.visible, "los controles sustituyen a los resultados")
	assert_false(pantalla.boton_acabado.visible)
	await wait_process_frames(3)
	var controles := pantalla.panel_repeticion
	for boton: Button in [controles.boton_cerrar, controles.boton_reproducir] + controles.botones_velocidad.values() \
			+ controles.botones_marca.slice(0, 1):
		assert_true(_cabe(boton), "el control '%s' cabe en el panel (%s)" % [boton.text, boton.get_global_rect()])
	assert_true(_cabe(pantalla.boton_repetir), "el pie sigue en su sitio")
	# Volver a resultados.
	controles.boton_cerrar.pressed.emit()
	assert_false(_repeticion.esta_abierta())
	assert_false(pantalla.panel_repeticion.visible)
	assert_true(pantalla.boton_acabado.visible)
	# El botón "Repetición" la abre desde el principio, reproduciendo.
	pantalla.boton_repeticion.pressed.emit()
	assert_true(_repeticion.esta_abierta())
	assert_true(_repeticion.reproductor.reproduciendo)
	assert_eq(_repeticion.reproductor.tiempo_s, _grabacion.inicio_s())
	# Repetir la práctica cierra la repetición (cambio de fase).
	GestorSesion.estado = GestorSesion.ESTADO_CUENTA_ATRAS
	GestorSesion.estado_cambiado.emit(GestorSesion.estado)
	assert_false(_repeticion.esta_abierta())


func test_resultados_si_la_abre_el_profesor() -> void:
	var menu := _menu_en_resultados()
	await wait_process_frames(1)
	var pantalla := menu.pantalla_actual as PantallaResultados
	if pantalla != null:
		pantalla.completar_construccion()
	_repeticion.abrir(_grabacion)
	assert_true(pantalla.panel_repeticion.visible, "el alumno ve los controles aunque la abra otro")
	_repeticion.cerrar()
	assert_false(pantalla.panel_repeticion.visible)


func test_resultados_sin_repeticion_en_la_escena() -> void:
	_repeticion.free()
	var menu := _menu_en_resultados()
	await wait_process_frames(1)
	var pantalla := menu.pantalla_actual as PantallaResultados
	if pantalla != null:
		pantalla.completar_construccion()
	assert_null(pantalla.panel_repeticion)
	assert_false(pantalla.boton_repeticion.visible)
	assert_eq(pantalla.botones_defecto.size(), 2, "los defectos se ven igual")
	assert_true(pantalla.botones_defecto[0].disabled, "pero no llevan a ningún sitio")
