extends GutTest
## Lógica de una práctica de un sistema de pintado (PracticaSistema): orden de las capas, manos y
## «Dejar secar» juzgado contra la ventana de repintado de cada producto (VentanaRepintado):
## dentro de la ventana, demasiado corto, demasiado largo y producto sin máximo. No hay esperas
## reales: el tiempo solo avanza con dejar_secar().
## Sistema fabricado aquí con productos de data/: imprimación epoxi (oreo 10 min; repintado 5 h a
## 48 h), base bicapa (oreo 5 min; repintado desde 15 min, sin máximo) y barniz 2K.

const MINUTO := 60.0
const HORA := 3600.0
const DIA := 86400.0


static func sistema_prueba() -> SistemaPintado:
	var s := SistemaPintado.new()
	s.id = "prueba"
	s.nombre = "Sistema de prueba"
	for producto in ["imprimacion_epoxi", "base_bicapa", "barniz_2k"]:
		var c := CapaSistema.new()
		c.producto_id = producto
		c.manos = 2
		c.espesor_seco_objetivo_um = 20.0
		c.espesor_seco_min_um = 15.0
		c.espesor_seco_max_um = 25.0
		c.motivo_orden = "va debajo"
		s.capas.append(c)
	return s


func _practica() -> PracticaSistema:
	return PracticaSistema.new(sistema_prueba(), Fichas.criterios_sistema())


## Pinta una mano (unas muestras con pintura; el tiempo no avanza: no hay esperas reales).
func _pintar(p: PracticaSistema) -> void:
	for k in 10:
		p.registrar_pulverizado()


## Pinta una capa entera: mano, dejar secar entre_manos, mano y terminar.
func _capa(p: PracticaSistema, k: int, entre_manos: float) -> void:
	assert_true(p.empezar_capa(k))
	_pintar(p)
	assert_true(p.dejar_secar(entre_manos))
	_pintar(p)
	assert_true(p.terminar_capa())


func test_el_sistema_de_prueba_y_las_ventanas_de_data() -> void:
	assert_eq(sistema_prueba().validar(), PackedStringArray())
	var epoxi := Fichas.producto("imprimacion_epoxi")
	assert_eq(VentanaRepintado.de(epoxi, VentanaRepintado.ENTRE_CAPAS), Vector2(5 * HORA, 48 * HORA), "epoxi: 5 h a 48 h")
	assert_eq(VentanaRepintado.de(epoxi, VentanaRepintado.ENTRE_MANOS), Vector2(10 * MINUTO, 48 * HORA), "entre manos: del oreo al máximo")
	assert_eq(VentanaRepintado.de(Fichas.producto("base_bicapa"), VentanaRepintado.ENTRE_CAPAS), Vector2(15 * MINUTO, 0.0),
		"base: sin máximo")
	for id in Fichas.listar(Fichas.CARPETA_PRODUCTOS):
		var p := Fichas.producto(id)
		assert_gt(p.tiempo_repintado_min_s, 0.0, "%s: mínimo de repintado" % id)
		assert_true(p.tiempo_repintado_max_s == 0.0 or p.tiempo_repintado_max_s >= p.tiempo_repintado_min_s, id)


func test_dentro_de_la_ventana_no_hay_errores() -> void:
	var p := _practica()
	_capa(p, 0, 15 * MINUTO)
	assert_true(p.dejar_secar(8 * HORA), "entre capas: secar la epoxi")
	_capa(p, 1, 10 * MINUTO)
	assert_true(p.dejar_secar(30 * MINUTO))
	_capa(p, 2, 5 * MINUTO)
	assert_true(p.completa())
	assert_eq(p.errores, [] as Array[Dictionary], "sin errores")
	assert_eq(p.orden_aplicado, PackedInt32Array([0, 1, 2]))
	assert_almost_eq(p.reloj_s, 15 * MINUTO + 8 * HORA + 10 * MINUTO + 30 * MINUTO + 5 * MINUTO, 1e-3,
		"el reloj es la suma de lo dejado secar")
	assert_eq(p.secados.size(), 5)


func test_demasiado_corto_entre_capas_es_error_con_los_numeros() -> void:
	var p := _practica()
	_capa(p, 0, 15 * MINUTO)
	p.dejar_secar(1 * HORA)
	p.empezar_capa(1)
	assert_eq(p.errores_de(CriteriosSistema.ERROR_SECADO_CORTO).size(), 0, "se juzga al echar pintura, no al elegir la capa")
	_pintar(p)
	var errores := p.errores_de(CriteriosSistema.ERROR_SECADO_CORTO)
	assert_eq(errores.size(), 1)
	var e := errores[0]
	assert_eq(str(e["entre"]), VentanaRepintado.ENTRE_CAPAS)
	assert_eq(str(e["texto"]), "«Base bicapa (color)» sobre «Imprimación epoxi 2K»: dejaste secar 1 h; la ficha de «Imprimación epoxi 2K» pide entre 5 h y 48 h.")
	assert_string_contains(str(e["causa"]), "disolvente atrapado")
	assert_almost_eq(float(e["secado_s"]), HORA, 1e-3)
	assert_almost_eq(float(e["minimo_s"]), 5 * HORA, 1e-3)
	assert_almost_eq(float(e["maximo_s"]), 48 * HORA, 1e-3)


