class_name MetricasTecnica
extends RefCounted
## Métricas de técnica a partir de la telemetría de la pistola: distancia,
## velocidad, ángulo, pasadas y su solape, y arranques/paradas del gatillo.
##
## Las medias son ponderadas por tiempo (cada muestra pesa lo que dura) y solo
## cuentan los instantes en que sale pintura y la pistola apunta a la pieza.
##
## Ángulo en los cantos: un canto se pinta en la bisectriz, a ~45° de la cara y del
## canto. En las muestras que apuntan a un canto (en_canto, de CantosMapa) el ángulo que
## cuenta es lo que pasa de criterios.angulo_extra_canto_grados (ver angulo_evaluado).
##
## Solape entre dos pasadas paralelas consecutivas:
##   solape = 1 − separación / anchura de la franja
## (50 % = cada pasada cubre la mitad de la anterior). Solo entre pasadas de la
## misma mano (ver _calcular_solapes: cómo se separan las manos). La anchura de la franja sale
## del abanico real de la telemetría (eje_abanico, anchura_abanico_m y
## alto_abanico_m): es lo que mide el abanico en la superficie, en la dirección
## perpendicular al avance. Con el abanico girado (eje largo a lo largo de la
## pasada) la franja es estrecha y el solape baja.
## Una pasada cruzada en medio (repaso vertical de un borde) no corta la serie: la
## siguiente se compara con la última paralela. La nota del solape tiene un margen por
## debajo y otro por encima del objetivo (los del nivel de dificultad).

## Cuántas pasadas atrás se busca la última paralela para medir el solape.
const PASADAS_ATRAS_SOLAPE := 3


## Duración (s) que representa cada muestra: hasta la siguiente, con un tope
## para que un hueco en la telemetría no cuente como tiempo pintando.
static func duraciones(muestras: Array[TelemetriaPistola], criterios: CriteriosEvaluacion) -> PackedFloat32Array:
	var dts := PackedFloat32Array()
	var n := muestras.size()
	dts.resize(n)
	for i in n:
		var dt := 0.0
		if i < n - 1:
			dt = muestras[i + 1].tiempo_s - muestras[i].tiempo_s
		elif n > 1:
			dt = muestras[i].tiempo_s - muestras[i - 1].tiempo_s
		dts[i] = clampf(dt, 0.0, criterios.intervalo_maximo_muestra_s)
	return dts


