class_name ExportadorInforme
extends RefCounted
## Guarda el informe de una práctica: JSON (datos completos), CSV (para abrir
## en Excel) y PNG (mapa de calor con leyenda), y lo apunta en el histórico del
## alumno.
##
## Estructura en disco (por defecto carpeta_raiz = "user://informes"):
##   <carpeta_raiz>/<alumno>/historial.csv                 una fila por intento
##   <carpeta_raiz>/<alumno>/intento_003_<pieza>_<fecha>.json / .csv / .png
## "user://" en el Mac es ~/Library/Application Support/Godot/app_userdata/<proyecto>/
## y en Windows %APPDATA%\Godot\app_userdata\<proyecto>\ (ver docs/evaluacion.md).
##
## Los CSV usan ";" como separador y coma decimal, como espera Excel en español,
## y empiezan con BOM para que Excel lea bien las tildes.

const NOMBRE_HISTORIAL := "historial.csv"
const BOM := "﻿"
const SEPARADOR := ";"
## Nombres legibles de los apartados de la nota.
const NOMBRES_APARTADOS := {
	"espesor": "espesor", "uniformidad": "uniformidad", "tecnica": "técnica",
	"eficiencia": "eficiencia", "defectos": "defectos", "distancia": "distancia",
	"velocidad": "velocidad", "angulo": "ángulo", "solape": "solape", "gatillo": "gatillo",
	"chorreras": "descuelgues con caída", "tope": "nota limitada",
}
const COLUMNAS_HISTORIAL := [
	"intento", "fecha", "pieza", "producto", "nota", "nota_maxima", "nivel", "espesor_medio_um",
	"en_tolerancia_pct", "sin_cubrir_pct", "sobrecargado_pct", "distancia_media_cm",
	"velocidad_media_m_s", "angulo_medio_grados", "solape_medio_pct", "eficiencia_pct",
	"pintura_emitida_ml", "defectos", "informe", "modo", "dificultad", "chorreras", "puntos_chorreras",
	"coste_ahorrado_eur", "cov_ahorrado_g", "tipo_mano", "espesor_humedo_medio_um",
]
## Cómo se escribe el modo en los informes.
const NOMBRES_MODOS := {
	"aprendizaje": "aprendizaje (con ayudas)",
	"examen": "examen (sin ayudas)",
	"tutorial": "tutorial",
}

## Un informe cada vez: exportar() se puede llamar desde un hilo (RegistroSesion
## evalúa en segundo plano) y el histórico de un alumno no se debe escribir a la vez
## desde dos sitios.
static var _cerrojo := Mutex.new()


## Exporta los tres ficheros y añade la fila al histórico. Si r.intento es 0,
## se le asigna el siguiente al último del histórico.
## Devuelve {"error": Error, "json", "csv", "png", "historial": rutas}.
## No toca nodos: se puede llamar desde un hilo.
static func exportar(r: ResultadoEvaluacionCompleto, carpeta_raiz: String = "user://informes") -> Dictionary:
	_cerrojo.lock()
	var rutas := _exportar(r, carpeta_raiz)
	_cerrojo.unlock()
	return rutas


static func _exportar(r: ResultadoEvaluacionCompleto, carpeta_raiz: String) -> Dictionary:
	var carpeta := carpeta_alumno(carpeta_raiz, r.alumno)
	var error := DirAccess.make_dir_recursive_absolute(carpeta)
	if error != OK:
		push_error("ExportadorInforme: no se pudo crear la carpeta '%s' (%s)." % [carpeta, error_string(error)])
		return {"error": error}
	if r.intento <= 0:
		r.intento = siguiente_intento(carpeta_raiz, r.alumno)
	var base := carpeta.path_join("intento_%03d_%s_%s" % [r.intento, nombre_seguro(r.pieza_id), _fecha_compacta(r.fecha_iso)])
	var rutas := {
		"json": base + ".json",
		"csv": base + ".csv",
		"png": base + ".png",
		"historial": carpeta.path_join(NOMBRE_HISTORIAL),
	}
	error = _escribir(rutas["json"], JSON.stringify(r.a_diccionario(), "\t"))
	if error == OK:
		error = _escribir(rutas["csv"], BOM + a_csv(r))
	if error == OK:
		if r.imagen_informe == null and r.mapa != null:
			r.imagen_informe = MapaCalor.generar(r.mapa, r.espesor_seco_um, umbrales_de(r), r.defectos)
		if r.imagen_informe != null:
			error = r.imagen_informe.save_png(rutas["png"])
		else:
			rutas.erase("png")
	if error == OK:
		error = _anadir_historial(rutas["historial"], r, String(rutas["json"]).get_file())
	rutas["error"] = error
	if error != OK:
		push_error("ExportadorInforme: no se pudo guardar el informe en '%s' (%s)." % [carpeta, error_string(error)])
	return rutas


