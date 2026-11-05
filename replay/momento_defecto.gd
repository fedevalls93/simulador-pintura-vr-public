class_name MomentoDefecto
extends RefCounted
## Cuándo se produjo cada defecto: el instante al que lleva la repetición.
##
## evaluation/ da en el informe un "momento" por defecto (momento_s): la muestra que
## más pintura echó encima de la mancha. Dentro de la mancha todas las muestras pesan
## lo mismo, así que en una mancha grande sale la primera pasada que la toca, que no
## siempre es lo que la produjo (p. ej. un descuelgue por una parada larga sale en una
## pasada anterior). Para la repetición se repite la pintura en el punto del defecto
## con el mismo modelo de paint/ (ModeloPulverizacion), muestra a muestra:
##   - Por exceso (descuelgue, exceso de espesor): el instante en que el espesor en el
##     punto más cargado del defecto pasa del umbral de ese defecto.
##   - Por falta (falta de espesor, sin cubrir): el instante en que más pintura le llegaba
##     (la pasada que pasó más cerca y se quedó corta).
## Si no se puede calcular (sin punto, sin fichas o sin pintura cerca) se deja el de
## evaluation/. El del informe no se cambia: la grabación guarda los dos.

const TIPOS_EXCESO := ["descuelgue", "exceso_espesor"]
## Margen alrededor del abanico para descartar rápido las muestras lejanas (m).
const MARGEN_CERCANIA_M := 0.05


## Calcula el momento de cada marca con punto y lo pone en "momento_s" (el de
## evaluation/ queda en "momento_evaluacion_s"). resultado da los umbrales.
static func refinar(grabacion: GrabacionRepeticion, resultado: ResultadoEvaluacion) -> void:
	var completo := resultado as ResultadoEvaluacionCompleto
	if completo == null or grabacion.esta_vacia():
		return
	var pistola := Repeticion.cargar_ficha(Fichas.CARPETA_PISTOLAS, grabacion.pistola_id) as FichaPistola
	var producto := Repeticion.cargar_ficha(Fichas.CARPETA_PRODUCTOS, grabacion.producto_id) as FichaProducto
	if pistola == null or producto == null or producto.solidos_volumen_pct <= 0.0:
		return
	var modelo := ModeloPulverizacion.crear(pistola, AjustesPintura.por_defecto())
	var a_humedo := 100.0 / producto.solidos_volumen_pct
	var puntos := PackedVector3Array()
	var umbrales := PackedFloat32Array()
	var marcas_calculadas: Array[int] = []
	for k in grabacion.marcas.size():
		var marca := grabacion.marcas[k]
		if not marca.get("posicion_m") is Vector3:
			continue
		var umbral := 0.0
		match str(marca.get("tipo", "")):
			"descuelgue":
				umbral = completo.umbral_descuelgue_um * a_humedo
			"exceso_espesor":
				umbral = completo.espesor_tolerancia_max_um * a_humedo
		puntos.append(marca["posicion_m"])
		umbrales.append(umbral)
		marcas_calculadas.append(k)
	if puntos.is_empty():
		return
	var momentos := momentos_en_puntos(grabacion.telemetria, modelo, puntos, umbrales)
	for j in marcas_calculadas.size():
		var marca := grabacion.marcas[marcas_calculadas[j]]
		marca["momento_evaluacion_s"] = float(marca.get("momento_s", -1.0))
		if momentos[j] >= 0.0:
			marca["momento_s"] = momentos[j]


