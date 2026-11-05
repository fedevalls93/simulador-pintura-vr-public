extends GutTest
## Detección de defectos con su causa probable: mapas con defectos colocados a
## propósito y telemetría que explica cada uno. La evaluación debe encontrar el
## defecto, en su zona, y dar la causa correcta.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")


func _evaluar(mapa: MapaEspesor, muestras: Array[TelemetriaPistola]) -> ResultadoEvaluacionCompleto:
	var resultado := Evaluador.evaluar(Fabrica.sesion(muestras), mapa)
	assert_not_null(resultado, "la evaluación debe dar resultado")
	return resultado


func _defectos(r: ResultadoEvaluacionCompleto, tipo: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for defecto: Dictionary in r.defectos:
		if defecto["tipo"] == tipo:
			lista.append(defecto)
	return lista


func test_sesion_perfecta_sin_defectos() -> void:
	var r := _evaluar(Fabrica.mapa_uniforme(20.0), Fabrica.zigzag(Fabrica.alturas_buenas()))
	assert_eq(r.defectos.size(), 0, "un mapa todo en tolerancia no tiene defectos")


func test_descuelgue_por_parada() -> void:
	# Mancha de 50 µm (> 40 = descuelgue) de 4 × 4 cm en el centro del panel,
	# y en la telemetría la pistola se queda quieta 1,5 s a 12 cm justo ahí.
	var mapa := Fabrica.mapa_uniforme(20.0)
	var centro := Fabrica.texel(0.5, 0.25)
	Fabrica.rellenar(mapa, Rect2i(centro - Vector2i(2, 2), Vector2i(4, 4)), 50.0)
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas())
	var t := muestras[muestras.size() - 1].tiempo_s + 1.0 / Fabrica.HZ
	Fabrica.parada(muestras, t, 0.5, 0.25, 0.12, 1.5)
	var r := _evaluar(mapa, muestras)
	var descuelgues := _defectos(r, "descuelgue")
	assert_eq(descuelgues.size(), 1, "debe detectar un descuelgue: %s" % str(r.defectos))
	if descuelgues.is_empty():
		return
	var d := descuelgues[0]
	assert_eq(d["zona_id"], "general")
	assert_eq(d["zona"], "Toda la chapa", "el nombre de la zona sale de la ficha de la pieza")
	assert_string_contains(d["causa"], "te paraste 1,5 s a 12 cm")
	assert_almost_eq((d["posicion_uv"] as Vector2).x, 0.5, 0.02)
	assert_almost_eq((d["posicion_uv"] as Vector2).y, 0.5, 0.04)
	assert_almost_eq(float(d["area_cm2"]), 16.0, 0.01)
	assert_almost_eq(float(d["espesor_extremo_um"]), 50.0, 0.01)
	assert_gt(float(d["severidad"]), 0.0)
	assert_string_contains(d["descripcion"], "Descuelgue en toda la chapa")


func test_descuelgue_por_pasada_lenta_y_cerca() -> void:
	# La tercera pasada se hace a 11 cm y 0,15 m/s; el mapa tiene un descuelgue
	# a lo largo de esa pasada.
	var ys := Fabrica.alturas_buenas()
	var mapa := Fabrica.mapa_uniforme(20.0)
	var fila := Fabrica.fila(ys[2])
	Fabrica.rellenar(mapa, Rect2i(40, fila - 2, 20, 4), 48.0)
	var muestras := Fabrica.zigzag(ys, {
		"distancias": [0.175, 0.175, 0.11, 0.175],
		"velocidades": [0.45, 0.45, 0.15, 0.45],
	})
	var r := _evaluar(mapa, muestras)
	var descuelgues := _defectos(r, "descuelgue")
	assert_eq(descuelgues.size(), 1, "debe detectar un descuelgue: %s" % str(r.defectos))
	if descuelgues.is_empty():
		return
	var causa: String = descuelgues[0]["causa"]
	assert_string_contains(causa, "pasada a 11 cm y 0,15 m/s")
	assert_string_contains(causa, "demasiado cerca")
	assert_string_contains(causa, "demasiado lenta")


