extends GutTest
## FlujoFeria (feria/flujo_feria.gd): el flujo completo del modo feria, sin escena:
## espera → mano → tutorial → reto → evaluando → resultado → siguiente persona; el reinicio al
## quitarse las gafas, el contador de visitantes y la mejor nota del día.

var _config: ConfiguracionFeria
var _estado: EstadoFeria
var _flujo: FlujoFeria
var _ahora: float = 1000.0
var _dia := "2026-11-14"


func before_each() -> void:
	_config = ConfiguracionFeria.por_defecto().duplicate() as ConfiguracionFeria
	_estado = EstadoFeria.new()
	_estado.fecha_hoy = func() -> String: return _dia
	_flujo = FlujoFeria.new(_config, _estado)
	_flujo.reloj = func() -> float: return _ahora
	_dia = "2026-11-14"
	_ahora = 1000.0


## Avanza `segundos` en pasos de 0,1 s, con la práctica a punto.
func _avanzar(segundos: float, corriendo: bool = true) -> void:
	_flujo.practica_corriendo = corriendo
	var pasos := roundi(segundos / 0.1)
	for i in pasos:
		_ahora += 0.1
		_flujo.avanzar(0.1)


func _hasta_el_tutorial(mano: StringName = &"derecha") -> void:
	assert_true(_flujo.disparar())
	assert_true(_flujo.elegir_mano(mano))


func _hasta_el_reto() -> void:
	_hasta_el_tutorial()
	assert_true(_flujo.saltar_tutorial())


func _hasta_el_resultado(nota: float = 7.0) -> void:
	_hasta_el_reto()
	assert_true(_flujo.terminar_reto())
	assert_true(_flujo.resultado_listo(nota, 10.0, PackedStringArray(["Consejo"])))


# --- El flujo completo -------------------------------------------------------------------

func test_empieza_en_la_espera() -> void:
	assert_eq(_flujo.fase, FlujoFeria.ESPERA)
	assert_eq(_flujo.mano, &"")


func test_flujo_completo_de_una_persona() -> void:
	watch_signals(_flujo)
	assert_true(_flujo.disparar(), "el gatillo saca de la espera")
	assert_eq(_flujo.fase, FlujoFeria.MANO)
	assert_true(_flujo.elegir_mano(&"izquierda"))
	assert_eq(_flujo.fase, FlujoFeria.TUTORIAL)
	assert_eq(_flujo.mano, &"izquierda")
	assert_true(_flujo.saltar_tutorial())
	assert_eq(_flujo.fase, FlujoFeria.RETO)
	assert_true(_flujo.terminar_reto())
	assert_eq(_flujo.fase, FlujoFeria.EVALUANDO)
	assert_signal_emitted(_flujo, "fin_de_reto_pedido")
	assert_true(_flujo.resultado_listo(8.2, 10.0, PackedStringArray(["A", "B"])))
	assert_eq(_flujo.fase, FlujoFeria.RESULTADO)
	assert_eq(_flujo.nota, 82)
	assert_eq(_flujo.consejos, PackedStringArray(["A", "B"]))
	assert_true(_flujo.siguiente_persona())
	assert_eq(_flujo.fase, FlujoFeria.ESPERA)
	assert_eq(_flujo.mano, &"", "la mano se vuelve a preguntar")
	assert_eq(_flujo.nota, 0)
	assert_eq(_flujo.consejos.size(), 0)
	assert_signal_emit_count(_flujo, "fase_cambiada", 6)


func test_cada_fase_solo_acepta_lo_suyo() -> void:
	assert_false(_flujo.elegir_mano(&"izquierda"), "sin pulsar el gatillo no hay mano")
	assert_false(_flujo.saltar_tutorial())
	assert_false(_flujo.terminar_reto())
	assert_false(_flujo.resultado_listo(5.0, 10.0, PackedStringArray()))
	assert_false(_flujo.siguiente_persona())
	_flujo.disparar()
	assert_false(_flujo.disparar(), "el gatillo ya no hace nada en la pantalla de la mano")
	assert_false(_flujo.elegir_mano(&"centro"), "solo izquierda o derecha")
	assert_eq(_flujo.fase, FlujoFeria.MANO)


func test_sin_tutorial_la_mano_lleva_al_reto() -> void:
	_config.tutorial_activo = false
	_flujo.disparar()
	_flujo.elegir_mano(&"derecha")
	assert_eq(_flujo.fase, FlujoFeria.RETO)


# --- Tutorial ------------------------------------------------------------------------------

