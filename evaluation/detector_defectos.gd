class_name DetectorDefectos
extends RefCounted
## Busca manchas defectuosas en el mapa de espesor y les asigna una causa
## probable mirando qué hacía la pistola cuando pintaba encima de ellas.
##
## Una mancha es un grupo de texels vecinos de la misma categoría
## (MetricasEspesor) con un área mínima. Para su causa se usan las muestras de
## telemetría cuyo punto de impacto cae a menos de medio abanico de la mancha,
## ponderadas por tiempo y por la gaussiana del abanico.

const TIPOS := ["descuelgue", "exceso_espesor", "falta_espesor", "sin_cubrir"]
const NOMBRES := {
	"descuelgue": "Descuelgue",
	"exceso_espesor": "Exceso de espesor",
	"falta_espesor": "Falta de espesor",
	"sin_cubrir": "Zona sin cubrir",
}
## Una pasada cuenta como "encima" de una mancha si aporta al menos esta fracción
## de lo que aporta la pasada que más le echa (ajuste del algoritmo).
const FRACCION_PASADA_ENCIMA := 0.1


## Lista de defectos. Cada uno tiene las claves de ResultadoEvaluacion.anadir_defecto
## (tipo, causa, posicion_uv, severidad) y además: descripcion, zona, area_cm2,
## area_pct, espesor_medio_um, espesor_extremo_um, momento_s (−1 si no se sabe) y
## penalizacion (lo que resta de la puntuación de defectos).
static func detectar(mapa: MapaEspesorEvaluacion, seco: PackedFloat32Array, categorias: PackedByteArray,
		umbrales: Dictionary, sesion: DatosSesionEvaluacion, dts: PackedFloat32Array, tecnica: Dictionary,
		config: ConfiguracionEvaluacion) -> Array[Dictionary]:
	var texels_pieza := 0
	for c: int in categorias:
		if c != MetricasEspesor.FUERA:
			texels_pieza += 1
	var area_texel_cm2 := mapa.area_texel_m2() * 10000.0
	var minimo_texels := maxi(1, ceili(config.area_minima_defecto_cm2 / area_texel_cm2)) if area_texel_cm2 > 0.0 else 1
	var busquedas := [
		["descuelgue", [MetricasEspesor.DESCUELGUE], -1],
		["exceso_espesor", [MetricasEspesor.SOBRECARGADO, MetricasEspesor.DESCUELGUE], MetricasEspesor.DESCUELGUE],
		["sin_cubrir", [MetricasEspesor.SIN_CUBRIR], -1],
		["falta_espesor", [MetricasEspesor.BAJO, MetricasEspesor.SIN_CUBRIR], MetricasEspesor.SIN_CUBRIR],
	]
	var defectos: Array[Dictionary] = []
	for busqueda: Array in busquedas:
		var tipo: String = busqueda[0]
		var componentes := _componentes(mapa, seco, categorias, busqueda[1], busqueda[2])
		var del_tipo: Array[Dictionary] = []
		for comp: Dictionary in componentes:
			if int(comp["n"]) < minimo_texels:
				continue
			# Si dentro hay una mancha grave que ya se cuenta (descuelgue o sin cubrir), no se repite.
			if int(comp["n_interior"]) >= minimo_texels:
				continue
			del_tipo.append(_describir(tipo, comp, mapa, umbrales, sesion, dts, tecnica, config,
					area_texel_cm2, texels_pieza))
		del_tipo.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["severidad"] > b["severidad"])
		defectos.append_array(del_tipo.slice(0, config.maximo_defectos_por_tipo))
	return defectos


