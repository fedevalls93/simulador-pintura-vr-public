extends GutTest
## Flujo capa a capa de un sistema de pintado en GestorSesion: elegirlo, ENTRE CAPAS, pintar
## cada capa (manos y oreo), evaluarla, la espera antes de la siguiente, orden incorrecto,
## reloj acelerado (aprendizaje) o a tiempo real (examen), y el resultado del sistema.
## Usa una instancia propia del gestor (no el autoload) y evaluaciones fabricadas.

const RUTA_HISTORIAL := "user://tests/historial_sistemas.json"

var _gestor: Node
var _config: ConfiguracionSesion
var _terminados: Array = []
var _adelantado_s: float = 0.0


func _nueva_configuracion() -> ConfiguracionSesion:
	var c := ConfiguracionSesion.new()
	c.id = "prueba"
	c.pistola_id = "hvlp_gravedad_1_3"
	c.segundos_cuenta_atras = 1.0
	c.segundos_max_espera_evaluacion = 5.0
	c.segundos_alternar_vista = 0.0
	c.altura_soporte_min_m = 0.8
	c.altura_soporte_max_m = 1.7
	c.altura_soporte_defecto_m = 1.2
	c.paso_altura_m = 0.05
	c.ruta_historial = RUTA_HISTORIAL
	c.max_intentos_historial = 50
	c.dificultad_por_defecto = "medio"
	return c


func before_each() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	_config = _nueva_configuracion()
	_gestor = autofree(load("res://core/gestor_sesion.gd").new())
	_gestor.inicializar(_config)
	_gestor.establecer_alumno("Ana Pérez")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	_terminados.clear()
	_adelantado_s = 0.0
	EventBus.sistema_terminado.connect(_al_terminar_sistema)
	EventBus.secado_adelantado.connect(_al_adelantar)


func after_each() -> void:
	EventBus.sistema_terminado.disconnect(_al_terminar_sistema)
	EventBus.secado_adelantado.disconnect(_al_adelantar)
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)


func after_all() -> void:
	GestorSesion.restablecer()


func _al_terminar_sistema(id: String, practica: PracticaSistema, contexto: Dictionary) -> void:
	_terminados.append([id, practica, contexto])


func _al_adelantar(segundos: float) -> void:
	_adelantado_s += segundos


## Una muestra de la pistola echando pintura sobre la pieza.
static func _muestra_pintando() -> TelemetriaPistola:
	var t := TelemetriaPistola.new()
	t.gatillo_pulsado = true
	t.apunta_a_pieza = true
	t.caudal_ml_min = 150.0
	t.apertura_gatillo = 1.0
	return t


## Pinta "segundos" (a 10 muestras por segundo).
func _pintar(segundos: float) -> void:
	var n := maxi(int(segundos * 10.0), 1)
	for k in n:
		EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())
		_gestor.avanzar(segundos / n)
	EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())


## Empieza la capa k y pasa la cuenta atrás.
func _empezar(k: int) -> void:
	assert_eq(_gestor.estado, GestorSesion.ESTADO_ENTRE_CAPAS)
	assert_true(_gestor.empezar_capa(k), "empieza la capa %d" % (k + 1))
	assert_eq(_gestor.estado, GestorSesion.ESTADO_CUENTA_ATRAS)
	_gestor.avanzar(_config.segundos_cuenta_atras + 0.01)
	assert_eq(_gestor.estado, GestorSesion.ESTADO_PINTANDO)


## Termina la capa y entrega su evaluación (fabricada) al gestor.
func _terminar_capa(nota: float = 8.0) -> void:
	assert_true(_gestor.terminar_sesion())
	assert_eq(_gestor.estado, GestorSesion.ESTADO_EVALUANDO)
	var r := ResultadoEvaluacionCompleto.new()
	r.id_sesion = _gestor.id_sesion
	r.nota = nota
	r.nota_maxima = 10.0
	EventBus.evaluacion_lista.emit(r)


func test_elegir_sistema_y_empezar_lleva_a_entre_capas() -> void:
	assert_true(_gestor.seleccionar_sistema("bicapa"))
	assert_not_null(_gestor.sistema)
	assert_eq(_gestor.producto.id, "base_bicapa", "el producto es el de la primera capa")
	assert_eq(_gestor.requisitos_pendientes(), PackedStringArray(), "la pieza no limita los productos del sistema")
	assert_true(_gestor.iniciar_sesion())
	assert_eq(_gestor.estado, GestorSesion.ESTADO_ENTRE_CAPAS)
	assert_true(_gestor.sistema_en_marcha())
	assert_string_contains(_gestor.texto_capa_y_mano(), "elige la primera capa")
	# Elegir un producto suelto con el sistema en marcha no se puede.
	assert_false(_gestor.seleccionar_producto("imprimacion_epoxi"))


