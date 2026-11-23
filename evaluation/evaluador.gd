class_name Evaluador
extends RefCounted
## Convierte una práctica (telemetría + mapa de espesor + fichas) en un
## ResultadoEvaluacionCompleto. Función pura, sin escena: es lo que se prueba
## en headless.
##
## Uso:
##   var resultado := Evaluador.evaluar(sesion, mapa)
## Los criterios son los de la sesión (sesion.criterios, de data/evaluacion/) y
## las zonas, las de la ficha de la pieza (sesion.pieza.zonas).


## Problemas que impiden evaluar (vacío = se puede evaluar).
static func validar_entrada(sesion: DatosSesionEvaluacion, mapa: MapaEspesor) -> PackedStringArray:
	var errores := PackedStringArray()
	if sesion == null:
		errores.append("Faltan los datos de la sesión.")
	else:
		errores.append_array(sesion.validar())
		if sesion.criterios != null:
			errores.append_array(sesion.criterios.validar())
	if mapa == null:
		errores.append("Falta el mapa de espesor.")
	else:
		errores.append_array(mapa.validar())
	return errores


## Devuelve null (y avisa por consola) si faltan datos.
static func evaluar(sesion: DatosSesionEvaluacion, mapa: MapaEspesor) -> ResultadoEvaluacionCompleto:
	var errores := validar_entrada(sesion, mapa)
	if not errores.is_empty():
		push_error("Evaluador: no se puede evaluar: %s" % " ".join(errores))
		return null
	# La velocidad correcta se calcula con el equipo con que se pintó (no es un valor fijo).
	sesion = con_velocidad_correcta(sesion, mapa)
	var criterios := sesion.criterios

	var r := ResultadoEvaluacionCompleto.new()
	_identificacion(r, sesion)

	# 1. Resultado: mapa de espesor, por zonas de la ficha de la pieza.
	var zonas := ZonasMapa.desde_pieza(sesion.pieza, mapa, criterios.distancia_canto_m)
	var umbrales := MetricasEspesor.umbrales(sesion.pieza, sesion.producto, criterios)
	var seco := MetricasEspesor.espesor_seco(mapa, sesion.producto)
	var categorias := MetricasEspesor.clasificar(mapa, seco, umbrales)
	var espesor := MetricasEspesor.calcular(mapa, seco, categorias, zonas)
	_volcar_espesor(r, espesor, umbrales)
	r.espesor_seco_um = seco
	r.mapa = mapa

	# 2. Técnica: telemetría.
	var dts := MetricasTecnica.duraciones(sesion.muestras, criterios)
	var en_canto := CantosMapa.muestras_en_canto(mapa, sesion.muestras, criterios.distancia_canto_m)
	var tecnica := MetricasTecnica.calcular(sesion.muestras, dts, criterios, sesion.pistola, en_canto)
	_volcar_tecnica(r, tecnica)
	_humedo_y_seco(r, sesion, mapa, seco, umbrales)

	# 3. Consumo y eficiencia de transferencia. Lo depositado sale del mapa; lo
	# emitido, de paint/ (en el mapa) o, si no lo trae, de la telemetría.
	var resumen: Dictionary = tecnica["resumen"]
	if mapa.volumen_emitido_ml >= 0.0:
		r.pintura_emitida_ml = mapa.volumen_emitido_ml
	elif sesion.volumen_emitido_ml >= 0.0:
		r.pintura_emitida_ml = sesion.volumen_emitido_ml
	else:
		r.pintura_emitida_ml = float(resumen["volumen_emitido_ml"])
	r.pintura_depositada_ml = MetricasEspesor.volumen_humedo_ml(mapa)
	r.eficiencia_transferencia = clampf(r.pintura_depositada_ml / r.pintura_emitida_ml, 0.0, 1.0) if r.pintura_emitida_ml > 0.0 else 0.0

	# 4. Defectos con su causa probable. Las chorreras cuentan todas para la nota, pero
	# en la lista solo van las más graves.
	var todos := DetectorDefectos.detectar(mapa, zonas, seco, categorias, umbrales, sesion, dts, tecnica)
	var defectos: Array[Dictionary] = []
	var chorreras: Array[Dictionary] = []
	for defecto: Dictionary in todos:
		if defecto["tipo"] == "chorrera":
			chorreras.append(defecto)
		else:
			defectos.append(defecto)
	defectos.append_array(chorreras.slice(0, criterios.maximo_defectos_por_tipo))
	for defecto: Dictionary in defectos:
		r.anadir_defecto(defecto["tipo"], defecto["causa"], defecto["posicion_uv"], defecto["severidad"])
		var guardado: Dictionary = r.defectos[r.defectos.size() - 1]
		for clave: String in ["descripcion", "zona", "zona_id", "area_cm2", "area_pct", "espesor_medio_um",
				"espesor_extremo_um", "momento_s", "penalizacion", "longitud_m"]:
			guardado[clave] = defecto[clave]
		# Los defectos que salen de la rutina de preparación dicen de qué paso (y si no restan nota).
		for clave: String in ["origen", "paso", "sin_descuento", "numero", "densidad_dm2"]:
			if defecto.has(clave):
				guardado[clave] = defecto[clave]

	# 5. Nota y nivel.
	r.puntuaciones_tecnica = Calificador.puntuaciones_tecnica(resumen, tecnica["pasadas"], criterios)
	# Para la nota cuentan todas las chorreras (no solo las de la lista).
	var para_nota: Array[Dictionary] = []
	for defecto: Dictionary in r.defectos:
		if defecto["tipo"] != "chorrera":
			para_nota.append(defecto)
	para_nota.append_array(chorreras)
	var calificacion := Calificador.calificar(espesor, r.puntuaciones_tecnica, r.eficiencia_transferencia,
			para_nota, sesion, {"umbrales": umbrales, "resumen_tecnica": resumen})
	r.puntuaciones_parciales = calificacion["parciales"]
	r.nota = calificacion["nota"]
	r.nota_maxima = criterios.nota_maxima
	r.nivel = calificacion["nivel"]
	r.motivo_tope_nota = calificacion["motivo_tope"]
	r.descuentos = calificacion["descuentos"]
	var longitud_total := 0.0
	var longitud_maxima := 0.0
	for chorrera: Dictionary in chorreras:
		longitud_total += float(chorrera["longitud_m"])
		longitud_maxima = maxf(longitud_maxima, float(chorrera["longitud_m"]))
	r.chorreras = {
		"numero": chorreras.size(),
		"longitud_total_m": longitud_total,
		"longitud_maxima_m": longitud_maxima,
		"puntos": calificacion["puntos_chorreras"],
	}
	r.equipo = _equipo(sesion, mapa)
	if sesion.rutina != null:
		r.rutina = sesion.rutina.a_diccionario()
		r.rutina_lineas = sesion.rutina.lineas_informe()
	else:
		r.rutina = {"pedida": false}
	r.velocidad_correcta_m_s = criterios.velocidad_correcta_m_s
	r.velocidad_tolerancia_pct = criterios.velocidad_tolerancia_pct
	r.ahorro = ResumenAhorro.calcular(sesion.producto, r.pintura_emitida_ml, r.duracion_s,
			sesion.parametros_ahorro if sesion.parametros_ahorro != null else ParametrosAhorro.por_defecto(),
			sesion.rutina.tirado_reinicio_ml if sesion.rutina != null and sesion.rutina.pedida else 0.0)

	# 6. Recomendaciones.
	r.recomendaciones = Recomendador.recomendar(r, r.defectos, criterios)

	# 7. Mapa de calor: en UV para verlo sobre la pieza y con leyenda para el informe.
	r.mapa_calor = MapaCalor.generar_uv(mapa, seco, umbrales)
	r.imagen_informe = MapaCalor.generar(mapa, seco, umbrales, r.defectos)
	return r