## Umbrales de espesor del resultado, con el formato de MetricasEspesor.umbrales().
static func umbrales_de(r: ResultadoEvaluacionCompleto) -> Dictionary:
	return {
		"objetivo": r.espesor_objetivo_um,
		"minimo": r.espesor_tolerancia_min_um,
		"maximo": r.espesor_tolerancia_max_um,
		"sin_cubrir": r.umbral_sin_cubrir_um,
		"descuelgue": r.umbral_descuelgue_um,
	}


static func carpeta_alumno(carpeta_raiz: String, alumno: String) -> String:
	return carpeta_raiz.path_join(nombre_seguro(alumno))


## Nombre válido para carpeta o fichero: minúsculas, sin tildes, "_" en vez de
## espacios y símbolos. "María José Núñez" -> "maria_jose_nunez".
static func nombre_seguro(texto: String) -> String:
	var cambios := {"á": "a", "à": "a", "ä": "a", "â": "a", "é": "e", "è": "e", "ë": "e", "ê": "e",
		"í": "i", "ì": "i", "ï": "i", "î": "i", "ó": "o", "ò": "o", "ö": "o", "ô": "o",
		"ú": "u", "ù": "u", "ü": "u", "û": "u", "ñ": "n", "ç": "c", "·": "_"}
	var resultado := ""
	var guion_previo := true
	for caracter in texto.strip_edges().to_lower():
		var c: String = cambios.get(caracter, caracter)
		var valido := (c >= "a" and c <= "z") or (c >= "0" and c <= "9")
		if valido:
			resultado += c
			guion_previo = false
		elif not guion_previo:
			resultado += "_"
			guion_previo = true
	resultado = resultado.trim_suffix("_")
	return resultado if not resultado.is_empty() else "sin_nombre"


## Intentos guardados de un alumno (una entrada por fila del histórico, con las
## claves de COLUMNAS_HISTORIAL y los valores como texto).
static func leer_historial(carpeta_raiz: String, alumno: String) -> Array[Dictionary]:
	var filas: Array[Dictionary] = []
	var ruta := carpeta_alumno(carpeta_raiz, alumno).path_join(NOMBRE_HISTORIAL)
	if not FileAccess.file_exists(ruta):
		return filas
	var fichero := FileAccess.open(ruta, FileAccess.READ)
	if fichero == null:
		return filas
	var cabecera := PackedStringArray()
	while not fichero.eof_reached():
		var linea := fichero.get_line().trim_prefix(BOM)
		if linea.strip_edges().is_empty():
			continue
		var campos := _partir_csv(linea)
		if cabecera.is_empty():
			cabecera = campos
			continue
		var fila := {}
		for k in mini(cabecera.size(), campos.size()):
			fila[cabecera[k]] = campos[k]
		filas.append(fila)
	return filas


## Número del próximo intento del alumno (1 si no tiene ninguno).
static func siguiente_intento(carpeta_raiz: String, alumno: String) -> int:
	var maximo := 0
	for fila: Dictionary in leer_historial(carpeta_raiz, alumno):
		maximo = maxi(maximo, String(fila.get("intento", "0")).to_int())
	return maximo + 1


