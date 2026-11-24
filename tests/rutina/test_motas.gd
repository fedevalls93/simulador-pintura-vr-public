extends GutTest
## Motas (camino B de docs/propuesta-fase-3d.md, PR 3d-2): sitios al azar con semilla por intento, carga de suciedad s, capa «motas» en
## CapasPintura y detección por ZONA AFECTADA en evaluation/ (densidad suavizada, área mínima del nivel, origen = «rutina» y paso causante).
## Proporcionalidad: error cero → sin motas; más suciedad → más motas; solo salen en las primeras pasadas si s baja con la purga; la
## misma cuenta con un mapa de 2048 y de 512; con el ratón y con el mando sale lo mismo.

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")
const DT := 1.0 / 30.0

var cfg: ConfiguracionRutina


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()


# --- Los sitios ---------------------------------------------------------------------------------

func _geometria(lado: int) -> MapaGeometria:
	var g := MapaGeometria.new()
	assert_true(g.hornear(Ayudas.malla_panel(), Transform3D.IDENTITY, lado, lado, 0, 1))
	return g


func test_la_misma_semilla_da_los_mismos_sitios_y_otra_semilla_otros() -> void:
	var g := _geometria(129)
	var a := SitiosDefectos.generar(g, 3.0, 12345, 128)
	var b := SitiosDefectos.generar(g, 3.0, 12345, 128)
	var c := SitiosDefectos.generar(g, 3.0, 54321, 128)
	assert_eq(a.texels, b.texels)
	assert_eq(a.valores_u, b.valores_u)
	assert_ne(a.texels, c.texels)


func test_la_densidad_es_la_pedida() -> void:
	# Panel de 1 × 0,5 m = 50 dm²: 3 por dm² son unos 150 sitios.
	var s := SitiosDefectos.generar(_geometria(129), 3.0, 7, 128)
	assert_between(s.numero(), 120, 180)
	assert_eq(SitiosDefectos.generar(_geometria(129), 0.0, 7, 128).numero(), 0)


func test_sin_sitios_todo_el_mapa_vale_sin_sitio() -> void:
	var s := SitiosDefectos.generar(_geometria(33), 0.0, 7, 128)
	for u in s.u_por_texel:
		assert_eq(u, SitiosDefectos.SIN_SITIO)


func test_la_u_de_los_sitios_se_reparte_entre_0_y_1() -> void:
	var s := SitiosDefectos.generar(_geometria(129), 3.0, 99, 128)
	var por_debajo := 0
	for u in s.valores_u:
		assert_between(u, 0.0, 1.0)
		if u < 0.5:
			por_debajo += 1
	assert_between(float(por_debajo) / s.numero(), 0.35, 0.65)


func test_los_sitios_proporcionales_a_la_carga() -> void:
	# Con carga s se activan los sitios de u < s: el doble de carga, el doble de motas posibles (y nunca menos).
	var s := SitiosDefectos.generar(_geometria(129), 3.0, 99, 128)
	var anterior := -1
	for carga in [0.0, 0.1, 0.25, 0.5, 1.0]:
		var n := s.numero_con_carga(carga)
		assert_gt(n, anterior - 1)
		anterior = n
	assert_eq(s.numero_con_carga(0.0), 0)
	assert_eq(s.numero_con_carga(1.01), s.numero())


func test_misma_cuenta_con_un_mapa_de_2048_y_de_512() -> void:
	var g512 := _geometria(512)
	var g2048 := _geometria(2048)
	var a := SitiosDefectos.generar(g512, 3.0, 4242, 128)
	var b := SitiosDefectos.generar(g2048, 3.0, 4242, 128)
	gut.p("Sitios con 512: %d · con 2048: %d" % [a.numero(), b.numero()])
	# El número de sitios sale de la superficie de cada celda de la rejilla de referencia, no del mapa: salvo diferencias de borde, igual.
	assert_almost_eq(float(a.numero()), float(b.numero()), maxf(a.numero() * 0.03, 2.0))
	# Y con la misma carga se activan los mismos.
	assert_almost_eq(float(a.numero_con_carga(0.3)), float(b.numero_con_carga(0.3)), maxf(a.numero_con_carga(0.3) * 0.08, 3.0))


