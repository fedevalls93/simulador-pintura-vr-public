extends GutTest
## Lógica de una práctica de un sistema de pintado (PracticaSistema): orden de las capas,
## manos, oreo entre manos, espera antes de la capa siguiente y reloj acelerable.
## Usa un sistema fabricado aquí (no depende de los valores de data/sistemas/).


## Sistema de 3 capas: base (2 manos, oreo 5 min, espera 15 min), intermedia (2 manos, oreo
## 5 min, espera 15 min) y barniz (2 manos, oreo 3 min).
static func sistema_prueba() -> SistemaPintado:
	var s := SistemaPintado.new()
	s.id = "prueba"
	s.nombre = "Sistema de prueba"
	for datos in [["base_bicapa", 300.0, 900.0, "riesgo de levantado"],
			["intermedia_perlada", 300.0, 900.0, "riesgo de pérdida de brillo"],
			["barniz_2k", 180.0, 0.0, ""]]:
		var c := CapaSistema.new()
		c.producto_id = datos[0]
		c.manos = 2
		c.espesor_seco_objetivo_um = 20.0
		c.espesor_seco_min_um = 15.0
		c.espesor_seco_max_um = 25.0
		c.tiempo_oreo_entre_manos_s = datos[1]
		c.tiempo_espera_siguiente_s = datos[2]
		c.riesgo_espera_insuficiente = datos[3]
		c.riesgo_oreo_insuficiente = "riesgo de descuelgue"
		c.motivo_orden = "va debajo"
		s.capas.append(c)
	return s


func _practica(margen: float = 0.0) -> PracticaSistema:
	var cs := CriteriosSistema.new()
	cs.margen_espera = margen
	return PracticaSistema.new(sistema_prueba(), cs)


## Pinta una mano: unas muestras con pintura repartidas en "segundos" (la última, al final).
func _pintar(p: PracticaSistema, segundos: float = 10.0) -> void:
	for k in 10:
		p.registrar_pulverizado()
		p.avanzar(segundos / 10.0)
	p.registrar_pulverizado()


func test_el_sistema_de_prueba_es_valido() -> void:
	assert_eq(sistema_prueba().validar(), PackedStringArray())
	assert_almost_eq(sistema_prueba().espesor_total_objetivo(), 60.0, 1e-5, "0 = la suma de las capas")


func test_en_orden_y_con_los_tiempos_no_hay_errores() -> void:
	var p := _practica()
	assert_true(p.empezar_capa(0))
	_pintar(p)
	assert_true(p.terminar_mano())
	p.avanzar(300.0)
	_pintar(p)
	assert_eq(p.mano_actual(), 2)
	assert_true(p.terminar_capa())
	p.avanzar(900.0)
	assert_eq(p.siguiente_recomendada(), 1)
	assert_true(p.empezar_capa(1))
	_pintar(p)
	assert_true(p.terminar_mano())
	p.avanzar(301.0)
	_pintar(p)
	p.terminar_capa()
	p.avanzar(901.0)
	assert_true(p.empezar_capa(2))
	_pintar(p)
	p.terminar_mano()
	p.avanzar(181.0)
	_pintar(p)
	p.terminar_capa()
	assert_true(p.completa())
	assert_eq(p.errores, [] as Array[Dictionary], "sin errores")
	assert_eq(p.orden_aplicado, PackedInt32Array([0, 1, 2]))


func test_capa_fuera_de_orden_es_error_con_su_causa() -> void:
	var p := _practica()
	assert_true(p.empezar_capa(0))
	_pintar(p)
	p.terminar_capa()
	p.avanzar(2000.0)
	# Barniz antes que la intermedia.
	assert_true(p.empezar_capa(2))
	var errores := p.errores_de(CriteriosSistema.ERROR_ORDEN)
	assert_eq(errores.size(), 1)
	assert_eq(int(errores[0]["capa"]), 2)
	assert_string_contains(str(errores[0]["texto"]), "Barniz 2K")
	assert_string_contains(str(errores[0]["texto"]), "antes que «Capa intermedia perlada»")
	assert_eq(str(errores[0]["causa"]), "va debajo")
	assert_eq(p.capa_debajo(2), 0, "el barniz queda encima de la base")
	# La intermedia después: ya no es otro error de orden (es el mismo).
	p.terminar_capa()
	p.avanzar(2000.0)
	assert_true(p.empezar_capa(1))
	assert_eq(p.errores_de(CriteriosSistema.ERROR_ORDEN).size(), 1)


