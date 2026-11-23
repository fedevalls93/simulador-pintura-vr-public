extends GutTest
## La escena principal (core/principal.tscn) en modo escritorio, de principio a fin
## y con los módulos de verdad: alumno, pieza y producto en el menú, pintar
## moviendo el ratón con el clic apretado, terminar, evaluación con el mapa de
## espesor sobre la pieza e informe exportado. También que el clic sobre un panel
## de menú no dispara la pistola.
##
## En headless no hay GPU: paint/ pinta con su motor de CPU. Para que el test sea
## rápido se usa un mapa pequeño (se restaura al acabar).
## La escena va dentro de un SubViewport propio (como la ventana del juego): así
## los eventos de ratón le llegan igual que en el programa, sin pasar por la
## interfaz de GUT.

const Conductor := preload("res://tests/ui/conductor_asistente.gd")
const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_escena_principal.json"
const CARPETA_INFORMES := "user://tests/informes_escena_principal"
const CARPETA_RECUPERACION := "user://tests/recuperacion_escena_principal"
const HZ := 90.0

var _vista: SubViewport
var _principal: Node3D
var _resolucion_cpu := 0
var _carpeta_informes := ""
var _fisica_hz := 0
## Se retienen los recursos de data/ que se cambian: si nadie los guarda, Godot los
## descarga y al volver a cargarlos traen otra vez los valores de data/ (el test
## pintaría a la resolución normal y escribiría en la carpeta real de informes).
var _ajustes_pintura: AjustesPintura
var _criterios: CriteriosEvaluacion


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	# Este test pinta y evalúa de punta a punta: sin la mesa de preparación (con ella, el depósito de la pistola empezaría vacío si no se mezcla).
	config.rutina_fisica_activa = false
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	_borrar(ProjectSettings.globalize_path(CARPETA_RECUPERACION))
	GestorSesion.inicializar(config)
	_ajustes_pintura = AjustesPintura.por_defecto()
	_resolucion_cpu = _ajustes_pintura.resolucion_maxima_cpu
	_ajustes_pintura.resolucion_maxima_cpu = 64
	_criterios = Fichas.criterios("por_defecto")
	_carpeta_informes = _criterios.carpeta_informes
	_criterios.carpeta_informes = CARPETA_INFORMES
	_fisica_hz = Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = int(HZ)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	_criterios.carpeta_informes = _carpeta_informes
	_ajustes_pintura = null
	_criterios = null
	Engine.physics_ticks_per_second = _fisica_hz
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	_borrar(ProjectSettings.globalize_path(CARPETA_INFORMES))
	_borrar(ProjectSettings.globalize_path(CARPETA_RECUPERACION))
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	await wait_physics_frames(2)


func _rig() -> RigAlumno:
	return _principal.get("rig")


func _pistola() -> Pistola:
	return _principal.get("pistola")


func _puesto() -> PuestoPieza:
	return _principal.get("puesto")


func _interfaz() -> InterfazSesion:
	return _principal.get("interfaz")


func _pantalla() -> Control:
	return _interfaz().menu.pantalla_actual


# --- Ratón -----------------------------------------------------------------

func _mover_raton(posicion: Vector2) -> void:
	var evento := InputEventMouseMotion.new()
	evento.position = posicion
	evento.global_position = posicion
	_vista.push_input(evento)