## Los datos de la sesión con la velocidad correcta puesta en sus criterios: la que
## deposita el espesor objetivo con el equipo con que se pintó (boquilla, pomos de caudal y
## de abanico, presión media; core/velocidad_correcta.gd). Devuelve una copia (los criterios
## de la sesión no se tocan, pueden ser los de la práctica en curso). Si los criterios ya
## traen una velocidad correcta (un test la fija a mano), se respeta.
static func con_velocidad_correcta(sesion: DatosSesionEvaluacion, mapa: MapaEspesor) -> DatosSesionEvaluacion:
	if sesion.criterios.velocidad_correcta_m_s > 0.0:
		return sesion
	var boquilla := sesion.boquilla_mm if sesion.boquilla_mm > 0.0 else float(CapasMapa.dato(mapa, "boquilla_mm", 0.0))
	var presion := sesion.presion_bar if sesion.presion_bar > 0.0 else float(CapasMapa.dato(mapa, "presion_aire_bar", 0.0))
	var equipo := EquipoPulverizacion.de_telemetria(sesion.muestras, sesion.pistola, boquilla, maxf(presion, 0.0))
	var criterios := sesion.criterios.duplicate(true) as CriteriosEvaluacion
	criterios.velocidad_correcta_m_s = VelocidadCorrecta.para_criterios(sesion.producto, sesion.pistola, equipo, criterios,
			sesion.ajustes_pintura, sesion.ajustes_pistola)
	var copia := sesion.copiar()
	copia.criterios = criterios
	return copia


