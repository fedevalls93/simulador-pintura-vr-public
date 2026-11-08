class_name DetectorDefectos
extends RefCounted
## Busca manchas defectuosas en el mapa de espesor y les asigna una causa
## probable mirando qué hacía la pistola cuando pintaba encima de ellas.
##
## Una mancha es un grupo de texels vecinos de la misma categoría
## (MetricasEspesor) con un área mínima. Para su causa se usan las muestras de
## telemetría cuyo punto de impacto cae a menos de medio abanico de la mancha,
## ponderadas por tiempo y por la gaussiana del abanico. El punto de impacto se
## pasa a UV con la proyección del mapa (MapaEspesor.proyectar), que vale para
## cualquier forma de pieza.

const TIPOS := CriteriosEvaluacion.TIPOS_DEFECTO
const NOMBRES := {
	"descuelgue": "Descuelgue",
	"exceso_espesor": "Exceso de espesor",
	"falta_espesor": "Falta de espesor",
	"sin_cubrir": "Zona sin cubrir",
	"chorrera": "Chorrera",
}
## Longitud de chorrera (m) a la que su severidad llega a 1 (ajuste del algoritmo: con
## esto una chorrera de 3 cm ya es grave).
const LONGITUD_CHORRERA_GRAVE_M := 0.03
## Una pasada cuenta como "encima" de una mancha si aporta al menos esta fracción
## de lo que aporta la pasada que más le echa (ajuste del algoritmo).
const FRACCION_PASADA_ENCIMA := 0.1


## Lista de defectos. Cada uno tiene las claves de ResultadoEvaluacion.anadir_defecto
## (tipo, causa, posicion_uv, severidad) y además: descripcion, zona (nombre),
## zona_id, area_cm2, area_pct, espesor_medio_um, espesor_extremo_um, momento_s
## (−1 si no se sabe) y penalizacion (lo que resta de la puntuación de defectos).
static func detectar(mapa: MapaEspesor, zonas: ZonasMapa, seco: PackedFloat32Array, categorias: PackedByteArray,
		umbrales: Dictionary, sesion: DatosSesionEvaluacion, dts: PackedFloat32Array,
		tecnica: Dictionary) -> Array[Dictionary]:
	var criterios := sesion.criterios
	var area_pieza_cm2 := 0.0
	for i in mapa.num_texels():
		if categorias[i] != MetricasEspesor.FUERA:
			area_pieza_cm2 += mapa.area_m2[i] * 10000.0
	var uv_muestras := _proyectar_muestras(mapa, sesion.muestras)
	var busquedas := [
		["descuelgue", [MetricasEspesor.DESCUELGUE], -1],
		["exceso_espesor", [MetricasEspesor.SOBRECARGADO, MetricasEspesor.DESCUELGUE], MetricasEspesor.DESCUELGUE],
		["sin_cubrir", [MetricasEspesor.SIN_CUBRIR], -1],
		["falta_espesor", [MetricasEspesor.BAJO, MetricasEspesor.SIN_CUBRIR], MetricasEspesor.SIN_CUBRIR],
	]
	var defectos: Array[Dictionary] = []
	for busqueda: Array in busquedas:
		var tipo: String = busqueda[0]
		var componentes := _componentes(mapa, zonas, seco, categorias, busqueda[1], busqueda[2])
		var del_tipo: Array[Dictionary] = []
		for comp: Dictionary in componentes:
			if float(comp["area_cm2"]) < criterios.area_minima_defecto_cm2:
				continue
			# Si dentro hay una mancha grave que ya se cuenta (descuelgue o sin cubrir), no se repite.
			if float(comp["area_interior_cm2"]) >= criterios.area_minima_defecto_cm2:
				continue
			del_tipo.append(_describir(tipo, comp, mapa, zonas, umbrales, sesion, dts, tecnica,
					uv_muestras, area_pieza_cm2))
		del_tipo.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["severidad"] > b["severidad"])
		defectos.append_array(del_tipo.slice(0, criterios.maximo_defectos_por_tipo))
	defectos.append_array(detectar_chorreras(mapa, zonas, seco, umbrales, sesion, dts, tecnica, uv_muestras,
			area_pieza_cm2))
	return defectos


