class_name EvaluadorSistema
extends RefCounted
## Evalúa un sistema de pintado completo a partir de la práctica (PracticaSistema: el resultado
## normal de cada capa, el orden y los errores de secado). Función pura, sin escena: es lo que
## se prueba en headless.
##
##   nota del sistema = peso_capas × media de las notas de las capas (cada una contra su espesor)
##                    + peso_conjunto × nota del conjunto (espesor total frente al del sistema)
##                    − puntos de los errores de orden y de secado × factor del nivel
## (pesos y puntos en data/evaluacion_sistemas/; el factor, en data/dificultad/: Fácil 0 = solo
## avisa). El espesor total de cada texel es la suma del espesor seco de cada capa: sale de los
## mapas de espesor de las capas, que se guardan en memoria normal (no en la tarjeta gráfica).
##
## Uso: var r := EvaluadorSistema.evaluar(practica, contexto)
## contexto (GestorSesion._contexto_sistema()): "id_sesion", "alumno", "modo", "fecha_iso",
## "pieza" (FichaPieza), "sistema", "criterios" (CriteriosEvaluacion de la práctica, con el
## nivel), "criterios_sistema" (CriteriosSistema), "perfil_dificultad" (PerfilDificultad o null).


static func evaluar(practica: PracticaSistema, contexto: Dictionary) -> ResultadoSistema:
	if practica == null or practica.sistema == null:
		push_error("EvaluadorSistema: falta la práctica del sistema.")
		return null
	var sistema: SistemaPintado = contexto.get("sistema", practica.sistema)
	if sistema == null:
		sistema = practica.sistema
	var pieza: FichaPieza = contexto.get("pieza")
	var criterios: CriteriosEvaluacion = contexto.get("criterios")
	var cs: CriteriosSistema = contexto.get("criterios_sistema")
	if cs == null:
		cs = CriteriosSistema.new()
	var perfil: PerfilDificultad = contexto.get("perfil_dificultad")
	var r := ResultadoSistema.new()
	r.id_sesion = str(contexto.get("id_sesion", ""))
	r.fecha_iso = str(contexto.get("fecha_iso", Time.get_datetime_string_from_system()))
	r.alumno = str(contexto.get("alumno", ""))
	r.modo = str(contexto.get("modo", ""))
	r.pieza_id = pieza.id if pieza != null else ""
	r.pieza_nombre = pieza.nombre if pieza != null else ""
	r.sistema_id = sistema.id
	r.sistema_nombre = sistema.nombre
	r.dificultad_id = perfil.id if perfil != null else (criterios.dificultad_id if criterios != null else "")
	r.dificultad_nombre = perfil.nombre if perfil != null else (criterios.dificultad_nombre if criterios != null else "")
	r.factor_orden_tiempos = perfil.factor_penalizacion_orden_tiempos if perfil != null else 1.0
	r.nota_maxima = cs.nota_maxima

	# 1. Cada capa: su nota normal (contra el espesor de la capa).
	var suma_pesos := 0.0
	var suma_notas := 0.0
	for k in sistema.numero_capas():
		var capa := sistema.capa(k)
		var resultado := practica.resultado(k)
		r.resultados_capa.append(resultado)
		var completo := resultado as ResultadoEvaluacionCompleto
		var aplicada := practica.capa_aplicada(k)
		var nota_capa := 0.0
		if resultado != null and resultado.nota_maxima > 0.0:
			nota_capa = resultado.nota / resultado.nota_maxima * cs.nota_maxima
		var orden := practica.orden_aplicado.find(k) + 1
		var producto := capa.producto_base()
		r.capas.append({
			"indice": k,
			"nombre": capa.nombre_mostrado(),
			"producto_id": capa.producto_id,
			"producto_nombre": producto.nombre if producto != null else capa.producto_id,
			"aplicada": aplicada,
			"orden_aplicacion": orden,
			"manos": capa.manos,
			"manos_dadas": practica.manos_dadas(k),
			"objetivo_um": capa.espesor_seco_objetivo_um,
			# La tolerancia con la que se evaluó la capa (la del nivel) o, sin evaluación, la de la ficha.
			"minimo_um": completo.espesor_tolerancia_min_um if completo != null and completo.espesor_tolerancia_max_um > 0.0 \
					else capa.espesor_seco_min_um,
			"maximo_um": completo.espesor_tolerancia_max_um if completo != null and completo.espesor_tolerancia_max_um > 0.0 \
					else capa.espesor_seco_max_um,
			"espesor_medio_um": resultado.espesor_medio_um if resultado != null else 0.0,
			"en_tolerancia_pct": resultado.porcentaje_en_tolerancia if resultado != null else 0.0,
			"sin_cubrir_pct": resultado.porcentaje_sin_cubrir if resultado != null else (100.0 if not aplicada else 0.0),
			"nota": nota_capa,
			"nivel": completo.nivel if completo != null else "",
			"peso": capa.peso,
			"informe": str(resultado.rutas_informe.get("json", "")) if resultado != null else "",
		})
		suma_pesos += capa.peso
		suma_notas += capa.peso * nota_capa
	r.nota_capas = suma_notas / suma_pesos if suma_pesos > 0.0 else 0.0

	# 2. El conjunto: espesor seco total por texel frente al del sistema.
	_evaluar_conjunto(r, sistema, pieza, criterios, cs)

	# 3. Errores de orden y de secado (con lo que restan en este nivel).
	var pesos := cs.pesos_normalizados()
	var base := float(pesos["capas"]) * r.nota_capas + float(pesos["conjunto"]) * r.nota_conjunto
	r.puntos_errores = 0.0
	for e: Dictionary in practica.errores:
		var copia := e.duplicate()
		var puntos := cs.puntos_error(str(e["tipo"]), str(e.get("entre", ""))) * r.factor_orden_tiempos
		copia["puntos"] = puntos
		copia["solo_aviso"] = puntos <= 0.0
		copia["nombre_capa"] = sistema.capa(int(e["capa"])).nombre_mostrado() if sistema.capa(int(e["capa"])) != null else ""
		r.errores.append(copia)
		r.puntos_errores += puntos
	r.secados = practica.secados.duplicate(true)
	r.secado_total_s = practica.reloj_s
	r.nota = clampf(base - r.puntos_errores, 0.0, cs.nota_maxima)
	r.nivel = Calificador.nivel(r.nota / cs.nota_maxima * criterios.nota_maxima, criterios) if criterios != null else ""

	# 4. Descuentos: cada punto perdido con su motivo (suman nota_maxima − nota si no se llega a 0).
	r.descuentos = _descuentos(r, pesos, cs)

	# 5. El conjunto con la forma de un resultado normal (pantalla, historial y pieza).
	r.resultado_conjunto = _resultado_conjunto(r, sistema, pieza, criterios)
	return r