func test_exceso_de_espesor_por_demasiadas_pasadas() -> void:
	# Tres pasadas casi encima unas de otras (solape 85 %) sobre una franja a 30 µm.
	var w := Fabrica.anchura_abanico(0.175)
	var ys := Fabrica.alturas(0.30, 0.15 * w, 3)
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(20, Fabrica.fila(ys[1]) - 2, 60, 4), 32.0)
	var r := _evaluar(mapa, Fabrica.zigzag(ys))
	var excesos := _defectos(r, "exceso_espesor")
	assert_eq(excesos.size(), 1, "debe detectar un exceso de espesor: %s" % str(r.defectos))
	if excesos.is_empty():
		return
	assert_string_contains(excesos[0]["causa"], "3 pasadas sobre la misma zona")
	assert_eq(_defectos(r, "descuelgue").size(), 0, "32 µm no llega a descuelgue (40 µm)")


func test_borde_sin_cubrir_limita_la_nota() -> void:
	# Las pasadas empiezan en x = 0,05: los 3 cm del borde izquierdo quedan sin pintar.
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(0, 0, 3, 50), 0.0)
	var muestras := Fabrica.zigzag(Fabrica.alturas_buenas(), {"gatillo_on": -0.1, "gatillo_off": 1.1})
	for m in muestras:
		if m.posicion_boquilla_m.x < 0.05:
			m.gatillo_pulsado = false
			m.caudal_ml_min = 0.0
	var r := _evaluar(mapa, muestras)
	var sin_cubrir := _defectos(r, "sin_cubrir")
	assert_eq(sin_cubrir.size(), 1, "debe detectar el borde sin cubrir: %s" % str(r.defectos))
	if sin_cubrir.is_empty():
		return
	assert_eq(sin_cubrir[0]["zona_id"], "borde")
	assert_string_contains(sin_cubrir[0]["causa"], "alarga las pasadas hasta salir de la pieza")
	# 150 de 864 texels del borde sin cubrir (17 %) > 5 %: la nota se limita.
	assert_lte(r.nota, Fabrica.criterios().nota_tope_zona_critica)
	assert_eq(r.nivel, "no apto")
	assert_string_contains(r.motivo_tope_nota, "«Borde»", "nombra la zona crítica de la ficha")
	assert_gt(r.paradas_sobre_pieza + r.arranques_sobre_pieza, 0, "las pasadas arrancan encima de la pieza")


func test_hueco_entre_pasadas() -> void:
	# Dos pasadas separadas 1,2 abanicos (sin solape) y una franja sin pintar entre ellas.
	var w := Fabrica.anchura_abanico(0.175)
	var ys := Fabrica.alturas(0.40, 1.2 * w, 2)
	var mapa := Fabrica.mapa_uniforme(20.0)
	var fila_media := Fabrica.fila((ys[0] + ys[1]) / 2.0)
	Fabrica.rellenar(mapa, Rect2i(3, fila_media - 1, 94, 3), 0.0)
	var r := _evaluar(mapa, Fabrica.zigzag(ys))
	var sin_cubrir := _defectos(r, "sin_cubrir")
	assert_eq(sin_cubrir.size(), 1, "debe detectar el hueco: %s" % str(r.defectos))
	if sin_cubrir.is_empty():
		return
	assert_eq(sin_cubrir[0]["zona_id"], "general")
	assert_string_contains(sin_cubrir[0]["causa"], "hueco entre pasadas")