## Chorreras: la pintura que ha descolgado de verdad (capa "descuelgue_m" que manda
## paint/ con el mapa). Cada grupo de texels vecinos que ha caído al menos
## longitud_minima_chorrera_m es una chorrera; su largo es lo máximo que cae. Restan
## nota según cuántas son y lo largas (Calificador). Todas cuentan para la nota; en
## la lista salen las maximo_defectos_por_tipo más graves y un resumen.
static func detectar_chorreras(mapa: MapaEspesor, zonas: ZonasMapa, seco: PackedFloat32Array, umbrales: Dictionary,
		sesion: DatosSesionEvaluacion, dts: PackedFloat32Array, tecnica: Dictionary,
		uv_muestras: PackedVector2Array, area_pieza_cm2: float) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var caida := CapasMapa.chorreras_m(mapa)
	if caida.is_empty():
		return lista
	var criterios := sesion.criterios
	var minimo := maxf(criterios.longitud_minima_chorrera_m, 0.0001)
	var marca := PackedByteArray()
	marca.resize(mapa.num_texels())
	marca.fill(MetricasEspesor.FUERA)
	var alguna := false
	for i in mapa.num_texels():
		if mapa.area_m2[i] > 0.0 and caida[i] >= minimo:
			marca[i] = 1
			alguna = true
	if not alguna:
		return lista
	for comp: Dictionary in _componentes(mapa, zonas, seco, marca, [1], -1, caida):
		var defecto := _describir("chorrera", comp, mapa, zonas, umbrales, sesion, dts, tecnica, uv_muestras,
				area_pieza_cm2)
		lista.append(defecto)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["longitud_m"] > b["longitud_m"])
	return lista


## UV del punto de impacto de cada muestra que apunta a la pieza (UV_INVALIDA si
## no apunta o no se puede proyectar). Se calcula una sola vez para todas las manchas.
static func _proyectar_muestras(mapa: MapaEspesor, muestras: Array[TelemetriaPistola]) -> PackedVector2Array:
	var uvs := PackedVector2Array()
	uvs.resize(muestras.size())
	uvs.fill(MapaEspesor.UV_INVALIDA)
	if not mapa.tiene_proyeccion():
		return uvs
	for i in muestras.size():
		if muestras[i].apunta_a_pieza:
			uvs[i] = mapa.proyectar(muestras[i].punto_impacto_m)
	return uvs


## Grupos de texels vecinos (4-vecindad) cuya categoría está en "categorias_buscadas".
## "interior": categoría de la que se mide cuánta área hay dentro (−1 = ninguna).
@warning_ignore("integer_division")
static func _componentes(mapa: MapaEspesor, zonas: ZonasMapa, seco: PackedFloat32Array, categorias: PackedByteArray,
		categorias_buscadas: Array, interior: int, extra: PackedFloat32Array = PackedFloat32Array()) -> Array[Dictionary]:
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
		var area := 0.0
		var area_interior := 0.0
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
		var extra_max := 0.0
		pila.clear()
		pila.append(inicio)
		visitado[inicio] = 1
		while not pila.is_empty():
			var i := pila[pila.size() - 1]
			pila.remove_at(pila.size() - 1)
			var x := i % mapa.ancho
			var y := i / mapa.ancho
			var a := float(mapa.area_m2[i])
			n += 1
			area += a
			if categorias[i] == interior:
				area_interior += a
			suma_x += x
			suma_y += y
			suma_seco += seco[i] * a
			maximo = maxf(maximo, seco[i])
			minimo = minf(minimo, seco[i])
			if not extra.is_empty():
				extra_max = maxf(extra_max, extra[i])
			x_min = mini(x_min, x)
			x_max = maxi(x_max, x)
			y_min = mini(y_min, y)
			y_max = maxi(y_max, y)
			var zona := zonas.zona_de(i)
			por_zona[zona] = float(por_zona.get(zona, 0.0)) + a
			if x > 0:
				_visitar(i - 1, visitado, buscada, categorias, pila)
			if x < mapa.ancho - 1:
				_visitar(i + 1, visitado, buscada, categorias, pila)
			if y > 0:
				_visitar(i - mapa.ancho, visitado, buscada, categorias, pila)
			if y < mapa.alto - 1:
				_visitar(i + mapa.ancho, visitado, buscada, categorias, pila)
		var zona_mayor := 0
		var area_mayor := -1.0
		for zona: int in por_zona:
			if float(por_zona[zona]) > area_mayor:
				area_mayor = por_zona[zona]
				zona_mayor = zona
		componentes.append({
			"n": n,
			"area_cm2": area * 10000.0,
			"area_interior_cm2": area_interior * 10000.0,
			"centro": Vector2(suma_x / n, suma_y / n),
			"caja": Rect2i(x_min, y_min, x_max - x_min + 1, y_max - y_min + 1),
			"medio": suma_seco / area if area > 0.0 else 0.0,
			"maximo": maximo,
			"minimo": minimo,
			"zona": zona_mayor,
			"extra_max": extra_max,
		})
	return componentes


