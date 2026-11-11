class_name MetricasEspesor
extends RefCounted
## Métricas de resultado a partir del mapa de espesor: medio, mínimo, máximo,
## desviación y % en tolerancia / sin cubrir / bajo / sobrecargado, en total y
## por zona de la pieza. Todo en película SECA (µm): el mapa guarda la húmeda y el seco
## es húmedo × sólidos del producto (lo que queda tras el oreo). Solo el descuelgue se
## mira en película HÚMEDA (clasificar()).
##
## Cada texel pesa lo que mide su superficie (MapaEspesor.area_m2): los
## porcentajes son de área real de la pieza y las medias, ponderadas por área.

## Categoría de cada texel (ver clasificar()).
const FUERA := 0
const SIN_CUBRIR := 1
const BAJO := 2
const EN_TOLERANCIA := 3
const SOBRECARGADO := 4
const DESCUELGUE := 5
const NUM_CATEGORIAS := 6


## Umbrales de espesor seco (µm) que se aplican a esta pieza y producto, según el tipo de
## mano que se evalúa (criterios.tipo_mano): una mano normal, contra el objetivo de la pieza
## (o del producto); una capa fina, contra el de capa fina del producto. El umbral de
## descuelgue es físico: sale siempre de la mano normal, aunque se evalúe una capa fina.
##   "objetivo", "minimo", "maximo", "sin_cubrir"  seco (µm) de lo que se evalúa
##   "descuelgue"          seco (µm) de referencia del descuelgue (escala del mapa de calor)
##   "descuelgue_humedo"   húmedo (µm) con el que se cuenta descuelgue si el mapa no trae
##                         la película fluida de paint/: factor × húmedo objetivo (CLAUDE.md)
##   "tipo_mano", "capa_fina" (bool)
static func umbrales(pieza: FichaPieza, producto: FichaProducto, criterios: CriteriosEvaluacion) -> Dictionary:
	var objetivo_normal := pieza.objetivo_seco_um(producto)
	var capa_fina := criterios.es_capa_fina() and producto.admite_capa_fina()
	var objetivo := producto.capa_fina_objetivo_um if capa_fina else objetivo_normal
	var minimo := producto.capa_fina_min_um if capa_fina else pieza.minimo_seco_um(producto)
	var maximo := producto.capa_fina_max_um if capa_fina else pieza.maximo_seco_um(producto)
	# El nivel de dificultad ensancha o estrecha la tolerancia de la ficha alrededor del objetivo.
	var factor := criterios.factor_tolerancia_espesor if criterios.factor_tolerancia_espesor > 0.0 else 1.0
	return {
		"objetivo": objetivo,
		"minimo": maxf(objetivo - (objetivo - minimo) * factor, 0.0),
		"maximo": objetivo + (maximo - objetivo) * factor,
		"sin_cubrir": objetivo * criterios.fraccion_sin_cubrir,
		"descuelgue": objetivo_normal * criterios.factor_descuelgue,
		"descuelgue_humedo": producto.seco_a_humedo_um(objetivo_normal) * criterios.factor_descuelgue,
		"tipo_mano": CriteriosEvaluacion.MANO_CAPA_FINA if capa_fina else CriteriosEvaluacion.MANO_NORMAL,
		"capa_fina": capa_fina,
	}


## Cuánto pasó la película HÚMEDA del umbral de descuelgue en cada texel, en proporción
## (0 = no lo pasó; 0,5 = un 50 % por encima). Con las capas de paint/ (CapasPintura): la
## mayor película fluida de cada texel frente a su umbral, que es el de una superficie
## vertical (con la viscosidad del producto) ÷ pendiente^exponente; donde no hay pendiente
## no descuelga. Sin capas (mapas fabricados, lectura en vivo): el húmedo total frente a
## u["descuelgue_humedo"].
static func descuelgue_humedo(mapa: MapaEspesor, u: Dictionary) -> PackedFloat32Array:
	var sobre := PackedFloat32Array()
	sobre.resize(mapa.num_texels())
	var exceso := CapasMapa.capa(mapa, "exceso_fluido_max_um")
	var pendiente := CapasMapa.capa(mapa, "pendiente")
	var umbral := float(CapasMapa.dato(mapa, "umbral_fluido_descuelgue_um", 0.0))
	if not exceso.is_empty() and not pendiente.is_empty() and umbral > 0.0:
		var exponente := float(CapasMapa.dato(mapa, "exponente_pendiente_descuelgue", 0.0))
		for i in mapa.num_texels():
			if mapa.area_m2[i] <= 0.0 or exceso[i] <= 0.0 or pendiente[i] <= 0.0:
				continue
			# Mismo umbral que paint/ (PeliculaHumeda.umbral_en_pendiente).
			var umbral_aqui := umbral / pow(pendiente[i], exponente)
			sobre[i] = maxf((exceso[i] + umbral) / umbral_aqui - 1.0, 0.0)
		return sobre
	var limite: float = u["descuelgue_humedo"]
	if limite <= 0.0:
		return sobre
	for i in mapa.num_texels():
		if mapa.area_m2[i] > 0.0:
			sobre[i] = maxf(mapa.humedo_um[i] / limite - 1.0, 0.0)
	return sobre