static func _evaluar_conjunto(r: ResultadoSistema, sistema: SistemaPintado, pieza: FichaPieza,
		criterios: CriteriosEvaluacion, cs: CriteriosSistema) -> void:
	var objetivo := sistema.espesor_total_objetivo()
	var minimo := sistema.espesor_total_min()
	var maximo := sistema.espesor_total_max()
	# El nivel ensancha o estrecha la tolerancia igual que en cada capa (MetricasEspesor.umbrales).
	var factor := criterios.factor_tolerancia_espesor if criterios != null and criterios.factor_tolerancia_espesor > 0.0 else 1.0
	var u := {
		"objetivo": objetivo,
		"minimo": maxf(objetivo - (objetivo - minimo) * factor, 0.0),
		"maximo": objetivo + (maximo - objetivo) * factor,
		"sin_cubrir": objetivo * cs.fraccion_sin_cubrir,
		"descuelgue": objetivo * (criterios.factor_descuelgue if criterios != null and criterios.factor_descuelgue > 0.0 else 2.0),
		# El descuelgue ya se ha evaluado en cada capa (con su película húmeda): aquí no.
		"descuelgue_humedo": 0.0,
		"tipo_mano": CriteriosEvaluacion.MANO_NORMAL,
		"capa_fina": false,
	}
	r.conjunto = {"objetivo_um": objetivo, "minimo_um": u["minimo"], "maximo_um": u["maximo"], "medio_um": 0.0,
		"desviacion_um": 0.0, "minimo_medido_um": 0.0, "maximo_medido_um": 0.0, "en_tolerancia_pct": 0.0,
		"sin_cubrir_pct": 100.0, "bajo_pct": 0.0, "sobrecargado_pct": 0.0, "uniformidad": 0.0, "zonas": []}
	var mapa := mapa_conjunto(r.resultados_capa)
	if mapa == null:
		r.nota_conjunto = 0.0
		return
	var total := mapa.humedo_um
	r.mapa = mapa
	r.espesor_total_um = total
	var distancia_cantos := criterios.distancia_canto_m if criterios != null else 0.0
	var zonas := ZonasMapa.desde_pieza(pieza if pieza != null else FichaPieza.new(), mapa, distancia_cantos)
	var categorias := MetricasEspesor.clasificar(mapa, total, u)
	var metricas := MetricasEspesor.calcular(mapa, total, categorias, zonas)
	var t: Dictionary = metricas["total"]
	var medio := float(t["medio_um"])
	var cv := float(t["desviacion_um"]) / medio if medio > 0.0 else 1.0
	var uniformidad := clampf(1.0 - cv / cs.coeficiente_variacion_maximo, 0.0, 1.0) if medio > 0.0 else 0.0
	var zonas_salida: Array = []
	for z: Dictionary in metricas["zonas"]:
		zonas_salida.append({"id": z["id"], "nombre": z["nombre"], "medio_um": z["medio_um"],
			"en_tolerancia_pct": z["en_tolerancia_pct"], "sin_cubrir_pct": z["sin_cubrir_pct"]})
	r.conjunto = {
		"objetivo_um": objetivo, "minimo_um": u["minimo"], "maximo_um": u["maximo"],
		"medio_um": medio, "desviacion_um": t["desviacion_um"], "minimo_medido_um": t["minimo_um"],
		"maximo_medido_um": t["maximo_um"], "en_tolerancia_pct": t["en_tolerancia_pct"],
		"sin_cubrir_pct": t["sin_cubrir_pct"], "bajo_pct": t["bajo_pct"], "sobrecargado_pct": t["sobrecargado_pct"],
		"uniformidad": uniformidad, "zonas": zonas_salida,
	}
	var w_tol := cs.conjunto_peso_tolerancia
	var w_uni := cs.conjunto_peso_uniformidad
	var fraccion := (w_tol * float(t["en_tolerancia_pct"]) / 100.0 + w_uni * uniformidad) / (w_tol + w_uni)
	r.nota_conjunto = fraccion * cs.nota_maxima
	r.mapa_calor = MapaCalor.generar_uv(mapa, total, u)
	r.imagen_informe = MapaCalor.generar(mapa, total, u, [] as Array[Dictionary])
	r.conjunto["umbrales"] = u