## Informe en CSV: una fila por dato (apartado; dato; valor; unidad).
static func a_csv(r: ResultadoEvaluacionCompleto) -> String:
	var filas: Array = [["apartado", "dato", "valor", "unidad"]]
	_fila(filas, "identificación", "alumno", r.alumno)
	_fila(filas, "identificación", "intento", r.intento)
	_fila(filas, "identificación", "modo", nombre_modo(r.modo))
	_fila(filas, "identificación", "fecha", r.fecha_iso)
	_fila(filas, "identificación", "pieza", "%s (%s)" % [r.pieza_nombre, r.pieza_id])
	_fila(filas, "identificación", "producto", "%s (%s)" % [r.producto_nombre, r.producto_id])
	_fila(filas, "identificación", "pistola", r.pistola_id)
	_fila(filas, "identificación", "criterios", r.criterios_id)
	_fila(filas, "identificación", "dificultad", r.dificultad_nombre if not r.dificultad_nombre.is_empty() else "—")
	_fila(filas, "identificación", "tipo de mano", CriteriosEvaluacion.nombre_tipo_mano(r.tipo_mano))
	_fila(filas, "identificación", "sesión", r.id_sesion)
	_fila(filas, "identificación", "duración", r.duracion_s, "s")
	_fila(filas, "nota", "nota", r.nota, "sobre %s" % FormatoEs.num(r.nota_maxima, 0))
	_fila(filas, "nota", "nivel", r.nivel)
	if not r.motivo_tope_nota.is_empty():
		_fila(filas, "nota", "nota limitada", r.motivo_tope_nota)
	for clave: String in r.puntuaciones_parciales:
		_fila(filas, "nota", "puntuación %s" % NOMBRES_APARTADOS.get(clave, clave), 100.0 * float(r.puntuaciones_parciales[clave]), "%")
	for clave: String in r.puntuaciones_tecnica:
		_fila(filas, "nota", "puntuación técnica: %s" % NOMBRES_APARTADOS.get(clave, clave), 100.0 * float(r.puntuaciones_tecnica[clave]), "%")
	for k in r.descuentos.size():
		var d: Dictionary = r.descuentos[k]
		var que := String(NOMBRES_APARTADOS.get(str(d["apartado"]), str(d["apartado"])))
		if not str(d.get("parte", "")).is_empty():
			que += ": " + String(NOMBRES_APARTADOS.get(str(d["parte"]), str(d["parte"]).replace("_", " ")))
		_fila(filas, "descuento %d" % (k + 1), que, "−%s puntos: %s" % [FormatoEs.num(float(d["puntos"]), 2), d["motivo"]])
	_fila(filas, "especificación", "tipo de mano evaluada", CriteriosEvaluacion.nombre_tipo_mano(r.tipo_mano))
	if not r.aviso_tipo_mano.is_empty():
		_fila(filas, "especificación", "aviso", r.aviso_tipo_mano)
	_fila(filas, "especificación", "espesor seco objetivo", r.espesor_objetivo_um, "µm")
	_fila(filas, "especificación", "tolerancia mínima", r.espesor_tolerancia_min_um, "µm")
	_fila(filas, "especificación", "tolerancia máxima", r.espesor_tolerancia_max_um, "µm")
	_fila(filas, "especificación", "umbral falta de cubrición", r.umbral_sin_cubrir_um, "µm")
	_fila(filas, "especificación", "umbral descuelgue (seco, referencia del mapa)", r.umbral_descuelgue_um, "µm")
	_fila(filas, "especificación", "umbral descuelgue (película húmeda por mano, en vertical)", r.umbral_descuelgue_humedo_um, "µm")
	_fila(filas, "húmedo y seco", "espesor húmedo medio depositado", r.espesor_humedo_medio_um, "µm")
	_fila(filas, "húmedo y seco", "sólidos en volumen", r.solidos_volumen_pct, "%")
	_fila(filas, "húmedo y seco", "espesor seco medio (tras el oreo)", r.espesor_medio_um, "µm")
	_fila(filas, "húmedo y seco", "oreo del producto", r.tiempo_oreo_s / 60.0, "min")
	_fila(filas, "húmedo y seco", "pieza que aún deja ver el fondo", r.porcentaje_transparenta_fondo, "%")
	_fila(filas, "espesor", "medio", r.espesor_medio_um, "µm")
	_fila(filas, "espesor", "desviación", r.espesor_desviacion_um, "µm")
	_fila(filas, "espesor", "mínimo", r.espesor_minimo_um, "µm")
	_fila(filas, "espesor", "máximo", r.espesor_maximo_um, "µm")
	_fila(filas, "espesor", "en tolerancia", r.porcentaje_en_tolerancia, "%")
	_fila(filas, "espesor", "en tolerancia (ponderado por zonas)", r.porcentaje_en_tolerancia_ponderado, "%")
	_fila(filas, "espesor", "falta de cubrición", r.porcentaje_sin_cubrir, "%")
	_fila(filas, "espesor", "bajo espesor", r.porcentaje_bajo_espesor, "%")
	_fila(filas, "espesor", "sobrecargado", r.porcentaje_sobrecargado, "%")
	_fila(filas, "espesor", "descuelgue", r.porcentaje_descuelgue, "%")
	for zona: Dictionary in r.zonas:
		var apartado := "zona %s%s" % [zona["nombre"], " (crítica)" if bool(zona["critica"]) else ""]
		_fila(filas, apartado, "id", zona.get("id", ""))
		_fila(filas, apartado, "peso", zona["peso"])
		_fila(filas, apartado, "área", zona["area_pct"], "%")
		_fila(filas, apartado, "medio", zona["medio_um"], "µm")
		_fila(filas, apartado, "desviación", zona["desviacion_um"], "µm")
		_fila(filas, apartado, "mínimo", zona["minimo_um"], "µm")
		_fila(filas, apartado, "máximo", zona["maximo_um"], "µm")
		_fila(filas, apartado, "en tolerancia", zona["en_tolerancia_pct"], "%")
		_fila(filas, apartado, "falta de cubrición", zona["sin_cubrir_pct"], "%")
		_fila(filas, apartado, "bajo espesor", zona["bajo_pct"], "%")
		_fila(filas, apartado, "sobrecargado", zona["sobrecargado_pct"], "%")
	var t := r.tecnica
	_fila(filas, "técnica", "tiempo pulverizando", t.get("tiempo_pulverizando_s", 0.0), "s")
	_fila(filas, "técnica", "tiempo pulverizando sobre la pieza", t.get("tiempo_sobre_pieza_s", 0.0), "s")
	_fila(filas, "técnica", "distancia media", r.distancia_media_m * 100.0, "cm")
	_fila(filas, "técnica", "distancia desviación", r.distancia_desviacion_m * 100.0, "cm")
	_fila(filas, "técnica", "tiempo a distancia óptima", t.get("distancia_pct_optimo", 0.0), "%")
	_fila(filas, "técnica", "tiempo a distancia aceptable", t.get("distancia_pct_aceptable", 0.0), "%")
	if r.velocidad_correcta_m_s > 0.0:
		_fila(filas, "técnica", "velocidad correcta con este equipo", r.velocidad_correcta_m_s, "m/s")
		_fila(filas, "técnica", "ventana de velocidad óptima", "%s–%s m/s (± %s)" % [
				FormatoEs.num(r.velocidad_optima_min_m_s(), 2), FormatoEs.num(r.velocidad_optima_max_m_s(), 2),
				FormatoEs.pct(r.velocidad_tolerancia_pct)])
	_fila(filas, "técnica", "velocidad media", r.velocidad_media_m_s, "m/s")
	_fila(filas, "técnica", "velocidad desviación", r.velocidad_desviacion_m_s, "m/s")
	_fila(filas, "técnica", "tiempo a velocidad óptima", t.get("velocidad_pct_optimo", 0.0), "%")
	_fila(filas, "técnica", "ángulo medio", r.angulo_medio_grados, "grados")
	_fila(filas, "técnica", "ángulo desviación", t.get("angulo_desviacion_grados", 0.0), "grados")
	_fila(filas, "técnica", "tiempo con ángulo correcto", t.get("angulo_pct_correcto", 0.0), "%")
	_fila(filas, "técnica", "pasadas", t.get("num_pasadas", 0))
	_fila(filas, "técnica", "manos", t.get("num_manos", 0))
	_fila(filas, "técnica", "solape medio", r.solape_medio_pct, "%")
	_fila(filas, "técnica", "solape desviación", t.get("solape_desviacion_pct", 0.0), "%")
	_fila(filas, "técnica", "solapes correctos", t.get("solape_pct_correcto", 0.0), "%")
	_fila(filas, "técnica", "arranques del gatillo", t.get("arranques_total", 0))
	_fila(filas, "técnica", "arranques encima de la pieza", r.arranques_sobre_pieza)
	_fila(filas, "técnica", "paradas del gatillo", t.get("paradas_total", 0))
	_fila(filas, "técnica", "paradas encima de la pieza", r.paradas_sobre_pieza)
	for k in r.pasadas.size():
		var p: Dictionary = r.pasadas[k]
		var solape: float = p["solape_anterior_pct"]
		_fila(filas, "pasada %d" % (k + 1), "resumen", "mano %d; %s–%s s; %s; a %s; %s; %s; solape %s" % [
			int(p.get("mano", 1)), FormatoEs.num(float(p["inicio_s"]), 1), FormatoEs.num(float(p["fin_s"]), 1),
			FormatoEs.cm(float(p["longitud_m"])), FormatoEs.cm(float(p["distancia_media_m"])),
			FormatoEs.m_s(float(p["velocidad_media_m_s"])), FormatoEs.grados(float(p["angulo_medio_grados"])),
			FormatoEs.pct(solape) if solape >= 0.0 else "—"])
	_fila(filas, "consumo", "pintura emitida", r.pintura_emitida_ml, "ml")
	_fila(filas, "consumo", "pintura depositada", r.pintura_depositada_ml, "ml")
	_fila(filas, "consumo", "eficiencia de transferencia", r.eficiencia_transferencia * 100.0, "%")
	_fila(filas, "descuelgues con caída", "número", int(r.chorreras.get("numero", 0)))
	_fila(filas, "descuelgues con caída", "la más larga", float(r.chorreras.get("longitud_maxima_m", 0.0)) * 100.0, "cm")
	_fila(filas, "descuelgues con caída", "puntos restados", float(r.chorreras.get("puntos", 0.0)), "puntos")
	var e := r.equipo
	if not e.is_empty():
		_fila(filas, "equipo", "boquilla", float(e.get("boquilla_mm", 0.0)), "mm")
		_fila(filas, "equipo", "boquilla adecuada", "sí" if bool(e.get("boquilla_adecuada", true)) else
				"no (el producto pide %s)" % str(e.get("boquillas_producto", "")))
		if float(e.get("presion_media_bar", -1.0)) > 0.0:
			_fila(filas, "equipo", "presión media", float(e["presion_media_bar"]), "bar")
			_fila(filas, "equipo", "presión en el rango del producto", "sí" if bool(e.get("presion_en_rango", true)) else
					"no (%s–%s bar)" % [FormatoEs.num(float(e.get("presion_minima_producto_bar", 0.0)), 1),
					FormatoEs.num(float(e.get("presion_maxima_producto_bar", 0.0)), 1)])
		if e.has("pulverizado_seco_pct"):
			_fila(filas, "equipo", "pieza con pulverizado seco", float(e["pulverizado_seco_pct"]), "%")
	_filas_rutina(filas, r)
	var a := r.ahorro
	if not a.is_empty():
		_fila(filas, "ahorro", "tiempo de la práctica real", float(a.get("tiempo_real_min", 0.0)), "min")
		_fila(filas, "ahorro", "pintura (mezcla mínima incluida)", float(a.get("pintura_real_ml", 0.0)), "ml")
		_fila(filas, "ahorro", "pintura tirada al reiniciar la mezcla", float(a.get("pintura_tirada_ml", 0.0)), "ml")
		_fila(filas, "ahorro", "disolvente de limpieza", float(a.get("disolvente_ml", 0.0)), "ml")
		_fila(filas, "ahorro", "coste", float(a.get("coste_eur", 0.0)), "€")
		_fila(filas, "ahorro", "COV no emitidos", float(a.get("cov_g", 0.0)), "g")
	for k in r.defectos.size():
		var d: Dictionary = r.defectos[k]
		_fila(filas, "defecto %d" % (k + 1), String(d["tipo"]), d.get("descripcion", d["causa"]))
		_fila(filas, "defecto %d" % (k + 1), "severidad", 100.0 * float(d["severidad"]), "%")
	for k in r.recomendaciones.size():
		_fila(filas, "recomendación %d" % (k + 1), "", r.recomendaciones[k])
	var lineas := PackedStringArray()
	for campos: Array in filas:
		lineas.append(_linea_csv(campos))
	return "\n".join(lineas) + "\n"