## Espesor seco (µm) de cada texel, con los sólidos de la ficha del producto.
static func espesor_seco(mapa: MapaEspesor, producto: FichaProducto) -> PackedFloat32Array:
	var seco := PackedFloat32Array()
	seco.resize(mapa.num_texels())
	var factor := producto.humedo_a_seco_um(1.0)
	for i in mapa.num_texels():
		seco[i] = mapa.humedo_um[i] * factor
	return seco


## Categoría (FUERA, SIN_CUBRIR…) de cada texel: el descuelgue por la película húmeda
## (descuelgue_humedo()) y lo demás por el espesor seco.
static func clasificar(mapa: MapaEspesor, seco: PackedFloat32Array, u: Dictionary) -> PackedByteArray:
	var categorias := PackedByteArray()
	categorias.resize(mapa.num_texels())
	var sin_cubrir: float = u["sin_cubrir"]
	var minimo: float = u["minimo"]
	var maximo: float = u["maximo"]
	var descuelga := descuelgue_humedo(mapa, u)
	for i in mapa.num_texels():
		if mapa.area_m2[i] <= 0.0:
			categorias[i] = FUERA
			continue
		var s := seco[i]
		if descuelga[i] > 0.0:
			categorias[i] = DESCUELGUE
		elif s > maximo:
			categorias[i] = SOBRECARGADO
		elif s >= minimo:
			categorias[i] = EN_TOLERANCIA
		elif s >= sin_cubrir:
			categorias[i] = BAJO
		else:
			categorias[i] = SIN_CUBRIR
	return categorias


## Calcula todas las métricas. Devuelve:
##   "total": métricas de toda la pieza (sin pesos de zona)
##   "zonas": Array de métricas por zona (con su id, nombre, tipo, peso y si es crítica)
##   "ponderado": medio_um, desviacion_um y en_tolerancia_pct con el peso de cada zona
## Cada bloque de métricas tiene: texels, area_m2, area_pct, medio_um, desviacion_um,
## minimo_um, maximo_um, en_tolerancia_pct, sin_cubrir_pct, bajo_pct,
## sobrecargado_pct y descuelgue_pct.
static func calcular(mapa: MapaEspesor, seco: PackedFloat32Array, categorias: PackedByteArray,
		zonas: ZonasMapa) -> Dictionary:
	# Acumuladores por zona en arrays empaquetados (rápido con mapas grandes).
	var nz := zonas.num_zonas()
	var n := PackedInt64Array()
	var area := PackedFloat64Array()
	var suma := PackedFloat64Array()
	var suma2 := PackedFloat64Array()
	var minimo := PackedFloat64Array()
	var maximo := PackedFloat64Array()
	# Área por zona y categoría: índice = zona * NUM_CATEGORIAS + categoría.
	var area_categoria := PackedFloat64Array()
	n.resize(nz)
	area.resize(nz)
	suma.resize(nz)
	suma2.resize(nz)
	minimo.resize(nz)
	maximo.resize(nz)
	area_categoria.resize(nz * NUM_CATEGORIAS)
	n.fill(0)
	area.fill(0.0)
	suma.fill(0.0)
	suma2.fill(0.0)
	minimo.fill(INF)
	maximo.fill(-INF)
	area_categoria.fill(0.0)
	for i in mapa.num_texels():
		var a := float(mapa.area_m2[i])
		if a <= 0.0:
			continue
		var zona := zonas.zona_de(i)
		if zona == ZonasMapa.SIN_PIEZA:
			continue
		var s := float(seco[i])
		n[zona] += 1
		area[zona] += a
		suma[zona] += s * a
		suma2[zona] += s * s * a
		if s < minimo[zona]:
			minimo[zona] = s
		if s > maximo[zona]:
			maximo[zona] = s
		area_categoria[zona * NUM_CATEGORIAS + categorias[i]] += a

	var total := _acumulador()
	var acumuladores: Array[Dictionary] = []
	for z in nz:
		if n[z] == 0:
			continue
		var acum := _acumulador()
		acum["zona"] = z
		acum["n"] = n[z]
		acum["area"] = area[z]
		acum["suma"] = suma[z]
		acum["suma2"] = suma2[z]
		acum["min"] = minimo[z]
		acum["max"] = maximo[z]
		for c in NUM_CATEGORIAS:
			acum["cat"][c] = area_categoria[z * NUM_CATEGORIAS + c]
		acumuladores.append(acum)
		_sumar(total, acum)

	var area_pieza: float = total["area"]
	var zonas_metricas: Array[Dictionary] = []
	var suma_pesos := 0.0
	var suma_media_p := 0.0
	var suma_cuadrados_p := 0.0
	var suma_tol_p := 0.0
	for acum: Dictionary in acumuladores:
		var z := int(acum["zona"])
		var peso := zonas.peso(z)
		var metricas := _resumen(acum, area_pieza)
		metricas["indice"] = z
		metricas["id"] = zonas.id(z)
		metricas["nombre"] = zonas.nombre(z)
		metricas["tipo"] = zonas.zona(z).tipo if zonas.zona(z) != null else ""
		metricas["peso"] = peso
		metricas["critica"] = zonas.es_critica(z)
		zonas_metricas.append(metricas)
		suma_pesos += peso * float(acum["area"])
		suma_media_p += peso * float(acum["suma"])
		suma_cuadrados_p += peso * float(acum["suma2"])
		suma_tol_p += peso * float(acum["cat"][EN_TOLERANCIA])

	var ponderado := {"medio_um": 0.0, "desviacion_um": 0.0, "en_tolerancia_pct": 0.0}
	if suma_pesos > 0.0:
		var media := suma_media_p / suma_pesos
		ponderado["medio_um"] = media
		ponderado["desviacion_um"] = sqrt(maxf(suma_cuadrados_p / suma_pesos - media * media, 0.0))
		ponderado["en_tolerancia_pct"] = 100.0 * suma_tol_p / suma_pesos
	return {
		"total": _resumen(total, area_pieza),
		"zonas": zonas_metricas,
		"ponderado": ponderado,
	}