## Grupos de texels vecinos (4-vecindad) cuya categoría está en "categorias_buscadas".
## "interior": categoría de la que se cuenta cuántos texels hay dentro (−1 = ninguna).
@warning_ignore("integer_division")
static func _componentes(mapa: MapaEspesorEvaluacion, seco: PackedFloat32Array, categorias: PackedByteArray,
		categorias_buscadas: Array, interior: int) -> Array[Dictionary]:
	var buscada := PackedByteArray()
	buscada.resize(256)
	buscada.fill(0)
	for c: int in categorias_buscadas:
		buscada[c] = 1
	var visitado := PackedByteArray()
	visitado.resize(mapa.num_texels())
	visitado.fill(0)
	var componentes: Array[Dictionary] = []
	var pila := PackedInt32Array()
	for inicio in mapa.num_texels():
		if visitado[inicio] == 1 or buscada[categorias[inicio]] == 0:
			continue
		var n := 0
		var n_interior := 0
		var suma_x := 0.0
		var suma_y := 0.0
		var suma_seco := 0.0
		var maximo := -INF
		var minimo := INF
		var x_min := mapa.ancho
		var x_max := -1
		var y_min := mapa.alto
		var y_max := -1
		var por_zona := {}
		pila.clear()
		pila.append(inicio)
		visitado[inicio] = 1
		while not pila.is_empty():
			var i := pila[pila.size() - 1]
			pila.remove_at(pila.size() - 1)
			var x := i % mapa.ancho
			var y := i / mapa.ancho
			n += 1
			if categorias[i] == interior:
				n_interior += 1
			suma_x += x
			suma_y += y
			suma_seco += seco[i]
			maximo = maxf(maximo, seco[i])
			minimo = minf(minimo, seco[i])
			x_min = mini(x_min, x)
			x_max = maxi(x_max, x)
			y_min = mini(y_min, y)
			y_max = maxi(y_max, y)
			var zona := mapa.zona_de(i)
			por_zona[zona] = int(por_zona.get(zona, 0)) + 1
			if x > 0:
				_visitar(i - 1, visitado, buscada, categorias, pila)
			if x < mapa.ancho - 1:
				_visitar(i + 1, visitado, buscada, categorias, pila)
			if y > 0:
				_visitar(i - mapa.ancho, visitado, buscada, categorias, pila)
			if y < mapa.alto - 1:
				_visitar(i + mapa.ancho, visitado, buscada, categorias, pila)
		var zona_mayor := 0
		var cuenta_mayor := -1
		for zona: int in por_zona:
			if int(por_zona[zona]) > cuenta_mayor:
				cuenta_mayor = por_zona[zona]
				zona_mayor = zona
		componentes.append({
			"n": n,
			"n_interior": n_interior,
			"centro": Vector2(suma_x / n, suma_y / n),
			"caja": Rect2i(x_min, y_min, x_max - x_min + 1, y_max - y_min + 1),
			"medio": suma_seco / n,
			"maximo": maximo,
			"minimo": minimo,
			"zona": zona_mayor,
		})
	return componentes


## Añade el vecino a la pila si es de la categoría buscada y no se ha visitado.
## (Los Packed*Array se pasan por referencia: la pila y "visitado" se modifican.)
static func _visitar(vecino: int, visitado: PackedByteArray, buscada: PackedByteArray,
		categorias: PackedByteArray, pila: PackedInt32Array) -> void:
	if visitado[vecino] == 0 and buscada[categorias[vecino]] == 1:
		visitado[vecino] = 1
		pila.append(vecino)


