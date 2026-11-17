class_name Calificador
extends RefCounted
## Nota final 0–nota_maxima y nivel cualitativo a partir de las métricas.
##
## Cada apartado puntúa de 0 a 1:
##   espesor      % de la pieza en tolerancia, ponderado por el peso de cada zona.
##   uniformidad  1 − factor_uniformidad × (desviación / media) / coeficiente_variacion_maximo
##                (el factor lo pone el nivel de dificultad: en Fácil la falta de uniformidad resta menos).
##   tecnica      media ponderada de distancia, velocidad, ángulo, solape y gatillo.
##   eficiencia   eficiencia de transferencia / (eficiencia base de la pistola × fraccion_eficiencia_buena).
##   defectos     1 − suma de penalizaciones de los defectos encontrados (sin las chorreras).
## nota = nota_maxima × Σ peso × puntuación (pesos de CriteriosEvaluacion)
##        − puntos de las chorreras (cada una resta puntos_chorrera más
##          puntos_chorrera_por_cm por cm de largo, con tope; × factor de dificultad).
## Una zona crítica de la pieza (FichaPieza.zonas) muy sin cubrir limita la nota.
##
## Cada punto que se pierde sale en "descuentos" con su motivo (descuentos()): lo que no se
## ha ganado de cada apartado (y de cada parte de la técnica), lo que resta cada defecto,
## las chorreras y el tope por zona crítica. Suman nota_maxima − nota (salvo si la nota se
## queda en 0).

const NIVEL_NO_APTO := "no apto"
const NIVEL_APTO := "apto"
const NIVEL_BIEN := "bien"
const NIVEL_EXCELENTE := "excelente"


## Puntuación 0–1 de cada parte de la técnica. Una parte sin datos (p. ej. el
## solape si solo hubo una pasada) no aparece y no cuenta.
static func puntuaciones_tecnica(resumen: Dictionary, pasadas: Array[Dictionary],
		criterios: CriteriosEvaluacion) -> Dictionary:
	var p := {}
	if float(resumen["tiempo_sobre_pieza_s"]) <= 0.0:
		for clave: String in criterios.pesos_tecnica():
			p[clave] = 0.0
		return p
	var optimo: float = resumen["distancia_pct_optimo"]
	var aceptable: float = resumen["distancia_pct_aceptable"]
	p["distancia"] = clampf((optimo + criterios.credito_distancia_aceptable * (aceptable - optimo)) / 100.0, 0.0, 1.0)
	p["velocidad"] = clampf(float(resumen["velocidad_pct_optimo"]) / 100.0, 0.0, 1.0)
	p["angulo"] = clampf(float(resumen["angulo_pct_correcto"]) / 100.0, 0.0, 1.0)
	var suma := 0.0
	var pares := 0
	for pasada: Dictionary in pasadas:
		if pasada.has("solape_anterior_pct") and float(pasada["solape_anterior_pct"]) >= 0.0:
			suma += puntuacion_solape(float(pasada["solape_anterior_pct"]), criterios)
			pares += 1
	if pares > 0:
		p["solape"] = suma / pares
	var eventos := int(resumen["arranques_total"]) + int(resumen["paradas_total"])
	if eventos > 0:
		var sobre := int(resumen["arranques_sobre_pieza"]) + int(resumen["paradas_sobre_pieza"])
		p["gatillo"] = clampf(1.0 - float(sobre) / eventos, 0.0, 1.0)
	return p


## Puntuación 0–1 del solape de una pareja de pasadas: 1 dentro del margen del objetivo
## (por debajo, solape_tolerancia_pct; por encima, la tolerancia superior, que suele
## ser mayor: pasadas algo más juntas no dejan rayas) y baja hasta 0 al alejarse otro
## margen igual. Los márgenes los pone el nivel de dificultad.
static func puntuacion_solape(solape_pct: float, criterios: CriteriosEvaluacion) -> float:
	var desvio := solape_pct - criterios.solape_objetivo_pct
	var margen := criterios.tolerancia_solape_superior() if desvio > 0.0 else criterios.solape_tolerancia_pct
	var fuera := maxf(absf(desvio) - margen, 0.0)
	return clampf(1.0 - fuera / maxf(margen, 1.0), 0.0, 1.0)