func _clic(posicion: Vector2, pulsado: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = pulsado
	evento.position = posicion
	evento.global_position = posicion
	_vista.push_input(evento)


## Posición del cursor para que la pintura caiga en un punto de la cara de la pieza
## (x, y en metros, en coordenadas del puesto). En escritorio la pistola apunta
## hacia donde mira la cámara, en el plano a distancia_herramienta_m, y cuelga un
## poco por debajo del cursor (desplazamiento_herramienta).
func _cursor_para(x_m: float, y_m: float) -> Vector2:
	var camara := _rig().obtener_camara_escritorio()
	var escritorio := _rig().get_node("Escritorio") as ControlEscritorio
	var objetivo := camara.global_transform.affine_inverse() * (_puesto().global_transform * Vector3(x_m, y_m, 0.0))
	var desfase := escritorio.desplazamiento_herramienta + _pistola().posicion_boquilla_local()
	var en_plano := Vector3(objetivo.x - desfase.x, objetivo.y - desfase.y, -escritorio.distancia_herramienta_m)
	return camara.unproject_position(camara.global_transform * en_plano)


# --- Tests ---------------------------------------------------------------------

func test_monta_los_modulos_en_la_cabina() -> void:
	var cabina := _principal.get("cabina") as Cabina
	var punto_pieza := cabina.obtener_punto_pieza()
	assert_almost_eq(_puesto().global_position, Vector3(punto_pieza.origin.x, 0.0, punto_pieza.origin.z),
			Vector3.ONE * 0.001, "el caballete va en el sitio de la pieza, en el suelo")
	assert_almost_eq(_puesto().global_basis.z, -punto_pieza.basis.z, Vector3.ONE * 0.001,
			"y la pieza mira al alumno")
	assert_almost_eq(_rig().global_position, cabina.obtener_punto_alumno().origin, Vector3.ONE * 0.001)
	assert_eq(_interfaz().global_transform, _puesto().global_transform, "los menús junto al caballete")
	assert_false(_rig().es_vr(), "en los tests no hay gafas")
	assert_eq(_pistola().get_parent(), _rig().obtener_anclaje_herramienta(), "el rig sujeta la pistola")
	assert_not_null(_interfaz().puntero_raton, "el ratón maneja los menús")
	assert_not_null(_principal.get("registro") as RegistroSesion)


func test_sin_gafas_empieza_con_la_pistola_delante_de_la_pieza() -> void:
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	_mover_raton(_cursor_para(0.0, _puesto().altura_m))
	await wait_physics_frames(3)
	var m := _pistola().obtener_ultima_telemetria()
	assert_true(m.apunta_a_pieza, "la pistola apunta a la pieza (rayo contra la capa 'piezas')")
	assert_between(m.distancia_superficie_m, 0.12, 0.25, "a una distancia aceptable")
	assert_lt(m.angulo_normal_grados, 1.0, "perpendicular: la pistola apunta hacia donde mira la cámara")
	assert_gt(absf(m.eje_abanico.y), 0.99, "abanico vertical con la pistola derecha")


func test_clic_sobre_el_menu_no_dispara_la_pistola() -> void:
	var camara := _rig().obtener_camara_escritorio()
	var panel := _interfaz().panel
	var sobre_panel := camara.unproject_position(panel.global_position)
	_mover_raton(sobre_panel)
	assert_true(_interfaz().puntero_raton.apunta_a_panel(), "el cursor está sobre el panel")
	assert_true(_rig().gatillo_bloqueado(), "con el cursor sobre el menú la pistola no pinta")
	_clic(sobre_panel, true)
	await wait_physics_frames(30)
	assert_eq(_rig().obtener_apertura_gatillo(), 0.0, "el clic es para el menú")
	assert_false(_pistola().obtener_ultima_telemetria().gatillo_pulsado)
	_clic(sobre_panel, false)
	# Fuera del panel, el clic sí dispara.
	var fuera := Vector2(_vista.size.x * 0.75, 40.0)
	_mover_raton(fuera)
	assert_false(_rig().gatillo_bloqueado())
	_clic(fuera, true)
	await wait_physics_frames(30)
	assert_gt(_rig().obtener_apertura_gatillo(), 0.9, "fuera del menú el clic aprieta el gatillo")
	_clic(fuera, false)


func test_el_cono_solo_en_modo_aprendizaje() -> void:
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	GestorSesion.iniciar_sesion()
	await wait_physics_frames(2)
	assert_false(_pistola().mostrar_cono, "en examen no hay cono")
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	GestorSesion.iniciar_sesion()
	await wait_physics_frames(2)
	assert_true(_pistola().mostrar_cono, "en aprendizaje sí")
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)


func test_en_examen_no_se_puede_volver_a_encender_ninguna_ayuda() -> void:
	var escritorio := _rig().get_node("Escritorio") as ControlEscritorio
	var tecla_c := InputEventKey.new()
	tecla_c.keycode = KEY_C
	tecla_c.pressed = true
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	GestorSesion.iniciar_sesion()
	await wait_physics_frames(2)
	_vista.push_input(tecla_c)
	_rig().accion_pedida.emit(&"ayudas")
	_pistola().establecer_cono_visible(true)
	await wait_physics_frames(2)
	assert_false(_pistola().mostrar_cono, "en examen el cono no se enciende ni con la tecla C ni con el mando")
	assert_false(escritorio.medidas_visibles(), "sin gafas, el texto no enseña distancia, ángulo ni velocidad")
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	await wait_physics_frames(1)
	assert_true(_pistola().ayudas_permitidas(), "al volver al menú las ayudas se permiten otra vez")
	assert_true(escritorio.medidas_visibles())
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	GestorSesion.iniciar_sesion()
	await wait_physics_frames(2)
	_rig().accion_pedida.emit(&"ayudas")
	assert_false(_pistola().mostrar_cono, "en aprendizaje la C apaga el cono")
	_rig().accion_pedida.emit(&"ayudas")
	assert_true(_pistola().mostrar_cono, "y lo vuelve a encender")
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)