## Añade el vecino a la pila si es de la categoría buscada y no se ha visitado.
## (Los Packed*Array se pasan por referencia: la pila y "visitado" se modifican.)
static func _visitar(vecino: int, visitado: PackedByteArray, buscada: PackedByteArray,
		categorias: PackedByteArray, pila: PackedInt32Array) -> void:
	if visitado[vecino] == 0 and buscada[categorias[vecino]] == 1:
		visitado[vecino] = 1
		pila.append(vecino)


static func _describir(tipo: String, comp: Dictionary, mapa: MapaEspesor, zonas: ZonasMapa, umbrales: Dictionary,
		sesion: DatosSesionEvaluacion, dts: PackedFloat32Array, tecnica: Dictionary,
		uv_muestras: PackedVector2Array, area_pieza_cm2: float) -> Dictionary:
	var criterios := sesion.criterios
	var area_cm2: float = comp["area_cm2"]
	var area_pct := 100.0 * area_cm2 / area_pieza_cm2 if area_pieza_cm2 > 0.0 else 0.0
	var zona := int(comp["zona"])
	var nombre_zona := zonas.nombre(zona)
	var centro: Vector2 = comp["centro"]
	var influencia := _influencia(comp, mapa, sesion, dts, tecnica, uv_muestras)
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
	var por_area := clampf(area_pct / criterios.area_severidad_maxima_pct, 0.0, 1.0)
	var severidad := clampf(0.5 * (por_area + intensidad), 0.0, 1.0)
	var longitud := float(comp.get("extra_max", 0.0))
	if tipo == "chorrera":
		severidad = clampf(longitud / LONGITUD_CHORRERA_GRAVE_M, 0.0, 1.0)
	var causa := _causa(tipo, influencia, criterios, zonas.es_critica(zona), tecnica)
	if tipo == "chorrera" or tipo == "descuelgue":
		var equipo := _causa_equipo(sesion, CapasMapa.dato(mapa, "presion_aire_bar", -1.0))
		if not equipo.is_empty():
			causa += "; " + equipo
	var detalle := "%s cm²" % FormatoEs.num(area_cm2, 1)
	if tipo == "chorrera":
		detalle = "cae %s cm" % FormatoEs.num(longitud * 100.0, 1)
	elif tipo == "descuelgue" or tipo == "exceso_espesor":
		detalle += ", hasta %s" % FormatoEs.um(extremo)
	elif tipo == "falta_espesor":
		detalle += ", media %s" % FormatoEs.um(float(comp["medio"]))
	return {
		"tipo": tipo,
		"causa": causa,
		"descripcion": "%s en %s (%s): %s" % [NOMBRES[tipo], nombre_zona.to_lower(), detalle, causa],
		"posicion_uv": Vector2((centro.x + 0.5) / mapa.ancho, (centro.y + 0.5) / mapa.alto),
		"severidad": severidad,
		"zona": nombre_zona,
		"zona_id": zonas.id(zona),
		"area_cm2": area_cm2,
		"area_pct": area_pct,
		"espesor_medio_um": float(comp["medio"]),
		"espesor_extremo_um": extremo,
		"momento_s": influencia["momento_s"],
		# Las chorreras restan puntos de nota aparte (Calificador): aquí no penalizan.
		"penalizacion": 0.0 if tipo == CriteriosEvaluacion.TIPO_CHORRERA else criterios.penalizacion(tipo) * severidad * zonas.peso(zona),
		"longitud_m": longitud,
	}