func test_sin_dejar_secar_nada_tambien_es_corto() -> void:
	var p := _practica()
	_capa(p, 0, 15 * MINUTO)
	p.empezar_capa(1)
	_pintar(p)
	var e := p.errores_de(CriteriosSistema.ERROR_SECADO_CORTO)
	assert_eq(e.size(), 1)
	assert_string_contains(str(e[0]["texto"]), "dejaste secar 0 s")


func test_demasiado_largo_entre_capas_es_otro_error() -> void:
	var p := _practica()
	_capa(p, 0, 15 * MINUTO)
	p.dejar_secar(7 * DIA)
	p.empezar_capa(1)
	_pintar(p)
	assert_eq(p.errores_de(CriteriosSistema.ERROR_SECADO_CORTO).size(), 0)
	var errores := p.errores_de(CriteriosSistema.ERROR_SECADO_LARGO)
	assert_eq(errores.size(), 1)
	assert_string_contains(str(errores[0]["texto"]), "dejaste secar 7 días; la ficha de «Imprimación epoxi 2K» pide entre 5 h y 48 h")
	assert_string_contains(str(errores[0]["causa"]), "hay que lijar")


func test_producto_sin_maximo_solo_mira_el_minimo() -> void:
	var p := _practica()
	_capa(p, 0, 15 * MINUTO)
	p.dejar_secar(8 * HORA)
	_capa(p, 1, 10 * MINUTO)
	# La base no tiene máximo de repintado: 7 días antes del barniz no es un error…
	p.dejar_secar(7 * DIA)
	p.empezar_capa(2)
	_pintar(p)
	assert_eq(p.errores, [] as Array[Dictionary])
	# …pero menos del mínimo, sí.
	var q := _practica()
	_capa(q, 0, 15 * MINUTO)
	q.dejar_secar(8 * HORA)
	_capa(q, 1, 10 * MINUTO)
	q.dejar_secar(5 * MINUTO)
	q.empezar_capa(2)
	_pintar(q)
	var e := q.errores_de(CriteriosSistema.ERROR_SECADO_CORTO)
	assert_eq(e.size(), 1)
	assert_string_contains(str(e[0]["texto"]), "la ficha de «Base bicapa (color)» pide al menos 15 min")


func test_entre_manos_corto_y_largo() -> void:
	var p := _practica()
	p.empezar_capa(0)
	_pintar(p)
	assert_true(p.dejar_secar(5 * MINUTO))
	assert_true(p.mano_terminada())
	_pintar(p)
	assert_false(p.mano_terminada())
	assert_eq(p.mano_actual(), 2)
	var cortos := p.errores_de(CriteriosSistema.ERROR_SECADO_CORTO)
	assert_eq(cortos.size(), 1)
	assert_eq(str(cortos[0]["entre"]), VentanaRepintado.ENTRE_MANOS)
	assert_eq(str(cortos[0]["texto"]), "2.ª mano de «Imprimación epoxi 2K»: dejaste secar 5 min; la ficha de «Imprimación epoxi 2K» pide entre 10 min y 48 h.")
	# Una tercera mano a los 7 días: más del máximo de repintado de la epoxi.
	p.dejar_secar(7 * DIA)
	_pintar(p)
	var largos := p.errores_de(CriteriosSistema.ERROR_SECADO_LARGO)
	assert_eq(largos.size(), 1)
	assert_eq(str(largos[0]["entre"]), VentanaRepintado.ENTRE_MANOS)
	assert_string_contains(str(largos[0]["texto"]), "3.ª mano")


func test_varios_saltos_se_suman() -> void:
	var p := _practica()
	_capa(p, 0, 15 * MINUTO)
	p.dejar_secar(2 * HORA)
	p.dejar_secar(2 * HORA)
	p.dejar_secar(1 * HORA)
	var info := p.secado_actual()
	assert_eq(str(info["entre"]), VentanaRepintado.ENTRE_CAPAS)
	assert_almost_eq(float(info["secado_s"]), 5 * HORA, 1e-3)
	p.empezar_capa(1)
	# Con la capa elegida y aún sin pintura, se sigue secando la de debajo.
	assert_eq(int(p.secado_actual()["capa"]), 0)
	assert_true(p.dejar_secar(1 * HORA))
	_pintar(p)
	assert_eq(p.errores, [] as Array[Dictionary], "5 h + 1 h: dentro de la ventana de la epoxi")


