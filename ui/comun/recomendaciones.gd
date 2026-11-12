class_name Recomendaciones
extends RefCounted
## Consejos para el alumno a partir del resultado de la evaluación.
##
## Solo compara las métricas de ResultadoEvaluacion con los rangos de la ficha
## de criterios y de la pieza/producto (no hay umbrales en el código), y añade el
## consejo de las zonas críticas donde hay defectos.
## Cada recomendación es {"texto": String, "prioridad": float 0–1, "tipo": String, "clave": String}.
## «clave» dice qué pasa con más detalle («distancia_cerca», «velocidad_rapida», «sin_cubrir»…):
## el modo feria (feria/consejos_feria.gd) la usa para dar su propio texto corto.
## Los textos los debe revisar Fede (criterio técnico de pintura).


static func generar(resultado: ResultadoEvaluacion, criterios: CriteriosEvaluacion,
		pieza: FichaPieza, producto: FichaProducto) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if resultado == null:
		return lista
	_defectos(lista, resultado, pieza)
	if pieza != null and producto != null:
		_espesor(lista, resultado, pieza, producto)
	_cobertura(lista, resultado)
	if criterios != null:
		_tecnica(lista, resultado, criterios)
	_gatillo(lista, resultado)
	if lista.is_empty():
		_anadir(lista, "Técnica dentro de los rangos. Sigue así y trabaja la uniformidad del espesor.", 0.0, "bien")
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["prioridad"]) > float(b["prioridad"]))
	return lista


## Las n más importantes, solo el texto.
static func principales(resultado: ResultadoEvaluacion, criterios: CriteriosEvaluacion,
		pieza: FichaPieza, producto: FichaProducto, n: int) -> PackedStringArray:
	var textos := PackedStringArray()
	for recomendacion in generar(resultado, criterios, pieza, producto):
		if textos.size() >= n:
			break
		textos.append(recomendacion["texto"])
	return textos


static func _anadir(lista: Array[Dictionary], texto: String, prioridad: float, tipo: String, clave: String = "") -> void:
	lista.append({"texto": texto, "prioridad": clampf(prioridad, 0.0, 1.0), "tipo": tipo, "clave": clave if not clave.is_empty() else tipo})


## Cada defecto con su causa; si cae en una zona crítica, se nombra la zona y se
## añade (una vez por zona) el consejo de esa zona, con algo menos de prioridad.
static func _defectos(lista: Array[Dictionary], resultado: ResultadoEvaluacion, pieza: FichaPieza) -> void:
	var zonas_comentadas: Array[String] = []
	for defecto: Dictionary in resultado.defectos:
		var tipo := str(defecto.get("tipo", "defecto")).replace("_", " ").capitalize()
		var causa := str(defecto.get("causa", "")).trim_suffix(".")
		var prioridad := 0.6 + 0.4 * float(defecto.get("severidad", 0.5))
		var criticas: Array[ZonaEvaluacion] = []
		var posicion: Variant = defecto.get("posicion_uv", null)
		if pieza != null and posicion is Vector2:
			criticas.assign(pieza.zonas_en_uv(posicion).filter(func(z: ZonaEvaluacion) -> bool: return z.critica))
		if criticas.is_empty():
			_anadir(lista, "%s: %s." % [tipo, causa], prioridad, "defecto", "defecto_%s" % str(defecto.get("tipo", "")))
			continue
		_anadir(lista, "%s en %s: %s." % [tipo, criticas[0].nombre.to_lower(), causa], prioridad, "defecto", "defecto_%s" % str(defecto.get("tipo", "")))
		for zona in criticas:
			if not zona.consejo.is_empty() and not zonas_comentadas.has(zona.id):
				zonas_comentadas.append(zona.id)
				_anadir(lista, "%s: %s" % [zona.nombre, zona.consejo], prioridad - 0.05, "zona", "zona")


static func _espesor(lista: Array[Dictionary], r: ResultadoEvaluacion, pieza: FichaPieza, producto: FichaProducto) -> void:
	var minimo := pieza.minimo_seco_um(producto)
	var maximo := pieza.maximo_seco_um(producto)
	var objetivo := maxf(0.001, pieza.objetivo_seco_um(producto))
	var pedido := FormatoUI.rango(minimo, maximo, 0, "µm")
	if r.espesor_medio_um < minimo:
		_anadir(lista, "La capa ha quedado fina: %s de media (pedido %s). Pasadas algo más lentas o una mano más." % [FormatoUI.micras(r.espesor_medio_um), pedido],
			0.5 + 0.5 * (minimo - r.espesor_medio_um) / objetivo, "espesor", "capa_fina")
	elif r.espesor_medio_um > maximo:
		_anadir(lista, "La capa ha quedado gruesa: %s de media (pedido %s). Pasadas más rápidas y sin repasar lo ya pintado." % [FormatoUI.micras(r.espesor_medio_um), pedido],
			0.5 + 0.5 * (r.espesor_medio_um - maximo) / objetivo, "espesor", "capa_gruesa")


static func _cobertura(lista: Array[Dictionary], r: ResultadoEvaluacion) -> void:
	if r.porcentaje_sin_cubrir > 0.0:
		_anadir(lista, "Han quedado zonas sin pintar (%s de la pieza). Repasa bordes y extremos y solapa cada pasada con la anterior." % FormatoUI.porcentaje(r.porcentaje_sin_cubrir, 1),
			0.4 + r.porcentaje_sin_cubrir / 50.0, "cobertura", "sin_cubrir")
	if r.porcentaje_sobrecargado > 0.0:
		_anadir(lista, "Hay zonas con exceso de pintura (%s de la pieza): no te detengas ni cruces pasadas sobre lo ya pintado." % FormatoUI.porcentaje(r.porcentaje_sobrecargado, 1),
			0.4 + r.porcentaje_sobrecargado / 50.0, "cobertura", "exceso")


