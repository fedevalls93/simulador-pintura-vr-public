class_name Recomendador
extends RefCounted
## Las mejoras más importantes, en frases claras para el alumno.
##
## Cada posible mejora se valora por los puntos de nota que ha costado su fallo
## (peso del apartado × lo que le faltó para la puntuación máxima). Se eligen
## las que más han costado, una por tema.

const MENSAJE_SIN_FALLOS := "¡Buen trabajo! Mantén la misma técnica: distancia, velocidad y solape constantes."


static func recomendar(r: ResultadoEvaluacionCompleto, defectos: Array[Dictionary],
		criterios: CriteriosEvaluacion) -> PackedStringArray:
	var candidatas: Array[Dictionary] = []
	var pesos := criterios.pesos_normalizados()
	var nota_max := criterios.nota_maxima
	var parciales := r.puntuaciones_parciales
	var perdida := func(clave: String) -> float:
		return nota_max * float(pesos.get(clave, 0.0)) * (1.0 - float(parciales.get(clave, 1.0)))

	# Técnica: una candidata por cada parte.
	var pesos_tec := Calificador.pesos_tecnica_usados(r.puntuaciones_tecnica, criterios)
	for parte: String in r.puntuaciones_tecnica:
		var coste := nota_max * float(pesos.get("tecnica", 0.0)) * float(pesos_tec.get(parte, 0.0)) \
				* (1.0 - float(r.puntuaciones_tecnica[parte]))
		_anadir(candidatas, coste, _texto_tecnica(parte, r, criterios))
	_anadir(candidatas, perdida.call("espesor"), _texto_espesor(r))
	_anadir(candidatas, perdida.call("uniformidad"),
			"Busca un espesor más uniforme: varió ±%s. Mantén igual la velocidad, la distancia y el solape en todas las pasadas." % FormatoEs.um(r.espesor_desviacion_um))
	_anadir(candidatas, perdida.call("eficiencia"),
			"Aprovecha mejor la pintura: solo llegó a la pieza el %s (%s de %s ml). No pulverices fuera de la pieza ni desde lejos." % [
				FormatoEs.pct(r.eficiencia_transferencia * 100.0), FormatoEs.num(r.pintura_depositada_ml, 1), FormatoEs.num(r.pintura_emitida_ml, 1)])
	if not defectos.is_empty():
		var peor := defectos[0]
		for defecto: Dictionary in defectos:
			if float(defecto["penalizacion"]) > float(peor["penalizacion"]):
				peor = defecto
		_anadir(candidatas, perdida.call("defectos"), _texto_defecto(peor))

	candidatas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["coste"] > b["coste"])
	var frases := PackedStringArray()
	for candidata: Dictionary in candidatas:
		if frases.size() >= criterios.numero_recomendaciones:
			break
		if float(candidata["coste"]) < criterios.perdida_minima_recomendacion:
			break
		frases.append(candidata["texto"])
	if frases.is_empty():
		frases.append(MENSAJE_SIN_FALLOS)
	return frases


static func _anadir(candidatas: Array[Dictionary], coste: float, texto: String) -> void:
	if coste > 0.0 and not texto.is_empty():
		candidatas.append({"coste": coste, "texto": texto})