func test_tutorial_avanza_paso_a_paso_con_lo_que_hace_el_visitante() -> void:
	_hasta_el_tutorial()
	assert_eq(_flujo.paso, 0)
	# Sin apuntar a la pieza no se da el paso.
	_flujo.registrar_lectura(false, false, MonitorEnVivo.SIN_DATO, MonitorEnVivo.SIN_DATO)
	_avanzar(3.0)
	assert_eq(_flujo.paso, 0)
	# 1. apuntar
	_flujo.registrar_lectura(true, false, MonitorEnVivo.FUERA, MonitorEnVivo.SIN_DATO)
	_avanzar(1.2)
	assert_eq(_flujo.paso, 1)
	# 2. distancia buena (semáforo en verde)
	_avanzar(1.0)
	assert_eq(_flujo.paso, 1, "todavía no está en verde")
	_flujo.registrar_lectura(true, false, MonitorEnVivo.OPTIMO, MonitorEnVivo.SIN_DATO)
	_avanzar(2.2)
	assert_eq(_flujo.paso, 2)
	# 3. gatillo
	_flujo.registrar_lectura(true, true, MonitorEnVivo.OPTIMO, MonitorEnVivo.FUERA)
	_avanzar(1.2)
	assert_eq(_flujo.paso, 3)
	# 4. velocidad en verde con el gatillo apretado
	_avanzar(1.0)
	assert_eq(_flujo.paso, 3)
	_flujo.registrar_lectura(true, true, MonitorEnVivo.OPTIMO, MonitorEnVivo.OPTIMO)
	_avanzar(2.2)
	assert_eq(_flujo.fase, FlujoFeria.RETO, "último paso hecho: al reto")


func test_la_condicion_se_cuenta_seguida_si_se_pierde_empieza_de_nuevo() -> void:
	_hasta_el_tutorial()
	_flujo.registrar_lectura(true, false, MonitorEnVivo.FUERA, MonitorEnVivo.SIN_DATO)
	_avanzar(0.8)
	_flujo.registrar_lectura(false, false, MonitorEnVivo.SIN_DATO, MonitorEnVivo.SIN_DATO)
	_avanzar(0.1)
	_flujo.registrar_lectura(true, false, MonitorEnVivo.FUERA, MonitorEnVivo.SIN_DATO)
	_avanzar(0.8)
	assert_eq(_flujo.paso, 0, "0,8 + 0,8 no son 1 s seguido")
	_avanzar(0.4)
	assert_eq(_flujo.paso, 1)


func test_un_paso_atascado_se_da_por_hecho_al_pasar_su_maximo() -> void:
	_hasta_el_tutorial()
	_flujo.registrar_lectura(false, false, MonitorEnVivo.SIN_DATO, MonitorEnVivo.SIN_DATO)
	_avanzar(_config.pasos_tutorial[0].segundos_max + 0.3)
	assert_eq(_flujo.paso, 1)


func test_el_tutorial_acaba_solo_a_los_45_segundos() -> void:
	_hasta_el_tutorial()
	_flujo.registrar_lectura(false, false, MonitorEnVivo.SIN_DATO, MonitorEnVivo.SIN_DATO)
	_avanzar(_config.segundos_tutorial - 1.0)
	assert_eq(_flujo.fase, FlujoFeria.TUTORIAL)
	_avanzar(1.5)
	assert_eq(_flujo.fase, FlujoFeria.RETO)


func test_el_tutorial_no_corre_con_la_cuenta_atras_ni_en_pausa() -> void:
	_hasta_el_tutorial()
	_avanzar(_config.segundos_tutorial + 10.0, false)
	assert_eq(_flujo.fase, FlujoFeria.TUTORIAL)
	assert_eq(_flujo.tiempo_tutorial_s, 0.0)


func test_el_tutorial_se_puede_saltar() -> void:
	_hasta_el_tutorial()
	assert_true(_flujo.saltar_tutorial())
	assert_eq(_flujo.fase, FlujoFeria.RETO)


func test_condiciones_de_los_pasos() -> void:
	var lectura := {"apunta": true, "gatillo": true, "distancia": MonitorEnVivo.OPTIMO, "velocidad": MonitorEnVivo.OPTIMO}
	for condicion in PasoFeria.CONDICIONES:
		assert_true(FlujoFeria.cumple(condicion, lectura), String(condicion))
		assert_false(FlujoFeria.cumple(condicion, {}), "sin lectura no se cumple %s" % condicion)
	lectura["distancia"] = MonitorEnVivo.ACEPTABLE
	assert_false(FlujoFeria.cumple(PasoFeria.CONDICION_DISTANCIA, lectura), "ámbar no es verde")
	lectura["apunta"] = false
	assert_false(FlujoFeria.cumple(PasoFeria.CONDICION_GATILLO, lectura), "el gatillo cuenta apuntando a la pieza")