# --- En el motor de pintura (CPU) ------------------------------------------------------------------

## Estado de la rutina con la pistola purgada `purga_ml` ml (3 ml = 1/e).
## Un estado con esa purga. Con la pieza limpia de polvo (trapo antiestático pasado) salvo que se pida lo contrario: aquí se prueban las motas de
## la pistola; las del polvo, en test_trapo_antiestatico.gd.
func _estado(purga_ml: float, semilla := 777, ml_purga := 3.0, pedida := true, antiestatico := true) -> EstadoRutina:
	var e := EstadoRutina.new()
	e.pedida = pedida
	e.nivel = "medio"
	e.aplicar_configuracion(cfg, Ayudas.pistola())
	e.antiestatico_hecho = antiestatico
	e.ml_purga = ml_purga
	e.purga_ml = purga_ml
	e.motas_semilla = semilla
	return e


func _superficie(estado: EstadoRutina, lado := 33) -> SuperficiePintable:
	var malla := MeshInstance3D.new()
	malla.mesh = Ayudas.malla_panel()
	var sup := SuperficiePintable.new()
	sup.escuchar_bus = false
	sup.forzar_cpu = true
	sup.ajustes = Ayudas.ajustes()
	sup.calidad = Ayudas.calidad()
	malla.add_child(sup)
	add_child_autofree(malla)
	sup.aplicar_rutina(estado)
	assert_true(sup.inicializar(Ayudas.pieza(lado), Ayudas.producto(), Ayudas.pistola()))
	return sup


## Pasadas horizontales de izquierda a derecha, de arriba a abajo (y de +0,2 a −0,2 m, cada 5 cm) a 0,5 m/s y 15 cm.
func _pintar_todo(sup: SuperficiePintable) -> Array[float]:
	var t := 0.0
	var tiempos_por_pasada: Array[float] = []
	for k in 9:
		var y := 0.2 - 0.05 * k
		var pasos := roundi(1.0 / 0.5 / DT)
		for i in pasos + 1:
			var x := -0.5 + 1.0 * float(i) / pasos
			var m := Ayudas.telemetria(t, Vector3(x, y, 0.15), Vector3.FORWARD, true, 135.0)
			m.velocidad_m_s = Vector3(0.5, 0.0, 0.0)
			sup.depositar(m)
			t += DT
		# Un respiro con el gatillo suelto entre pasada y pasada.
		for i in 5:
			sup.depositar(Ayudas.telemetria(t, Vector3(0.5, y, 0.15), Vector3.FORWARD, false))
			t += DT
		tiempos_por_pasada.append(t)
	return tiempos_por_pasada


func _motas_por_pasada(sup: SuperficiePintable) -> Array[int]:
	var motas: PackedFloat32Array = sup.obtener_capas()["motas"]
	var lado := sup.resolucion().x
	var por_pasada: Array[int] = []
	por_pasada.resize(9)
	por_pasada.fill(0)
	for i in motas.size():
		if motas[i] < 0.5:
			continue
		var y_m := 0.25 - (float(i / lado) + 0.5) / lado * 0.5
		# La pasada k está a y = 0,2 − 0,05 k; el texel es de la pasada más cercana.
		var k := clampi(roundi((0.2 - y_m) / 0.05), 0, 8)
		por_pasada[k] += 1
	return por_pasada


func _total(por_pasada: Array[int]) -> int:
	var t := 0
	for n in por_pasada:
		t += n
	return t


func test_sin_rutina_pedida_no_hay_motas() -> void:
	var sup := _superficie(_estado(0.0, 777, 3.0, false))
	_pintar_todo(sup)
	assert_eq(_total(_motas_por_pasada(sup)), 0)
	assert_null(sup.sitios_motas(), "sin rutina no se reparten sitios (el depósito no lee nada: coste 0)")


func test_error_cero_pistola_purgada_del_todo_no_saca_motas() -> void:
	# Residuo 0 (purga enorme): la carga de suciedad es 0 y no se hace nada.
	var sup := _superficie(_estado(100.0))
	_pintar_todo(sup)
	assert_eq(_total(_motas_por_pasada(sup)), 0)


