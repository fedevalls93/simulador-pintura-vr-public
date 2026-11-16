class_name ExportadorInformeSistema
extends RefCounted
## Guarda el informe de un sistema de pintado completo: JSON (todo), CSV (para Excel: una fila
## por dato, con una sección por capa, el conjunto y los errores con su causa) y PNG (mapa de
## calor del espesor total y, aparte, el de cada capa).
##
## Estructura en disco (por defecto carpeta_raiz = "user://informes"), junto a los informes
## normales del alumno (cada capa tiene además su propio informe de intento):
##   <carpeta_raiz>/<alumno>/sistema_<sistema>_<pieza>_<fecha>.json / .csv / .png
##   <carpeta_raiz>/<alumno>/sistema_<sistema>_<pieza>_<fecha>_capa1.png …
## No toca nodos: se puede llamar desde un hilo.

const NOMBRES_TIPO_ERROR := {
	CriteriosSistema.ERROR_ORDEN: "orden de capas",
	CriteriosSistema.ERROR_SECADO_CORTO: "secado corto",
	CriteriosSistema.ERROR_SECADO_LARGO: "secado largo",
	CriteriosSistema.ERROR_CAPA_SIN_APLICAR: "capa sin aplicar",
	CriteriosSistema.ERROR_MANOS_INCOMPLETAS: "manos incompletas",
}


## Exporta JSON, CSV y PNG. Devuelve {"error": Error, "json", "csv", "png", "png_capas": [rutas]}.
static func exportar(r: ResultadoSistema, carpeta_raiz: String = "user://informes") -> Dictionary:
	ExportadorInforme._cerrojo.lock()
	var rutas := _exportar(r, carpeta_raiz)
	ExportadorInforme._cerrojo.unlock()
	return rutas


static func _exportar(r: ResultadoSistema, carpeta_raiz: String) -> Dictionary:
	var carpeta := ExportadorInforme.carpeta_alumno(carpeta_raiz, r.alumno)
	var error := DirAccess.make_dir_recursive_absolute(carpeta)
	if error != OK:
		push_error("ExportadorInformeSistema: no se pudo crear la carpeta '%s' (%s)." % [carpeta, error_string(error)])
		return {"error": error}
	var base := carpeta.path_join("sistema_%s_%s_%s" % [ExportadorInforme.nombre_seguro(r.sistema_id),
			ExportadorInforme.nombre_seguro(r.pieza_id), ExportadorInforme._fecha_compacta(r.fecha_iso)])
	var rutas := {"json": base + ".json", "csv": base + ".csv", "png": base + ".png", "png_capas": []}
	error = ExportadorInforme._escribir(rutas["json"], JSON.stringify(r.a_diccionario(), "\t"))
	if error == OK:
		error = ExportadorInforme._escribir(rutas["csv"], ExportadorInforme.BOM + a_csv(r))
	if error == OK:
		if r.imagen_informe != null:
			error = r.imagen_informe.save_png(rutas["png"])
		else:
			rutas.erase("png")
	if error == OK:
		for k in r.resultados_capa.size():
			var completo := r.resultados_capa[k] as ResultadoEvaluacionCompleto
			if completo == null:
				continue
			if completo.imagen_informe == null and completo.mapa != null:
				completo.imagen_informe = MapaCalor.generar(completo.mapa, completo.espesor_seco_um,
						ExportadorInforme.umbrales_de(completo), completo.defectos)
			if completo.imagen_informe == null:
				continue
			var ruta_capa := "%s_capa%d.png" % [base, k + 1]
			error = completo.imagen_informe.save_png(ruta_capa)
			if error != OK:
				break
			(rutas["png_capas"] as Array).append(ruta_capa)
	rutas["error"] = error
	if error != OK:
		push_error("ExportadorInformeSistema: no se pudo guardar el informe en '%s' (%s)." % [carpeta, error_string(error)])
	return rutas