## Devuelve:
##   "resumen": Dictionary con todas las métricas (ver ResultadoEvaluacionCompleto.tecnica)
##   "pasadas": Array[Dictionary] (ver ResultadoEvaluacionCompleto.pasadas; además
##              "indices": PackedInt32Array de sus muestras)
##   "pasada_de_muestra": PackedInt32Array (índice de pasada de cada muestra o −1)
##   "eventos_gatillo": Array[Dictionary] {tipo: "arranque"/"parada", indice, tiempo_s, sobre_pieza}
##   "en_canto": el en_canto recibido (para juzgar el ángulo igual en los defectos)
## en_canto: 1 en las muestras que apuntan a un canto (CantosMapa.muestras_en_canto);
## vacío = ninguna.
static func calcular(muestras: Array[TelemetriaPistola], dts: PackedFloat32Array,
		criterios: CriteriosEvaluacion, pistola: FichaPistola, en_canto: PackedByteArray = PackedByteArray()) -> Dictionary:
	var resumen := {}
	var dist := _Estadistica.new()
	var vel := _Estadistica.new()
	var ang := _Estadistica.new()
	var t_dist_optimo := 0.0
	var t_dist_aceptable := 0.0
	var t_vel_optimo := 0.0
	var t_ang_correcto := 0.0
	var t_pulverizando := 0.0
	var volumen_emitido := 0.0
	for i in muestras.size():
		var m := muestras[i]
		var dt := dts[i]
		if not m.gatillo_pulsado:
			continue
		t_pulverizando += dt
		volumen_emitido += m.caudal_ml_min / 60.0 * dt
		if not m.apunta_a_pieza:
			continue
		var d := m.distancia_superficie_m
		var v := m.rapidez_m_s()
		var a := angulo_evaluado(m, i, en_canto, criterios)
		dist.anadir(d, dt)
		vel.anadir(v, dt)
		ang.anadir(a, dt)
		if d >= criterios.distancia_optima_min_m and d <= criterios.distancia_optima_max_m:
			t_dist_optimo += dt
		if d >= criterios.distancia_aceptable_min_m and d <= criterios.distancia_aceptable_max_m:
			t_dist_aceptable += dt
		if v >= criterios.velocidad_optima_min_m_s and v <= criterios.velocidad_optima_max_m_s:
			t_vel_optimo += dt
		if a <= criterios.angulo_maximo_grados:
			t_ang_correcto += dt
	var t_sobre_pieza := dist.peso
	var pct := func(t: float) -> float: return 100.0 * t / t_sobre_pieza if t_sobre_pieza > 0.0 else 0.0
	resumen["tiempo_pulverizando_s"] = t_pulverizando
	resumen["tiempo_sobre_pieza_s"] = t_sobre_pieza
	resumen["volumen_emitido_ml"] = volumen_emitido
	resumen["distancia_media_m"] = dist.media()
	resumen["distancia_desviacion_m"] = dist.desviacion()
	resumen["distancia_pct_optimo"] = pct.call(t_dist_optimo)
	resumen["distancia_pct_aceptable"] = pct.call(t_dist_aceptable)
	resumen["velocidad_media_m_s"] = vel.media()
	resumen["velocidad_desviacion_m_s"] = vel.desviacion()
	resumen["velocidad_pct_optimo"] = pct.call(t_vel_optimo)
	resumen["angulo_medio_grados"] = ang.media()
	resumen["angulo_desviacion_grados"] = ang.desviacion()
	resumen["angulo_pct_correcto"] = pct.call(t_ang_correcto)

	var eventos := _eventos_gatillo(muestras)
	var arranques := 0
	var paradas := 0
	var arranques_sobre := 0
	var paradas_sobre := 0
	for evento: Dictionary in eventos:
		var sobre: bool = evento["sobre_pieza"]
		if evento["tipo"] == "arranque":
			arranques += 1
			arranques_sobre += 1 if sobre else 0
		else:
			paradas += 1
			paradas_sobre += 1 if sobre else 0
	resumen["arranques_total"] = arranques
	resumen["paradas_total"] = paradas
	resumen["arranques_sobre_pieza"] = arranques_sobre
	resumen["paradas_sobre_pieza"] = paradas_sobre

	var pasada_de_muestra := PackedInt32Array()
	pasada_de_muestra.resize(muestras.size())
	pasada_de_muestra.fill(-1)
	var pasadas := _detectar_pasadas(muestras, dts, criterios, pistola, en_canto)
	for k in pasadas.size():
		for i: int in pasadas[k]["indices"]:
			pasada_de_muestra[i] = k
	var solapes := _calcular_solapes(pasadas, criterios)
	resumen["num_pasadas"] = pasadas.size()
	resumen["num_manos"] = int(pasadas[pasadas.size() - 1]["mano"]) if not pasadas.is_empty() else 0
	resumen["pares_solape"] = int(solapes.peso)
	resumen["solape_medio_pct"] = solapes.media()
	resumen["solape_desviacion_pct"] = solapes.desviacion()
	var correctos := 0
	for pasada: Dictionary in pasadas:
		if pasada.has("solape_anterior_pct"):
			var s: float = pasada["solape_anterior_pct"]
			if Calificador.solape_correcto(s, criterios):
				correctos += 1
	resumen["solape_pct_correcto"] = 100.0 * correctos / solapes.peso if solapes.peso > 0.0 else 0.0
	return {
		"resumen": resumen,
		"pasadas": pasadas,
		"pasada_de_muestra": pasada_de_muestra,
		"eventos_gatillo": eventos,
		"en_canto": en_canto,
	}


## Ángulo (grados) con el que se juzga la muestra i: el ángulo con la normal en una
## cara; en un canto (en_canto[i] = 1), lo que pasa de angulo_extra_canto_grados
## (pintar el canto en la bisectriz, a ~45°, cuenta como perpendicular).
static func angulo_evaluado(m: TelemetriaPistola, i: int, en_canto: PackedByteArray, criterios: CriteriosEvaluacion) -> float:
	var a := absf(m.angulo_normal_grados)
	if i < en_canto.size() and en_canto[i] == 1:
		return maxf(a - criterios.angulo_extra_canto_grados, 0.0)
	return a