## Filas de la rutina de preparación (mesa de la fase 3d): una por dato de cada paso, con el apartado «rutina». Sin nada si no se pidió.
static func _filas_rutina(filas: Array, r: ResultadoEvaluacionCompleto) -> void:
	var rutina := r.rutina
	if rutina.is_empty() or not bool(rutina.get("pedida", false)):
		return
	_fila(filas, "rutina", "temperatura del taller", float(rutina.get("temperatura_taller_c", 0.0)), "°C")
	_fila(filas, "rutina", "sin descuento en este nivel", "sí" if bool(rutina.get("sin_descuento", false)) else "no")
	var pasos: Dictionary = rutina.get("pasos", {})
	var mezcla: Dictionary = pasos.get("mezcla", {})
	if not mezcla.is_empty():
		_fila(filas, "rutina: mezcla", "base", float(mezcla.get("base_ml", 0.0)), "ml")
		_fila(filas, "rutina: mezcla", "endurecedor", float(mezcla.get("endurecedor_ml", 0.0)), "ml")
		_fila(filas, "rutina: mezcla", "diluyente", float(mezcla.get("diluyente_ml", 0.0)), "ml")
		_fila(filas, "rutina: mezcla", "derramado", float(mezcla.get("derramado_ml", 0.0)), "ml")
		_fila(filas, "rutina: mezcla", "relación (la ficha pide %s)" % str(mezcla.get("relacion_ficha", "")), str(mezcla.get("relacion", "")))
		_fila(filas, "rutina: mezcla", "diluyente sobre base + endurecedor", float(mezcla.get("diluyente_pct", 0.0)), "%")
		_fila(filas, "rutina: mezcla", "viscosidad de la mezcla", float(mezcla.get("viscosidad_s", 0.0)), "s (copa Ford 4)")
		var rango: Array = mezcla.get("viscosidad_ficha_s", [0.0, 0.0])
		_fila(filas, "rutina: mezcla", "viscosidad que pide la ficha", "%s–%s" % [FormatoEs.num(float(rango[0]), 0), FormatoEs.num(float(rango[1]), 0)], "s")
		_fila(filas, "rutina: mezcla", "viscosidad frente a la ficha", str(mezcla.get("viscosidad_estado", "")))
	var viscosidad: Dictionary = pasos.get("viscosidad", {})
	if not viscosidad.is_empty():
		_fila(filas, "rutina: viscosidad", "medida con la copa", "sí" if bool(viscosidad.get("medida", false)) else "no")
		if bool(viscosidad.get("medida", false)):
			_fila(filas, "rutina: viscosidad", "medido", float(viscosidad.get("medido_s", 0.0)), "s")
			_fila(filas, "rutina: viscosidad", "tenía de verdad", float(viscosidad.get("real_s", 0.0)), "s")
			_fila(filas, "rutina: viscosidad", "medida válida", "sí" if bool(viscosidad.get("valida", false)) else "no: %s" % str(viscosidad.get("motivo", "")))
		_fila(filas, "rutina: viscosidad", "en el vaso de recogida sin devolver a la mezcla", float(viscosidad.get("recogida_sin_devolver_ml", 0.0)), "ml")
		_fila(filas, "rutina: viscosidad", "devuelto a la mezcla", float(viscosidad.get("devuelto_a_la_mezcla_ml", 0.0)), "ml")
		_fila(filas, "rutina: viscosidad", "rebosado de la copa a la bandeja", float(viscosidad.get("rebosado_ml", 0.0)), "ml")
	var reinicio: Dictionary = pasos.get("reinicio", {})
	if not reinicio.is_empty():
		_fila(filas, "rutina: mezcla", "veces que se empezó de nuevo", int(reinicio.get("veces", 0)))
		_fila(filas, "rutina: mezcla", "tirado al empezar de nuevo", float(reinicio.get("tirado_ml", 0.0)), "ml")
	var purga: Dictionary = pasos.get("purga", {})
	if not purga.is_empty():
		_fila(filas, "rutina: purga", "purgada en el cubo", "sí" if bool(purga.get("hecha", false)) else "no")
		_fila(filas, "rutina: purga", "tiempo en el cubo", float(purga.get("segundos", 0.0)), "s")
		_fila(filas, "rutina: purga", "pintura al cubo", float(purga.get("ml", 0.0)), "ml")
		_fila(filas, "rutina: purga", "pintura fuera del cubo", float(purga.get("fuera_del_cubo_ml", 0.0)), "ml")
		_fila(filas, "rutina: purga", "residuo de la pistola (0 = purgada)", float(purga.get("residuo", 0.0)))
		_fila(filas, "rutina: purga", "tiempo que hace falta", float(purga.get("necesarios_s", 0.0)), "s")
		_fila(filas, "rutina: purga", "la pistola venía sin limpiar", "sí" if bool(purga.get("sin_limpiar", false)) else "no")
	var limpieza: Dictionary = pasos.get("limpieza", {})
	if not limpieza.is_empty():
		_fila(filas, "rutina: limpieza", "pistola limpiada con el trapo", "sí" if bool(limpieza.get("trapo", false)) else "no")
		_fila(filas, "rutina: limpieza", "frotado", float(limpieza.get("frotado_m", 0.0)), "m")
		_fila(filas, "rutina: limpieza", "boquilla limpiada", "sí" if bool(limpieza.get("boquilla", false)) else "no")
		_fila(filas, "rutina: limpieza", "giro de la boquilla", float(limpieza.get("giro_grados", 0.0)), "°")
	var probeta: Dictionary = pasos.get("probeta", {})
	if not probeta.is_empty():
		_fila(filas, "rutina: probeta", "prueba de abanico hecha", "sí" if bool(probeta.get("hecha", false)) else "no")
		_fila(filas, "rutina: probeta", "veces", int(probeta.get("veces", 0)))
		_fila(filas, "rutina: probeta", "boquilla sucia", "sí" if bool(probeta.get("boquilla_sucia", false)) else "no")
		_fila(filas, "rutina: probeta", "asimetría del abanico", float(probeta.get("asimetria", 0.0)))
	var deposito: Dictionary = pasos.get("deposito", {})
	if not deposito.is_empty():
		_fila(filas, "rutina: depósito", "mezcla que pasó al depósito", float(deposito.get("ml", 0.0)), "ml")
		_fila(filas, "rutina: depósito", "pintura que pedía la pieza (estimada)", float(deposito.get("necesaria_ml", 0.0)), "ml")
		_fila(filas, "rutina: depósito", "rellenos", (deposito.get("rellenos", []) as Array).size())
		_fila(filas, "rutina: depósito", "tiempo sin pintura con el gatillo apretado", float(deposito.get("segundos_sin_pintura", 0.0)), "s")
	var avisos: Array = rutina.get("avisos", [])
	for k in avisos.size():
		_fila(filas, "rutina: aviso %d" % (k + 1), "", str(avisos[k]))


