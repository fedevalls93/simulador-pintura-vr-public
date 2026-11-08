extends GutTest
## El nodo Repeticion con la pieza y la pintura de verdad (paint/ con su motor de
## CPU, pieces/ con el caballete): graba una práctica desde el EventBus, guarda la
## grabación junto al informe, y al reproducirla pinta en su copia de la pieza lo
## mismo que pintó paint/ en la práctica (el mapa de espesor es la única fuente de
## verdad: se recalcula, no se copia). También saltos atrás, ir a un defecto,
## ocultar y volver a enseñar la pieza del caballete y cuándo se cierra sola.

const Ayudas := preload("res://tests/replay/ayudas_repeticion.gd")
const ESCENA_PUESTO := preload("res://pieces/puesto_pieza.tscn")
const CARPETA := "user://tests/replay_escena"
const RESOLUCION_CPU := 48

var _bus: Node
var _vista: SubViewport
var _puesto: PuestoPieza
var _repeticion: Repeticion
var _pistola: FichaPistola
var _resolucion_cpu := 0
## Se retiene el recurso de ajustes: si nadie lo usa, Godot lo descarga y al volver a
## cargarlo tendría otra vez la resolución de data/ (lenta en CPU).
var _ajustes_pintura: AjustesPintura


func before_all() -> void:
	_bus = get_tree().root.get_node("EventBus")
	_pistola = Fichas.pistola("hvlp_gravedad_1_3")
	_ajustes_pintura = AjustesPintura.por_defecto()
	_resolucion_cpu = _ajustes_pintura.resolucion_maxima_cpu
	_ajustes_pintura.resolucion_maxima_cpu = RESOLUCION_CPU


func after_all() -> void:
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	_ajustes_pintura = null
	Ayudas.borrar(CARPETA)
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_vista = SubViewport.new()
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_puesto = ESCENA_PUESTO.instantiate()
	_vista.add_child(_puesto)
	_puesto.position = Vector3(0.5, 0.0, -1.0)
	_puesto.rotation = Vector3(0.0, 0.4, 0.0)
	_repeticion = Repeticion.new()
	_vista.add_child(_repeticion)
	# La pieza se monta antes de empezar (como al elegirla en el menú).
	_bus.emit_signal(&"pieza_seleccionada", Fichas.pieza("panel_plano"))
	await wait_process_frames(1)


func _malla_real() -> MeshInstance3D:
	return _puesto.obtener_pieza().obtener_malla()


func _superficie_real() -> SuperficiePintable:
	return _malla_real().get_node("SuperficiePintable") as SuperficiePintable


## Una práctica por el EventBus (como gun/ y GestorSesion) y su evaluación.
func _practicar(id_sesion: String, momento_defecto_s: float) -> ResultadoEvaluacionCompleto:
	_bus.emit_signal(&"sesion_iniciada", id_sesion, Fichas.pieza("panel_plano"),
			Fichas.producto("imprimacion_epoxi"), _pistola)
	for m in Ayudas.recorrido_tipico(_malla_real().global_transform, _pistola):
		_bus.emit_signal(&"telemetria_pistola_actualizada", m)
	_bus.emit_signal(&"sesion_terminada", id_sesion, &"completada")
	var resultado := Ayudas.resultado(id_sesion, momento_defecto_s, CARPETA.path_join("ana/intento_003.json"))
	_bus.emit_signal(&"evaluacion_lista", resultado)
	return resultado