## Lo que el equipo pudo poner de su parte en un descuelgue: boquilla que no es la del
## producto (sale más pintura de la que el producto aguanta) o presión por debajo de su
## rango (gotas gordas). Vacío si el equipo estaba bien o no se sabe.
static func _causa_equipo(sesion: DatosSesionEvaluacion, presion_bar: Variant) -> String:
	var partes := PackedStringArray()
	var producto := sesion.producto
	if producto != null and sesion.boquilla_mm > 0.0 and not producto.boquilla_adecuada(sesion.boquilla_mm):
		partes.append("boquilla de %s mm, no adecuada para %s (%s)" % [FormatoEs.num(sesion.boquilla_mm, 1),
				producto.nombre.to_lower(), producto.texto_boquillas()])
	if producto != null and presion_bar is float and float(presion_bar) > 0.0 and producto.presion_minima_bar > 0.0 \
			and float(presion_bar) < producto.presion_minima_bar:
		partes.append("presión baja (%s bar; el producto pide %s–%s)" % [FormatoEs.num(float(presion_bar), 1),
				FormatoEs.num(producto.presion_minima_bar, 1), FormatoEs.num(producto.presion_maxima_bar, 1)])
	return "; ".join(partes)


## Qué hizo la pistola encima de la mancha.
static func _influencia(comp: Dictionary, mapa: MapaEspesor, sesion: DatosSesionEvaluacion,
		dts: PackedFloat32Array, tecnica: Dictionary, uv_muestras: PackedVector2Array) -> Dictionary:
	var criterios := sesion.criterios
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
		"pasadas_encima": 0, "arranques_encima": 0, "paradas_encima": 0, "telemetria": mapa.tiene_proyeccion(),
	}
	if not mapa.tiene_proyeccion():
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
		var uv := uv_muestras[i]
		if uv == MapaEspesor.UV_INVALIDA:
			continue
		var du := maxf(maxf(u_min - uv.x, uv.x - u_max), 0.0) * mapa.tamano_m.x
		var dv := maxf(maxf(v_min - uv.y, uv.y - v_max), 0.0) * mapa.tamano_m.y
		var radio := sqrt(du * du + dv * dv)
		var semieje := _semieje_abanico_m(m, pistola)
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
		if m.rapidez_m_s() < criterios.velocidad_parada_m_s:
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


## Semieje mayor del abanico (m) a la distancia de la muestra: el abanico real de
## la telemetría (con el regulador aplicado) o, si no lo trae, el de la ficha.
static func _semieje_abanico_m(m: TelemetriaPistola, pistola: FichaPistola) -> float:
	if m.anchura_abanico_m > 0.0 and pistola.distancia_referencia_m > 0.0:
		return m.anchura_abanico_m * m.distancia_superficie_m / pistola.distancia_referencia_m / 2.0
	return pistola.anchura_abanico_a(m.distancia_superficie_m) / 2.0


## Texto con la causa probable, para el alumno.
static func _causa(tipo: String, inf: Dictionary, criterios: CriteriosEvaluacion,
		zona_critica: bool, tecnica: Dictionary) -> String:
	if not bool(inf["telemetria"]):
		return "sin datos de la pistola para saber la causa"
	var d: float = inf["distancia_m"]
	var v: float = inf["velocidad_m_s"]
	var a: float = inf["angulo_grados"]
	var hay_pintura := float(inf["tiempo_s"]) > 0.0
	var causas := PackedStringArray()
	if tipo == "descuelgue" or tipo == "exceso_espesor" or tipo == "chorrera":
		if float(inf["parada_s"]) >= criterios.tiempo_parada_causa_s:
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
		if int(inf["pasadas_encima"]) >= criterios.pasadas_excesivas:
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