# --- Reto ------------------------------------------------------------------------------------

func test_el_reto_acaba_a_los_90_segundos_pintando() -> void:
	_hasta_el_reto()
	watch_signals(_flujo)
	_avanzar(_config.segundos_reto - 1.0)
	assert_eq(_flujo.fase, FlujoFeria.RETO)
	assert_almost_eq(_flujo.segundos_reto_restantes(), 1.0, 0.15)
	_avanzar(1.5)
	assert_eq(_flujo.fase, FlujoFeria.EVALUANDO)
	assert_signal_emit_count(_flujo, "fin_de_reto_pedido", 1)


func test_el_reloj_del_reto_no_corre_en_la_cuenta_atras_ni_en_pausa() -> void:
	_hasta_el_reto()
	_avanzar(_config.segundos_reto + 20.0, false)
	assert_eq(_flujo.fase, FlujoFeria.RETO)
	assert_eq(_flujo.tiempo_reto_s, 0.0)


func test_se_puede_terminar_antes() -> void:
	_hasta_el_reto()
	_avanzar(10.0)
	assert_true(_flujo.terminar_reto())
	assert_eq(_flujo.fase, FlujoFeria.EVALUANDO)


# --- Contador y mejor nota del día -----------------------------------------------------------

func test_cuenta_un_visitante_al_empezar_el_reto() -> void:
	_flujo.disparar()
	_flujo.elegir_mano(&"derecha")
	assert_eq(_estado.visitantes_hoy(), 0, "en el tutorial todavía no cuenta")
	_flujo.saltar_tutorial()
	assert_eq(_estado.visitantes_hoy(), 1)


func test_quien_se_va_en_la_espera_o_la_mano_no_cuenta() -> void:
	_flujo.disparar()
	_flujo.reiniciar(&"inactividad")
	_flujo.disparar()
	_flujo.elegir_mano(&"izquierda")
	_flujo.reiniciar(&"gafas")
	assert_eq(_estado.visitantes_hoy(), 0)


func test_varias_personas_suman_y_la_mejor_nota_se_queda() -> void:
	_hasta_el_resultado(6.0)
	_flujo.siguiente_persona()
	_hasta_el_resultado(9.0)
	_flujo.siguiente_persona()
	_hasta_el_resultado(7.5)
	assert_eq(_estado.visitantes_hoy(), 3)
	assert_eq(_estado.mejor_nota_hoy(), 90)


func test_se_celebra_solo_si_supera_la_mejor_del_dia_y_el_umbral() -> void:
	_config.nota_minima_celebracion = 40
	watch_signals(_flujo)
	# Primera persona, nota por debajo del umbral: se anota pero no se celebra.
	_hasta_el_resultado(3.0)
	assert_false(_flujo.celebrar)
	assert_eq(_estado.mejor_nota_hoy(), 30)
	_flujo.siguiente_persona()
	# Segunda: supera la mejor y el umbral.
	_hasta_el_resultado(6.0)
	assert_true(_flujo.celebrar)
	assert_signal_emit_count(_flujo, "celebracion_pedida", 1)
	_flujo.siguiente_persona()
	# Tercera: buena pero no supera la mejor del día.
	_hasta_el_resultado(5.5)
	assert_false(_flujo.celebrar)
	_flujo.siguiente_persona()
	# Cuarta: empata, tampoco.
	_hasta_el_resultado(6.0)
	assert_false(_flujo.celebrar, "igualar no es superar")
	_flujo.siguiente_persona()
	# Quinta: la supera.
	_hasta_el_resultado(6.1)
	assert_true(_flujo.celebrar)
	assert_signal_emit_count(_flujo, "celebracion_pedida", 2)


func test_la_celebracion_se_apaga_con_la_siguiente_persona() -> void:
	_hasta_el_resultado(9.0)
	assert_true(_flujo.celebrar)
	_flujo.siguiente_persona()
	assert_false(_flujo.celebrar)


func test_otro_dia_empieza_de_cero() -> void:
	_hasta_el_resultado(9.0)
	_flujo.siguiente_persona()
	_dia = "2026-11-15"
	assert_eq(_estado.visitantes_hoy(), 0)
	_hasta_el_resultado(2.0)
	assert_eq(_estado.mejor_nota_hoy(), 20, "la mejor de ayer ya no cuenta")


func test_la_nota_se_pasa_a_0_100_con_su_maximo() -> void:
	_hasta_el_reto()
	_flujo.terminar_reto()
	_flujo.resultado_listo(3.0, 5.0, PackedStringArray())
	assert_eq(_flujo.nota, 60)