static func _tecnica(lista: Array[Dictionary], r: ResultadoEvaluacion, c: CriteriosEvaluacion) -> void:
	var optima := FormatoUI.rango(c.distancia_optima_min_m * 100.0, c.distancia_optima_max_m * 100.0, 0, "cm")
	if r.distancia_media_m > 0.0 and r.distancia_media_m < c.distancia_optima_min_m:
		_anadir(lista, "Pintas demasiado cerca: %s de media (óptimo %s). Aleja la pistola para no cargar la capa." % [FormatoUI.centimetros(r.distancia_media_m), optima],
			0.45 + (c.distancia_optima_min_m - r.distancia_media_m) / c.distancia_optima_min_m, "distancia", "distancia_cerca")
	elif r.distancia_media_m > c.distancia_optima_max_m:
		_anadir(lista, "Pintas demasiado lejos: %s de media (óptimo %s). Se pierde pintura en niebla y la capa sale seca." % [FormatoUI.centimetros(r.distancia_media_m), optima],
			0.45 + (r.distancia_media_m - c.distancia_optima_max_m) / c.distancia_optima_max_m, "distancia", "distancia_lejos")
	var margen_distancia := (c.distancia_optima_max_m - c.distancia_optima_min_m) * 0.5
	if margen_distancia > 0.0 and r.distancia_desviacion_m > margen_distancia:
		_anadir(lista, "La distancia cambia mucho (± %s): mueve todo el brazo en paralelo a la pieza, no gires solo la muñeca." % FormatoUI.centimetros(r.distancia_desviacion_m),
			0.4 + 0.3 * r.distancia_desviacion_m / margen_distancia, "distancia", "distancia_variable")
	if c.velocidad_correcta_m_s > 0.0:
		# La velocidad buena depende del equipo: se dice cuál es con el que se pintó.
		var velocidad_optima := "%s; la velocidad buena con este equipo es %s" % [
			FormatoUI.rango_velocidad(c.velocidad_optima_min_m_s, c.velocidad_optima_max_m_s), FormatoUI.velocidad(c.velocidad_correcta_m_s)]
		if r.velocidad_media_m_s > 0.0 and r.velocidad_media_m_s < c.velocidad_optima_min_m_s:
			_anadir(lista, "Pasadas demasiado lentas: %s de media (óptimo %s). Riesgo de descuelgue." % [FormatoUI.velocidad(r.velocidad_media_m_s), velocidad_optima],
				0.45 + (c.velocidad_optima_min_m_s - r.velocidad_media_m_s) / c.velocidad_optima_min_m_s, "velocidad", "velocidad_lenta")
		elif r.velocidad_media_m_s > c.velocidad_optima_max_m_s:
			_anadir(lista, "Pasadas demasiado rápidas: %s de media (óptimo %s). La capa queda fina e irregular." % [FormatoUI.velocidad(r.velocidad_media_m_s), velocidad_optima],
				0.45 + (r.velocidad_media_m_s - c.velocidad_optima_max_m_s) / c.velocidad_optima_max_m_s, "velocidad", "velocidad_rapida")
	if r.angulo_medio_grados > c.angulo_maximo_grados:
		_anadir(lista, "La pistola va inclinada: %s de media (máximo %s). Mantenla perpendicular a la superficie." % [FormatoUI.grados(r.angulo_medio_grados), FormatoUI.grados(c.angulo_maximo_grados)],
			0.4 + 0.3 * (r.angulo_medio_grados - c.angulo_maximo_grados) / c.angulo_maximo_grados, "angulo", "angulo")
	if r.solape_medio_pct > 0.0:
		var objetivo := FormatoUI.porcentaje(c.solape_objetivo_pct)
		if r.solape_medio_pct < c.solape_objetivo_pct - c.solape_tolerancia_pct:
			_anadir(lista, "Solape escaso: %s (objetivo %s). Quedan franjas: cada pasada debe montar más sobre la anterior." % [FormatoUI.porcentaje(r.solape_medio_pct), objetivo], 0.5, "solape", "solape_escaso")
		elif r.solape_medio_pct > c.solape_objetivo_pct + c.solape_tolerancia_pct:
			_anadir(lista, "Solape excesivo: %s (objetivo %s). Se acumula pintura entre pasadas." % [FormatoUI.porcentaje(r.solape_medio_pct), objetivo], 0.45, "solape", "solape_excesivo")


static func _gatillo(lista: Array[Dictionary], r: ResultadoEvaluacion) -> void:
	if r.arranques_sobre_pieza > 0:
		_anadir(lista, "Has apretado el gatillo %d %s apuntando a la pieza: empieza siempre la pasada fuera." % [r.arranques_sobre_pieza, "vez" if r.arranques_sobre_pieza == 1 else "veces"],
			0.35 + 0.05 * r.arranques_sobre_pieza, "gatillo", "gatillo_arranque")
	if r.paradas_sobre_pieza > 0:
		_anadir(lista, "Has soltado el gatillo %d %s sobre la pieza: termina la pasada fuera antes de soltar." % [r.paradas_sobre_pieza, "vez" if r.paradas_sobre_pieza == 1 else "veces"],
			0.35 + 0.05 * r.paradas_sobre_pieza, "gatillo", "gatillo_parada")