func _diferencia_maxima(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var maxima := 0.0
	for i in a.size():
		maxima = maxf(maxima, absf(a[i] - b[i]))
	return maxima


func _maximo(valores: PackedFloat32Array) -> float:
	var maximo := 0.0
	for v in valores:
		maximo = maxf(maximo, v)
	return maximo


func test_esta_en_su_grupo() -> void:
	assert_eq(Repeticion.buscar(get_tree()), _repeticion)
	assert_false(_repeticion.esta_abierta())
	assert_eq(_repeticion.ajustes.validar(), PackedStringArray(), "los ajustes de data/repeticion/ son correctos")


func test_graba_y_guarda_junto_al_informe() -> void:
	var resultado := _practicar("s_guardar", 3.0)
	Repeticion.esperar_guardados()
	var g := _repeticion.grabador.ultima
	assert_not_null(g, "la práctica completada queda grabada")
	if g == null:
		return
	assert_eq(g.tamano(), Ayudas.recorrido_tipico(Transform3D.IDENTITY, _pistola).size(), "todas las muestras")
	assert_true(g.tiene_transformacion_pieza)
	assert_eq(g.transformacion_pieza, _malla_real().global_transform, "con el sitio de la pieza")
	assert_eq(g.marcas.size(), 2, "con los defectos de la evaluación")
	var ruta := CARPETA.path_join("ana/intento_003.repeticion")
	assert_eq(_repeticion.ultima_ruta_guardada, ruta, "junto al informe, con el mismo nombre")
	assert_eq(resultado.rutas_informe.get("repeticion", ""), ruta, "y apuntada en las rutas del informe")
	assert_true(FileAccess.file_exists(ruta))
	var leida := GrabacionRepeticion.cargar(ruta)
	assert_not_null(leida)
	if leida != null:
		assert_eq(leida.tamano(), g.tamano())
		assert_eq(leida.momento_marca(0), 3.0)


func test_una_practica_cancelada_no_se_guarda() -> void:
	_bus.emit_signal(&"sesion_iniciada", "s_cancelada", Fichas.pieza("panel_plano"),
			Fichas.producto("imprimacion_epoxi"), _pistola)
	_bus.emit_signal(&"sesion_terminada", "s_cancelada", &"cancelada")
	assert_null(_repeticion.grabador.ultima)


func test_repinta_lo_mismo_que_la_practica() -> void:
	var resultado := _practicar("s_igual", 3.0)
	var real := _superficie_real().obtener_mapa_espesor()
	assert_true(_repeticion.hay_grabacion_de(resultado))
	assert_true(_repeticion.abrir_resultado(resultado), "se abre la repetición de ese resultado")
	assert_true(_repeticion.esta_abierta())
	assert_true(_repeticion.reproductor.reproduciendo, "sin defecto, empieza a reproducir desde el principio")
	var pieza := _repeticion.pieza_repeticion()
	var superficie := _repeticion.superficie_repeticion()
	assert_not_null(pieza)
	assert_not_null(superficie)
	if superficie == null:
		return
	assert_true(superficie.esta_lista())
	assert_eq(pieza.global_transform, _malla_real().global_transform, "la copia está en el sitio de la pieza")
	assert_false(_puesto.obtener_pieza().visible, "la pieza del caballete se oculta")
	assert_eq(superficie.resolucion(), _superficie_real().resolucion())
	# Reproducir hasta el final a 4×, frame a frame.
	_repeticion.establecer_velocidad(4.0)
	var frames := 0
	while _repeticion.reproductor.reproduciendo and frames < 2000:
		_repeticion.avanzar(1.0 / 60.0)
		frames += 1
	_repeticion.completar_pintura()
	assert_eq(_repeticion.reproductor.tiempo_s, _repeticion.grabacion.fin_s())
	var repetida := superficie.obtener_mapa_espesor()
	var espesor_real := real.get_data().to_float32_array()
	var espesor_repetido := repetida.get_data().to_float32_array()
	var maximo := _maximo(espesor_real)
	assert_gt(maximo, 100.0, "la práctica ha pintado (y hay un descuelgue)")
	assert_lt(_diferencia_maxima(espesor_real, espesor_repetido), maximo * 1e-4,
			"la repetición pinta lo mismo que la práctica, texel a texel")
	var volumen_real := _superficie_real().obtener_mapa().volumen_humedo_ml()
	assert_almost_eq(superficie.obtener_mapa().volumen_humedo_ml(), volumen_real, volumen_real * 1e-4)
	assert_true(_puesto.obtener_pieza().obtener_malla().get_node("SuperficiePintable").obtener_mapa_espesor()
			.get_data() == real.get_data(), "la pieza del caballete no se toca")


func test_saltar_atras_repinta_desde_cero() -> void:
	var resultado := _practicar("s_atras", 3.0)
	_repeticion.abrir_resultado(resultado)
	_repeticion.saltar_a(_repeticion.grabacion.fin_s())
	_repeticion.completar_pintura()
	var superficie := _repeticion.superficie_repeticion()
	var completo := superficie.obtener_mapa().volumen_humedo_ml()
	# A mitad de la pasada solo hay parte de la pintura.
	_repeticion.saltar_a(1.0)
	_repeticion.completar_pintura()
	var a_mitad := superficie.obtener_mapa().volumen_humedo_ml()
	assert_between(a_mitad, completo * 0.05, completo * 0.6, "hacia atrás se quita la pintura de después")
	_repeticion.saltar_a(_repeticion.grabacion.fin_s())
	_repeticion.completar_pintura()
	assert_almost_eq(superficie.obtener_mapa().volumen_humedo_ml(), completo, completo * 1e-6, "y vuelve a estar toda")


func test_la_pistola_sigue_la_telemetria() -> void:
	var resultado := _practicar("s_pistola", 3.0)
	_repeticion.abrir_resultado(resultado)
	_repeticion.pausar()
	var pistola := _repeticion.pistola_repeticion()
	assert_not_null(pistola)
	assert_true(pistola.usa_modelo_de_gun, "usa el modelo de gun/pistola.tscn")
	for t in [0.5, 1.234, 3.0]:
		_repeticion.saltar_a(t)
		var m := _repeticion.grabacion.muestra_en(t)
		assert_almost_eq(pistola.posicion_boquilla(), m.posicion_boquilla_m, Vector3.ONE * 1e-4,
				"la boquilla donde estaba en t = %s s" % t)
		var eje: Vector3 = -(pistola.get_node("Punta") as Node3D).global_basis.z
		assert_almost_eq(eje, m.direccion, Vector3.ONE * 1e-4, "y apuntando en la misma dirección")


func test_ir_a_un_defecto() -> void:
	var resultado := _practicar("s_defecto", 3.0)
	assert_true(_repeticion.abrir_resultado(resultado, 0))
	var antelacion := _repeticion.ajustes.antelacion_defecto_s
	assert_almost_eq(_repeticion.reproductor.tiempo_s, maxf(3.0 - antelacion, _repeticion.grabacion.inicio_s()), 1e-6,
			"empieza unos segundos antes del momento del defecto")
	assert_true(_repeticion.marca_defecto().visible, "el anillo señala el defecto sobre la pieza")
	var alcanzadas: Array[int] = []
	_repeticion.marca_alcanzada.connect(func(k: int) -> void: alcanzadas.append(k))
	var frames := 0
	while _repeticion.reproductor.reproduciendo and frames < 2000:
		_repeticion.avanzar(1.0 / 60.0)
		frames += 1
	assert_eq(_repeticion.reproductor.tiempo_s, 3.0, "y se para en el momento en que se produjo")
	assert_eq(alcanzadas, [0] as Array[int])
	assert_false(_repeticion.abrir_resultado(resultado, 1), "el defecto sin momento no lleva a ningún sitio")


func test_se_cierra_y_vuelve_la_pieza_del_caballete() -> void:
	var resultado := _practicar("s_cerrar", 3.0)
	var cerradas := [0]
	_repeticion.cerrada.connect(func() -> void: cerradas[0] += 1)
	_repeticion.abrir_resultado(resultado)
	var pieza := _repeticion.pieza_repeticion()
	_repeticion.cerrar()
	assert_false(_repeticion.esta_abierta())
	assert_eq(cerradas[0], 1)
	assert_true(_puesto.obtener_pieza().visible, "la pieza del caballete vuelve a verse")
	await wait_process_frames(1)
	assert_false(is_instance_valid(pieza), "la copia de la pieza se libera")
	# Cualquier cambio de fase del gestor de sesión la cierra.
	_repeticion.abrir_resultado(resultado)
	GestorSesion.restablecer()
	assert_false(_repeticion.esta_abierta(), "un cambio de fase la cierra")
	# Elegir otra pieza en el menú, también.
	_repeticion.abrir_resultado(resultado)
	_bus.emit_signal(&"pieza_seleccionada", Fichas.pieza("panel_plano"))
	assert_false(_repeticion.esta_abierta(), "elegir pieza la cierra")
	assert_true(_puesto.obtener_pieza().visible)


func test_no_se_abre_mientras_se_pinta() -> void:
	var resultado := _practicar("s_pintando", 3.0)
	GestorSesion.estado = GestorSesion.ESTADO_PINTANDO
	assert_false(_repeticion.puede_abrir())
	assert_false(_repeticion.abrir_resultado(resultado))
	GestorSesion.estado = GestorSesion.ESTADO_MENU
	assert_true(_repeticion.abrir_resultado(resultado))


func test_abrir_una_grabacion_guardada_de_otra_vez() -> void:
	_practicar("s_fichero", 3.0)
	Repeticion.esperar_guardados()
	var ruta := _repeticion.ultima_ruta_guardada
	assert_true(_repeticion.abrir_fichero(ruta), "como hace el panel del profesor desde el historial")
	assert_eq(_repeticion.grabacion.id_sesion, "s_fichero")
	assert_eq(_repeticion.grabacion.marcas.size(), 2)
	assert_not_null(_repeticion.superficie_repeticion())
	assert_false(_repeticion.abrir_fichero(CARPETA.path_join("no_existe.repeticion")))


func test_sin_fichas_se_ve_solo_la_pistola() -> void:
	var g := Ayudas.grabacion(Ayudas.recorrido_tipico(Transform3D.IDENTITY, _pistola), "pieza_que_no_existe")
	assert_true(_repeticion.abrir(g))
	assert_null(_repeticion.pieza_repeticion())
	assert_not_null(_repeticion.pistola_repeticion())
	assert_false(_repeticion.aviso.is_empty(), "explica por qué no se ve la pintura")
	assert_true(_puesto.obtener_pieza().visible, "sin copia, la pieza del caballete no se oculta")
	_repeticion.reproducir()
	_repeticion.avanzar(1.0)
	assert_eq(_repeticion.reproductor.pendientes(), 0, "las muestras se dan por vistas")