## Mapa con el espesor SECO total de todas las capas en cada texel (en humedo_um, con
## fraccion_solidos = 1: así seco = lo guardado). Sale de los resultados de las capas (mismo
## encuadre UV y resolución: la misma pieza). null si ninguna capa tiene mapa.
static func mapa_conjunto(resultados: Array[ResultadoEvaluacion]) -> MapaEspesor:
	var referencia: MapaEspesor = null
	var total := PackedFloat32Array()
	for resultado in resultados:
		var completo := resultado as ResultadoEvaluacionCompleto
		if completo == null or completo.mapa == null or completo.espesor_seco_um.is_empty():
			continue
		if referencia == null:
			referencia = completo.mapa
			total.resize(referencia.num_texels())
			total.fill(0.0)
		if completo.espesor_seco_um.size() != total.size():
			push_warning("EvaluadorSistema: una capa tiene otro tamaño de mapa; no se suma al conjunto.")
			continue
		for i in total.size():
			total[i] += completo.espesor_seco_um[i]
	if referencia == null:
		return null
	var mapa := MapaEspesor.new()
	mapa.ancho = referencia.ancho
	mapa.alto = referencia.alto
	mapa.area_m2 = referencia.area_m2
	mapa.posicion_m = referencia.posicion_m
	mapa.tamano_m = referencia.tamano_m
	mapa.mundo_a_uv = referencia.mundo_a_uv
	mapa.fraccion_solidos = 1.0
	mapa.humedo_um = total
	return mapa