func test_no_hay_nada_que_secar() -> void:
	var p := _practica()
	assert_false(p.dejar_secar(HORA), "ninguna capa todavía")
	p.empezar_capa(0)
	assert_false(p.dejar_secar(HORA), "capa sin pintura")
	assert_eq(str(p.secado_actual()["entre"]), "")
	_pintar(p)
	assert_false(p.dejar_secar(0.0), "0 s no es secar")
	assert_true(p.dejar_secar(HORA))


func test_capa_fuera_de_orden_es_error_con_su_causa() -> void:
	var p := _practica()
	_capa(p, 0, 15 * MINUTO)
	p.dejar_secar(8 * HORA)
	assert_true(p.empezar_capa(2))
	var errores := p.errores_de(CriteriosSistema.ERROR_ORDEN)
	assert_eq(errores.size(), 1)
	assert_eq(int(errores[0]["capa"]), 2)
	assert_string_contains(str(errores[0]["texto"]), "Aplicaste «Barniz 2K» antes que «Base bicapa (color)»")
	assert_eq(str(errores[0]["causa"]), "va debajo")
	assert_eq(p.capa_debajo(2), 0, "el barniz queda encima de la epoxi")
	_pintar(p)
	p.terminar_capa()
	p.dejar_secar(HORA)
	assert_true(p.empezar_capa(1))
	assert_eq(p.errores_de(CriteriosSistema.ERROR_ORDEN).size(), 1, "la base después ya no es otro error de orden")


func test_primera_capa_fuera_de_orden() -> void:
	var p := _practica()
	assert_true(p.empezar_capa(1))
	assert_eq(p.errores_de(CriteriosSistema.ERROR_ORDEN).size(), 1)
	assert_eq(p.capa_debajo(1), -1, "sobre el sustrato")
	_pintar(p)
	assert_eq(p.errores_de(CriteriosSistema.ERROR_SECADO_CORTO).size(), 0, "sobre el aluminio no hay nada que secar")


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


func test_textos_de_tiempo() -> void:
	assert_eq(VentanaRepintado.texto_tiempo(45.0), "45 s")
	assert_eq(VentanaRepintado.texto_tiempo(180.0), "3 min")
	assert_eq(VentanaRepintado.texto_tiempo(90.0), "1,5 min")
	assert_eq(VentanaRepintado.texto_tiempo(5 * HORA), "5 h")
	assert_eq(VentanaRepintado.texto_tiempo(4800.0), "1 h 20 min")
	assert_eq(VentanaRepintado.texto_tiempo(24 * HORA), "24 h")
	assert_eq(VentanaRepintado.texto_tiempo(48 * HORA), "48 h")
	assert_eq(VentanaRepintado.texto_tiempo(7 * DIA), "7 días")
	assert_eq(VentanaRepintado.texto(Vector2(5 * HORA, 48 * HORA)), "entre 5 h y 48 h")
	assert_eq(VentanaRepintado.texto(Vector2(15 * MINUTO, 0.0)), "al menos 15 min")
	assert_almost_eq(VentanaRepintado.leer_tiempo("15 min"), 900.0, 1e-3)
	assert_almost_eq(VentanaRepintado.leer_tiempo("1,5 h"), 5400.0, 1e-3)
	assert_almost_eq(VentanaRepintado.leer_tiempo("7 d"), 7 * DIA, 1e-3)
	assert_almost_eq(VentanaRepintado.leer_tiempo("7 días"), 7 * DIA, 1e-3)
	assert_almost_eq(VentanaRepintado.leer_tiempo("10"), 600.0, 1e-3, "un número solo: minutos")
	assert_eq(VentanaRepintado.leer_tiempo("mucho"), -1.0)


func test_juzgar() -> void:
	var ventana := Vector2(5 * HORA, 48 * HORA)
	assert_eq(VentanaRepintado.juzgar(4 * HORA, ventana), VentanaRepintado.CORTO)
	assert_eq(VentanaRepintado.juzgar(5 * HORA, ventana), VentanaRepintado.BIEN, "el mínimo justo vale")
	assert_eq(VentanaRepintado.juzgar(48 * HORA, ventana), VentanaRepintado.BIEN, "el máximo justo vale")
	assert_eq(VentanaRepintado.juzgar(49 * HORA, ventana), VentanaRepintado.LARGO)
	assert_eq(VentanaRepintado.juzgar(30 * DIA, Vector2(5 * HORA, 0.0)), VentanaRepintado.BIEN, "sin máximo")