static func _describir(tipo: String, comp: Dictionary, mapa: MapaEspesorEvaluacion, umbrales: Dictionary,
		sesion: DatosSesionEvaluacion, dts: PackedFloat32Array, tecnica: Dictionary,
		config: ConfiguracionEvaluacion, area_texel_cm2: float, texels_pieza: int) -> Dictionary:
	var n: int = comp["n"]
	var area_pct := 100.0 * n / float(maxi(texels_pieza, 1))
	var nombre_zona := mapa.nombre_zona(int(comp["zona"]))
	var centro: Vector2 = comp["centro"]
	var influencia := _influencia(comp, mapa, sesion, dts, tecnica, config)
	var intensidad := 1.0
	var extremo: float = comp["maximo"]
	match tipo:
		"descuelgue":
			intensidad = clampf(extremo / float(umbrales["descuelgue"]) - 1.0, 0.0, 1.0)
		"exceso_espesor":
			var rango := float(umbrales["descuelgue"]) - float(umbrales["maximo"])
			intensidad = clampf((extremo - float(umbrales["maximo"])) / rango, 0.0, 1.0) if rango > 0.0 else 1.0
		"falta_espesor":
			extremo = comp["minimo"]
			var rango := float(umbrales["minimo"]) - float(umbrales["sin_cubrir"])
			intensidad = clampf((float(umbrales["minimo"]) - float(comp["medio"])) / rango, 0.0, 1.0) if rango > 0.0 else 1.0
		"sin_cubrir":
			extremo = comp["minimo"]
	var por_area := clampf(area_pct / config.area_severidad_maxima_pct, 0.0, 1.0)
	var severidad := clampf(0.5 * (por_area + intensidad), 0.0, 1.0)
	var causa := _causa(tipo, influencia, sesion.criterios, config, config.es_zona_critica(nombre_zona), tecnica)
	var area_cm2 := n * area_texel_cm2
	var detalle := "%s cm²" % FormatoEs.num(area_cm2, 1)
	if tipo == "descuelgue" or tipo == "exceso_espesor":
		detalle += ", hasta %s" % FormatoEs.um(extremo)
	elif tipo == "falta_espesor":
		detalle += ", media %s" % FormatoEs.um(float(comp["medio"]))
	return {
		"tipo": tipo,
		"causa": causa,
		"descripcion": "%s en zona %s (%s): %s" % [NOMBRES[tipo], nombre_zona, detalle, causa],
		"posicion_uv": Vector2((centro.x + 0.5) / mapa.ancho, (centro.y + 0.5) / mapa.alto),
		"severidad": severidad,
		"zona": nombre_zona,
		"area_cm2": area_cm2,
		"area_pct": area_pct,
		"espesor_medio_um": float(comp["medio"]),
		"espesor_extremo_um": extremo,
		"momento_s": influencia["momento_s"],
		"penalizacion": config.penalizacion(tipo) * severidad * config.peso_zona(nombre_zona),
	}