## Tipo de mano, húmedo frente a seco y lo que deja ver el fondo. El mapa guarda la película
## húmeda; el seco (lo que mide la nota) es húmedo × sólidos, una vez pasado el oreo.
static func _humedo_y_seco(r: ResultadoEvaluacionCompleto, sesion: DatosSesionEvaluacion, mapa: MapaEspesor,
		seco: PackedFloat32Array, umbrales: Dictionary) -> void:
	var producto := sesion.producto
	r.tipo_mano = str(umbrales["tipo_mano"])
	r.espesor_humedo_medio_um = mapa.espesor_humedo_medio_um()
	r.solidos_volumen_pct = producto.solidos_volumen_pct
	r.tiempo_oreo_s = producto.tiempo_oreo_s
	var umbral := float(CapasMapa.dato(mapa, "umbral_fluido_descuelgue_um", 0.0))
	r.umbral_descuelgue_humedo_um = umbral if umbral > 0.0 else float(umbrales["descuelgue_humedo"])
	# Transparencia: dónde la película pintada aún no tapa del todo el fondo (la misma curva que el
	# material de la pieza, FichaProducto.opacidad).
	var ajustes := sesion.ajustes_pintura if sesion.ajustes_pintura != null else AjustesPintura.por_defecto()
	var area_pintada := 0.0
	var area_transparente := 0.0
	for i in mapa.num_texels():
		var a := mapa.area_m2[i]
		if a <= 0.0 or seco[i] < float(umbrales["sin_cubrir"]):
			continue
		area_pintada += a
		if producto.opacidad_maxima > 0.0 and producto.opacidad(seco[i], ajustes.forma_curva_cubricion) < 0.99 * producto.opacidad_maxima:
			area_transparente += a
	r.porcentaje_transparenta_fondo = 100.0 * area_transparente / area_pintada if area_pintada > 0.0 else 0.0
	r.aviso_tipo_mano = aviso_tipo_mano(producto, sesion.pieza, r.tipo_mano, r.espesor_medio_um)


## Aviso si el espesor medio seco es el del otro tipo de mano: con mano normal, uno dentro de
## la tolerancia de capa fina; con capa fina, uno que llega al mínimo de la mano normal (la
## nota ya lo cuenta como fuera de tolerancia; esto explica por qué). Vacío si cuadra.
static func aviso_tipo_mano(producto: FichaProducto, pieza: FichaPieza, tipo: String, medio_um: float) -> String:
	if not producto.admite_capa_fina() or medio_um <= 0.0:
		return ""
	if tipo == CriteriosEvaluacion.MANO_CAPA_FINA:
		var minimo_normal := pieza.minimo_seco_um(producto) / maxi(producto.manos_recomendadas, 1)
		if medio_um >= minimo_normal and medio_um > producto.capa_fina_max_um:
			return "El espesor medio (%s) es el de una mano normal, no el de una capa fina (%s–%s): ve más deprisa o cierra el caudal." % [
					FormatoEs.um(medio_um), FormatoEs.um(producto.capa_fina_min_um), FormatoEs.um(producto.capa_fina_max_um)]
		return ""
	if medio_um >= producto.capa_fina_min_um and medio_um <= producto.capa_fina_max_um \
			and medio_um < pieza.minimo_seco_um(producto):
		return "El espesor medio (%s) es el de una capa fina (%s–%s), no el de una mano normal (%s–%s)." % [
				FormatoEs.um(medio_um), FormatoEs.um(producto.capa_fina_min_um), FormatoEs.um(producto.capa_fina_max_um),
				FormatoEs.um(pieza.minimo_seco_um(producto)), FormatoEs.um(pieza.maximo_seco_um(producto))]
	return ""