## Arranques (suelto → pulsado) y paradas (pulsado → suelto) del gatillo.
## Si la sesión termina con el gatillo pulsado, cuenta como parada en la última muestra.
static func _eventos_gatillo(muestras: Array[TelemetriaPistola]) -> Array[Dictionary]:
	var eventos: Array[Dictionary] = []
	var anterior := false
	for i in muestras.size():
		var m := muestras[i]
		if m.gatillo_pulsado and not anterior:
			eventos.append({"tipo": "arranque", "indice": i, "tiempo_s": m.tiempo_s, "sobre_pieza": m.apunta_a_pieza})
		elif anterior and not m.gatillo_pulsado:
			eventos.append({"tipo": "parada", "indice": i, "tiempo_s": m.tiempo_s, "sobre_pieza": m.apunta_a_pieza})
		anterior = m.gatillo_pulsado
	if anterior and not muestras.is_empty():
		var ultima := muestras[muestras.size() - 1]
		eventos.append({"tipo": "parada", "indice": muestras.size() - 1, "tiempo_s": ultima.tiempo_s, "sobre_pieza": ultima.apunta_a_pieza})
	return eventos


## Trocea la telemetría en pasadas: tramos con el gatillo pulsado en los que la
## pistola se mueve en una dirección. Un giro mayor que angulo_cambio_pasada_grados
## (p. ej. el zigzag sin soltar el gatillo) o soltar el gatillo empieza otra pasada.
static func _detectar_pasadas(muestras: Array[TelemetriaPistola], dts: PackedFloat32Array,
		criterios: CriteriosEvaluacion, pistola: FichaPistola, en_canto: PackedByteArray) -> Array[Dictionary]:
	var pasadas: Array[Dictionary] = []
	var actual := PackedInt32Array()
	var desplazamiento := Vector3.ZERO
	var coseno_cambio := cos(deg_to_rad(criterios.angulo_cambio_pasada_grados))
	for i in muestras.size():
		var m := muestras[i]
		var hueco := i > 0 and m.tiempo_s - muestras[i - 1].tiempo_s > criterios.intervalo_maximo_muestra_s
		if not m.gatillo_pulsado or hueco:
			_cerrar_pasada(actual, muestras, dts, criterios, pistola, pasadas, en_canto)
			actual = PackedInt32Array()
			desplazamiento = Vector3.ZERO
			if not m.gatillo_pulsado:
				continue
		var v := m.velocidad_m_s
		if v.length() >= criterios.velocidad_minima_direccion_m_s:
			if desplazamiento != Vector3.ZERO and v.normalized().dot(desplazamiento.normalized()) < coseno_cambio:
				_cerrar_pasada(actual, muestras, dts, criterios, pistola, pasadas, en_canto)
				actual = PackedInt32Array()
				desplazamiento = Vector3.ZERO
			desplazamiento += v * maxf(dts[i], 0.001)
		actual.append(i)
	_cerrar_pasada(actual, muestras, dts, criterios, pistola, pasadas, en_canto)
	return pasadas


