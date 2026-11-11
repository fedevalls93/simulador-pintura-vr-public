extends GutTest
## La nota con cuatro prácticas sintéticas pintadas con el motor real y las fichas de data/ (panel plano,
## imprimación epoxi, nivel Medio): una pasada perfecta, una demasiado rápida, una demasiado cerca con una
## parada y una demasiado lejos. Comprueba que la buena técnica supera el 8, que cada fallo baja la nota por
## su motivo (el descuento mayor y el defecto con su causa) y que los descuentos explican toda la nota.
## Si Fede cambia los pesos o las penalizaciones de data/evaluacion/ y uno falla, el mensaje dice la nota y
## los descuentos que han salido.

const Banco := preload("res://tests/calibracion/banco_calibracion.gd")

const PRODUCTO := "imprimacion_epoxi"
const PISTOLA := "hvlp_gravedad_1_3"
const NIVEL := "medio"

var _cache := {}


## Opciones de Banco.pintar() de cada caso (sobre una mano completa siguiendo la línea guía).
func _opciones(caso: String, v_correcta: float) -> Dictionary:
	var o := {"completa": true, "lineas_guia": true, "separacion_segun_evaluacion": true, "velocidad_m_s": v_correcta}
	match caso:
		"demasiado_rapida":
			o["velocidad_m_s"] = 1.8 * v_correcta
		"demasiado_cerca_con_parada":
			o["distancia_m"] = 0.10
			o["parada_s"] = 1.5
			o["parada_pasada"] = 2
		"demasiado_lejos":
			o["distancia_m"] = 0.36
	return o


func _caso(caso: String) -> ResultadoEvaluacionCompleto:
	if _cache.has(caso):
		return _cache[caso]
	var producto := Fichas.producto(PRODUCTO)
	var pistola := Fichas.pistola(PISTOLA)
	var v := Banco.velocidad_correcta(producto, pistola, {"separacion_segun_evaluacion": true})
	var r := Banco.pintar(self, producto, pistola, _opciones(caso, v))
	var evaluacion := Banco.evaluar(r, producto, pistola, NIVEL)
	_cache[caso] = evaluacion
	gut.p("%s: nota %.2f, parciales %s" % [caso, evaluacion.nota, evaluacion.puntuaciones_parciales])
	for d: Dictionary in evaluacion.descuentos:
		gut.p("   −%.2f %s %s: %s" % [d["puntos"], d["apartado"], d["parte"], d["motivo"]])
	return evaluacion


func _tipos_defecto(r: ResultadoEvaluacionCompleto) -> Array:
	var tipos := []
	for d: Dictionary in r.defectos:
		tipos.append(d["tipo"])
	return tipos


func _causas(r: ResultadoEvaluacionCompleto, tipo: String) -> String:
	var causas := PackedStringArray()
	for d: Dictionary in r.defectos:
		if d["tipo"] == tipo:
			causas.append(str(d["causa"]))
	return " | ".join(causas)


func _suma_descuentos(r: ResultadoEvaluacionCompleto) -> float:
	var suma := 0.0
	for d: Dictionary in r.descuentos:
		suma += float(d["puntos"])
	return suma


func test_pasada_perfecta_supera_el_8() -> void:
	var r := _caso("perfecta")
	assert_gt(r.nota, 8.0, "una mano perfecta debe pasar del 8: %.2f" % r.nota)
	for tipo in ["descuelgue", "chorrera", "piel_naranja", "pulverizado_seco"]:
		assert_false(tipo in _tipos_defecto(r), "una mano perfecta no tiene %s (%s)" % [tipo, _causas(r, tipo)])