## Modo legible ("examen (sin ayudas)"…); "desconocido" si no se sabe.
static func nombre_modo(modo: String) -> String:
	if modo.is_empty():
		return "desconocido"
	return NOMBRES_MODOS.get(modo, modo)


static func _fila(filas: Array, apartado: String, dato: String, valor: Variant, unidad: String = "") -> void:
	filas.append([apartado, dato, _valor_csv(valor), unidad])


static func _anadir_historial(ruta: String, r: ResultadoEvaluacionCompleto, nombre_informe: String) -> Error:
	var nuevo := not FileAccess.file_exists(ruta)
	if not nuevo:
		_actualizar_cabecera_historial(ruta)
	var fichero := FileAccess.open(ruta, FileAccess.WRITE if nuevo else FileAccess.READ_WRITE)
	if fichero == null:
		return FileAccess.get_open_error()
	if nuevo:
		fichero.store_string(BOM + _linea_csv(COLUMNAS_HISTORIAL) + "\n")
	else:
		fichero.seek_end()
	var valores := [
		r.intento, r.fecha_iso, r.pieza_id, r.producto_id, r.nota, r.nota_maxima, r.nivel,
		r.espesor_medio_um, r.porcentaje_en_tolerancia, r.porcentaje_sin_cubrir, r.porcentaje_sobrecargado,
		r.distancia_media_m * 100.0, r.velocidad_media_m_s, r.angulo_medio_grados, r.solape_medio_pct,
		r.eficiencia_transferencia * 100.0, r.pintura_emitida_ml, r.defectos.size(), nombre_informe,
		r.modo, r.dificultad_nombre, int(r.chorreras.get("numero", 0)), float(r.chorreras.get("puntos", 0.0)),
		float(r.ahorro.get("coste_eur", 0.0)), float(r.ahorro.get("cov_g", 0.0)),
		CriteriosEvaluacion.nombre_tipo_mano(r.tipo_mano), r.espesor_humedo_medio_um,
	]
	var campos: Array = []
	for valor: Variant in valores:
		campos.append(_valor_csv(valor))
	fichero.store_string(_linea_csv(campos) + "\n")
	return OK