func test_primera_capa_fuera_de_orden() -> void:
	var p := _practica()
	assert_true(p.empezar_capa(1))
	assert_eq(p.errores_de(CriteriosSistema.ERROR_ORDEN).size(), 1)
	assert_eq(p.capa_debajo(1), -1, "sobre el sustrato")


func test_capa_siguiente_sin_esperar_es_error_con_el_riesgo() -> void:
	var p := _practica()
	p.empezar_capa(0)
	_pintar(p)
	p.terminar_capa()
	p.avanzar(180.0)
	assert_eq(p.espera_actual()["tipo"], "capa")
	assert_almost_eq(p.espera_restante_s(), 720.0, 0.5)
	p.empezar_capa(1)
	# La espera se comprueba al echar pintura, no al elegir la capa.
	assert_eq(p.errores_de(CriteriosSistema.ERROR_ESPERA).size(), 0)
	_pintar(p, 1.0)
	var errores := p.errores_de(CriteriosSistema.ERROR_ESPERA)
	assert_eq(errores.size(), 1)
	var e := errores[0]
	assert_string_contains(str(e["texto"]), "aún sin secar")
	assert_string_contains(str(e["texto"]), "esperaste 3 min de 15 min")
	assert_eq(str(e["causa"]), "riesgo de levantado")
	assert_almost_eq(float(e["exigido_s"]), 900.0, 1e-3)
	assert_almost_eq(float(e["real_s"]), 180.0, 0.01)


func test_oreo_entre_manos_insuficiente_es_error() -> void:
	var p := _practica()
	p.empezar_capa(0)
	_pintar(p)
	assert_true(p.terminar_mano())
	assert_true(p.oreando())
	assert_eq(p.espera_actual()["tipo"], "oreo")
	p.avanzar(60.0)
	_pintar(p, 1.0)
	assert_false(p.oreando())
	assert_eq(p.mano_actual(), 2)
	var errores := p.errores_de(CriteriosSistema.ERROR_OREO_MANOS)
	assert_eq(errores.size(), 1)
	assert_string_contains(str(errores[0]["texto"]), "2.ª mano")
	assert_string_contains(str(errores[0]["texto"]), "a los 1 min de la anterior (oreo entre manos: 5 min)")
	assert_eq(str(errores[0]["causa"]), "riesgo de descuelgue")


func test_el_margen_de_espera_da_por_buena_una_espera_casi_completa() -> void:
	var p := _practica(0.05)
	p.empezar_capa(0)
	_pintar(p)
	p.terminar_mano()
	p.avanzar(290.0)
	_pintar(p, 1.0)
	assert_eq(p.errores_de(CriteriosSistema.ERROR_OREO_MANOS).size(), 0, "290 s de 300: dentro del 5 %")


func test_reloj_acelerado() -> void:
	var p := _practica()
	p.empezar_capa(0)
	_pintar(p)
	p.terminar_capa()
	p.avanzar(1.5, 600.0)
	assert_almost_eq(p.espera_restante_s(), 0.0, 1e-3, "×600: 15 min en 1,5 s")
	p.empezar_capa(1)
	_pintar(p, 1.0)
	assert_eq(p.errores_de(CriteriosSistema.ERROR_ESPERA).size(), 0)


func test_capas_sin_aplicar_y_manos_incompletas() -> void:
	var p := _practica()
	p.empezar_capa(0)
	_pintar(p)
	p.terminar_capa()
	assert_eq(p.errores_de(CriteriosSistema.ERROR_MANOS_INCOMPLETAS).size(), 1, "1 mano de 2")
	p.cerrar()
	var sin_aplicar := p.errores_de(CriteriosSistema.ERROR_CAPA_SIN_APLICAR)
	assert_eq(sin_aplicar.size(), 2)
	assert_eq(int(sin_aplicar[0]["capa"]), 1)
	assert_eq(int(sin_aplicar[1]["capa"]), 2)


func test_texto_tiempo() -> void:
	assert_eq(PracticaSistema.texto_tiempo(45.0), "45 s")
	assert_eq(PracticaSistema.texto_tiempo(180.0), "3 min")
	assert_eq(PracticaSistema.texto_tiempo(90.0), "1,5 min")
	assert_eq(PracticaSistema.texto_tiempo(18000.0), "5 h")
	assert_eq(PracticaSistema.texto_tiempo(4800.0), "1 h 20 min")
