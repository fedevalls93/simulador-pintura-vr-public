extends GutTest
## La repetición en la escena principal (core/principal.tscn), de punta a punta y
## con los módulos de verdad, en modo escritorio: se pinta con el ratón una pasada
## y una parada larga (descuelgue), se termina, la grabación queda junto al
## informe, y en resultados pulsar el defecto lleva al momento en que se produjo,
## con la pieza repintada hasta ahí; "Volver a resultados" deja la pieza como estaba.
##
## Como tests/test_escena_principal.gd: sin GPU (motor de pintura de CPU con un
## mapa pequeño) y con la escena dentro de un SubViewport propio.

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_repeticion_principal.json"
const CARPETA_INFORMES := "user://tests/informes_repeticion_principal"
const HZ := 90.0
const RESOLUCION_CPU := 48

var _vista: SubViewport
var _principal: Node3D
## Se retienen los recursos modificados: si nadie los usa, Godot los descarga y al
## volver a cargarlos tendrían otra vez los valores de data/.
var _ajustes_pintura: AjustesPintura
var _criterios: CriteriosEvaluacion
var _resolucion_cpu := 0
var _carpeta_informes := ""
var _fisica_hz := 0


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	# Este test pinta y evalúa de punta a punta: sin la mesa de preparación (con ella, el depósito de la pistola empezaría vacío si no se mezcla).
	config.rutina_fisica_activa = false
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = RUTA_HISTORIAL.get_base_dir().path_join("recuperacion_repeticion")
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	_ajustes_pintura = AjustesPintura.por_defecto()
	_resolucion_cpu = _ajustes_pintura.resolucion_maxima_cpu
	_ajustes_pintura.resolucion_maxima_cpu = RESOLUCION_CPU
	_criterios = Fichas.criterios("por_defecto")
	_carpeta_informes = _criterios.carpeta_informes
	_criterios.carpeta_informes = CARPETA_INFORMES
	_fisica_hz = Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = int(HZ)


func after_all() -> void:
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	_criterios.carpeta_informes = _carpeta_informes
	_ajustes_pintura = null
	_criterios = null
	Engine.physics_ticks_per_second = _fisica_hz
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	preload("res://tests/replay/ayudas_repeticion.gd").borrar(CARPETA_INFORMES)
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


func _repeticion() -> Repeticion:
	return _principal.get_node("Repeticion") as Repeticion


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


## Cursor para que la pintura caiga en (x, y) de la cara de la pieza (m, coordenadas
## del puesto). Igual que en tests/test_escena_principal.gd.
func _cursor_para(x_m: float, y_m: float) -> Vector2:
	var camara := _rig().obtener_camara_escritorio()
	var escritorio := _rig().get_node("Escritorio") as ControlEscritorio
	var objetivo := camara.global_transform.affine_inverse() * (_puesto().global_transform * Vector3(x_m, y_m, 0.0))
	var desfase := escritorio.desplazamiento_herramienta + _pistola().posicion_boquilla_local()
	var en_plano := Vector3(objetivo.x - desfase.x, objetivo.y - desfase.y, -escritorio.distancia_herramienta_m)
	return camara.unproject_position(camara.global_transform * en_plano)


