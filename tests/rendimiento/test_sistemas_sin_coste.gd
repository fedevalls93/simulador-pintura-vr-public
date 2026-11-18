extends GutTest
## Rendimiento de los sistemas de pintado (Fase 3; docs/rendimiento.md, «Sistemas de pintado»):
##   - sin texturas nuevas en la tarjeta gráfica: la pintura de cada capa vive en la GPU solo
##     mientras se pinta (la misma textura de siempre, que se vacía al empezar la capa
##     siguiente) y el espesor seco de cada capa terminada se guarda en memoria normal, al
##     tamaño del mapa de evaluación;
##   - lo que el sistema añade por frame (comprobar manos y lo dejado secar con cada muestra de la
##     pistola) son unas comparaciones: se mide aquí. «Dejar secar» no cuesta nada por frame: es un
##     salto de tiempo cuando el alumno lo pide (no hay reloj de espera).

const RUTA_HISTORIAL := "user://tests/historial_sistemas_rendimiento.json"
## Texturas que crea el motor de GPU por pieza: 11 antes y después de la Fase 3 y 12 con los sitios de motas (fase 3d-2: R32F, una por pieza,
## no por capa; el depósito solo la lee si hay carga de suciedad).
const TEXTURAS_GPU := 12
## Tope generoso del coste por frame del sistema en el hilo principal (ms). En un PC son
## unos microsegundos; en las Pico, del mismo orden (no hay GPU de por medio).
const MS_POR_FRAME_MAXIMO := 0.05

var _gestor: Node


func before_each() -> void:
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	var c := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	c.ruta_historial = RUTA_HISTORIAL
	c.segundos_cuenta_atras = 0.0
	_gestor = autofree(load("res://core/gestor_sesion.gd").new())
	_gestor.inicializar(c)


func after_each() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)


func test_el_motor_de_gpu_no_crea_texturas_nuevas_por_capa() -> void:
	var codigo := FileAccess.get_file_as_string("res://paint/motores/motor_pintura_gpu.gd")
	# Una línea por textura en preparar() más la definición de _crear_textura().
	assert_eq(codigo.count("_crear_textura(") - 1, TEXTURAS_GPU,
		"el motor de GPU sigue con sus %d texturas: las capas no añaden ninguna" % TEXTURAS_GPU)
	assert_false(codigo.contains("capa_sistema") or codigo.contains("PracticaSistema"), "el motor no sabe de capas")


func test_memoria_de_las_capas_en_ram_y_pequena() -> void:
	# Cada capa terminada guarda su espesor seco al tamaño del mapa de evaluación.
	var lado := Fichas.criterios("por_defecto").resolucion_mapa_evaluacion
	var bytes_por_capa := lado * lado * 4
	assert_lte(bytes_por_capa, 256 * 1024, "como mucho 256 KB por capa (4 capas: 1 MB de RAM)")


func test_coste_por_frame_del_sistema() -> void:
	_gestor.establecer_alumno("Rendimiento")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	assert_true(_gestor.seleccionar_sistema("aeronautico"))
	assert_true(_gestor.iniciar_sesion())
	assert_true(_gestor.empezar_capa(0))
	assert_eq(_gestor.estado, GestorSesion.ESTADO_PINTANDO)
	var muestra := TelemetriaPistola.new()
	muestra.gatillo_pulsado = true
	muestra.apunta_a_pieza = true
	muestra.caudal_ml_min = 150.0
	var frames := 20000
	var inicio := Time.get_ticks_usec()
	for k in frames:
		_gestor.avanzar(1.0 / 72.0)
		_gestor._al_recibir_telemetria(muestra)
	var ms_por_frame := (Time.get_ticks_usec() - inicio) / 1000.0 / frames
	gut.p("Sistema de pintado: %.4f ms por frame (avanzar + muestra de la pistola)" % ms_por_frame)
	assert_lt(ms_por_frame, MS_POR_FRAME_MAXIMO)
	_gestor.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