## Informe en CSV: una fila por dato (apartado; dato; valor; unidad).
static func a_csv(r: ResultadoSistema) -> String:
	var filas: Array = [["apartado", "dato", "valor", "unidad"]]
	_fila(filas, "identificación", "alumno", r.alumno)
	_fila(filas, "identificación", "modo", ExportadorInforme.nombre_modo(r.modo))
	_fila(filas, "identificación", "fecha", r.fecha_iso)
	_fila(filas, "identificación", "pieza", "%s (%s)" % [r.pieza_nombre, r.pieza_id])
	_fila(filas, "identificación", "sistema", "%s (%s)" % [r.sistema_nombre, r.sistema_id])
	_fila(filas, "identificación", "dificultad", r.dificultad_nombre if not r.dificultad_nombre.is_empty() else "—")
	_fila(filas, "identificación", "sesión", r.id_sesion)
	_fila(filas, "nota", "nota del sistema", r.nota, "sobre %s" % FormatoEs.num(r.nota_maxima, 0))
	_fila(filas, "nota", "nivel", r.nivel)
	_fila(filas, "nota", "nota de las capas (media ponderada)", r.nota_capas, "sobre %s" % FormatoEs.num(r.nota_maxima, 0))
	_fila(filas, "nota", "nota del conjunto (espesor total)", r.nota_conjunto, "sobre %s" % FormatoEs.num(r.nota_maxima, 0))
	_fila(filas, "nota", "puntos restados por orden y secado", r.puntos_errores, "puntos")
	_fila(filas, "nota", "factor del nivel para orden y secado", r.factor_orden_tiempos,
			"(0 = solo avisa)" if r.factor_orden_tiempos <= 0.0 else "")
	for k in r.descuentos.size():
		var d: Dictionary = r.descuentos[k]
		_fila(filas, "descuento %d" % (k + 1), str(d["apartado"]).replace("_", " "),
				"−%s puntos: %s" % [FormatoEs.num(float(d["puntos"]), 2), d["motivo"]])
	for c: Dictionary in r.capas:
		var apartado := "capa %d: %s" % [int(c["indice"]) + 1, c["nombre"]]
		_fila(filas, apartado, "producto", "%s (%s)" % [c["producto_nombre"], c["producto_id"]])
		_fila(filas, apartado, "aplicada", "sí (en %d.º lugar)" % int(c["orden_aplicacion"]) if bool(c["aplicada"]) else "no")
		_fila(filas, apartado, "manos dadas", "%d de %d" % [int(c["manos_dadas"]), int(c["manos"])])
		_fila(filas, apartado, "espesor seco objetivo", float(c["objetivo_um"]), "µm")
		_fila(filas, apartado, "tolerancia", "%s–%s" % [FormatoEs.num(float(c["minimo_um"]), 1), FormatoEs.num(float(c["maximo_um"]), 1)], "µm")
		_fila(filas, apartado, "espesor seco medio", float(c["espesor_medio_um"]), "µm")
		_fila(filas, apartado, "en tolerancia", float(c["en_tolerancia_pct"]), "%")
		_fila(filas, apartado, "falta de cubrición", float(c["sin_cubrir_pct"]), "%")
		_fila(filas, apartado, "nota de la capa", float(c["nota"]), "sobre %s" % FormatoEs.num(r.nota_maxima, 0))
		_fila(filas, apartado, "peso en la nota", float(c["peso"]))
		_fila(filas, apartado, "informe de la capa", str(c["informe"]))
	var t := r.conjunto
	_fila(filas, "conjunto", "espesor total objetivo", float(t.get("objetivo_um", 0.0)), "µm")
	_fila(filas, "conjunto", "tolerancia", "%s–%s" % [FormatoEs.num(float(t.get("minimo_um", 0.0)), 1),
			FormatoEs.num(float(t.get("maximo_um", 0.0)), 1)], "µm")
	_fila(filas, "conjunto", "espesor total medio", float(t.get("medio_um", 0.0)), "µm")
	_fila(filas, "conjunto", "desviación", float(t.get("desviacion_um", 0.0)), "µm")
	_fila(filas, "conjunto", "mínimo", float(t.get("minimo_medido_um", 0.0)), "µm")
	_fila(filas, "conjunto", "máximo", float(t.get("maximo_medido_um", 0.0)), "µm")
	_fila(filas, "conjunto", "en tolerancia", float(t.get("en_tolerancia_pct", 0.0)), "%")
	_fila(filas, "conjunto", "falta de cubrición", float(t.get("sin_cubrir_pct", 0.0)), "%")
	_fila(filas, "conjunto", "bajo espesor", float(t.get("bajo_pct", 0.0)), "%")
	_fila(filas, "conjunto", "sobrecargado", float(t.get("sobrecargado_pct", 0.0)), "%")
	_fila(filas, "conjunto", "uniformidad", 100.0 * float(t.get("uniformidad", 0.0)), "%")
	for zona: Dictionary in t.get("zonas", []):
		_fila(filas, "conjunto: zona %s" % zona["nombre"], "medio", float(zona["medio_um"]), "µm")
		_fila(filas, "conjunto: zona %s" % zona["nombre"], "en tolerancia", float(zona["en_tolerancia_pct"]), "%")
	for k in r.errores.size():
		var e: Dictionary = r.errores[k]
		var apartado := "error %d: %s" % [k + 1, NOMBRES_TIPO_ERROR.get(str(e["tipo"]), str(e["tipo"]))]
		_fila(filas, apartado, "qué pasó", str(e["texto"]))
		_fila(filas, apartado, "causa / riesgo", str(e.get("causa", "")))
		_fila(filas, apartado, "puntos restados", float(e.get("puntos", 0.0)),
				"(solo aviso en este nivel)" if bool(e.get("solo_aviso", false)) else "puntos")
		if str(e.get("entre", "")) != "":
			_fila(filas, apartado, "entre", "manos" if e["entre"] == VentanaRepintado.ENTRE_MANOS else "capas")
			_fila(filas, apartado, "dejado secar", VentanaRepintado.texto_tiempo(float(e["secado_s"])))
			_fila(filas, apartado, "ventana de la ficha", VentanaRepintado.texto(Vector2(float(e["minimo_s"]), float(e["maximo_s"]))))
	var lineas := PackedStringArray()
	for campos: Array in filas:
		lineas.append(ExportadorInforme._linea_csv(campos))
	return "\n".join(lineas) + "\n"


static func _fila(filas: Array, apartado: String, dato: String, valor: Variant, unidad: String = "") -> void:
	ExportadorInforme._fila(filas, apartado, dato, valor, unidad)
