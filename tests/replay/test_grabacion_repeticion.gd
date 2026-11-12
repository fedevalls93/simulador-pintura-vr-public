extends GutTest
## La grabación de una práctica (GrabacionRepeticion) y el grabador que la llena
## desde los eventos de la sesión (GrabadorRepeticion): interpolación, tramos con
## pintura, defectos con su momento y su punto de la pieza, y el fichero que se
## guarda junto al informe.

const Ayudas := preload("res://tests/replay/ayudas_repeticion.gd")
const CARPETA := "user://tests/replay_grabacion"

var _pistola: FichaPistola


func before_all() -> void:
	_pistola = Fichas.pistola("hvlp_gravedad_1_3")


func after_all() -> void:
	Ayudas.borrar(CARPETA)


func _dos_muestras() -> GrabacionRepeticion:
	var a := Ayudas.muestra(Transform3D.IDENTITY, Vector2(0.0, 0.0), 1.0, Vector3(0.4, 0, 0), false, _pistola)
	var b := Ayudas.muestra(Transform3D.IDENTITY, Vector2(0.2, 0.0), 2.0, Vector3(0.4, 0, 0), true, _pistola)
	b.eje_abanico = Vector3.DOWN  # mismo eje que UP (el abanico es simétrico)
	return Ayudas.grabacion([a, b] as Array[TelemetriaPistola])


func test_ruta_junto_al_informe() -> void:
	assert_eq(GrabacionRepeticion.ruta_junto_a_informe("user://informes/ana/intento_003_panel_plano_20261105_102030.json"),
			"user://informes/ana/intento_003_panel_plano_20261105_102030.repeticion")
	assert_eq(GrabacionRepeticion.ruta_junto_a_informe(""), "", "sin informe no hay ruta")


func test_inicio_fin_y_muestras_hasta() -> void:
	var g := _dos_muestras()
	assert_eq(g.inicio_s(), 1.0)
	assert_eq(g.fin_s(), 2.0)
	assert_eq(g.duracion_s(), 1.0)
	assert_eq(g.muestras_hasta(0.5), 0, "antes de la primera, ninguna")
	assert_eq(g.muestras_hasta(1.0), 1, "la de t = 1 s ya ha pasado")
	assert_eq(g.muestras_hasta(1.99), 1)
	assert_eq(g.muestras_hasta(2.0), 2)
	assert_eq(g.muestras_hasta(99.0), 2)


func test_interpola_la_pistola_entre_muestras() -> void:
	var g := _dos_muestras()
	var m := g.muestra_en(1.5)
	assert_almost_eq(m.tiempo_s, 1.5, 1e-9)
	assert_almost_eq(m.posicion_boquilla_m, Vector3(0.1, 0.0, 0.15 + Ayudas.MEDIO_ESPESOR_M), Vector3.ONE * 1e-5,
			"a medio camino entre las dos posiciones")
	assert_almost_eq(m.direccion.length(), 1.0, 1e-5)
	assert_almost_eq(absf(m.eje_abanico.y), 1.0, 1e-5, "el eje del abanico no se anula al darle la vuelta")
	assert_false(m.gatillo_pulsado, "el gatillo es el de la muestra anterior (la pintura va por muestras)")
	assert_almost_eq(m.apertura_gatillo, 0.5, 1e-5)
	assert_eq(g.muestra_en(0.0).tiempo_s, 1.0, "antes del principio, la primera")
	assert_eq(g.muestra_en(5.0).tiempo_s, 2.0, "después del final, la última")
	assert_null(GrabacionRepeticion.new().muestra_en(1.0), "sin muestras, nada")


func test_tramos_con_pintura() -> void:
	var muestras := Ayudas.recorrido_tipico(Transform3D.IDENTITY, _pistola)
	var g := Ayudas.grabacion(muestras)
	var tramos := g.tramos_gatillo()
	assert_eq(tramos.size(), 2, "una pasada y una parada pintando")
	assert_gt(tramos[0].y - tramos[0].x, 1.7, "la pasada de 80 cm a 0,45 m/s dura ~1,8 s")
	assert_almost_eq(tramos[1].y - tramos[1].x, 1.5, 0.05, "la parada dura 1,5 s")