static func _texto_tecnica(parte: String, r: ResultadoEvaluacionCompleto, c: CriteriosEvaluacion) -> String:
	var t := r.tecnica
	match parte:
		"distancia":
			var rango := "%s–%s" % [FormatoEs.num(c.distancia_optima_min_m * 100.0, 0), FormatoEs.cm(c.distancia_optima_max_m)]
			if r.distancia_media_m < c.distancia_optima_min_m:
				return "Aléjate un poco: pinta a %s de la pieza. De media estuviste a %s." % [rango, FormatoEs.cm(r.distancia_media_m)]
			if r.distancia_media_m > c.distancia_optima_max_m:
				return "Acércate: pinta a %s de la pieza. De media estuviste a %s." % [rango, FormatoEs.cm(r.distancia_media_m)]
			return "Mantén la distancia constante: solo el %s del tiempo estuviste a %s (variaste ±%s)." % [
				FormatoEs.pct(float(t["distancia_pct_optimo"])), rango, FormatoEs.cm(r.distancia_desviacion_m)]
		"velocidad":
			# La velocidad buena depende del equipo (producto, boquilla, caudal, presión, abanico).
			var rango := "%s–%s m/s" % [FormatoEs.num(c.velocidad_optima_min_m_s, 2), FormatoEs.num(c.velocidad_optima_max_m_s, 2)]
			var buena := "la velocidad buena con este equipo es %s (entre %s)" % [FormatoEs.m_s(c.velocidad_correcta_m_s), rango]
			if r.velocidad_media_m_s < c.velocidad_optima_min_m_s:
				return "Mueve la pistola más rápido: tu velocidad media fue %s y %s." % [FormatoEs.m_s(r.velocidad_media_m_s), buena]
			if r.velocidad_media_m_s > c.velocidad_optima_max_m_s:
				return "Mueve la pistola más despacio: tu velocidad media fue %s y %s." % [FormatoEs.m_s(r.velocidad_media_m_s), buena]
			return "Mantén un ritmo constante: %s y solo el %s del tiempo fuiste a esa velocidad." % [
				buena, FormatoEs.pct(float(t["velocidad_pct_optimo"]))]
		"angulo":
			return "Mantén la pistola perpendicular a la pieza (máximo %s de inclinación): de media la inclinaste %s." % [
				FormatoEs.grados(c.angulo_maximo_grados), FormatoEs.grados(r.angulo_medio_grados)]
		"solape":
			if r.solape_medio_pct < c.solape_objetivo_pct:
				return "Solapa más las pasadas: cada una debe tapar el %s de la anterior y tu solape medio fue del %s." % [
					FormatoEs.pct(c.solape_objetivo_pct), FormatoEs.pct(r.solape_medio_pct)]
			if r.solape_medio_pct > c.solape_objetivo_pct:
				return "Solapa menos las pasadas: cada una debe tapar el %s de la anterior y tu solape medio fue del %s." % [
					FormatoEs.pct(c.solape_objetivo_pct), FormatoEs.pct(r.solape_medio_pct)]
			return "Mantén el mismo solape en todas las pasadas (%s): variaste ±%s." % [
				FormatoEs.pct(c.solape_objetivo_pct), FormatoEs.pct(float(t["solape_desviacion_pct"]))]
		"gatillo":
			var veces := r.arranques_sobre_pieza + r.paradas_sobre_pieza
			return "Aprieta el gatillo antes de entrar en la pieza y suéltalo después de salir: lo hiciste encima de la pieza %d %s." % [
				veces, "vez" if veces == 1 else "veces"]
	return ""


static func _texto_espesor(r: ResultadoEvaluacionCompleto) -> String:
	var objetivo := "objetivo %s, tolerancia %s–%s" % [FormatoEs.um(r.espesor_objetivo_um),
			FormatoEs.num(r.espesor_tolerancia_min_um, 0), FormatoEs.um(r.espesor_tolerancia_max_um)]
	var bajo := r.porcentaje_bajo_espesor
	var sin := r.porcentaje_sin_cubrir
	var sobre := r.porcentaje_sobrecargado
	if sin >= bajo and sin >= sobre and sin > 0.0:
		var peor := ""
		var peor_pct := 0.0
		for zona: Dictionary in r.zonas:
			if float(zona["sin_cubrir_pct"]) > peor_pct:
				peor_pct = zona["sin_cubrir_pct"]
				peor = zona["nombre"]
		var donde := " (sobre todo en %s)" % peor.to_lower() if r.zonas.size() > 1 and not peor.is_empty() else ""
		return "Cubre toda la superficie: el %s de la pieza quedó sin pintar%s." % [FormatoEs.pct(sin), donde]
	if bajo >= sobre and bajo > 0.0:
		return "Te falta espesor en el %s de la pieza (media %s; %s): da más solape o pasa algo más despacio." % [
			FormatoEs.pct(bajo + sin), FormatoEs.um(r.espesor_medio_um), objetivo]
	if sobre > 0.0:
		return "Te sobra espesor en el %s de la pieza (media %s; %s): pasa algo más rápido o da menos manos." % [
			FormatoEs.pct(sobre), FormatoEs.um(r.espesor_medio_um), objetivo]
	return ""


static func _texto_defecto(defecto: Dictionary) -> String:
	var zona: String = String(defecto["zona"]).to_lower()
	var causa: String = defecto["causa"]
	match String(defecto["tipo"]):
		"descuelgue":
			return "Evita el descuelgue en %s: %s." % [zona, causa]
		"exceso_espesor":
			return "Evita cargar de más %s: %s." % [zona, causa]
		"falta_espesor":
			return "Da más espesor a %s: %s." % [zona, causa]
		"sin_cubrir":
			return "Evita la falta de cubrición (%s): %s." % [zona, causa]
		"piel_naranja":
			return "Evita la piel de naranja en %s: %s." % [zona, causa]
		"pulverizado_seco":
			return "Evita el pulverizado seco en %s: %s." % [zona, causa]
		"mota":
			return "Evita las motas en %s: %s." % [zona, causa]
	return ""