func test_sistema_completo_en_orden_y_con_tiempos_sin_errores() -> void:
	_gestor.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	_gestor.seleccionar_sistema("bicapa")
	_gestor.iniciar_sesion()
	_empezar(0)
	assert_string_contains(_gestor.texto_capa_y_mano(), "Capa 1 de 2 · Base bicapa (color) · mano 1 de 2")
	assert_eq(_gestor.producto_de_sesion().capa_anterior_id, "", "la primera capa va sobre el aluminio")
	_pintar(5.0)
	assert_true(_gestor.terminar_mano())
	assert_eq(_gestor.espera_sistema()["tipo"], "oreo")
	_gestor.avanzar(300.0)
	_pintar(5.0)
	assert_string_contains(_gestor.texto_capa_y_mano(), "mano 2 de 2")
	_terminar_capa()
	assert_eq(_gestor.estado, GestorSesion.ESTADO_ENTRE_CAPAS, "evaluada la capa, a elegir la siguiente")
	assert_eq(_gestor.historial.size(), 0, "las capas no van solas al historial")
	assert_eq(_gestor.espera_sistema()["tipo"], "capa")
	_gestor.avanzar(901.0)
	_empezar(1)
	var barniz: FichaProducto = _gestor.producto_de_sesion()
	assert_eq(barniz.id, "barniz_2k")
	assert_eq(barniz.capa_anterior_id, "base_bicapa", "se ve la base debajo del barniz")
	assert_true(barniz.has_meta(AjustesPintura.META_COLOR_FONDO))
	_pintar(5.0)
	_gestor.terminar_mano()
	_gestor.avanzar(181.0)
	_pintar(5.0)
	_terminar_capa()
	assert_eq(_gestor.estado, GestorSesion.ESTADO_EVALUANDO, "última capa: se evalúa el sistema")
	assert_eq(_terminados.size(), 1)
	var practica: PracticaSistema = _terminados[0][1]
	assert_eq(practica.errores, [] as Array[Dictionary])
	assert_not_null(practica.resultado(0))
	assert_not_null(practica.resultado(1))
	# Llega la evaluación del sistema.
	var r := EvaluadorSistema.evaluar(practica, _terminados[0][2])
	EventBus.evaluacion_sistema_lista.emit(r)
	assert_eq(_gestor.estado, GestorSesion.ESTADO_RESULTADOS)
	assert_eq(_gestor.ultimo_resultado_sistema, r)
	assert_eq(_gestor.ultimo_resultado, r.resultado_conjunto)
	assert_false(_gestor.sistema_en_marcha())
	assert_eq(_gestor.historial.size(), 1)
	assert_eq(str(_gestor.historial[0]["sistema_id"]), "bicapa")


func test_barniz_antes_que_la_base_es_error_de_orden() -> void:
	_gestor.seleccionar_sistema("bicapa")
	_gestor.iniciar_sesion()
	_empezar(1)
	_pintar(3.0)
	_terminar_capa()
	var errores: Array[Dictionary] = _gestor.practica_sistema.errores_de(CriteriosSistema.ERROR_ORDEN)
	assert_eq(errores.size(), 1)
	assert_string_contains(str(errores[0]["texto"]), "Aplicaste «Barniz 2K» antes que «Base bicapa (color)»")
	assert_string_contains(str(errores[0]["causa"]), "el barniz va siempre encima de la base")


func test_barniz_con_la_base_humeda_es_error_de_espera() -> void:
	_gestor.seleccionar_sistema("bicapa")
	_gestor.iniciar_sesion()
	_empezar(0)
	_pintar(3.0)
	_terminar_capa()
	_gestor.avanzar(120.0)
	_empezar(1)
	_pintar(1.0)
	var errores: Array[Dictionary] = _gestor.practica_sistema.errores_de(CriteriosSistema.ERROR_ESPERA)
	assert_eq(errores.size(), 1)
	assert_string_contains(str(errores[0]["texto"]), "Aplicaste «Barniz 2K» con «Base bicapa (color)» aún sin secar")
	assert_string_contains(str(errores[0]["causa"]), "riesgo de levantado")


func test_mano_sin_oreo_es_error() -> void:
	_gestor.seleccionar_sistema("bicapa")
	_gestor.iniciar_sesion()
	_empezar(0)
	_pintar(3.0)
	_gestor.terminar_mano()
	_gestor.avanzar(30.0)
	_pintar(1.0)
	assert_eq(_gestor.practica_sistema.errores_de(CriteriosSistema.ERROR_OREO_MANOS).size(), 1)