func test_defectos_del_resultado_con_momento_y_punto() -> void:
	var g := _dos_muestras()
	var r := Ayudas.resultado("sesion_prueba", 1.6)
	# Mapa de 10 × 10 texels de 6 cm en el plano z = 0 (v hacia abajo); el texel (6, 6),
	# donde cae el defecto, no es de la pieza.
	var mapa := MapaEspesor.crear(10, 10, Vector2(0.6, 0.6))
	mapa.posicion_m.resize(mapa.num_texels())
	for y in mapa.alto:
		for x in mapa.ancho:
			var uv := mapa.uv_de(x, y)
			mapa.posicion_m[mapa.indice(x, y)] = Vector3(uv.x * 0.6, -uv.y * 0.6, 0.0)
	mapa.area_m2[mapa.indice(6, 6)] = 0.0
	r.mapa = mapa
	g.anadir_resultado(r)
	assert_eq(g.nota, 6.4)
	assert_eq(g.intento, 3)
	assert_eq(g.marcas.size(), 2, "una marca por defecto, en el orden del informe")
	assert_eq(g.marcas[0]["titulo"], "Descuelgue")
	assert_eq(g.momento_marca(0), 1.6)
	assert_eq(g.momento_marca(1), -1.0, "sin momento conocido")
	assert_eq(g.momento_marca(7), -1.0, "marca que no existe")
	assert_true(g.marcas[0].has("posicion_m"), "con el mapa se sabe dónde está el defecto")
	var punto: Vector3 = g.marcas[0]["posicion_m"]
	assert_almost_eq(punto.distance_to(Vector3(0.39, -0.39, 0.0)), 0.06, 0.001,
			"el centro cae fuera de la pieza: se usa un texel vecino (a 6 cm)")
	assert_true(mapa.posicion_m.has(punto), "y es un punto de la pieza")


func test_guardar_y_cargar() -> void:
	var muestras := Ayudas.recorrido_tipico(Transform3D(Basis.from_euler(Vector3(0, 0.3, 0)), Vector3(1, 1.2, -2)), _pistola)
	var g := Ayudas.grabacion(muestras, "panel_plano", Transform3D(Basis.IDENTITY, Vector3(1, 1.2, -2)))
	g.anadir_resultado(Ayudas.resultado("sesion_prueba", 2.0))
	g.marcas[0]["posicion_m"] = Vector3(0.1, 1.1, -2.0)
	g.secados = PackedVector2Array([Vector2(10, 600.0)])
	var ruta := CARPETA.path_join("ana/intento_002.repeticion")
	assert_eq(g.guardar(ruta), OK, "crea la carpeta y guarda")
	var leida := GrabacionRepeticion.cargar(ruta)
	assert_not_null(leida)
	if leida == null:
		return
	assert_eq(leida.tamano(), g.tamano())
	for nombre: String in GrabacionRepeticion.COLUMNAS:
		assert_eq(leida.telemetria.get(nombre), g.telemetria.get(nombre), "columna %s igual" % nombre)
	for campo in ["id_sesion", "alumno", "intento", "pieza_id", "producto_id", "pistola_id", "nota", "nota_maxima",
			"transformacion_pieza", "tiene_transformacion_pieza", "fecha_iso"]:
		assert_eq(leida.get(campo), g.get(campo), "campo %s igual" % campo)
	assert_eq(leida.secados, g.secados, "los «Dejar secar» también")
	assert_eq(leida.marcas.size(), 2)
	assert_eq(leida.marcas[0]["posicion_m"], Vector3(0.1, 1.1, -2.0))
	assert_eq(leida.momento_marca(0), 2.0)
	var ocupa := FileAccess.get_file_as_bytes(ruta).size()
	gut.p("Grabación de %d muestras: %d bytes." % [g.tamano(), ocupa])
	assert_lt(ocupa, g.tamano() * 200, "comprimida ocupa poco (menos de 200 bytes por muestra)")


