class_name CoberturaEnVivo
extends RefCounted
## Lo que enseña el panel de cobertura mientras se pinta (aprendizaje): espesor seco
## medio frente al objetivo, reparto de la pieza (en tolerancia, sin cubrir, exceso) y
## los defectos que van apareciendo (chorreras, zonas con riesgo de descuelgue), con un
## mapa de calor pequeño. Sale de un mapa reducido leído en vivo (EventBus.lectura_mapa_pedida)
## y se calcula en otro hilo (solo datos). Usa los mismos umbrales que la nota (los del
## nivel de dificultad), pero es solo una lectura: la nota la calcula evaluation/ al terminar.


## Diccionario con: medio_um, objetivo_um, minimo_um, maximo_um, en_tolerancia_pct,
## sin_cubrir_pct, exceso_pct, descuelgue_pct, chorreras (número), chorrera_maxima_m,
## avisos (PackedStringArray, de más a menos grave) e imagen (Image RGBA en UV, el mapa
## de calor). Vacío si no hay datos.
static func calcular(mapa: MapaEspesor, pieza: FichaPieza, producto: FichaProducto,
		criterios: CriteriosEvaluacion) -> Dictionary:
	if mapa == null or pieza == null or producto == null or criterios == null or mapa.num_texels() == 0:
		return {}
	var umbrales := MetricasEspesor.umbrales(pieza, producto, criterios)
	var seco := MetricasEspesor.espesor_seco(mapa, producto)
	var categorias := MetricasEspesor.clasificar(mapa, seco, umbrales)
	var area := PackedFloat64Array()
	area.resize(MetricasEspesor.NUM_CATEGORIAS)
	var volumen := 0.0
	var total := 0.0
	for i in mapa.num_texels():
		var a := mapa.area_m2[i]
		if a <= 0.0:
			continue
		area[categorias[i]] += a
		total += a
		volumen += seco[i] * a
	if total <= 0.0:
		return {}
	var pct := func(categoria: int) -> float: return 100.0 * area[categoria] / total
	var resultado := {
		"medio_um": volumen / total,
		"objetivo_um": float(umbrales["objetivo"]),
		"minimo_um": float(umbrales["minimo"]),
		"maximo_um": float(umbrales["maximo"]),
		"en_tolerancia_pct": pct.call(MetricasEspesor.EN_TOLERANCIA),
		"sin_cubrir_pct": pct.call(MetricasEspesor.SIN_CUBRIR),
		"exceso_pct": pct.call(MetricasEspesor.SOBRECARGADO) + pct.call(MetricasEspesor.DESCUELGUE),
		"descuelgue_pct": pct.call(MetricasEspesor.DESCUELGUE),
	}
	var chorreras := _chorreras(mapa, criterios)
	resultado["chorreras"] = chorreras.x
	resultado["chorrera_maxima_m"] = chorreras.y
	var avisos := PackedStringArray()
	if chorreras.x > 0:
		avisos.append("%d %s (cae hasta %s cm): demasiada pintura" % [int(chorreras.x),
				"descuelgue con caída" if int(chorreras.x) == 1 else "descuelgues con caída", FormatoEs.num(chorreras.y * 100.0, 1)])
	if float(resultado["descuelgue_pct"]) >= 0.5:
		avisos.append("Riesgo de descuelgue en un %s de la pieza" % FormatoEs.pct(float(resultado["descuelgue_pct"])))
	elif float(resultado["exceso_pct"]) >= 2.0:
		avisos.append("Exceso de espesor en un %s de la pieza" % FormatoEs.pct(float(resultado["exceso_pct"])))
	resultado["avisos"] = avisos
	resultado["imagen"] = MapaCalor.generar_uv(mapa, seco, umbrales)
	return resultado


## Vector2(número de chorreras, la más larga en m) con la capa de caída de las chorreras.
static func _chorreras(mapa: MapaEspesor, criterios: CriteriosEvaluacion) -> Vector2:
	var caida := CapasMapa.chorreras_m(mapa)
	if caida.is_empty():
		return Vector2.ZERO
	var minimo := maxf(criterios.longitud_minima_chorrera_m, 0.0001)
	var visitado := PackedByteArray()
	visitado.resize(caida.size())
	var numero := 0
	var maxima := 0.0
	var pila := PackedInt32Array()
	for inicio in caida.size():
		if visitado[inicio] == 1 or caida[inicio] < minimo or mapa.area_m2[inicio] <= 0.0:
			continue
		numero += 1
		pila.append(inicio)
		visitado[inicio] = 1
		while not pila.is_empty():
			var i := pila[pila.size() - 1]
			pila.remove_at(pila.size() - 1)
			maxima = maxf(maxima, caida[i])
			var x := i % mapa.ancho
			for vecino: int in [i - 1 if x > 0 else -1, i + 1 if x < mapa.ancho - 1 else -1, i - mapa.ancho, i + mapa.ancho]:
				if vecino >= 0 and vecino < caida.size() and visitado[vecino] == 0 and caida[vecino] >= minimo \
						and mapa.area_m2[vecino] > 0.0:
					visitado[vecino] = 1
					pila.append(vecino)
	return Vector2(numero, maxima)
