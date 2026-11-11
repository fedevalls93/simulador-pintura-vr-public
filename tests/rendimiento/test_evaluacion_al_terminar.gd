extends GutTest
## Rendimiento de la Fase 2: nada nuevo por frame en las gafas. Lo que cuesta (piel de naranja,
## pulverizado seco, descuelgue en película húmeda, transparencia, descuentos) se calcula al terminar
## la mano, en el hilo de la evaluación, y crece en línea con el mapa y la telemetría. Las lecturas en
## vivo (menú de mano, panel de cobertura) no traen las capas nuevas.

const F := preload("res://tests/evaluacion/fabrica_sesiones.gd")
const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")


## Una práctica de 2 minutos a 90 Hz (unas 10 800 muestras) sobre un mapa de 256 × 128 (el de evaluación).
func _practica_larga() -> Dictionary:
	var ys := PackedFloat32Array()
	for k in 40:
		ys.append(0.48 - fmod(k * 0.06, 0.46))
	var muestras := F.zigzag(ys, {"velocidades": _repetir(0.3, ys.size()), "distancias": _repetir(0.27, ys.size())})
	var mapa := MapaEspesor.crear(256, 128, Vector2(F.ANCHO_PANEL, F.ALTO_PANEL), 0.5)
	mapa.configurar_plano(Vector3(0.0, F.ALTO_PANEL, 0.0), Vector3(F.ANCHO_PANEL, 0.0, 0.0), Vector3(0.0, -F.ALTO_PANEL, 0.0))
	mapa.humedo_um.fill(40.0)
	var n := mapa.num_texels()
	var seca := PackedFloat32Array()
	seca.resize(n)
	seca.fill(25.0)
	var pendiente := PackedFloat32Array()
	pendiente.resize(n)
	pendiente.fill(1.0)
	var exceso := PackedFloat32Array()
	exceso.resize(n)
	mapa.set_meta(CapasMapa.META, {"pulverizado_seco_um": seca, "pendiente": pendiente, "exceso_fluido_max_um": exceso,
			"umbral_fluido_descuelgue_um": 80.0, "exponente_pendiente_descuelgue": 0.5, "presion_aire_bar": 2.0})
	return {"muestras": muestras, "mapa": mapa}


func _repetir(valor: float, n: int) -> Array:
	var a := []
	for k in n:
		a.append(valor)
	return a


func test_piel_de_naranja_y_pulverizado_seco_son_rapidos_al_terminar() -> void:
	var p := _practica_larga()
	var sesion := F.sesion(p["muestras"])
	var mapa: MapaEspesor = p["mapa"]
	assert_gt(sesion.muestras.size(), 8000, "práctica larga")
	var seco := MetricasEspesor.espesor_seco(mapa, sesion.producto)
	var u := MetricasEspesor.umbrales(sesion.pieza, sesion.producto, sesion.criterios)
	var dts := MetricasTecnica.duraciones(sesion.muestras, sesion.criterios)
	var uvs := PackedVector2Array()
	for m in sesion.muestras:
		uvs.append(mapa.proyectar(m.punto_impacto_m) if m.apunta_a_pieza else MapaEspesor.UV_INVALIDA)
	var inicio := Time.get_ticks_usec()
	var aspecto := DetectorDefectos.aspecto_pelicula(mapa, seco, u, sesion, dts, uvs)
	var ms := (Time.get_ticks_usec() - inicio) / 1000.0
	var inicio_d := Time.get_ticks_usec()
	MetricasEspesor.descuelgue_humedo(mapa, u)
	var ms_d := (Time.get_ticks_usec() - inicio_d) / 1000.0
	gut.p("Piel de naranja y pulverizado seco: %.1f ms; descuelgue húmedo: %.1f ms (%d texels, %d muestras)" % [
			ms, ms_d, mapa.num_texels(), sesion.muestras.size()])
	assert_lt(ms, 1500.0, "se calcula al terminar en menos de 1,5 s (en el PC)")
	assert_lt(ms_d, 500.0)
	assert_eq((aspecto["categorias"] as PackedByteArray).size(), mapa.num_texels())
	assert_gt((aspecto["piel"] as PackedFloat32Array)[mapa.indice(128, 64)], 0.5, "a 27 cm sale piel de naranja")


func test_la_lectura_en_vivo_no_calcula_la_pendiente() -> void:
	# Lectura ligera (en vivo): solo la caída de las chorreras. El mapa no lleva la pendiente.
	var geometria := MapaGeometria.new()
	assert_true(geometria.hornear(Ayudas.malla_panel(), Transform3D.IDENTITY, 33, 33, 0, 2))
	var n := geometria.ancho * geometria.alto
	var espesor := PackedFloat32Array()
	espesor.resize(n)
	var caida := PackedFloat32Array()
	caida.resize(n)
	var ligero := SuperficiePintable._componer_mapa(espesor, {"descuelgue_m": caida}, geometria, 0, 0.5, 0.0, {})
	assert_false(CapasMapa.de(ligero).has("pendiente"), "en vivo no se calcula")
	var completo := SuperficiePintable._componer_mapa(espesor, {"descuelgue_m": caida, "exceso_fluido_max_um": caida},
			geometria, 0, 0.5, 0.0, {"pendiente_minima_descuelgue": 0.3})
	assert_true(CapasMapa.de(completo).has("pendiente"), "al terminar sí (para el descuelgue en película húmeda)")