func test_reloj_acelerado_en_aprendizaje_y_a_tiempo_real_en_examen() -> void:
	_gestor.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	_gestor.seleccionar_sistema("bicapa")
	assert_true(_gestor.puede_acelerar_reloj())
	var factores: PackedFloat32Array = _gestor.criterios_sistema.factores_aceleracion
	assert_almost_eq(_gestor.factor_reloj(), 1.0, 1e-6, "empieza a tiempo real")
	_gestor.iniciar_sesion()
	_empezar(0)
	_pintar(3.0)
	_terminar_capa()
	while _gestor.factor_reloj() < factores[factores.size() - 1]:
		_gestor.cambiar_aceleracion()
	var factor: float = _gestor.factor_reloj()
	assert_gt(factor, 1.0)
	var antes: float = _gestor.espera_sistema()["restante_s"]
	_gestor.avanzar(1.0)
	assert_almost_eq(_gestor.espera_sistema()["restante_s"], maxf(antes - factor, 0.0), 0.01)
	assert_almost_eq(_adelantado_s, factor - 1.0, 0.01, "paint/ adelanta el secado lo mismo")
	# En examen no se puede acelerar.
	_gestor.volver_al_menu()
	assert_true(_gestor.establecer_modo(GestorSesion.MODO_EXAMEN))
	assert_false(_gestor.puede_acelerar_reloj())
	assert_almost_eq(_gestor.factor_reloj(), 1.0, 1e-6)
	_gestor.cambiar_aceleracion()
	assert_almost_eq(_gestor.factor_reloj(), 1.0, 1e-6)


func test_terminar_sistema_con_capas_pendientes() -> void:
	_gestor.seleccionar_sistema("monocapa")
	_gestor.iniciar_sesion()
	_empezar(0)
	_pintar(3.0)
	_terminar_capa()
	assert_true(_gestor.terminar_sistema())
	assert_eq(_gestor.estado, GestorSesion.ESTADO_EVALUANDO)
	var practica: PracticaSistema = _terminados[0][1]
	assert_eq(practica.errores_de(CriteriosSistema.ERROR_CAPA_SIN_APLICAR).size(), 1)


func test_cancelar_una_capa_cancela_el_sistema() -> void:
	_gestor.seleccionar_sistema("bicapa")
	_gestor.iniciar_sesion()
	_empezar(0)
	assert_true(_gestor.terminar_sesion(GestorSesion.MOTIVO_CANCELADA))
	assert_eq(_gestor.estado, GestorSesion.ESTADO_MENU)
	assert_false(_gestor.sistema_en_marcha())
	assert_eq(str(_gestor.historial[0]["estado"]), "cancelado")


func test_sin_respuesta_de_evaluation_se_muestran_resultados_sin_nota() -> void:
	_gestor.seleccionar_sistema("monocapa")
	_gestor.iniciar_sesion()
	_empezar(0)
	_pintar(1.0)
	_terminar_capa()
	_gestor.terminar_sistema()
	_gestor.avanzar(_config.segundos_max_espera_evaluacion + 0.1)
	assert_eq(_gestor.estado, GestorSesion.ESTADO_RESULTADOS)
	assert_null(_gestor.ultimo_resultado_sistema)


func test_quitar_sistema_vuelve_al_producto_de_la_pieza() -> void:
	_gestor.seleccionar_sistema("tricapa")
	_gestor.quitar_sistema()
	assert_null(_gestor.sistema)
	assert_eq(_gestor.producto.id, "imprimacion_epoxi")
	# Elegir un producto también quita el sistema.
	_gestor.seleccionar_sistema("tricapa")
	assert_true(_gestor.seleccionar_producto("acabado_poliuretano"))
	assert_null(_gestor.sistema)


func test_siguiente_alumno_entre_capas_abandona_el_sistema() -> void:
	_gestor.seleccionar_sistema("bicapa")
	_gestor.iniciar_sesion()
	_empezar(0)
	_pintar(1.0)
	_terminar_capa()
	assert_eq(_gestor.estado, GestorSesion.ESTADO_ENTRE_CAPAS)
	assert_true(_gestor.siguiente_alumno())
	assert_eq(_gestor.estado, GestorSesion.ESTADO_MENU)
	assert_false(_gestor.sistema_en_marcha(), "el sistema del anterior no sigue")
	assert_eq(str(_gestor.historial[_gestor.historial.size() - 1]["estado"]), "cancelado")
	assert_not_null(_gestor.sistema, "el siguiente tiene el mismo sistema elegido")