## Un histórico de una versión anterior no tiene todas las columnas (p. ej. "modo"):
## se le pone la cabecera de ahora. Las filas antiguas quedan con esas columnas vacías.
static func _actualizar_cabecera_historial(ruta: String) -> void:
	var texto := FileAccess.get_file_as_string(ruta)
	var fin_cabecera := texto.find("\n")
	var cabecera := texto.left(fin_cabecera if fin_cabecera >= 0 else texto.length()).trim_prefix(BOM).strip_edges()
	var nueva := _linea_csv(COLUMNAS_HISTORIAL)
	if cabecera == nueva:
		return
	var resto := texto.substr(fin_cabecera + 1) if fin_cabecera >= 0 else ""
	_escribir(ruta, BOM + nueva + "\n" + resto)


static func _escribir(ruta: String, contenido: String) -> Error:
	var fichero := FileAccess.open(ruta, FileAccess.WRITE)
	if fichero == null:
		return FileAccess.get_open_error()
	fichero.store_string(contenido)
	return OK


## Números con coma decimal (2 decimales); el resto, como texto.
static func _valor_csv(valor: Variant) -> String:
	match typeof(valor):
		TYPE_FLOAT:
			return FormatoEs.num(valor, 2)
		TYPE_INT:
			return str(valor)
		TYPE_BOOL:
			return "sí" if valor else "no"
	return str(valor)