func test_sin_purgar_salen_motas_y_la_capa_es_un_conteo_0_o_1() -> void:
	var sup := _superficie(_estado(0.0))
	_pintar_todo(sup)
	var motas: PackedFloat32Array = sup.obtener_capas()["motas"]
	var n := 0
	for m in motas:
		assert_true(m == 0.0 or m == 1.0)
		n += int(m)
	assert_gt(n, 8, "sin purgar salen varias motas")


func test_mas_purga_menos_motas_monotono() -> void:
	var anterior := 1000000
	for purga in [0.0, 4.0, 8.0, 15.0]:
		var n := _total(_motas_por_pasada(_pintado(_estado(purga))))
		gut.p("purga %s ml → %d motas" % [purga, n])
		assert_lte(n, anterior, "purga %s ml" % purga)
		anterior = n


func _pintado(estado: EstadoRutina) -> SuperficiePintable:
	var sup := _superficie(estado)
	_pintar_todo(sup)
	return sup


func test_con_la_purga_a_medias_solo_salen_en_las_primeras_pasadas() -> void:
	var por_pasada := _motas_por_pasada(_pintado(_estado(0.0)))
	gut.p("Motas por pasada con s que baja con la pintura gastada: %s" % str(por_pasada))
	var primeras := por_pasada[0] + por_pasada[1] + por_pasada[2]
	var ultimas := por_pasada[6] + por_pasada[7] + por_pasada[8]
	assert_gt(primeras, 4)
	assert_gt(primeras, 3 * ultimas, "salen sobre todo en las primeras pasadas")


func test_si_s_no_baja_salen_en_todas_las_pasadas() -> void:
	# Pintura sin colar (3d-3): la suciedad no se gasta (ml_purga enorme: s se queda en 1) y salen por toda la pieza.
	var por_pasada := _motas_por_pasada(_pintado(_estado(0.0, 777, 1.0e9)))
	gut.p("Motas por pasada con s constante: %s" % str(por_pasada))
	var primeras := por_pasada[0] + por_pasada[1] + por_pasada[2]
	var ultimas := por_pasada[6] + por_pasada[7] + por_pasada[8]
	assert_gt(ultimas, 4)
	assert_lt(float(primeras) / maxf(ultimas, 1.0), 2.5)


func test_la_mota_suma_espesor_en_su_texel() -> void:
	var sin_motas := _pintado(_estado(100.0))
	var con_motas := _pintado(_estado(0.0))
	var a: PackedFloat32Array = sin_motas.obtener_mapa_espesor().get_data().to_float32_array()
	var b: PackedFloat32Array = con_motas.obtener_mapa_espesor().get_data().to_float32_array()
	var motas: PackedFloat32Array = con_motas.obtener_capas()["motas"]
	var con_mas := 0
	for i in motas.size():
		if motas[i] > 0.5 and b[i] > a[i] + cfg.espesor_mota_um * 0.5:
			con_mas += 1
		elif motas[i] < 0.5:
			assert_almost_eq(b[i], a[i], 0.001, "sin mota no cambia el espesor")
	assert_gt(con_mas, 5)


func test_la_misma_semilla_misma_pintura_los_mismos_sitios() -> void:
	var a := _pintado(_estado(0.0, 31337))
	var b := _pintado(_estado(0.0, 31337))
	var c := _pintado(_estado(0.0, 7))
	assert_eq(a.obtener_capas()["motas"], b.obtener_capas()["motas"])
	assert_ne(a.obtener_capas()["motas"], c.obtener_capas()["motas"])


func test_mapa_de_evaluacion_agrupa_las_motas_sumandolas() -> void:
	var sup := _pintado(_estado(0.0))
	var completo := _total(_motas_por_pasada(sup))
	var mapa := sup.obtener_mapa(32)
	var agrupadas: PackedFloat32Array = CapasMapa.capa(mapa, "motas")
	assert_eq(agrupadas.size(), mapa.num_texels())
	var suma := 0.0
	for m in agrupadas:
		suma += m
	assert_eq(int(suma), completo, "al agrupar en bloques se suman, no se hace la media")


