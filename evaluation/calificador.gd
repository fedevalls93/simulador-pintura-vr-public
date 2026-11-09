class_name Calificador
extends RefCounted
## Nota final 0–nota_maxima y nivel cualitativo a partir de las métricas.
##
## Cada apartado puntúa de 0 a 1:
##   espesor      % de la pieza en tolerancia, ponderado por el peso de cada zona.
##   uniformidad  1 − factor_uniformidad × (desviación / media) / coeficiente_variacion_maximo
##                (el factor lo pone el nivel de dificultad: en Fácil la falta de uniformidad resta menos).
##   tecnica      media ponderada de distancia, velocidad, ángulo, solape y gatillo.
##   eficiencia   eficiencia de transferencia / eficiencia base de la pistola.
##   defectos     1 − suma de penalizaciones de los defectos encontrados (sin las chorreras).
## nota = nota_maxima × Σ peso × puntuación (pesos de CriteriosEvaluacion)
##        − puntos de las chorreras (cada una resta puntos_chorrera más
##          puntos_chorrera_por_cm por cm de largo, con tope; × factor de dificultad).
## Una zona crítica de la pieza (FichaPieza.zonas) muy sin cubrir limita la nota.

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


## Devuelve "parciales" (0–1 por apartado), "nota", "nivel" y "motivo_tope".
static func calificar(espesor: Dictionary, puntuaciones_tec: Dictionary, eficiencia: float,
		defectos: Array[Dictionary], sesion: DatosSesionEvaluacion) -> Dictionary:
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
	var base := sesion.pistola.eficiencia_transferencia_base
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
		if str(defecto.get("tipo", "")) == CriteriosEvaluacion.TIPO_CHORRERA:
			longitudes.append(float(defecto.get("longitud_m", 0.0)))
	var puntos_chorreras := criterios.puntos_por_chorreras(longitudes)
	nota -= puntos_chorreras

	var motivo := ""
	if criterios.aplicar_tope_zona_critica:
		for zona: Dictionary in espesor["zonas"]:
			var sin_cubrir: float = zona["sin_cubrir_pct"]
			if bool(zona["critica"]) and sin_cubrir > criterios.porcentaje_sin_cubrir_zona_critica and nota > criterios.nota_tope_zona_critica:
				nota = criterios.nota_tope_zona_critica
				motivo = "La zona «%s» tiene un %s sin cubrir (máximo %s): la nota se limita a %s." % [
					zona["nombre"], FormatoEs.pct(sin_cubrir),
					FormatoEs.pct(criterios.porcentaje_sin_cubrir_zona_critica), FormatoEs.num(criterios.nota_tope_zona_critica, 1)]
				break
	nota = snappedf(clampf(nota, 0.0, criterios.nota_maxima), 0.01)
	return {
		"parciales": parciales,
		"nota": nota,
		"nivel": nivel(nota, criterios),
		"motivo_tope": motivo,
		"puntos_chorreras": puntos_chorreras,
		"numero_chorreras": longitudes.size(),
	}


static func nivel(nota: float, criterios: CriteriosEvaluacion) -> String:
	if nota >= criterios.umbral_excelente:
		return NIVEL_EXCELENTE
	if nota >= criterios.umbral_bien:
		return NIVEL_BIEN
	if nota >= criterios.umbral_apto:
		return NIVEL_APTO
	return NIVEL_NO_APTO