static func _linea_csv(campos: Array) -> String:
	var partes := PackedStringArray()
	for campo: Variant in campos:
		var texto := str(campo)
		if texto.contains(SEPARADOR) or texto.contains("\"") or texto.contains("\n"):
			texto = "\"%s\"" % texto.replace("\"", "\"\"")
		partes.append(texto)
	return SEPARADOR.join(partes)


## Parte una línea CSV respetando comillas.
static func _partir_csv(linea: String) -> PackedStringArray:
	var campos := PackedStringArray()
	var actual := ""
	var entre_comillas := false
	var i := 0
	while i < linea.length():
		var c := linea[i]
		if entre_comillas:
			if c == "\"" and i + 1 < linea.length() and linea[i + 1] == "\"":
				actual += "\""
				i += 1
			elif c == "\"":
				entre_comillas = false
			else:
				actual += c
		elif c == "\"":
			entre_comillas = true
		elif c == SEPARADOR:
			campos.append(actual)
			actual = ""
		else:
			actual += c
		i += 1
	campos.append(actual)
	return campos


## "2026-11-04T10:20:30" -> "20261104_102030".
static func _fecha_compacta(fecha_iso: String) -> String:
	var limpia := ""
	for c in fecha_iso:
		if c >= "0" and c <= "9":
			limpia += c
		elif c == "T" or c == " ":
			limpia += "_"
	return limpia if not limpia.is_empty() else "sin_fecha"