## Qué hizo la pistola encima de la mancha.
static func _influencia(comp: Dictionary, mapa: MapaEspesorEvaluacion, sesion: DatosSesionEvaluacion,
		dts: PackedFloat32Array, tecnica: Dictionary, config: ConfiguracionEvaluacion) -> Dictionary:
	var caja: Rect2i = comp["caja"]
	var u_min := caja.position.x / float(mapa.ancho)
	var u_max := caja.end.x / float(mapa.ancho)
	var v_min := caja.position.y / float(mapa.alto)
	var v_max := caja.end.y / float(mapa.alto)
	var pistola := sesion.pistola
	var muestras := sesion.muestras
	var pasada_de_muestra: PackedInt32Array = tecnica["pasada_de_muestra"]
	var r := {
		"tiempo_s": 0.0, "peso": 0.0, "distancia_m": 0.0, "velocidad_m_s": 0.0, "angulo_grados": 0.0,
		"momento_s": -1.0, "sin_gatillo_s": 0.0, "parada_s": 0.0, "parada_distancia_m": 0.0,
		"pasadas_encima": 0, "arranques_encima": 0, "paradas_encima": 0, "telemetria": mapa.mundo_a_uv.is_valid(),
	}
	if not mapa.mundo_a_uv.is_valid():
		return r
	var cerca := PackedByteArray()
	cerca.resize(muestras.size())
	cerca.fill(0)
	# Por pasada: [peso, peso × distancia, peso × velocidad, peso × ángulo].
	var por_pasada := {}
	var peso_maximo := 0.0
	var racha := 0.0
	var suma_d_racha := 0.0
	var anterior_parado := -2
	for i in muestras.size():
		var m := muestras[i]
		if not m.apunta_a_pieza:
			continue
		var uv := mapa.proyectar(m.punto_impacto_m)
		if uv == MapaEspesorEvaluacion.UV_INVALIDA:
			continue
		var du := maxf(maxf(u_min - uv.x, uv.x - u_max), 0.0) * mapa.tamano_m.x
		var dv := maxf(maxf(v_min - uv.y, uv.y - v_max), 0.0) * mapa.tamano_m.y
		var radio := sqrt(du * du + dv * dv)
		var semieje := pistola.anchura_abanico_a(m.distancia_superficie_m) / 2.0
		if radio > semieje:
			continue
		cerca[i] = 1
		var dt := dts[i]
		if not m.gatillo_pulsado:
			r["sin_gatillo_s"] = float(r["sin_gatillo_s"]) + dt
			continue
		var sigma := maxf(pistola.sigma_relativa_abanico * semieje, 0.0001)
		var peso := dt * exp(-radio * radio / (2.0 * sigma * sigma))
		r["tiempo_s"] = float(r["tiempo_s"]) + dt
		r["peso"] = float(r["peso"]) + peso
		r["distancia_m"] = float(r["distancia_m"]) + peso * m.distancia_superficie_m
		r["velocidad_m_s"] = float(r["velocidad_m_s"]) + peso * m.rapidez_m_s()
		r["angulo_grados"] = float(r["angulo_grados"]) + peso * absf(m.angulo_normal_grados)
		if peso > peso_maximo:
			peso_maximo = peso
			r["momento_s"] = m.tiempo_s
		var k := pasada_de_muestra[i]
		if k >= 0:
			if not por_pasada.has(k):
				por_pasada[k] = PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
			var acum: PackedFloat64Array = por_pasada[k]
			acum[0] += peso
			acum[1] += peso * m.distancia_superficie_m
			acum[2] += peso * m.rapidez_m_s()
			acum[3] += peso * absf(m.angulo_normal_grados)
		# Parada: muestras seguidas casi quietas encima de la mancha.
		if m.rapidez_m_s() < config.velocidad_parada_m_s:
			if anterior_parado != i - 1:
				racha = 0.0
				suma_d_racha = 0.0
			racha += dt
			suma_d_racha += dt * m.distancia_superficie_m
			anterior_parado = i
			if racha > float(r["parada_s"]):
				r["parada_s"] = racha
				r["parada_distancia_m"] = suma_d_racha / racha if racha > 0.0 else m.distancia_superficie_m
	var peso_total: float = r["peso"]
	if peso_total > 0.0:
		for clave: String in ["distancia_m", "velocidad_m_s", "angulo_grados"]:
			r[clave] = float(r[clave]) / peso_total
	# La pasada que más pintura echó encima: sus valores son los que se citan
	# ("pasada a 11 cm y 0,15 m/s"), sin mezclarlos con los de las vecinas.
	var mayor := 0.0
	var dominante := -1
	for k: int in por_pasada:
		var peso_k: float = por_pasada[k][0]
		if peso_k > mayor:
			mayor = peso_k
			dominante = k
	var encima := 0
	for k: int in por_pasada:
		if float(por_pasada[k][0]) >= FRACCION_PASADA_ENCIMA * mayor:
			encima += 1
	r["pasadas_encima"] = encima
	if dominante >= 0:
		var acum: PackedFloat64Array = por_pasada[dominante]
		r["distancia_m"] = acum[1] / acum[0]
		r["velocidad_m_s"] = acum[2] / acum[0]
		r["angulo_grados"] = acum[3] / acum[0]
	for evento: Dictionary in tecnica["eventos_gatillo"]:
		if bool(evento["sobre_pieza"]) and cerca[int(evento["indice"])] == 1:
			if evento["tipo"] == "arranque":
				r["arranques_encima"] = int(r["arranques_encima"]) + 1
			else:
				r["paradas_encima"] = int(r["paradas_encima"]) + 1
	return r


