class_name Evaluador
extends RefCounted
## Convierte una práctica (telemetría + mapa de espesor + fichas) en un
## ResultadoEvaluacionCompleto. Función pura, sin escena: es lo que se prueba
## en headless.
##
## Uso:
##   var resultado := Evaluador.evaluar(sesion, mapa)          # config por defecto
##   var resultado := Evaluador.evaluar(sesion, mapa, config)  # config propia


## Problemas que impiden evaluar (vacío = se puede evaluar).
static func validar_entrada(sesion: DatosSesionEvaluacion, mapa: MapaEspesorEvaluacion,
		config: ConfiguracionEvaluacion) -> PackedStringArray:
	var errores := PackedStringArray()
	if sesion == null:
		errores.append("Faltan los datos de la sesión.")
	else:
		errores.append_array(sesion.validar())
	if mapa == null:
		errores.append("Falta el mapa de espesor.")
	else:
		errores.append_array(mapa.validar())
	if config == null:
		errores.append("Falta la configuración de la evaluación (data/criterios_evaluacion.tres).")
	else:
		errores.append_array(config.validar())
	return errores


## Devuelve null (y avisa por consola) si faltan datos.
static func evaluar(sesion: DatosSesionEvaluacion, mapa: MapaEspesorEvaluacion,
		config: ConfiguracionEvaluacion = null) -> ResultadoEvaluacionCompleto:
	if config == null:
		config = ConfiguracionEvaluacion.cargar_por_defecto()
	var errores := validar_entrada(sesion, mapa, config)
	if not errores.is_empty():
		push_error("Evaluador: no se puede evaluar: %s" % " ".join(errores))
		return null

	var r := ResultadoEvaluacionCompleto.new()
	_identificacion(r, sesion, config)

	# 1. Resultado: mapa de espesor.
	var umbrales := MetricasEspesor.umbrales(sesion.pieza, sesion.producto, sesion.criterios)
	var seco := MetricasEspesor.espesor_seco(mapa, sesion.producto)
	var categorias := MetricasEspesor.clasificar(mapa, seco, umbrales)
	var espesor := MetricasEspesor.calcular(mapa, seco, categorias, config)
	_volcar_espesor(r, espesor, umbrales)
	r.espesor_seco_um = seco
	r.mapa = mapa

	# 2. Técnica: telemetría.
	var dts := MetricasTecnica.duraciones(sesion.muestras, config)
	var tecnica := MetricasTecnica.calcular(sesion.muestras, dts, sesion.criterios, config, sesion.pistola)
	_volcar_tecnica(r, tecnica)

	# 3. Consumo y eficiencia de transferencia.
	var resumen: Dictionary = tecnica["resumen"]
	r.pintura_emitida_ml = sesion.volumen_emitido_ml if sesion.volumen_emitido_ml >= 0.0 else float(resumen["volumen_emitido_ml"])
	r.pintura_depositada_ml = MetricasEspesor.volumen_humedo_ml(mapa)
	r.eficiencia_transferencia = clampf(r.pintura_depositada_ml / r.pintura_emitida_ml, 0.0, 1.0) if r.pintura_emitida_ml > 0.0 else 0.0

	# 4. Defectos con su causa probable.
	var defectos := DetectorDefectos.detectar(mapa, seco, categorias, umbrales, sesion, dts, tecnica, config)
	for defecto: Dictionary in defectos:
		r.anadir_defecto(defecto["tipo"], defecto["causa"], defecto["posicion_uv"], defecto["severidad"])
		var guardado: Dictionary = r.defectos[r.defectos.size() - 1]
		for clave: String in ["descripcion", "zona", "area_cm2", "area_pct", "espesor_medio_um",
				"espesor_extremo_um", "momento_s", "penalizacion"]:
			guardado[clave] = defecto[clave]

	# 5. Nota y nivel.
	r.puntuaciones_tecnica = Calificador.puntuaciones_tecnica(resumen, tecnica["pasadas"], sesion.criterios, config)
	var calificacion := Calificador.calificar(espesor, r.puntuaciones_tecnica, r.eficiencia_transferencia,
			r.defectos, sesion, config)
	r.puntuaciones_parciales = calificacion["parciales"]
	r.nota = calificacion["nota"]
	r.nota_maxima = sesion.criterios.nota_maxima
	r.nivel = calificacion["nivel"]
	r.motivo_tope_nota = calificacion["motivo_tope"]

	# 6. Recomendaciones.
	r.recomendaciones = Recomendador.recomendar(r, r.defectos, sesion.criterios, config)

	# 7. Mapa de calor para la UI y el informe PNG.
	r.mapa_calor = MapaCalor.generar(mapa, seco, umbrales, r.defectos)
	return r