# --- El detector por zona afectada --------------------------------------------------------------------

## Panel de prueba (100 × 50 texels de 1 cm²) con motas puestas en los texels dados.
func _mapa_con_motas(texels: Array[Vector2i]) -> MapaEspesor:
	var mapa := Fabrica.mapa_uniforme(20.0)
	var motas := PackedFloat32Array()
	motas.resize(mapa.num_texels())
	for t in texels:
		motas[t.y * mapa.ancho + t.x] = 1.0
	mapa.set_meta(CapasMapa.META, {"motas": motas})
	return mapa


## n motas en celdas distintas de un cuadrado de `lado` texels con la esquina en (x0, y0) (siempre las mismas para un n y un lado).
func _racimo(n: int, x0: int, y0: int, lado: int) -> Array[Vector2i]:
	var celdas: Array[Vector2i] = []
	for y in lado:
		for x in lado:
			celdas.append(Vector2i(x0 + x, y0 + y))
	var azar := RandomNumberGenerator.new()
	azar.seed = 99
	var lista: Array[Vector2i] = []
	while lista.size() < mini(n, celdas.size()):
		lista.append(celdas.pop_at(azar.randi() % celdas.size()))
	return lista


func _sesion(sin_descuento := false, examen := false, sin_limpiar := false) -> DatosSesionEvaluacion:
	var s := Fabrica.sesion([] as Array[TelemetriaPistola])
	var e := _estado(0.0)
	e.sin_descuento = sin_descuento
	e.examen = examen
	e.pistola_sin_limpiar = sin_limpiar
	e.restos_de = "la base"
	s.rutina = e
	s.dificultad_nombre = "Fácil" if sin_descuento else "Medio"
	return s


func _detectar(mapa: MapaEspesor, sesion: DatosSesionEvaluacion) -> Array[Dictionary]:
	return DetectorMotas.detectar(mapa, Fabrica.zonas(mapa), sesion, 5000.0)


func test_una_mota_suelta_no_es_un_defecto() -> void:
	assert_eq(_detectar(_mapa_con_motas([Vector2i(50, 25)]), _sesion()).size(), 0)


func test_dos_motas_lejos_una_de_otra_no_son_una_zona() -> void:
	assert_eq(_detectar(_mapa_con_motas([Vector2i(10, 10), Vector2i(80, 40)]), _sesion()).size(), 0)


func test_un_racimo_de_motas_es_un_solo_defecto_con_su_area_y_su_numero() -> void:
	var defectos := _detectar(_mapa_con_motas(_racimo(14, 40, 20, 6)), _sesion())
	assert_eq(defectos.size(), 1, "una zona = un defecto, aunque tenga 14 motas de ~1 mm")
	var d := defectos[0]
	assert_eq(d["tipo"], "mota")
	assert_eq(d["numero"], 14)
	assert_gt(float(d["area_cm2"]), 4.0, "el área es la de la zona afectada, no la de cada mota")
	assert_eq(d["origen"], "rutina")
	assert_eq(d["paso"], "purga")
	assert_string_contains(str(d["causa"]), "pistola sin purgar")
	assert_string_contains(str(d["descripcion"]), "Salen en las primeras pasadas")


func test_mas_motas_mas_area_y_mas_gravedad_nunca_menos() -> void:
	var area := -1.0
	var severidad := -1.0
	for n in [6, 12, 24, 48]:
		var d := _detectar(_mapa_con_motas(_racimo(n, 30, 15, 10)), _sesion())
		assert_eq(d.size(), 1, "%d motas" % n)
		assert_gte(float(d[0]["area_cm2"]), area, "%d motas: área" % n)
		assert_gte(float(d[0]["severidad"]), severidad, "%d motas: gravedad" % n)
		area = d[0]["area_cm2"]
		severidad = d[0]["severidad"]


func test_el_area_minima_del_nivel_decide_si_cuenta() -> void:
	var sesion := _sesion()
	var mapa := _mapa_con_motas(_racimo(6, 40, 20, 4))
	var zona_cm2 := float(_detectar(mapa, sesion)[0]["area_cm2"])
	sesion.criterios.area_minima_defecto_cm2 = zona_cm2 - 1.0
	assert_eq(_detectar(mapa, sesion).size(), 1)
	sesion.criterios.area_minima_defecto_cm2 = zona_cm2 + 1.0
	assert_eq(_detectar(mapa, sesion).size(), 0, "una zona más pequeña que el área mínima del nivel no cuenta")