## true si el solape (%) está dentro del margen del objetivo.
static func solape_correcto(solape_pct: float, criterios: CriteriosEvaluacion) -> bool:
	var desvio := solape_pct - criterios.solape_objetivo_pct
	return desvio <= criterios.tolerancia_solape_superior() and -desvio <= criterios.solape_tolerancia_pct


## Pesos de las partes de la técnica que tienen puntuación, normalizados a 1.
static func pesos_tecnica_usados(puntuaciones: Dictionary, criterios: CriteriosEvaluacion) -> Dictionary:
	var pesos := {}
	var suma := 0.0
	var todos := criterios.pesos_tecnica()
	for clave: String in puntuaciones:
		pesos[clave] = float(todos.get(clave, 0.0))
		suma += float(pesos[clave])
	if suma > 0.0:
		for clave: String in pesos:
			pesos[clave] = float(pesos[clave]) / suma
	return pesos


## Devuelve "parciales" (0–1 por apartado), "nota", "nivel", "motivo_tope" y "descuentos".
## contexto (para escribir los motivos de los descuentos): "umbrales" (MetricasEspesor.umbrales)
## y "resumen_tecnica" (MetricasTecnica: resumen). Sin él, los motivos son más escuetos.
static func calificar(espesor: Dictionary, puntuaciones_tec: Dictionary, eficiencia: float,
		defectos: Array[Dictionary], sesion: DatosSesionEvaluacion, contexto: Dictionary = {}) -> Dictionary:
	var criterios := sesion.criterios
	var ponderado: Dictionary = espesor["ponderado"]
	var parciales := {}
	parciales["espesor"] = clampf(float(ponderado["en_tolerancia_pct"]) / 100.0, 0.0, 1.0)
	var media: float = ponderado["medio_um"]
	var cv := float(ponderado["desviacion_um"]) / media if media > 0.0 else INF
	parciales["uniformidad"] = clampf(1.0 - criterios.factor_penalizacion_uniformidad * cv / criterios.coeficiente_variacion_maximo, 0.0, 1.0)
	var pesos_tec := pesos_tecnica_usados(puntuaciones_tec, criterios)
	var tecnica := 0.0
	for clave: String in pesos_tec:
		tecnica += float(pesos_tec[clave]) * float(puntuaciones_tec[clave])
	parciales["tecnica"] = clampf(tecnica, 0.0, 1.0)
	var base := sesion.pistola.eficiencia_transferencia_base * criterios.fraccion_eficiencia_buena
	parciales["eficiencia"] = clampf(eficiencia / base, 0.0, 1.0) if base > 0.0 else 0.0
	var penalizacion := 0.0
	for defecto: Dictionary in defectos:
		# Las chorreras restan aparte, en puntos de nota (abajo): no se cuentan dos veces.
		if str(defecto.get("tipo", "")) != CriteriosEvaluacion.TIPO_CHORRERA:
			penalizacion += float(defecto.get("penalizacion", 0.0))
	parciales["defectos"] = clampf(1.0 - penalizacion, 0.0, 1.0)

	var pesos := criterios.pesos_normalizados()
	var suma := 0.0
	for clave: String in pesos:
		suma += float(pesos[clave]) * float(parciales.get(clave, 0.0))
	var nota := criterios.nota_maxima * suma
	# Chorreras: restan directamente, según cuántas son y lo largas.
	var longitudes := PackedFloat32Array()
	for defecto: Dictionary in defectos:
		# Las chorreras que salen de la rutina de preparación en un nivel sin descuento (Fácil) se enseñan pero no restan.
		if str(defecto.get("tipo", "")) == CriteriosEvaluacion.TIPO_CHORRERA and not bool(defecto.get("sin_descuento", false)):
			longitudes.append(float(defecto.get("longitud_m", 0.0)))
	var puntos_chorreras := criterios.puntos_por_chorreras(longitudes)
	nota -= puntos_chorreras

	var motivo := ""
	var antes_del_tope := nota
	if criterios.aplicar_tope_zona_critica:
		for zona: Dictionary in espesor["zonas"]:
			var sin_cubrir: float = zona["sin_cubrir_pct"]
			if bool(zona["critica"]) and sin_cubrir > criterios.porcentaje_sin_cubrir_zona_critica and nota > criterios.nota_tope_zona_critica:
				nota = criterios.nota_tope_zona_critica
				motivo = "La zona «%s» tiene un %s de falta de cubrición (máximo %s): la nota se limita a %s." % [
					zona["nombre"], FormatoEs.pct(sin_cubrir),
					FormatoEs.pct(criterios.porcentaje_sin_cubrir_zona_critica), FormatoEs.num(criterios.nota_tope_zona_critica, 1)]
				break
	nota = snappedf(clampf(nota, 0.0, criterios.nota_maxima), 0.01)
	var lista := descuentos(parciales, puntuaciones_tec, defectos, penalizacion, puntos_chorreras, longitudes,
			antes_del_tope - nota if not motivo.is_empty() else 0.0, motivo, espesor, eficiencia, sesion, contexto)
	return {
		"parciales": parciales,
		"nota": nota,
		"nivel": nivel(nota, criterios),
		"motivo_tope": motivo,
		"puntos_chorreras": puntos_chorreras,
		"numero_chorreras": longitudes.size(),
		"descuentos": lista,
	}