static func _identificacion(r: ResultadoEvaluacionCompleto, sesion: DatosSesionEvaluacion,
		config: ConfiguracionEvaluacion) -> void:
	r.id_sesion = sesion.id_sesion
	r.fecha_iso = sesion.fecha_iso if not sesion.fecha_iso.is_empty() else Time.get_datetime_string_from_system()
	r.alumno = sesion.alumno
	r.intento = sesion.intento
	r.pieza_id = sesion.pieza.id
	r.pieza_nombre = sesion.pieza.nombre
	r.producto_id = sesion.producto.id
	r.producto_nombre = sesion.producto.nombre
	r.pistola_id = sesion.pistola.id
	r.criterios_id = "%s + %s" % [sesion.criterios.id, config.id]
	if sesion.muestras.size() > 1:
		r.duracion_s = sesion.muestras[sesion.muestras.size() - 1].tiempo_s - sesion.muestras[0].tiempo_s


static func _volcar_espesor(r: ResultadoEvaluacionCompleto, espesor: Dictionary, umbrales: Dictionary) -> void:
	var total: Dictionary = espesor["total"]
	r.espesor_objetivo_um = umbrales["objetivo"]
	r.espesor_tolerancia_min_um = umbrales["minimo"]
	r.espesor_tolerancia_max_um = umbrales["maximo"]
	r.umbral_sin_cubrir_um = umbrales["sin_cubrir"]
	r.umbral_descuelgue_um = umbrales["descuelgue"]
	r.espesor_medio_um = total["medio_um"]
	r.espesor_desviacion_um = total["desviacion_um"]
	r.espesor_minimo_um = total["minimo_um"]
	r.espesor_maximo_um = total["maximo_um"]
	r.porcentaje_en_tolerancia = total["en_tolerancia_pct"]
	r.porcentaje_sin_cubrir = total["sin_cubrir_pct"]
	r.porcentaje_sobrecargado = total["sobrecargado_pct"]
	r.porcentaje_bajo_espesor = total["bajo_pct"]
	r.porcentaje_descuelgue = total["descuelgue_pct"]
	r.porcentaje_en_tolerancia_ponderado = espesor["ponderado"]["en_tolerancia_pct"]
	var zonas: Array[Dictionary] = []
	for zona: Dictionary in espesor["zonas"]:
		zonas.append({
			"nombre": zona["nombre"],
			"peso": zona["peso"],
			"critica": zona["critica"],
			"area_pct": zona["area_pct"],
			"medio_um": zona["medio_um"],
			"desviacion_um": zona["desviacion_um"],
			"minimo_um": zona["minimo_um"],
			"maximo_um": zona["maximo_um"],
			"en_tolerancia_pct": zona["en_tolerancia_pct"],
			"sin_cubrir_pct": zona["sin_cubrir_pct"],
			"bajo_pct": zona["bajo_pct"],
			"sobrecargado_pct": zona["sobrecargado_pct"],
		})
	r.zonas = zonas


static func _volcar_tecnica(r: ResultadoEvaluacionCompleto, tecnica: Dictionary) -> void:
	var s: Dictionary = tecnica["resumen"]
	r.distancia_media_m = s["distancia_media_m"]
	r.distancia_desviacion_m = s["distancia_desviacion_m"]
	r.velocidad_media_m_s = s["velocidad_media_m_s"]
	r.velocidad_desviacion_m_s = s["velocidad_desviacion_m_s"]
	r.angulo_medio_grados = s["angulo_medio_grados"]
	r.solape_medio_pct = s["solape_medio_pct"]
	r.arranques_sobre_pieza = s["arranques_sobre_pieza"]
	r.paradas_sobre_pieza = s["paradas_sobre_pieza"]
	var detalle := {}
	for clave: String in ["tiempo_pulverizando_s", "tiempo_sobre_pieza_s", "distancia_pct_optimo",
			"distancia_pct_aceptable", "velocidad_pct_optimo", "angulo_desviacion_grados",
			"angulo_pct_correcto", "solape_desviacion_pct", "solape_pct_correcto", "num_pasadas",
			"pares_solape", "arranques_total", "paradas_total"]:
		detalle[clave] = s[clave]
	r.tecnica = detalle
	var pasadas: Array[Dictionary] = []
	for pasada: Dictionary in tecnica["pasadas"]:
		pasadas.append({
			"inicio_s": pasada["inicio_s"],
			"fin_s": pasada["fin_s"],
			"longitud_m": pasada["longitud_m"],
			"distancia_media_m": pasada["distancia_media_m"],
			"velocidad_media_m_s": pasada["velocidad_media_m_s"],
			"angulo_medio_grados": pasada["angulo_medio_grados"],
			"anchura_abanico_m": pasada["anchura_abanico_m"],
			# −1 = no se pudo comparar con la anterior (primera pasada, cruzada o sin coincidir).
			"solape_anterior_pct": pasada.get("solape_anterior_pct", -1.0),
		})
	r.pasadas = pasadas