## Con qué equipo se pintó y si era el adecuado para el producto.
static func _equipo(sesion: DatosSesionEvaluacion, mapa: MapaEspesor) -> Dictionary:
	var producto := sesion.producto
	var boquilla := sesion.boquilla_mm if sesion.boquilla_mm > 0.0 else float(CapasMapa.dato(mapa, "boquilla_mm", 0.0))
	if boquilla <= 0.0 and sesion.pistola != null:
		boquilla = sesion.pistola.diametro_boquilla_mm
	var presion := float(CapasMapa.dato(mapa, "presion_aire_bar", -1.0))
	var equipo := {
		"boquilla_mm": boquilla,
		"boquilla_adecuada": producto.boquilla_adecuada(boquilla),
		"boquillas_producto": producto.texto_boquillas(),
		"presion_media_bar": presion,
		"presion_maxima_bar": float(CapasMapa.dato(mapa, "presion_aire_maxima_bar", -1.0)),
		"presion_minima_producto_bar": producto.presion_minima_bar,
		"presion_maxima_producto_bar": producto.presion_maxima_bar,
		"presion_en_rango": presion <= 0.0 or producto.presion_en_rango(presion),
	}
	var usado := EquipoPulverizacion.de_telemetria(sesion.muestras, sesion.pistola)
	equipo["regulacion_caudal"] = usado.regulacion_caudal
	equipo["regulacion_abanico"] = usado.regulacion_abanico
	var seco := CapasMapa.capa(mapa, "pulverizado_seco_um")
	if not seco.is_empty():
		var area_total := 0.0
		var area_seca := 0.0
		for i in mapa.num_texels():
			var a := mapa.area_m2[i]
			if a <= 0.0:
				continue
			area_total += a
			# Más de un 25 % de lo que tiene el texel llegó seco: se nota (mate, arenoso).
			if seco[i] > 0.25 * maxf(mapa.humedo_um[i], 0.001):
				area_seca += a
		equipo["pulverizado_seco_pct"] = 100.0 * area_seca / area_total if area_total > 0.0 else 0.0
	return equipo


static func _identificacion(r: ResultadoEvaluacionCompleto, sesion: DatosSesionEvaluacion) -> void:
	r.id_sesion = sesion.id_sesion
	r.fecha_iso = sesion.fecha_iso if not sesion.fecha_iso.is_empty() else Time.get_datetime_string_from_system()
	r.alumno = sesion.alumno
	r.intento = sesion.intento
	r.modo = sesion.modo
	r.pieza_id = sesion.pieza.id
	r.pieza_nombre = sesion.pieza.nombre
	r.producto_id = sesion.producto.id
	r.producto_nombre = sesion.producto.nombre
	r.pistola_id = sesion.pistola.id
	r.criterios_id = sesion.criterios.id
	r.dificultad_id = sesion.dificultad_id if not sesion.dificultad_id.is_empty() else sesion.criterios.dificultad_id
	r.dificultad_nombre = sesion.dificultad_nombre if not sesion.dificultad_nombre.is_empty() \
			else sesion.criterios.dificultad_nombre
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
			"id": zona["id"],
			"nombre": zona["nombre"],
			"tipo": zona["tipo"],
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
			"num_manos", "pares_solape", "arranques_total", "paradas_total"]:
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
			"mano": pasada.get("mano", 1),
			# −1 = no se pudo comparar con la anterior (primera pasada de la mano, cruzada o
			# sin coincidir).
			"solape_anterior_pct": pasada.get("solape_anterior_pct", -1.0),
		})
	r.pasadas = pasadas