## Puntos de nota que se pierden y por qué, de mayor a menor. Cada entrada:
##   "apartado"  espesor, uniformidad, tecnica, eficiencia, defectos, chorreras o tope
##   "parte"     de la técnica (distancia, velocidad…) o tipo de defecto; vacío si no
##   "puntos"    puntos de nota (sobre nota_maxima) que resta
##   "motivo"    frase para el alumno y el profesor
## No salen los descuentos de menos de 0,01 puntos.
static func descuentos(parciales: Dictionary, puntuaciones_tec: Dictionary, defectos: Array[Dictionary],
		penalizacion_total: float, puntos_chorreras: float, longitudes_chorreras: PackedFloat32Array,
		puntos_tope: float, motivo_tope: String, espesor: Dictionary, eficiencia: float,
		sesion: DatosSesionEvaluacion, contexto: Dictionary) -> Array[Dictionary]:
	var criterios := sesion.criterios
	var pesos := criterios.pesos_normalizados()
	var maxima := criterios.nota_maxima
	var u: Dictionary = contexto.get("umbrales", {})
	var t: Dictionary = contexto.get("resumen_tecnica", {})
	var lista: Array[Dictionary] = []
	var anadir := func(apartado: String, parte: String, puntos: float, motivo: String) -> void:
		if puntos >= 0.005:
			lista.append({"apartado": apartado, "parte": parte, "puntos": puntos, "motivo": motivo})

	var total: Dictionary = espesor.get("total", {})
	var texto_espesor := "%s de la pieza fuera de tolerancia" % FormatoEs.pct(100.0 - float(espesor["ponderado"]["en_tolerancia_pct"]))
	if not u.is_empty():
		texto_espesor += " (%s: %s, de %s a %s)" % [CriteriosEvaluacion.nombre_tipo_mano(str(u.get("tipo_mano", ""))),
				FormatoEs.um(float(u["objetivo"])), FormatoEs.um(float(u["minimo"])), FormatoEs.um(float(u["maximo"]))]
	if not total.is_empty():
		texto_espesor += ": %s de falta de cubrición, %s con poco espesor, %s sobrecargado" % [
				FormatoEs.pct(float(total["sin_cubrir_pct"])), FormatoEs.pct(float(total["bajo_pct"])),
				FormatoEs.pct(float(total["sobrecargado_pct"]))]
	anadir.call("espesor", "", maxima * float(pesos["espesor"]) * (1.0 - float(parciales["espesor"])), texto_espesor)

	var media := float(espesor["ponderado"]["medio_um"])
	var desviacion := float(espesor["ponderado"]["desviacion_um"])
	anadir.call("uniformidad", "", maxima * float(pesos["uniformidad"]) * (1.0 - float(parciales["uniformidad"])),
			"espesor irregular: ± %s sobre una media de %s (variación del %s)" % [FormatoEs.um(desviacion),
			FormatoEs.um(media), FormatoEs.pct(100.0 * desviacion / media if media > 0.0 else 0.0)])

	var pesos_tec := pesos_tecnica_usados(puntuaciones_tec, criterios)
	for parte: String in pesos_tec:
		var puntos := maxima * float(pesos["tecnica"]) * float(pesos_tec[parte]) * (1.0 - float(puntuaciones_tec[parte]))
		anadir.call("tecnica", parte, puntos, _motivo_tecnica(parte, t, criterios))

	var base := sesion.pistola.eficiencia_transferencia_base * criterios.fraccion_eficiencia_buena
	anadir.call("eficiencia", "", maxima * float(pesos["eficiencia"]) * (1.0 - float(parciales["eficiencia"])),
			"eficiencia de transferencia del %s (con buena técnica, %s o más): más overspray" % [FormatoEs.pct(100.0 * eficiencia),
			FormatoEs.pct(100.0 * base)])

	# Los defectos restan del apartado «defectos» (como mucho, el apartado entero): a cada uno
	# le toca su parte.
	var escala := minf(penalizacion_total, 1.0) / penalizacion_total if penalizacion_total > 0.0 else 0.0
	for defecto: Dictionary in defectos:
		if str(defecto.get("tipo", "")) == CriteriosEvaluacion.TIPO_CHORRERA:
			continue
		anadir.call("defectos", str(defecto.get("tipo", "")),
				maxima * float(pesos["defectos"]) * float(defecto.get("penalizacion", 0.0)) * escala,
				str(defecto.get("descripcion", defecto.get("causa", ""))))

	if puntos_chorreras > 0.0:
		var mayor := 0.0
		for longitud in longitudes_chorreras:
			mayor = maxf(mayor, longitud)
		anadir.call("chorreras", "", puntos_chorreras, "%d %s (la más larga cae %s)" % [longitudes_chorreras.size(),
				"descuelgue con caída" if longitudes_chorreras.size() == 1 else "descuelgues con caída", FormatoEs.cm(mayor)])
	if puntos_tope > 0.0:
		anadir.call("tope", "", puntos_tope, motivo_tope)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["puntos"]) > float(b["puntos"]))
	return lista