func test_flujo_completo_en_escritorio() -> void:
	# 1. Menú: el asistente de la práctica (nombre con el teclado de verdad; lo demás, lo que pide la pieza).
	var asistente := _pantalla() as AsistentePasos
	assert_not_null(asistente, "empieza con el asistente, en el nombre")
	var nombre := asistente.paso_actual
	nombre.call(&"mostrar", &"teclado")
	(nombre.get(&"campo") as LineEdit).text_changed.emit("Lucía Prueba")
	asistente.boton_aceptar.pressed.emit()
	assert_eq(asistente.id_actual(), MenuSesion.PASO_DIFICULTAD)
	var menu := (_principal.get("interfaz") as InterfazSesion).menu
	assert_true(Conductor.elegir_todo(menu, "Lucía Prueba", "panel_plano", "capa_unica", PackedStringArray(["imprimacion_epoxi"])))
	Conductor.empezar(menu)
	await wait_process_frames(1)
	(_pantalla() as PantallaEquipo).boton_empezar.pressed.emit()
	await wait_physics_frames(2)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	var pieza_montada := _puesto().obtener_pieza()
	assert_not_null(pieza_montada)
	var superficie := pieza_montada.obtener_malla().get_node_or_null("SuperficiePintable") as SuperficiePintable
	assert_not_null(superficie, "pieces/ le pone a la pieza su SuperficiePintable (paint/)")
	assert_true(superficie.esta_lista(), "paint/ se prepara al empezar la práctica")

	# 2. Pintar con el ratón: cuatro pasadas horizontales, de fuera a fuera.
	var altura := _puesto().altura_m
	var media_anchura := 0.3
	var pasadas := 4
	var separacion := 0.1
	var paso := 0.45 / HZ
	for k in pasadas:
		var y := altura + separacion * (pasadas - 1) / 2.0 - separacion * k
		var x0 := -media_anchura - 0.1 if k % 2 == 0 else media_anchura + 0.1
		var x1 := -x0
		var inicio := _cursor_para(x0, y)
		_mover_raton(inicio)
		await wait_physics_frames(1)
		_clic(inicio, true)
		var pasos := ceili(absf(x1 - x0) / paso)
		for i in pasos + 1:
			_mover_raton(_cursor_para(lerpf(x0, x1, float(i) / pasos), y))
			await wait_physics_frames(1)
		_clic(_cursor_para(x1, y), false)
		await wait_physics_frames(15)
	var cuentas := superficie.contabilidad()
	assert_gt(float(cuentas["pintura_depositada_ml"]), 0.5, "se ha pintado la pieza")

	# 3. Terminar y esperar a la evaluación.
	var antes_ms := Time.get_ticks_msec()
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_EVALUANDO)
	await wait_until(func() -> bool: return GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS, 30.0)
	gut.p("Evaluación lista en %d ms." % (Time.get_ticks_msec() - antes_ms))
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_RESULTADOS)

	# 4. Resultado de evaluation/ con sus datos.
	var r := GestorSesion.ultimo_resultado
	assert_not_null(r, "evaluation/ ha contestado")
	if r == null:
		return
	assert_is(r, ResultadoEvaluacionCompleto)
	assert_eq((r as ResultadoEvaluacionCompleto).alumno, "Lucía Prueba", "el alumno sale del gestor de sesión")
	assert_gt(r.nota, 0.0)
	assert_gt(r.espesor_medio_um, 0.0)
	assert_between(r.distancia_media_m, 0.12, 0.25, "la distancia de las pasadas con el ratón")
	assert_lt(r.angulo_medio_grados, 5.0, "pistola perpendicular")
	assert_gt(int((r as ResultadoEvaluacionCompleto).tecnica["num_pasadas"]), 2, "detecta las pasadas")
	assert_almost_eq(r.pintura_emitida_ml, float(cuentas["pintura_emitida_ml"]), 0.01,
			"la pintura emitida es la de paint/")
	assert_false(r.recomendaciones.is_empty())

	# 5. Mapa de espesor sobre la pieza.
	assert_not_null(r.mapa_calor)
	GestorSesion.establecer_vista_pieza(GestorSesion.VISTA_ESPESOR, true)
	assert_true(_puesto().tiene_mapa_calor())
	assert_true(pieza_montada.superposicion_visible(), "se ve el mapa de espesor sobre la pieza")
	var resultados := _pantalla() as PantallaResultados
	assert_not_null(resultados, "el menú enseña los resultados")
	if resultados != null:
		assert_false(resultados.boton_espesor.disabled)
		await wait_process_frames(3)
		var tamano := Vector2(_interfaz().panel.viewport.size)
		for boton: Button in [resultados.boton_repetir, resultados.boton_espesor, resultados.boton_siguiente_alumno]:
			var caja := boton.get_global_rect()
			assert_true(Rect2(Vector2.ZERO, tamano).encloses(caja),
					"el botón '%s' cabe en el panel (%s en %s)" % [boton.text, caja, tamano])
		assert_eq(resultados.recomendaciones, r.recomendaciones.slice(0, PantallaResultados.MAX_RECOMENDACIONES),
				"los consejos son los de evaluation/")

	# 6. Informe exportado (JSON + CSV + PNG) y apuntado en el historial.
	for clave: String in ["json", "csv", "png"]:
		assert_true(r.rutas_informe.has(clave) and FileAccess.file_exists(r.rutas_informe[clave]),
				"informe %s guardado" % clave)
	var intento: Dictionary = GestorSesion.historial[GestorSesion.historial.size() - 1]
	assert_eq(intento["estado"], "evaluado")
	assert_eq(intento.get("informe", ""), r.rutas_informe["json"], "el historial dice dónde está el informe")


func _borrar(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for sub in dir.get_directories():
		_borrar(ruta.path_join(sub))
	for fichero in dir.get_files():
		dir.remove(fichero)
	DirAccess.remove_absolute(ruta)