func test_del_defecto_al_momento_en_que_se_produjo() -> void:
	assert_eq(Repeticion.buscar(get_tree()), _repeticion(), "la escena principal lleva su Repeticion")
	# 1. Práctica: una pasada de fuera a fuera y una parada larga pintando (descuelgue).
	GestorSesion.establecer_alumno("Rita Repetición")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.seleccionar_producto("imprimacion_epoxi")
	assert_true(GestorSesion.iniciar_sesion())
	await wait_physics_frames(2)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	var altura := _puesto().altura_m
	var paso := 0.45 / HZ
	var x0 := -0.42
	var x1 := 0.42
	var y := altura + 0.08
	_mover_raton(_cursor_para(x0, y))
	await wait_physics_frames(1)
	_clic(_cursor_para(x0, y), true)
	var pasos := ceili((x1 - x0) / paso)
	for i in pasos + 1:
		_mover_raton(_cursor_para(lerpf(x0, x1, float(i) / pasos), y))
		await wait_physics_frames(1)
	_clic(_cursor_para(x1, y), false)
	var parada := _cursor_para(0.05, altura - 0.08)
	_mover_raton(parada)
	await wait_physics_frames(20)
	_clic(parada, true)
	await wait_physics_frames(int(1.5 * HZ))
	_clic(parada, false)
	await wait_physics_frames(10)
	var superficie_real := _puesto().obtener_pieza().obtener_malla().get_node("SuperficiePintable") as SuperficiePintable
	var espesor_real := superficie_real.obtener_mapa_espesor().get_data()

	# 2. Terminar: evaluación e informe, con la grabación al lado.
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)
	await wait_until(func() -> bool: return GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS, 30.0)
	var r := GestorSesion.ultimo_resultado
	assert_not_null(r, "evaluation/ ha contestado")
	if r == null:
		return
	var ruta := GrabacionRepeticion.ruta_junto_a_informe(str(r.rutas_informe.get("json", "")))
	assert_true(FileAccess.file_exists(ruta), "la grabación se guarda junto al informe (%s)" % ruta)
	assert_eq(r.rutas_informe.get("repeticion", ""), ruta)
	var guardada := GrabacionRepeticion.cargar(ruta)
	assert_not_null(guardada)
	if guardada != null:
		assert_eq(guardada.alumno, "Rita Repetición")
		assert_eq(guardada.marcas.size(), r.defectos.size(), "con los defectos del informe")
		assert_gt(guardada.duracion_s(), 3.0)

	# 3. En resultados, el descuelgue lleva a su momento.
	var pantalla := _interfaz().menu.pantalla_actual as PantallaResultados
	if pantalla != null:
		pantalla.completar_construccion()
	assert_not_null(pantalla)
	if pantalla == null:
		return
	var k := -1
	for i in r.defectos.size():
		if r.defectos[i]["tipo"] == "descuelgue" and float(r.defectos[i].get("momento_s", -1.0)) >= 0.0:
			k = i
			break
	assert_gt(k, -1, "la parada larga deja un descuelgue con su momento")
	if k < 0:
		return
	var momento := float(r.defectos[k]["momento_s"])
	gut.p("Descuelgue (defecto %d) en t = %.2f s: %s" % [k + 1, momento, r.defectos[k].get("causa", "")])
	assert_false(pantalla.botones_defecto[k].disabled)
	pantalla.botones_defecto[k].pressed.emit()
	var repeticion := _repeticion()
	assert_true(repeticion.esta_abierta())
	assert_true(pantalla.panel_repeticion.visible, "el panel enseña los controles de la repetición")
	assert_false(_puesto().obtener_pieza().visible, "la pieza del caballete se oculta")
	assert_not_null(repeticion.pieza_repeticion())
	await wait_until(func() -> bool: return not repeticion.reproductor.reproduciendo, 20.0)
	assert_almost_eq(repeticion.reproductor.tiempo_s, momento, 1e-6, "se para en el momento del defecto")
	assert_eq(pantalla.panel_repeticion.texto_estado(), "Aquí se produjo el defecto %d" % (k + 1))
	assert_true(repeticion.marca_defecto().visible)
	assert_almost_eq(repeticion.pistola_repeticion().posicion_boquilla(),
			repeticion.grabacion.muestra_en(momento).posicion_boquilla_m, Vector3.ONE * 1e-4,
			"con la pistola donde estaba en ese momento")
	# Hasta el final, la pintura es la de la práctica.
	repeticion.saltar_a(repeticion.grabacion.fin_s())
	repeticion.completar_pintura()
	var espesor_repetido := repeticion.superficie_repeticion().obtener_mapa_espesor().get_data()
	var real := espesor_real.to_float32_array()
	var repetido := espesor_repetido.to_float32_array()
	var maximo := 0.0
	var diferencia := 0.0
	for i in real.size():
		maximo = maxf(maximo, real[i])
		diferencia = maxf(diferencia, absf(real[i] - repetido[i]))
	assert_gt(maximo, 100.0)
	assert_lt(diferencia, maximo * 1e-3, "la repetición deja la pieza igual que la práctica")

	# 4. Volver a resultados: la pieza del caballete, como estaba.
	pantalla.panel_repeticion.boton_cerrar.pressed.emit()
	assert_false(repeticion.esta_abierta())
	assert_true(_puesto().obtener_pieza().visible)
	assert_false(pantalla.panel_repeticion.visible)
	assert_true(superficie_real.obtener_mapa_espesor().get_data() == espesor_real, "su pintura no ha cambiado")
	# 5. Repetir la práctica: empieza otra grabación.
	pantalla.boton_repetir.pressed.emit()
	await wait_physics_frames(2)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	assert_true(repeticion.grabador.esta_grabando())
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