## Volumen de pintura húmeda que hay en la pieza según el mapa (ml).
static func volumen_humedo_ml(mapa: MapaEspesor) -> float:
	return mapa.volumen_humedo_ml()


static func _acumulador() -> Dictionary:
	return {"n": 0, "area": 0.0, "suma": 0.0, "suma2": 0.0, "min": INF, "max": -INF,
			"cat": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]}


static func _sumar(total: Dictionary, acum: Dictionary) -> void:
	total["n"] = int(total["n"]) + int(acum["n"])
	total["area"] = float(total["area"]) + float(acum["area"])
	total["suma"] = float(total["suma"]) + float(acum["suma"])
	total["suma2"] = float(total["suma2"]) + float(acum["suma2"])
	total["min"] = minf(float(total["min"]), float(acum["min"]))
	total["max"] = maxf(float(total["max"]), float(acum["max"]))
	for c in NUM_CATEGORIAS:
		total["cat"][c] = float(total["cat"][c]) + float(acum["cat"][c])


static func _resumen(acum: Dictionary, area_pieza: float) -> Dictionary:
	var n := int(acum["n"])
	var area := float(acum["area"])
	if n == 0 or area <= 0.0:
		return {
			"texels": 0, "area_m2": 0.0, "area_pct": 0.0, "medio_um": 0.0, "desviacion_um": 0.0,
			"minimo_um": 0.0, "maximo_um": 0.0, "en_tolerancia_pct": 0.0,
			"sin_cubrir_pct": 0.0, "bajo_pct": 0.0, "sobrecargado_pct": 0.0, "descuelgue_pct": 0.0,
		}
	var cat: Array = acum["cat"]
	var media := float(acum["suma"]) / area
	var varianza := maxf(float(acum["suma2"]) / area - media * media, 0.0)
	var pct := func(area_categoria: float) -> float: return 100.0 * area_categoria / area
	return {
		"texels": n,
		"area_m2": area,
		"area_pct": 100.0 * area / area_pieza if area_pieza > 0.0 else 0.0,
		"medio_um": media,
		"desviacion_um": sqrt(varianza),
		"minimo_um": float(acum["min"]),
		"maximo_um": float(acum["max"]),
		"en_tolerancia_pct": pct.call(float(cat[EN_TOLERANCIA])),
		"sin_cubrir_pct": pct.call(float(cat[SIN_CUBRIR])),
		"bajo_pct": pct.call(float(cat[BAJO])),
		# Sobrecargado incluye el descuelgue (todo lo que pasa del máximo).
		"sobrecargado_pct": pct.call(float(cat[SOBRECARGADO]) + float(cat[DESCUELGUE])),
		"descuelgue_pct": pct.call(float(cat[DESCUELGUE])),
	}