func test_demasiado_rapida_baja_por_falta_de_espesor_y_velocidad() -> void:
	var perfecta := _caso("perfecta")
	var r := _caso("demasiado_rapida")
	assert_lt(r.nota, perfecta.nota - 1.5, "ir demasiado deprisa debe costar nota (%.2f frente a %.2f)" % [r.nota, perfecta.nota])
	assert_lt(r.espesor_medio_um, r.espesor_tolerancia_min_um, "deja poco espesor")
	var apartados := []
	for d: Dictionary in r.descuentos.slice(0, 3):
		apartados.append("%s/%s" % [d["apartado"], d["parte"]])
	assert_true("espesor/" in apartados, "el espesor está entre los tres descuentos mayores: %s" % [apartados])
	assert_true("tecnica/velocidad" in apartados, "la velocidad está entre los tres descuentos mayores: %s" % [apartados])
	assert_true("piel_naranja" in _tipos_defecto(r), "a 1,8 veces la velocidad correcta sale piel de naranja")
	assert_string_contains(_causas(r, "piel_naranja"), "demasiado rápida")
	assert_eq(_tipos_defecto(r).count("piel_naranja"), 1, "una sola mancha de piel de naranja, sin rayas entre pasadas")


func test_demasiado_cerca_con_parada_descuelga_y_dice_que_te_paraste() -> void:
	var perfecta := _caso("perfecta")
	var r := _caso("demasiado_cerca_con_parada")
	assert_lt(r.nota, perfecta.nota - 1.5, "cerca y con parada debe costar nota (%.2f frente a %.2f)" % [r.nota, perfecta.nota])
	var tipos := _tipos_defecto(r)
	assert_true("descuelgue" in tipos, "la película húmeda pasa del umbral: descuelgue (defectos: %s)" % [tipos])
	assert_true("chorrera" in tipos, "y chorrea (defectos: %s)" % [tipos])
	var causas := _causas(r, "descuelgue") + " | " + _causas(r, "chorrera")
	assert_string_contains(causas, "te paraste 1,5 s a 10 cm")
	# Lo que ya ha chorreado resta como chorrera, no además como descuelgue.
	for d: Dictionary in r.defectos:
		if d["tipo"] == "descuelgue" and str(d["descripcion"]).contains("ha chorreado"):
			assert_eq(float(d["penalizacion"]), 0.0, "no se resta dos veces")
	assert_gt(float(r.chorreras.get("puntos", 0.0)), 0.0)
	assert_lt(float(r.puntuaciones_tecnica["distancia"]), 0.6, "la distancia puntúa poco a 10 cm")


func test_demasiado_lejos_da_pulverizado_seco_y_piel_de_naranja() -> void:
	var perfecta := _caso("perfecta")
	var r := _caso("demasiado_lejos")
	assert_lt(r.nota, perfecta.nota - 1.5, "lejos debe costar nota (%.2f frente a %.2f)" % [r.nota, perfecta.nota])
	var tipos := _tipos_defecto(r)
	assert_true("pulverizado_seco" in tipos, "a 36 cm llega seca más de la mitad (defectos: %s)" % [tipos])
	assert_string_contains(_causas(r, "pulverizado_seco"), "lejos")
	assert_lt(r.eficiencia_transferencia, perfecta.eficiencia_transferencia, "lejos se pierde más pintura")
	assert_lt(r.espesor_medio_um, r.espesor_tolerancia_min_um, "lejos queda poco espesor")


func test_los_descuentos_explican_toda_la_nota_y_estan_ordenados() -> void:
	for caso in ["perfecta", "demasiado_rapida", "demasiado_cerca_con_parada", "demasiado_lejos"]:
		var r := _caso(caso)
		if r.nota > 0.0:
			assert_almost_eq(_suma_descuentos(r), r.nota_maxima - r.nota, 0.05,
					"%s: los descuentos (%.2f) deben sumar lo que falta hasta 10 (%.2f)" % [caso, _suma_descuentos(r), r.nota_maxima - r.nota])
		for k in range(1, r.descuentos.size()):
			assert_gte(float(r.descuentos[k - 1]["puntos"]), float(r.descuentos[k]["puntos"]), "%s: ordenados de mayor a menor" % caso)
		for d: Dictionary in r.descuentos:
			assert_false(str(d["motivo"]).is_empty(), "%s: cada descuento lleva su motivo" % caso)
