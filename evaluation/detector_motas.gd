class_name DetectorMotas
extends RefCounted
## Motas por ZONA AFECTADA (rutina de preparación, fase 3d-2): una mota mide ~1 mm (0,01 cm²), muy por debajo del área mínima de defecto de
## cualquier nivel (1–4 cm²), así que medir cada una por separado no contaría nunca. Se agrupan:
##
##   1. Se reparten en un mapa de DENSIDAD (motas por dm²) suavizada con un radio de agrupación (CriteriosEvaluacion.agrupacion_radio_m):
##      en cada texel, las motas y la superficie de una caja de ese radio a su alrededor (con imágenes integrales: coste lineal).
##   2. Es zona afectada donde hay al menos `agrupacion_numero_minimo` motas en ese radio y la densidad pasa de `agrupacion_densidad_minima_dm2`.
##   3. Cada zona conectada es UN defecto, con su área (cm²), su número de motas y su causa.
##   4. Solo cuenta si el área llega a `area_minima_defecto_cm2` del nivel; resta con `penalizacion_defectos["mota"]` ×
##      `factor_penalizacion_defectos` del nivel × gravedad (área y densidad) × peso de la zona. En los niveles sin descuento (Fácil) se
##      enseña igual y resta 0 (nunca en examen).
##
## Lee la capa "motas" de paint/ (CapasMapa): un conteo por bloque del mapa (al agrupar se SUMA, no se hace la media), así que la cuenta no
## depende de la resolución del mapa del motor (PC 2048, Pico 512). Cada defecto lleva origen = "rutina" y el paso causante.

## Motas por dm² con las que la gravedad por densidad llega a 1 si la rutina no lo dice.
const DENSIDAD_GRAVE_POR_DEFECTO_DM2 := 3.0


## Lista de defectos de tipo "mota" (vacía si no hay capa o no llega a ninguna zona).
static func detectar(mapa: MapaEspesor, zonas: ZonasMapa, sesion: DatosSesionEvaluacion, area_pieza_cm2: float) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var motas := CapasMapa.capa(mapa, "motas")
	var criterios := sesion.criterios
	if motas.is_empty() or criterios == null or criterios.agrupacion_radio_m <= 0.0:
		return lista
	var total := 0.0
	for c in motas:
		total += c
	if total < float(criterios.agrupacion_numero_minimo):
		return lista
	var ancho := mapa.ancho
	var alto := mapa.alto
	var n := mapa.num_texels()
	var area_con_pieza := 0.0
	var texels_con_pieza := 0
	for i in n:
		if mapa.area_m2[i] > 0.0:
			area_con_pieza += mapa.area_m2[i]
			texels_con_pieza += 1
	if texels_con_pieza == 0:
		return lista
	var lado_m := sqrt(area_con_pieza / texels_con_pieza)
	var radio := maxi(roundi(criterios.agrupacion_radio_m / lado_m), 1)
	var cuenta := _integral(motas, ancho, alto, false, mapa)
	var superficie := _integral(motas, ancho, alto, true, mapa)
	var afectado := PackedByteArray()
	afectado.resize(n)
	var densidad := PackedFloat32Array()
	densidad.resize(n)
	for y in alto:
		for x in ancho:
			var i := y * ancho + x
			if mapa.area_m2[i] <= 0.0:
				continue
			var x0 := maxi(x - radio, 0)
			var x1 := mini(x + radio + 1, ancho)
			var y0 := maxi(y - radio, 0)
			var y1 := mini(y + radio + 1, alto)
			var motas_cerca := _suma(cuenta, ancho, x0, y0, x1, y1)
			var area_cerca_m2 := _suma(superficie, ancho, x0, y0, x1, y1)
			if area_cerca_m2 <= 0.0:
				continue
			# 1 m² = 100 dm².
			var d := motas_cerca / (area_cerca_m2 * 100.0)
			densidad[i] = d
			if motas_cerca >= float(criterios.agrupacion_numero_minimo) and d >= criterios.agrupacion_densidad_minima_dm2:
				afectado[i] = 1
	var densidad_grave := sesion.rutina.motas_densidad_dm2 if sesion.rutina != null and sesion.rutina.motas_densidad_dm2 > 0.0 \
			else DENSIDAD_GRAVE_POR_DEFECTO_DM2
	for zona: Dictionary in _zonas_conectadas(afectado, motas, densidad, mapa):
		if float(zona["area_cm2"]) < criterios.area_minima_defecto_cm2:
			continue
		lista.append(_describir(zona, mapa, zonas, sesion, area_pieza_cm2, densidad_grave))
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["severidad"] > b["severidad"])
	return lista.slice(0, criterios.maximo_defectos_por_tipo)


## Imagen integral (de (ancho + 1) × (alto + 1)) de las motas por bloque o de la superficie (m²) de cada bloque.
static func _integral(motas: PackedFloat32Array, ancho: int, alto: int, de_superficie: bool, mapa: MapaEspesor) -> PackedFloat64Array:
	var integral := PackedFloat64Array()
	integral.resize((ancho + 1) * (alto + 1))
	for y in alto:
		var fila := 0.0
		for x in ancho:
			var i := y * ancho + x
			fila += float(mapa.area_m2[i]) if de_superficie else float(motas[i])
			integral[(y + 1) * (ancho + 1) + x + 1] = integral[y * (ancho + 1) + x + 1] + fila
	return integral


static func _suma(integral: PackedFloat64Array, ancho: int, x0: int, y0: int, x1: int, y1: int) -> float:
	var w := ancho + 1
	return integral[y1 * w + x1] - integral[y0 * w + x1] - integral[y1 * w + x0] + integral[y0 * w + x0]