static func _descuentos(r: ResultadoSistema, pesos: Dictionary, cs: CriteriosSistema) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var perdida_capas := float(pesos["capas"]) * (cs.nota_maxima - r.nota_capas)
	if perdida_capas > 0.005:
		var flojas := PackedStringArray()
		for c: Dictionary in r.capas:
			if float(c["nota"]) < cs.nota_maxima - 0.05:
				flojas.append("%s %s" % [c["nombre"], FormatoEs.num(float(c["nota"]), 1)])
		lista.append({"apartado": "capas", "puntos": perdida_capas,
			"motivo": "nota de las capas (cada una contra su espesor): %s" % ", ".join(flojas)})
	var perdida_conjunto := float(pesos["conjunto"]) * (cs.nota_maxima - r.nota_conjunto)
	if perdida_conjunto > 0.005:
		lista.append({"apartado": "conjunto", "puntos": perdida_conjunto,
			"motivo": "espesor total: %s en tolerancia (%s–%s), uniformidad %s" % [
				FormatoEs.pct(float(r.conjunto.get("en_tolerancia_pct", 0.0))), FormatoEs.um(float(r.conjunto.get("minimo_um", 0.0))),
				FormatoEs.um(float(r.conjunto.get("maximo_um", 0.0))), FormatoEs.pct(100.0 * float(r.conjunto.get("uniformidad", 0.0)))]})
	for e: Dictionary in r.errores:
		if float(e["puntos"]) > 0.0:
			lista.append({"apartado": "orden_tiempos", "puntos": float(e["puntos"]), "motivo": texto_error(e)})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["puntos"]) > float(b["puntos"]))
	return lista


## «Barniz 2K sobre Base bicapa: dejaste secar 10 min; la ficha … pide al menos 15 min: disolvente atrapado…»
static func texto_error(e: Dictionary) -> String:
	var texto := str(e.get("texto", ""))
	var causa := str(e.get("causa", ""))
	if not causa.is_empty():
		texto = "%s: %s." % [texto.trim_suffix("."), causa]
	return texto


static func _resultado_conjunto(r: ResultadoSistema, sistema: SistemaPintado, pieza: FichaPieza,
		criterios: CriteriosEvaluacion) -> ResultadoEvaluacionCompleto:
	var c := ResultadoEvaluacionCompleto.new()
	c.id_sesion = r.id_sesion
	c.fecha_iso = r.fecha_iso
	c.alumno = r.alumno
	c.modo = r.modo
	c.pieza_id = r.pieza_id
	c.pieza_nombre = r.pieza_nombre
	c.producto_id = ""
	c.producto_nombre = sistema.nombre
	c.criterios_id = criterios.id if criterios != null else ""
	c.dificultad_id = r.dificultad_id
	c.dificultad_nombre = r.dificultad_nombre
	c.nota = r.nota
	c.nota_maxima = r.nota_maxima
	c.nivel = r.nivel
	c.espesor_objetivo_um = float(r.conjunto.get("objetivo_um", 0.0))
	c.espesor_tolerancia_min_um = float(r.conjunto.get("minimo_um", 0.0))
	c.espesor_tolerancia_max_um = float(r.conjunto.get("maximo_um", 0.0))
	c.espesor_medio_um = float(r.conjunto.get("medio_um", 0.0))
	c.espesor_desviacion_um = float(r.conjunto.get("desviacion_um", 0.0))
	c.espesor_minimo_um = float(r.conjunto.get("minimo_medido_um", 0.0))
	c.espesor_maximo_um = float(r.conjunto.get("maximo_medido_um", 0.0))
	c.porcentaje_en_tolerancia = float(r.conjunto.get("en_tolerancia_pct", 0.0))
	c.porcentaje_sin_cubrir = float(r.conjunto.get("sin_cubrir_pct", 0.0))
	c.porcentaje_sobrecargado = float(r.conjunto.get("sobrecargado_pct", 0.0))
	c.porcentaje_bajo_espesor = float(r.conjunto.get("bajo_pct", 0.0))
	c.descuentos = r.descuentos.duplicate(true)
	c.mapa = r.mapa
	c.espesor_seco_um = r.espesor_total_um
	c.mapa_calor = r.mapa_calor
	c.imagen_informe = r.imagen_informe
	var consejos := PackedStringArray()
	for e: Dictionary in r.errores:
		consejos.append(texto_error(e))
	c.recomendaciones = consejos
	# Suma de lo que se gastó y se depositó en todas las capas.
	for resultado in r.resultados_capa:
		if resultado != null:
			c.pintura_emitida_ml += resultado.pintura_emitida_ml
			c.pintura_depositada_ml += resultado.pintura_depositada_ml
			c.duracion_s += resultado.duracion_s
	c.eficiencia_transferencia = c.pintura_depositada_ml / c.pintura_emitida_ml if c.pintura_emitida_ml > 0.0 else 0.0
	return c