func test_ficheros_que_no_son_grabaciones() -> void:
	assert_null(GrabacionRepeticion.cargar(CARPETA.path_join("no_existe.repeticion")))
	assert_null(GrabacionRepeticion.desde_diccionario({"formato": "otra cosa"}))
	assert_null(GrabacionRepeticion.desde_diccionario({"formato": GrabacionRepeticion.FORMATO, "version": 99}))
	var datos := _dos_muestras().a_diccionario()
	(datos["telemetria"] as Dictionary)["tiempos_s"] = PackedFloat64Array([1.0])
	assert_null(GrabacionRepeticion.desde_diccionario(datos), "columnas de distinto tamaño")
	datos = _dos_muestras().a_diccionario()
	(datos["telemetria"] as Dictionary)["tiempos_s"] = PackedFloat64Array([2.0, 1.0])
	assert_null(GrabacionRepeticion.desde_diccionario(datos), "muestras desordenadas")
	datos = _dos_muestras().a_diccionario()
	(datos["telemetria"] as Dictionary).erase("ejes_abanico")
	assert_null(GrabacionRepeticion.desde_diccionario(datos), "falta una columna")


func test_grabador_completa_cancela_y_evalua() -> void:
	var grabador := GrabadorRepeticion.new()
	var pieza := Fichas.pieza("panel_plano")
	var producto := Fichas.producto("imprimacion_epoxi")
	grabador.iniciar("s1", pieza, producto, _pistola, "Ana", "examen")
	assert_true(grabador.esta_grabando())
	var muestras := Ayudas.recorrido_tipico(Transform3D.IDENTITY, _pistola)
	for k in muestras.size():
		grabador.anadir(muestras[k])
		if k == 5:
			grabador.anadir_secado(600.0)
	grabador.anadir(muestras[0])  # fuera de orden: no se graba
	grabador.fijar_transformacion_pieza(Transform3D(Basis.IDENTITY, Vector3(0, 1, 0)))
	assert_null(grabador.terminar("otra", &"completada"), "el fin de otra sesión no cuenta")
	var g := grabador.terminar("s1", &"completada", "2026-11-05T10:00:00")
	assert_not_null(g)
	assert_false(grabador.esta_grabando())
	assert_eq(grabador.ultima, g)
	assert_eq(g.tamano(), muestras.size())
	assert_eq(g.secados, PackedVector2Array([Vector2(6, 600.0)]), "«Dejar secar» tras la sexta muestra")
	assert_almost_eq(g.secado_tras(6), 600.0, 1e-3)
	assert_eq(g.secado_tras(5), 0.0)
	assert_eq([g.pieza_id, g.producto_id, g.pistola_id, g.alumno, g.modo],
			["panel_plano", "imprimacion_epoxi", "hvlp_gravedad_1_3", "Ana", "examen"])
	assert_true(g.tiene_transformacion_pieza)
	grabador.anadir_secado(900.0)
	assert_eq(g.secados.size(), 1, "después de terminar no se graba el secado")
	grabador.anadir(muestras[0])
	assert_eq(g.tamano(), muestras.size(), "después de terminar no se graba")
	assert_null(grabador.al_evaluar(Ayudas.resultado("otra", 1.0)), "resultado de otra práctica")
	assert_eq(grabador.al_evaluar(Ayudas.resultado("s1", 1.0)), g)
	assert_eq(g.marcas.size(), 2)
	# Una práctica cancelada no sustituye a la última completada.
	grabador.iniciar("s2", pieza, producto, _pistola)
	grabador.anadir(muestras[0])
	assert_null(grabador.terminar("s2", &"cancelada"))
	assert_eq(grabador.ultima, g)