func test_pasar_con_el_gatillo_suelto() -> void:
	# La segunda pasada se hace con el gatillo suelto: su franja queda sin pintar.
	var ys := Fabrica.alturas(0.40, 0.30, 2)
	var mapa := Fabrica.mapa_uniforme(20.0)
	var fila := Fabrica.fila(ys[1])
	Fabrica.rellenar(mapa, Rect2i(10, fila - 2, 80, 4), 0.0)
	var muestras := Fabrica.zigzag(ys)
	var t_fin_primera := 1.3 / 0.45
	for m in muestras:
		if m.tiempo_s > t_fin_primera:
			m.gatillo_pulsado = false
			m.caudal_ml_min = 0.0
	var r := _evaluar(mapa, muestras)
	var sin_cubrir := _defectos(r, "sin_cubrir")
	assert_eq(sin_cubrir.size(), 1, "debe detectar la franja sin pintar: %s" % str(r.defectos))
	if sin_cubrir.is_empty():
		return
	assert_string_contains(sin_cubrir[0]["causa"], "gatillo suelto")


func test_falta_de_espesor_por_pasada_rapida() -> void:
	var ys := Fabrica.alturas_buenas()
	var mapa := Fabrica.mapa_uniforme(20.0)
	var fila := Fabrica.fila(ys[1])
	Fabrica.rellenar(mapa, Rect2i(20, fila - 2, 60, 4), 9.0)
	var muestras := Fabrica.zigzag(ys, {"velocidades": [0.45, 0.9, 0.45, 0.45]})
	var r := _evaluar(mapa, muestras)
	var faltas := _defectos(r, "falta_espesor")
	assert_eq(faltas.size(), 1, "debe detectar la falta de espesor: %s" % str(r.defectos))
	if faltas.is_empty():
		return
	assert_string_contains(faltas[0]["causa"], "demasiado rápida")


func test_falta_de_espesor_por_distancia() -> void:
	var ys := Fabrica.alturas_buenas()
	var mapa := Fabrica.mapa_uniforme(20.0)
	var fila := Fabrica.fila(ys[2])
	Fabrica.rellenar(mapa, Rect2i(20, fila - 2, 60, 4), 9.0)
	var muestras := Fabrica.zigzag(ys, {"distancias": [0.175, 0.175, 0.30, 0.175]})
	var r := _evaluar(mapa, muestras)
	var faltas := _defectos(r, "falta_espesor")
	assert_eq(faltas.size(), 1, "debe detectar la falta de espesor: %s" % str(r.defectos))
	if faltas.is_empty():
		return
	assert_string_contains(faltas[0]["causa"], "demasiado lejos (30 cm)")


func test_manchas_pequenas_no_son_defecto() -> void:
	# 1 cm² < 2 cm² de área mínima.
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(50, 25, 1, 1), 60.0)
	var r := _evaluar(mapa, Fabrica.zigzag(Fabrica.alturas_buenas()))
	assert_eq(r.defectos.size(), 0)


func test_el_anillo_de_un_descuelgue_no_se_cuenta_dos_veces() -> void:
	# Descuelgue de 3 × 3 rodeado de exceso de espesor: solo se informa el descuelgue.
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(45, 20, 7, 7), 30.0)
	Fabrica.rellenar(mapa, Rect2i(47, 22, 3, 3), 50.0)
	var r := _evaluar(mapa, Fabrica.zigzag(Fabrica.alturas_buenas()))
	assert_eq(_defectos(r, "descuelgue").size(), 1)
	assert_eq(_defectos(r, "exceso_espesor").size(), 0)


func test_sin_proyeccion_no_inventa_causas() -> void:
	var mapa := Fabrica.mapa_uniforme(20.0)
	mapa.mundo_a_uv = Callable()
	Fabrica.rellenar(mapa, Rect2i(40, 20, 4, 4), 50.0)
	var r := _evaluar(mapa, Fabrica.zigzag(Fabrica.alturas_buenas()))
	assert_eq(r.defectos.size(), 1)
	assert_string_contains(r.defectos[0]["causa"], "sin datos de la pistola")