## Texto con la causa probable, para el alumno.
static func _causa(tipo: String, inf: Dictionary, criterios: CriteriosEvaluacion, config: ConfiguracionEvaluacion,
		zona_critica: bool, tecnica: Dictionary) -> String:
	if not bool(inf["telemetria"]):
		return "sin datos de la pistola para saber la causa"
	var d: float = inf["distancia_m"]
	var v: float = inf["velocidad_m_s"]
	var a: float = inf["angulo_grados"]
	var hay_pintura := float(inf["tiempo_s"]) > 0.0
	var causas := PackedStringArray()
	if tipo == "descuelgue" or tipo == "exceso_espesor":
		if float(inf["parada_s"]) >= config.tiempo_parada_causa_s:
			causas.append("te paraste %s a %s" % [FormatoEs.segundos(float(inf["parada_s"])), FormatoEs.cm(float(inf["parada_distancia_m"]))])
		var problemas := PackedStringArray()
		if d < criterios.distancia_optima_min_m:
			problemas.append("demasiado cerca")
		if v < criterios.velocidad_optima_min_m_s:
			problemas.append("demasiado lenta")
		if hay_pintura and (not problemas.is_empty() or causas.is_empty()):
			var texto := "pasada a %s y %s" % [FormatoEs.cm(d), FormatoEs.m_s(v)]
			if not problemas.is_empty():
				texto += " (%s)" % " y ".join(problemas)
			causas.append(texto)
		if int(inf["pasadas_encima"]) >= config.pasadas_excesivas:
			causas.append("%d pasadas sobre la misma zona (demasiado solape)" % int(inf["pasadas_encima"]))
		var gatillo := int(inf["arranques_encima"]) + int(inf["paradas_encima"])
		if gatillo > 0:
			causas.append("apretaste o soltaste el gatillo encima de la pieza (%d %s)" % [gatillo, "vez" if gatillo == 1 else "veces"])
		if causas.is_empty():
			causas.append("se acumuló demasiada pintura")
		return "; ".join(causas)

	# Falta de espesor o sin cubrir.
	var solape_medio: float = tecnica["resumen"]["solape_medio_pct"]
	var pares: float = tecnica["resumen"]["pares_solape"]
	var solape_bajo := pares > 0.0 and solape_medio < criterios.solape_objetivo_pct - criterios.solape_tolerancia_pct
	if not hay_pintura:
		if float(inf["sin_gatillo_s"]) > 0.0:
			return "pasaste por encima con el gatillo suelto"
		if zona_critica:
			return "no llegaste a esta zona: alarga las pasadas hasta salir de la pieza"
		if solape_bajo:
			return "hueco entre pasadas (solape medio %s)" % FormatoEs.pct(solape_medio)
		return "ninguna pasada llegó a esta zona"
	if a > criterios.angulo_maximo_grados:
		causas.append("pistola inclinada %s" % FormatoEs.grados(a))
	if d > criterios.distancia_optima_max_m:
		causas.append("demasiado lejos (%s)" % FormatoEs.cm(d))
	if v > criterios.velocidad_optima_max_m_s:
		causas.append("pasada demasiado rápida (%s)" % FormatoEs.m_s(v))
	if causas.is_empty() or tipo == "sin_cubrir":
		if zona_critica:
			causas.append("solo te llegó el borde del abanico: alarga las pasadas hasta salir de la pieza")
		elif solape_bajo:
			causas.append("hueco entre pasadas (solape medio %s)" % FormatoEs.pct(solape_medio))
		elif int(inf["pasadas_encima"]) <= 1:
			causas.append("solo te llegó el borde de una pasada: falta solape")
	if causas.is_empty():
		causas.append("pasada a %s y %s" % [FormatoEs.cm(d), FormatoEs.m_s(v)])
	return "; ".join(causas)
