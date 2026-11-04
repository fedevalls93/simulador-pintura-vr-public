class_name MetricasEspesor
extends RefCounted
## Métricas de resultado a partir del mapa de espesor: medio, mínimo, máximo,
## desviación y % en tolerancia / sin cubrir / bajo / sobrecargado, en total y
## por zona. Todo en película SECA (µm).

## Categoría de cada texel (ver clasificar()).
const FUERA := 0
const SIN_CUBRIR := 1
const BAJO := 2
const EN_TOLERANCIA := 3
const SOBRECARGADO := 4
const DESCUELGUE := 5


## Umbrales de espesor seco (µm) que se aplican a esta pieza y producto.
static func umbrales(pieza: FichaPieza, producto: FichaProducto, criterios: CriteriosEvaluacion) -> Dictionary:
	var objetivo := pieza.objetivo_seco_um(producto)
	return {
		"objetivo": objetivo,
		"minimo": pieza.minimo_seco_um(producto),
		"maximo": pieza.maximo_seco_um(producto),
		"sin_cubrir": objetivo * criterios.fraccion_sin_cubrir,
		# Descuelgue: húmedo > factor × húmedo objetivo. Con sólidos constantes
		# equivale a seco > factor × seco objetivo.
		"descuelgue": objetivo * criterios.factor_descuelgue,
	}


## Espesor seco (µm) de cada texel.
static func espesor_seco(mapa: MapaEspesorEvaluacion, producto: FichaProducto) -> PackedFloat32Array:
	var seco := PackedFloat32Array()
	seco.resize(mapa.num_texels())
	var factor := producto.humedo_a_seco_um(1.0)
	for i in mapa.num_texels():
		seco[i] = mapa.humedo_um[i] * factor
	return seco


## Categoría (FUERA, SIN_CUBRIR…) de cada texel.
static func clasificar(mapa: MapaEspesorEvaluacion, seco: PackedFloat32Array, u: Dictionary) -> PackedByteArray:
	var categorias := PackedByteArray()
	categorias.resize(mapa.num_texels())
	var sin_cubrir: float = u["sin_cubrir"]
	var minimo: float = u["minimo"]
	var maximo: float = u["maximo"]
	var descuelgue: float = u["descuelgue"]
	for i in mapa.num_texels():
		if mapa.zona_de(i) == MapaEspesorEvaluacion.SIN_PIEZA:
			categorias[i] = FUERA
			continue
		var s := seco[i]
		if s > descuelgue:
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
##   "total": métricas por área real (sin pesos)
##   "zonas": Array de métricas por zona (con su peso y si es crítica)
##   "ponderado": media, desviacion y en_tolerancia_pct teniendo en cuenta los pesos
## Cada bloque de métricas tiene: area_pct, medio_um, desviacion_um, minimo_um,
## maximo_um, en_tolerancia_pct, sin_cubrir_pct, bajo_pct, sobrecargado_pct,
## descuelgue_pct, texels.
static func calcular(mapa: MapaEspesorEvaluacion, seco: PackedFloat32Array, categorias: PackedByteArray,
		config: ConfiguracionEvaluacion) -> Dictionary:
	# Acumuladores por zona en arrays empaquetados (rápido con mapas de 1024²).
	const MAX_ZONAS := 256
	var n := PackedInt64Array()
	var suma := PackedFloat64Array()
	var suma2 := PackedFloat64Array()
	var minimo := PackedFloat64Array()
	var maximo := PackedFloat64Array()
	# Conteo por zona y categoría: indice = zona * 6 + categoria.
	var por_categoria := PackedInt64Array()
	n.resize(MAX_ZONAS)
	suma.resize(MAX_ZONAS)
	suma2.resize(MAX_ZONAS)
	minimo.resize(MAX_ZONAS)
	maximo.resize(MAX_ZONAS)
	n.fill(0)
	suma.fill(0.0)
	suma2.fill(0.0)
	minimo.fill(INF)
	maximo.fill(-INF)
	por_categoria.resize(MAX_ZONAS * 6)
	por_categoria.fill(0)
	for i in mapa.num_texels():
		var zona := mapa.zona_de(i)
		if zona == MapaEspesorEvaluacion.SIN_PIEZA:
			continue
		var s := float(seco[i])
		n[zona] += 1
		suma[zona] += s
		suma2[zona] += s * s
		if s < minimo[zona]:
			minimo[zona] = s
		if s > maximo[zona]:
			maximo[zona] = s
		por_categoria[zona * 6 + categorias[i]] += 1

	var total := _acumulador()
	var zonas: Array[Dictionary] = []
	var acumuladores: Array[Dictionary] = []
	for z in MAX_ZONAS:
		if n[z] == 0:
			continue
		var acum := _acumulador()
		acum["zona"] = z
		acum["n"] = n[z]
		acum["suma"] = suma[z]
		acum["suma2"] = suma2[z]
		acum["min"] = minimo[z]
		acum["max"] = maximo[z]
		for c in 6:
			acum["cat"][c] = por_categoria[z * 6 + c]
		acumuladores.append(acum)
		_sumar(total, acum)

	var texels_pieza: int = total["n"]
	var suma_pesos := 0.0
	var suma_media_p := 0.0
	var suma_cuadrados_p := 0.0
	var suma_tol_p := 0.0
	for acum: Dictionary in acumuladores:
		var nombre := mapa.nombre_zona(int(acum["zona"]))
		var peso := config.peso_zona(nombre)
		var metricas := _resumen(acum, texels_pieza)
		metricas["nombre"] = nombre
		metricas["indice"] = int(acum["zona"])
		metricas["peso"] = peso
		metricas["critica"] = config.es_zona_critica(nombre)
		zonas.append(metricas)
		suma_pesos += peso * float(acum["n"])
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
		"total": _resumen(total, texels_pieza),
		"zonas": zonas,
		"ponderado": ponderado,
	}