func test_en_facil_se_ensena_pero_resta_cero_y_en_examen_resta_siempre() -> void:
	var mapa := _mapa_con_motas(_racimo(20, 35, 15, 8))
	var facil := _detectar(mapa, _sesion(true))[0]
	assert_eq(facil["penalizacion"], 0.0)
	assert_true(bool(facil["sin_descuento"]))
	assert_string_contains(str(facil["descripcion"]), "sin descuento en Fácil")
	assert_gt(float(facil["area_cm2"]), 0.0, "se enseña a tamaño real")
	var medio := _detectar(mapa, _sesion())[0]
	assert_gt(float(medio["penalizacion"]), 0.0)
	# Examen con el nivel Fácil: el EstadoRutina no pide sin descuento (ConfiguracionRutina.sin_descuento(nivel, examen) da false).
	assert_false(cfg.sin_descuento("facil", true))
	var examen := _detectar(mapa, _sesion(false, true))[0]
	assert_gt(float(examen["penalizacion"]), 0.0)


func test_la_penalizacion_usa_el_peso_del_tipo_y_el_factor_del_nivel() -> void:
	var mapa := _mapa_con_motas(_racimo(30, 35, 15, 8))
	var sesion := _sesion()
	sesion.criterios.factor_penalizacion_defectos = 1.0
	var uno := float(_detectar(mapa, sesion)[0]["penalizacion"])
	sesion.criterios.factor_penalizacion_defectos = 2.0
	var dos := float(_detectar(mapa, sesion)[0]["penalizacion"])
	assert_almost_eq(dos, 2.0 * uno, 0.0001)
	assert_lte(uno, 0.2 + 0.0001, "una mota resta como mucho 0,2 (decisión 6)")


func test_pistola_sin_limpiar_cambia_el_paso_y_la_causa() -> void:
	var d := _detectar(_mapa_con_motas(_racimo(20, 35, 15, 8)), _sesion(false, false, true))[0]
	assert_eq(d["paso"], "limpieza")
	assert_string_contains(str(d["causa"]), "pistola sin limpiar")
	assert_string_contains(str(d["causa"]), "restos de la base")


func test_el_evaluador_pone_las_motas_en_el_resultado_y_en_el_informe() -> void:
	var sesion := _sesion()
	var r := Evaluador.evaluar(sesion, _mapa_con_motas(_racimo(24, 35, 15, 8)))
	var hay := false
	for d: Dictionary in r.defectos:
		if d["tipo"] == "mota":
			hay = true
			assert_eq(d["origen"], "rutina")
			assert_eq(d["numero"], 24)
	assert_true(hay)
	var lineas := "\n".join(r.rutina_lineas)
	assert_string_contains(lineas, "Purga: no purgaste la pistola")
	assert_true(r.a_diccionario()["rutina"]["pasos"].has("purga"))
	assert_true(r.a_diccionario()["rutina"]["pasos"].has("probeta"))
	var csv := ExportadorInforme.a_csv(r)
	assert_string_contains(csv, "rutina: purga")


# --- Ratón y mando: lo mismo ---------------------------------------------------------------------------

func test_la_carga_de_suciedad_baja_con_la_pintura_gastada() -> void:
	var e := _estado(0.0)
	assert_almost_eq(e.carga_suciedad(0.0), 1.0, 0.0001)
	assert_almost_eq(e.carga_suciedad(3.0), exp(-1.0), 0.0001)
	assert_lt(e.carga_suciedad(10.0), e.carga_suciedad(5.0))
	var sucia := _estado(0.0)
	sucia.pistola_sin_limpiar = true
	assert_gt(sucia.carga_suciedad(6.0), e.carga_suciedad(6.0), "sin limpiar hace falta purgar más")
	assert_eq(_estado(0.0, 1, 3.0, false).carga_suciedad(0.0), 0.0, "sin rutina no hay carga")