func test_un_resultado_sin_nota_maxima_da_0() -> void:
	_hasta_el_reto()
	_flujo.terminar_reto()
	_flujo.resultado_listo(3.0, 0.0, PackedStringArray())
	assert_eq(_flujo.nota, 0)


# --- Reinicio -------------------------------------------------------------------------------

func test_quitarse_las_gafas_unos_segundos_vuelve_a_la_espera_en_cada_fase() -> void:
	for preparar: Callable in [
			func() -> void: _flujo.disparar(),
			func() -> void: _hasta_el_tutorial(),
			func() -> void: _hasta_el_reto(),
			func() -> void: _hasta_el_resultado()]:
		_flujo.reiniciar()
		_flujo.gafas_puestas = true
		preparar.call()
		var fase_antes := _flujo.fase
		_flujo.gafas_cambiado(false)
		_ahora += _config.segundos_gafas_quitadas + 1.0
		_flujo.gafas_cambiado(true)
		assert_eq(_flujo.fase, FlujoFeria.ESPERA, "desde %s" % fase_antes)
		assert_eq(_flujo.motivo_reinicio, &"gafas")
		assert_eq(_flujo.mano, &"")


func test_quitarse_las_gafas_un_momento_no_reinicia() -> void:
	_hasta_el_reto()
	_flujo.gafas_cambiado(false)
	_ahora += _config.segundos_gafas_quitadas - 2.0
	_flujo.gafas_cambiado(true)
	assert_eq(_flujo.fase, FlujoFeria.RETO)


func test_con_las_gafas_aun_quitadas_se_reinicia_al_pasar_el_tiempo() -> void:
	_hasta_el_reto()
	_flujo.gafas_cambiado(false)
	_avanzar(_config.segundos_gafas_quitadas + 0.5, false)
	assert_eq(_flujo.fase, FlujoFeria.ESPERA)
	assert_eq(_flujo.motivo_reinicio, &"gafas")


func test_el_tiempo_sin_gafas_se_mide_con_el_reloj_de_pared() -> void:
	# La app de las Pico se duerme al quitarse las gafas y no recibe frames: al volver, solo ha
	# pasado un frame pero el reloj de pared dice que han pasado minutos.
	_hasta_el_reto()
	_flujo.gafas_cambiado(false)
	_ahora += 600.0
	_flujo.gafas_cambiado(true)
	assert_eq(_flujo.fase, FlujoFeria.ESPERA)


func test_en_la_espera_quitarse_las_gafas_no_hace_nada() -> void:
	watch_signals(_flujo)
	_flujo.gafas_cambiado(false)
	_ahora += 100.0
	_avanzar(10.0, false)
	_flujo.gafas_cambiado(true)
	assert_eq(_flujo.fase, FlujoFeria.ESPERA)
	assert_signal_not_emitted(_flujo, "fase_cambiada")


func test_sin_elegir_la_mano_vuelve_a_la_espera() -> void:
	_flujo.disparar()
	_avanzar(_config.segundos_inactividad_mano - 1.0)
	assert_eq(_flujo.fase, FlujoFeria.MANO)
	_avanzar(1.5)
	assert_eq(_flujo.fase, FlujoFeria.ESPERA)
	assert_eq(_flujo.motivo_reinicio, &"inactividad")


func test_con_la_nota_a_la_vista_vuelve_sola_a_la_espera() -> void:
	_hasta_el_resultado()
	_avanzar(_config.segundos_resultado_max + 1.0, false)
	assert_eq(_flujo.fase, FlujoFeria.ESPERA)


func test_sin_limite_en_el_resultado_se_queda() -> void:
	_config.segundos_resultado_max = 0.0
	_hasta_el_resultado()
	_avanzar(500.0, false)
	assert_eq(_flujo.fase, FlujoFeria.RESULTADO)


func test_reiniciar_deja_todo_a_cero() -> void:
	_hasta_el_reto()
	_avanzar(30.0)
	_flujo.reiniciar(&"emergencia")
	assert_eq(_flujo.fase, FlujoFeria.ESPERA)
	assert_eq(_flujo.tiempo_reto_s, 0.0)
	assert_eq(_flujo.tiempo_tutorial_s, 0.0)
	assert_eq(_flujo.paso, 0)
	assert_false(_flujo.practica_corriendo)
	assert_eq(_flujo.segundos_reto_restantes(), _config.segundos_reto)


func test_la_segunda_persona_empieza_como_la_primera() -> void:
	_hasta_el_resultado(8.0)
	_flujo.siguiente_persona()
	_hasta_el_tutorial(&"izquierda")
	assert_eq(_flujo.paso, 0)
	assert_eq(_flujo.tiempo_tutorial_s, 0.0)
	assert_eq(_flujo.mano, &"izquierda")