## Volumen de pintura húmeda que hay en la pieza según el mapa (ml).
## µm × m² = 1e-6 m³ = 1 ml, así que basta sumar espesor × área de texel.
static func volumen_humedo_ml(mapa: MapaEspesorEvaluacion) -> float:
	var suma := 0.0
	for i in mapa.num_texels():
		if mapa.zona_de(i) != MapaEspesorEvaluacion.SIN_PIEZA:
			suma += mapa.humedo_um[i]
	return suma * mapa.area_texel_m2()


static func _acumulador() -> Dictionary:
	return {"n": 0, "suma": 0.0, "suma2": 0.0, "min": INF, "max": -INF, "cat": [0, 0, 0, 0, 0, 0]}


static func _sumar(total: Dictionary, acum: Dictionary) -> void:
	total["n"] = int(total["n"]) + int(acum["n"])
	total["suma"] = float(total["suma"]) + float(acum["suma"])
	total["suma2"] = float(total["suma2"]) + float(acum["suma2"])
	total["min"] = minf(float(total["min"]), float(acum["min"]))
	total["max"] = maxf(float(total["max"]), float(acum["max"]))
	for c in 6:
		total["cat"][c] = int(total["cat"][c]) + int(acum["cat"][c])


static func _resumen(acum: Dictionary, texels_pieza: int) -> Dictionary:
	var n := int(acum["n"])
	if n == 0:
		return {
			"texels": 0, "area_pct": 0.0, "medio_um": 0.0, "desviacion_um": 0.0,
			"minimo_um": 0.0, "maximo_um": 0.0, "en_tolerancia_pct": 0.0,
			"sin_cubrir_pct": 0.0, "bajo_pct": 0.0, "sobrecargado_pct": 0.0, "descuelgue_pct": 0.0,
		}
	var cat: Array = acum["cat"]
	var media := float(acum["suma"]) / n
	var varianza := maxf(float(acum["suma2"]) / n - media * media, 0.0)
	var pct := func(cuenta: int) -> float: return 100.0 * cuenta / float(n)
	return {
		"texels": n,
		"area_pct": 100.0 * n / float(maxi(texels_pieza, 1)),
		"medio_um": media,
		"desviacion_um": sqrt(varianza),
		"minimo_um": float(acum["min"]),
		"maximo_um": float(acum["max"]),
		"en_tolerancia_pct": pct.call(int(cat[EN_TOLERANCIA])),
		"sin_cubrir_pct": pct.call(int(cat[SIN_CUBRIR])),
		"bajo_pct": pct.call(int(cat[BAJO])),
		# Sobrecargado incluye el descuelgue (todo lo que pasa del máximo).
		"sobrecargado_pct": pct.call(int(cat[SOBRECARGADO]) + int(cat[DESCUELGUE])),
		"descuelgue_pct": pct.call(int(cat[DESCUELGUE])),
	}
