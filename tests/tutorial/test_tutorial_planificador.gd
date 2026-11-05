extends GutTest
## Dónde va la línea de la siguiente pasada (PlanificadorPasadasTutorial) y que,
## si el alumno pone la pasada en la línea, la evaluación mide el solape objetivo.

const F := preload("res://tests/tutorial/fabrica_tutorial.gd")
const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")


func test_separacion_entre_pasadas() -> void:
	assert_almost_eq(PlanificadorPasadasTutorial.paso_entre_pasadas(0.25, 50.0), 0.125, 1e-6, "50 %: media franja")
	assert_almost_eq(PlanificadorPasadasTutorial.paso_entre_pasadas(0.25, 25.0), 0.1875, 1e-6)
	assert_almost_eq(PlanificadorPasadasTutorial.paso_entre_pasadas(0.25, 0.0), 0.25, 1e-6, "sin solape: una franja entera")
	assert_eq(PlanificadorPasadasTutorial.paso_entre_pasadas(0.25, 100.0), 0.0)


func test_franja_inicial_de_la_ficha_de_la_pistola() -> void:
	# 22 cm a 15 cm → a 17,5 cm (centro del óptimo 15–20) mide 25,67 cm.
	assert_almost_eq(PlanificadorPasadasTutorial.anchura_franja_inicial(F.pistola(), F.criterios()), 0.22 * 0.175 / 0.15, 1e-6)
	assert_eq(PlanificadorPasadasTutorial.anchura_franja_inicial(null, F.criterios()), 0.0)


func test_pasadas_previstas_para_cubrir_el_panel_plano() -> void:
	# Panel plano de data/: 40 cm de alto. Franja de 25,67 cm al 50 %: paso de 12,83 cm.
	var franja := 0.22 * 0.175 / 0.15
	var alturas := PlanificadorPasadasTutorial.alturas_previstas(0.4, franja, 50.0, 0.0)
	assert_eq(alturas.size(), 4)
	assert_almost_eq(alturas[0], 0.2, 1e-6, "la primera apunta al borde de arriba")
	for k in range(1, alturas.size()):
		assert_almost_eq(alturas[k - 1] - alturas[k], franja / 2.0, 1e-5)
	assert_gt(alturas[alturas.size() - 1], -0.2 - franja / 4.0, "la última llega al borde de abajo")
	var dentro := PlanificadorPasadasTutorial.alturas_previstas(0.4, franja, 50.0, 0.5)
	assert_almost_eq(dentro[0], 0.2 - franja / 2.0, 1e-6, "con 0,5 el abanico entero dentro de la chapa")
	assert_true(PlanificadorPasadasTutorial.alturas_previstas(0.4, 0.0, 50.0, 0.0).is_empty(), "sin franja no hay plan")


func test_siguiente_altura_y_final_de_la_pieza() -> void:
	var franja := 0.2
	var s := PlanificadorPasadasTutorial.siguiente_altura(0.4, franja, 50.0, 0.0, 0.2, false)
	assert_true(s["hay"])
	assert_almost_eq(float(s["y"]), 0.1, 1e-6)
	# Se adapta a donde fue la pasada real, no a donde debía ir.
	assert_almost_eq(float(PlanificadorPasadasTutorial.siguiente_altura(0.4, franja, 50.0, 0.0, 0.17, false)["y"]), 0.07, 1e-6)
	var al_final := PlanificadorPasadasTutorial.siguiente_altura(0.4, franja, 50.0, 0.0, -0.2, false)
	assert_false(al_final["hay"], "ya está cubierta hasta abajo")
	var otra_vez := PlanificadorPasadasTutorial.siguiente_altura(0.4, franja, 50.0, 0.0, -0.2, true)
	assert_true(otra_vez["hay"])
	assert_almost_eq(float(otra_vez["y"]), 0.2, 1e-6, "con reiniciar vuelve arriba")


func test_pasada_sirve_para_colocar_la_linea() -> void:
	var c := F.criterios()
	assert_true(PlanificadorPasadasTutorial.pasada_sirve({"inclinacion_grados": 5.0, "anchura_abanico_m": 0.25}, c))
	assert_false(PlanificadorPasadasTutorial.pasada_sirve({"inclinacion_grados": 45.0, "anchura_abanico_m": 0.25}, c), "una pasada vertical no")
	assert_false(PlanificadorPasadasTutorial.pasada_sirve({"inclinacion_grados": 0.0, "anchura_abanico_m": 0.0}, c))


func test_pasada_sobre_la_linea_da_el_solape_objetivo() -> void:
	# Panel de prueba de 0,5 m de alto con el centro en y = 0,25: coordenadas de
	# la pieza = (x − 0,5, y − 0,25). La pasada real sirve de referencia para la línea.
	var analizador := AnalizadorPasadasTutorial.new(F.criterios(), F.pistola())
	var muestras: Array[TelemetriaPistola] = []
	var t := F.pasada_buena(muestras, 0.0, 0.42, true)
	var primera := F.alimentar(muestras, analizador)
	assert_eq(primera.size(), 1)
	var y_local := (primera[0]["centro_m"] as Vector3).y - 0.25
	var siguiente := PlanificadorPasadasTutorial.siguiente_altura(0.5, float(primera[0]["anchura_abanico_m"]), F.criterios().solape_objetivo_pct,
		0.0, y_local, false)
	assert_true(siguiente["hay"])
	muestras.clear()
	F.pasada_buena(muestras, t, float(siguiente["y"]) + 0.25, false)
	var segunda := F.alimentar(muestras, analizador)
	assert_eq(segunda.size(), 1)
	assert_almost_eq(float(segunda[0]["solape_anterior_pct"]), F.criterios().solape_objetivo_pct, 0.5,
		"la línea está donde la evaluación mide el solape objetivo")