## Para cada punto de la pieza, repite la pintura que le llega muestra a muestra y
## devuelve el instante en que su espesor húmedo pasa de su umbral (µm) o, si el
## umbral es 0, el instante en que más pintura le llegaba. −1 si nunca llega pintura.
## Para un umbral que no se alcanza (punto que no es el más cargado) se usa también
## el de más aporte.
static func momentos_en_puntos(telemetria: GrabacionTelemetria, modelo: ModeloPulverizacion,
		puntos: PackedVector3Array, umbrales_um: PackedFloat32Array) -> PackedFloat64Array:
	var n := puntos.size()
	var normales := _normales(telemetria, puntos)
	var acumulado := PackedFloat64Array()
	acumulado.resize(n)
	acumulado.fill(0.0)
	var cruce := PackedFloat64Array()
	cruce.resize(n)
	cruce.fill(-1.0)
	var mayor_tasa := PackedFloat64Array()
	mayor_tasa.resize(n)
	mayor_tasa.fill(0.0)
	var momento_mayor := PackedFloat64Array()
	momento_mayor.resize(n)
	momento_mayor.fill(-1.0)
	var anterior: TelemetriaPistola = null
	for i in telemetria.tamano():
		if telemetria.gatillos_pulsados[i] == 0 and (i == 0 or telemetria.gatillos_pulsados[i - 1] == 0):
			anterior = null
			continue
		var cerca := PackedInt32Array()
		for j in n:
			if _puede_llegar(telemetria, i, puntos[j]):
				cerca.append(j)
		if cerca.is_empty():
			anterior = null
			continue
		var actual := telemetria.muestra(i)
		if anterior == null:
			anterior = telemetria.muestra(i - 1) if i > 0 else null
		var subpasos := modelo.subpasos(anterior, actual)
		anterior = actual
		var dt_total := 0.0
		var incrementos := PackedFloat64Array()
		incrementos.resize(cerca.size())
		incrementos.fill(0.0)
		for s in ModeloPulverizacion.numero_subpasos(subpasos):
			var b := s * ModeloPulverizacion.FLOATS_POR_SUBPASO
			var boquilla := Vector3(subpasos[b], subpasos[b + 1], subpasos[b + 2])
			var dt := subpasos[b + 3]
			var eje := Vector3(subpasos[b + 4], subpasos[b + 5], subpasos[b + 6])
			var caudal := subpasos[b + 7]
			var eje_mayor := Vector3(subpasos[b + 8], subpasos[b + 9], subpasos[b + 10])
			var aspecto := subpasos[b + 11]
			dt_total += dt
			for c in cerca.size():
				var j := cerca[c]
				incrementos[c] += modelo.tasa_um_s(puntos[j], normales[j], boquilla, eje, eje_mayor.normalized(),
						caudal, eje_mayor.length(), aspecto) * dt
		if dt_total <= 0.0:
			continue
		var t := telemetria.tiempos_s[i]
		for c in cerca.size():
			var j := cerca[c]
			var incremento := incrementos[c]
			if incremento <= 0.0:
				continue
			acumulado[j] += incremento
			if cruce[j] < 0.0 and umbrales_um[j] > 0.0 and acumulado[j] >= umbrales_um[j]:
				cruce[j] = t
			if incremento / dt_total > mayor_tasa[j]:
				mayor_tasa[j] = incremento / dt_total
				momento_mayor[j] = t
	var momentos := PackedFloat64Array()
	momentos.resize(n)
	for j in n:
		momentos[j] = cruce[j] if cruce[j] >= 0.0 else momento_mayor[j]
	return momentos


## true si la muestra i puede echar pintura en el punto (descarte rápido: el abanico
## no llega más allá de su semieje).
static func _puede_llegar(telemetria: GrabacionTelemetria, i: int, punto: Vector3) -> bool:
	var distancia := telemetria.distancias_superficie_m[i] if telemetria.apunta_a_pieza[i] == 1 else 0.3
	var radio := 2.0 * maxf(telemetria.anchuras_abanico_m[i], 0.05) * maxf(distancia / 0.15, 1.0) + MARGEN_CERCANIA_M
	if telemetria.apunta_a_pieza[i] == 1:
		return telemetria.puntos_impacto_m[i].distance_to(punto) <= radio
	return telemetria.posiciones_m[i].distance_to(punto) <= 1.0


## Normal de la pieza en cada punto: la que midió el rayo de la pistola en el impacto
## más cercano (la superficie real, sin necesidad de la malla).
static func _normales(telemetria: GrabacionTelemetria, puntos: PackedVector3Array) -> PackedVector3Array:
	var normales := PackedVector3Array()
	for punto in puntos:
		var mejor := INF
		var normal := Vector3.ZERO
		for i in telemetria.tamano():
			if telemetria.apunta_a_pieza[i] == 0:
				continue
			var d := telemetria.puntos_impacto_m[i].distance_squared_to(punto)
			if d < mejor and telemetria.normales_superficie[i].length_squared() > 0.5:
				mejor = d
				normal = telemetria.normales_superficie[i]
		normales.append(normal.normalized() if normal != Vector3.ZERO else -telemetria.direcciones[0].normalized())
	return normales