## Por qué se pierden puntos en una parte de la técnica (con el resumen de MetricasTecnica).
static func _motivo_tecnica(parte: String, t: Dictionary, c: CriteriosEvaluacion) -> String:
	match parte:
		"distancia":
			return "solo el %s del tiempo a distancia óptima (%s–%s); distancia media %s" % [
					FormatoEs.pct(float(t.get("distancia_pct_optimo", 0.0))), FormatoEs.cm(c.distancia_optima_min_m),
					FormatoEs.cm(c.distancia_optima_max_m), FormatoEs.cm(float(t.get("distancia_media_m", 0.0)))]
		"velocidad":
			return "solo el %s del tiempo a la velocidad buena (%s–%s); velocidad media %s" % [
					FormatoEs.pct(float(t.get("velocidad_pct_optimo", 0.0))), FormatoEs.m_s(c.velocidad_optima_min_m_s),
					FormatoEs.m_s(c.velocidad_optima_max_m_s), FormatoEs.m_s(float(t.get("velocidad_media_m_s", 0.0)))]
		"angulo":
			return "solo el %s del tiempo con la pistola perpendicular (± %s)" % [
					FormatoEs.pct(float(t.get("angulo_pct_correcto", 0.0))), FormatoEs.grados(c.angulo_maximo_grados)]
		"solape":
			return "solape medio del %s entre pasadas (objetivo %s)" % [FormatoEs.pct(float(t.get("solape_medio_pct", 0.0))),
					FormatoEs.pct(c.solape_objetivo_pct)]
		"gatillo":
			var veces := int(t.get("arranques_sobre_pieza", 0)) + int(t.get("paradas_sobre_pieza", 0))
			return "%d %s el gatillo encima de la pieza (hay que apretarlo y soltarlo fuera)" % [veces,
					"vez apretaste o soltaste" if veces == 1 else "veces apretaste o soltaste"]
	return parte


static func nivel(nota: float, criterios: CriteriosEvaluacion) -> String:
	if nota >= criterios.umbral_excelente:
		return NIVEL_EXCELENTE
	if nota >= criterios.umbral_bien:
		return NIVEL_BIEN
	if nota >= criterios.umbral_apto:
		return NIVEL_APTO
	return NIVEL_NO_APTO