static func _cerrar_pasada(indices: PackedInt32Array, muestras: Array[TelemetriaPistola], dts: PackedFloat32Array,
		criterios: CriteriosEvaluacion, pistola: FichaPistola, pasadas: Array[Dictionary], en_canto: PackedByteArray) -> void:
	var sobre_pieza := PackedInt32Array()
	for i: int in indices:
		if muestras[i].apunta_a_pieza:
			sobre_pieza.append(i)
	if sobre_pieza.size() < 2:
		return
	var inicio := muestras[sobre_pieza[0]].punto_impacto_m
	var fin := muestras[sobre_pieza[sobre_pieza.size() - 1]].punto_impacto_m
	var longitud := inicio.distance_to(fin)
	if longitud < criterios.longitud_minima_pasada_m:
		return
	var direccion := (fin - inicio).normalized()
	var dist := _Estadistica.new()
	var vel := _Estadistica.new()
	var ang := _Estadistica.new()
	var franja := _Estadistica.new()
	var centro := Vector3.ZERO
	var normal := Vector3.ZERO
	for i: int in sobre_pieza:
		var m := muestras[i]
		var peso := maxf(dts[i], 0.0)
		dist.anadir(m.distancia_superficie_m, peso)
		vel.anadir(m.rapidez_m_s(), peso)
		ang.anadir(angulo_evaluado(m, i, en_canto, criterios), peso)
		franja.anadir(anchura_franja_m(m, direccion, pistola), peso)
		centro += m.punto_impacto_m
		normal += m.normal_superficie if m.normal_superficie != Vector3.ZERO else -m.direccion
	centro /= float(sobre_pieza.size())
	pasadas.append({
		"inicio_s": muestras[indices[0]].tiempo_s,
		"fin_s": muestras[indices[indices.size() - 1]].tiempo_s,
		"longitud_m": longitud,
		"distancia_media_m": dist.media(),
		"velocidad_media_m_s": vel.media(),
		"angulo_medio_grados": ang.media(),
		"anchura_abanico_m": franja.media(),
		"indices": indices,
		"_inicio": inicio,
		"_fin": fin,
		"_centro": centro,
		"_direccion": direccion,
		"_normal": normal.normalized(),
	})


## Anchura (m) de la franja que pinta la muestra m en una pasada que avanza en
## "direccion_pasada": lo que mide el abanico (una elipse que crece en línea recta
## con la distancia) en la dirección de la superficie perpendicular al avance.
## Usa el eje y las medidas reales del abanico de la telemetría. Si la muestra no
## las trae (anchura 0), usa la ficha de la pistola con el eje largo perpendicular
## a la pasada.
static func anchura_franja_m(m: TelemetriaPistola, direccion_pasada: Vector3, pistola: FichaPistola) -> float:
	if pistola == null or pistola.distancia_referencia_m <= 0.0:
		return 0.0
	if m.anchura_abanico_m <= 0.0 or m.eje_abanico.is_zero_approx():
		return pistola.anchura_abanico_a(m.distancia_superficie_m)
	var escala := m.distancia_superficie_m / pistola.distancia_referencia_m
	var normal := m.normal_superficie if m.normal_superficie != Vector3.ZERO else -m.direccion
	var lateral := normal.cross(direccion_pasada)
	if lateral.length_squared() < 1e-8:
		return m.anchura_abanico_m * escala
	lateral = lateral.normalized()
	var eje_mayor := m.eje_abanico.normalized()
	var eje_menor := m.direccion.cross(eje_mayor).normalized()
	var a := m.anchura_abanico_m * 0.5 * escala
	var b := m.alto_abanico_m * 0.5 * escala
	var en_mayor := a * eje_mayor.dot(lateral)
	var en_menor := b * eje_menor.dot(lateral)
	return 2.0 * sqrt(en_mayor * en_mayor + en_menor * en_menor)