## Grupos de bloques afectados vecinos (4-vecindad): área (cm²), motas, densidad media y máxima, centro, caja y zona de la pieza con más área.
@warning_ignore("integer_division")
static func _zonas_conectadas(afectado: PackedByteArray, motas: PackedFloat32Array, densidad: PackedFloat32Array,
		mapa: MapaEspesor) -> Array[Dictionary]:
	var ancho := mapa.ancho
	var alto := mapa.alto
	var visitado := PackedByteArray()
	visitado.resize(mapa.num_texels())
	var resultado: Array[Dictionary] = []
	var pila := PackedInt32Array()
	for inicio in mapa.num_texels():
		if afectado[inicio] == 0 or visitado[inicio] == 1:
			continue
		var area := 0.0
		var numero := 0.0
		var suma_densidad := 0.0
		var maxima := 0.0
		var sx := 0.0
		var sy := 0.0
		var bloques := 0
		var caja_min := Vector2i(ancho, alto)
		var caja_max := Vector2i(-1, -1)
		var indices := PackedInt32Array()
		pila.clear()
		pila.append(inicio)
		visitado[inicio] = 1
		while not pila.is_empty():
			var i := pila[pila.size() - 1]
			pila.remove_at(pila.size() - 1)
			var x := i % ancho
			var y := i / ancho
			indices.append(i)
			area += mapa.area_m2[i]
			numero += motas[i]
			suma_densidad += densidad[i]
			maxima = maxf(maxima, densidad[i])
			sx += x
			sy += y
			bloques += 1
			caja_min = Vector2i(mini(caja_min.x, x), mini(caja_min.y, y))
			caja_max = Vector2i(maxi(caja_max.x, x), maxi(caja_max.y, y))
			for vecino: int in [i - 1 if x > 0 else -1, i + 1 if x < ancho - 1 else -1, i - ancho if y > 0 else -1, i + ancho if y < alto - 1 else -1]:
				if vecino >= 0 and visitado[vecino] == 0 and afectado[vecino] == 1:
					visitado[vecino] = 1
					pila.append(vecino)
		resultado.append({
			"area_cm2": area * 10000.0, "numero": roundi(numero), "densidad_media": suma_densidad / bloques, "densidad_maxima": maxima,
			"centro": Vector2(sx / bloques, sy / bloques), "indices": indices,
		})
	return resultado


static func _describir(zona: Dictionary, mapa: MapaEspesor, zonas: ZonasMapa, sesion: DatosSesionEvaluacion, area_pieza_cm2: float,
		densidad_grave: float) -> Dictionary:
	var criterios := sesion.criterios
	var area_cm2: float = zona["area_cm2"]
	var area_pct := 100.0 * area_cm2 / area_pieza_cm2 if area_pieza_cm2 > 0.0 else 0.0
	# La zona de la pieza donde hay más área afectada.
	var por_zona := {}
	for i: int in zona["indices"]:
		var id_zona := zonas.zona_de(i)
		por_zona[id_zona] = float(por_zona.get(id_zona, 0.0)) + float(mapa.area_m2[i])
	var zona_id := 0
	var mayor := -1.0
	for id_zona: int in por_zona:
		if float(por_zona[id_zona]) > mayor:
			mayor = por_zona[id_zona]
			zona_id = id_zona
	var nombre_zona := zonas.nombre(zona_id)
	var por_area := clampf(area_pct / criterios.area_severidad_maxima_pct, 0.0, 1.0)
	var intensidad := clampf(float(zona["densidad_media"]) / densidad_grave, 0.0, 1.0)
	var severidad := clampf(0.5 * (por_area + intensidad), 0.0, 1.0)
	var r := sesion.rutina
	var causa := "granos o suciedad en la pintura"
	var paso := ""
	if r != null and r.pedida:
		causa = r.texto_causa_motas()
		paso = r.paso_de_las_motas()
	var numero: int = zona["numero"]
	var detalle := "zona afectada %s cm², %d %s" % [FormatoEs.num(area_cm2, 0), numero, "mota" if numero == 1 else "motas"]
	var descripcion := "Motas en %s (%s): %s" % [nombre_zona.to_lower(), detalle, causa]
	# Las de la pistola salen al principio (se van con la pintura que sale); las del polvo de la pieza, por todas partes.
	if not paso.is_empty() and paso != "antiestatico":
		descripcion += ". Salen en las primeras pasadas"
	var centro: Vector2 = zona["centro"]
	var defecto := {
		"tipo": "mota",
		"causa": causa,
		"descripcion": descripcion,
		"posicion_uv": Vector2((centro.x + 0.5) / mapa.ancho, (centro.y + 0.5) / mapa.alto),
		"severidad": severidad,
		"zona": nombre_zona,
		"zona_id": zona_id,
		"area_cm2": area_cm2,
		"area_pct": area_pct,
		"espesor_medio_um": 0.0,
		"espesor_extremo_um": 0.0,
		"momento_s": -1.0,
		"penalizacion": criterios.penalizacion("mota") * severidad * zonas.peso(zona_id),
		"longitud_m": 0.0,
		"numero": numero,
		"densidad_dm2": zona["densidad_media"],
	}
	if not paso.is_empty():
		defecto["origen"] = "rutina"
		defecto["paso"] = paso
		if r.sin_descuento:
			defecto["sin_descuento"] = true
			defecto["penalizacion"] = 0.0
			defecto["descripcion"] = descripcion + " (sin descuento en %s)" % (sesion.dificultad_nombre if not sesion.dificultad_nombre.is_empty() else "este nivel")
	return defecto