## Reparte las pasadas en manos y calcula el solape de cada pasada con la anterior
## de su misma mano, si son paralelas y coinciden a lo largo. Apunta en cada pasada
## "mano" (1, 2…) y "solape_anterior_pct", y devuelve la estadística del solape.
##
## Una pasada empieza mano nueva (y no se compara con la anterior) si:
##   - llega tras una pausa sin pintar de pausa_nueva_mano_s o más, o
##   - vuelve hacia atrás, contra el avance de la mano, más de
##     retroceso_nueva_mano_franjas anchuras de franja (el alumno vuelve a empezar
##     por arriba). El avance de la mano se fija con sus dos primeras pasadas.
static func _calcular_solapes(pasadas: Array[Dictionary], criterios: CriteriosEvaluacion) -> _Estadistica:
	var est := _Estadistica.new()
	var coseno_paralelas := cos(deg_to_rad(criterios.angulo_maximo_pasadas_paralelas_grados))
	var mano := 1
	# Eje perpendicular a las pasadas de la mano (fijo para toda la mano, para que el
	# zigzag, que alterna el sentido de avance, no le dé la vuelta) y sentido de avance.
	var eje_mano := Vector3.ZERO
	var avance := 0.0
	for k in pasadas.size():
		var actual := pasadas[k]
		if k == 0:
			actual["mano"] = mano
			eje_mano = _perpendicular(actual, actual)
			continue
		var previa := pasadas[k - 1]
		var pausa := float(actual["inicio_s"]) - float(previa["fin_s"])
		var nueva_mano := pausa >= criterios.pausa_nueva_mano_s
		var d_previa: Vector3 = previa["_direccion"]
		var d_actual: Vector3 = actual["_direccion"]
		var paralelas := absf(d_previa.dot(d_actual)) >= coseno_paralelas
		var anchura := (float(previa["anchura_abanico_m"]) + float(actual["anchura_abanico_m"])) / 2.0
		if not nueva_mano and paralelas and eje_mano != Vector3.ZERO and anchura > 0.0:
			var desplazamiento: float = (actual["_centro"] - previa["_centro"]).dot(eje_mano)
			if avance == 0.0:
				if absf(desplazamiento) > 0.25 * anchura:
					avance = signf(desplazamiento)
			elif desplazamiento * avance < -criterios.retroceso_nueva_mano_franjas * anchura:
				nueva_mano = true
		if nueva_mano:
			mano += 1
			actual["mano"] = mano
			eje_mano = _perpendicular(actual, actual)
			avance = 0.0
			continue
		actual["mano"] = mano
		if not paralelas:
			# Una pasada cruzada en medio (p. ej. un repaso vertical del borde) no rompe la
			# serie: se compara con la última pasada paralela de la misma mano.
			previa = _ultima_paralela(pasadas, k, mano, coseno_paralelas)
			if previa.is_empty():
				continue
			d_previa = previa["_direccion"]
			anchura = (float(previa["anchura_abanico_m"]) + float(actual["anchura_abanico_m"])) / 2.0
		var perpendicular := _perpendicular(previa, actual)
		if perpendicular == Vector3.ZERO:
			continue
		# Deben coincidir a lo largo de la dirección de pasada.
		var a0: float = d_previa.dot(previa["_inicio"])
		var a1: float = d_previa.dot(previa["_fin"])
		var b0: float = d_previa.dot(actual["_inicio"])
		var b1: float = d_previa.dot(actual["_fin"])
		var comun := minf(maxf(a0, a1), maxf(b0, b1)) - maxf(minf(a0, a1), minf(b0, b1))
		if comun <= 0.0 or anchura <= 0.0:
			continue
		var separacion := absf((actual["_centro"] - previa["_centro"]).dot(perpendicular))
		var solape := clampf(1.0 - separacion / anchura, 0.0, 1.0) * 100.0
		actual["solape_anterior_pct"] = solape
		actual["separacion_anterior_m"] = separacion
		est.anadir(solape, 1.0)
	return est


## La pasada más reciente antes de la k, de la misma mano y paralela a ella (como mucho
## PASADAS_ATRAS_SOLAPE atrás). Vacío si no hay.
static func _ultima_paralela(pasadas: Array[Dictionary], k: int, mano: int, coseno_paralelas: float) -> Dictionary:
	var direccion: Vector3 = pasadas[k]["_direccion"]
	for j in range(k - 1, maxi(k - 1 - PASADAS_ATRAS_SOLAPE, -1), -1):
		var candidata := pasadas[j]
		if int(candidata.get("mano", 0)) != mano:
			break
		if absf((candidata["_direccion"] as Vector3).dot(direccion)) >= coseno_paralelas:
			return candidata
	return {}


## Dirección sobre la superficie perpendicular a la pasada "a" (con la normal media
## de a y b). Vector3.ZERO si no se puede calcular.
static func _perpendicular(a: Dictionary, b: Dictionary) -> Vector3:
	var normal: Vector3 = (a["_normal"] + b["_normal"]).normalized()
	var direccion: Vector3 = a["_direccion"]
	return normal.cross(direccion).normalized()


## Media y desviación típica ponderadas.
class _Estadistica:
	var peso := 0.0
	var suma := 0.0
	var suma2 := 0.0

	func anadir(valor: float, p: float) -> void:
		peso += p
		suma += valor * p
		suma2 += valor * valor * p

	func media() -> float:
		return suma / peso if peso > 0.0 else 0.0

	func desviacion() -> float:
		if peso <= 0.0:
			return 0.0
		var m := media()
		return sqrt(maxf(suma2 / peso - m * m, 0.0))
