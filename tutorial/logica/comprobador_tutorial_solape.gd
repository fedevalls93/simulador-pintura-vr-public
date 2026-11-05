class_name ComprobadorTutorialSolape
extends ComprobadorPasoTutorial
## Paso 3 (PasoTutorialSolape): solape entre pasadas consecutivas.
##
## El solape de cada pasada con la anterior lo calcula MetricasTecnica (el mismo
## que cuenta en la nota). Es bueno si está en criterios.solape_objetivo_pct ±
## criterios.solape_tolerancia_pct. Se supera con paso.pares_buenos_seguidos
## solapes buenos sin ninguno malo en medio. La primera pasada no cuenta ni
## para bien ni para mal: es la referencia de la segunda.

## Solapes buenos seguidos ahora mismo.
var pares_buenos: int = 0
## Mejor racha del intento.
var mejor_racha: int = 0
## Último solape medido (%; −1 si todavía no hay).
var ultimo_solape_pct: float = -1.0


func _p() -> PasoTutorialSolape:
	return paso as PasoTutorialSolape


func progreso() -> float:
	if superado():
		return 1.0
	return clampf(float(pares_buenos) / _p().pares_buenos_seguidos, 0.0, 1.0)


func registrar_pasada(pasada: Dictionary) -> void:
	super(pasada)
	if superado():
		return
	var valoracion := valorar(pasada)
	var tono: StringName = valoracion["tono"]
	if tono == TONO_BIEN:
		pares_buenos += 1
		mejor_racha = maxi(mejor_racha, pares_buenos)
	elif tono == TONO_MAL:
		pares_buenos = 0
	if pasada.has("solape_anterior_pct"):
		ultimo_solape_pct = float(pasada["solape_anterior_pct"])
	if pares_buenos >= _p().pares_buenos_seguidos:
		_marcar_superado()
		_avisar("¡Conseguido! %d solapes buenos seguidos." % pares_buenos, TONO_BIEN)
	else:
		_avisar(valoracion["texto"], tono)


## Cómo ha ido una pasada respecto a la anterior: {"tono": TONO_*, "texto": String}.
## TONO_NEUTRO = primera pasada (todavía no hay con qué comparar).
func valorar(pasada: Dictionary) -> Dictionary:
	var longitud: float = pasada["longitud_m"]
	var minima := longitud_minima_m()
	if longitud < minima:
		return {"tono": TONO_MAL, "texto": "Pasada corta (%s): cruza la pieza de lado a lado (mínimo %s)." % [_cm(floorf(longitud * 100.0) / 100.0), _cm(minima)]}
	var objetivo := FormatoUI.porcentaje(criterios.solape_objetivo_pct)
	if not pasada.has("solape_anterior_pct"):
		if int(pasada.get("indice", 0)) == 0:
			return {"tono": TONO_NEUTRO, "texto": "Primera pasada hecha. Ahora la siguiente, sobre la línea amarilla (solape %s)." % objetivo}
		return {"tono": TONO_MAL, "texto": "Esta pasada no se solapa con la anterior: hazla paralela y justo debajo, sobre la línea amarilla."}
	var solape := float(pasada["solape_anterior_pct"])
	var texto_solape := FormatoUI.porcentaje(solape)
	if absf(solape - criterios.solape_objetivo_pct) <= criterios.solape_tolerancia_pct:
		return {"tono": TONO_BIEN, "texto": "¡Solape bueno! (%s). Llevas %d de %d." % [texto_solape, pares_buenos + 1, _p().pares_buenos_seguidos]}
	if solape < criterios.solape_objetivo_pct:
		return {"tono": TONO_MAL, "texto": "Solape escaso (%s): acércate más a la pasada anterior (objetivo %s)." % [texto_solape, objetivo]}
	return {"tono": TONO_MAL, "texto": "Solape excesivo (%s): sepárate más de la pasada anterior (objetivo %s)." % [texto_solape, objetivo]}


## Recorrido mínimo de una pasada sobre la pieza (m).
func longitud_minima_m() -> float:
	var ancho := pieza.dimensiones_m.x if pieza != null else 0.0
	return maxf(_p().fraccion_minima_ancho_pieza * ancho, criterios.longitud_minima_pasada_m)


func texto_progreso() -> String:
	return "%d de %d solapes buenos seguidos" % [mini(pares_buenos, _p().pares_buenos_seguidos), _p().pares_buenos_seguidos]


func lineas_resultado() -> PackedStringArray:
	var lineas := PackedStringArray()
	lineas.append("Mejor racha: %d de %d solapes buenos seguidos (objetivo %s ± %s)." % [
		mini(mejor_racha, _p().pares_buenos_seguidos), _p().pares_buenos_seguidos,
		FormatoUI.porcentaje(criterios.solape_objetivo_pct), FormatoUI.porcentaje(criterios.solape_tolerancia_pct)])
	if ultimo_solape_pct >= 0.0:
		lineas.append("Último solape medido: %s." % FormatoUI.porcentaje(ultimo_solape_pct))
	if not superado() and pasadas_hechas < 2:
		lineas.append("Hacen falta al menos dos pasadas paralelas para medir el solape.")
	return lineas


func resumen() -> Dictionary:
	var datos := super()
	datos["mejor_racha"] = mejor_racha
	datos["objetivo"] = _p().pares_buenos_seguidos
	if ultimo_solape_pct >= 0.0:
		datos["ultimo_solape_pct"] = snappedf(ultimo_solape_pct, 0.1)
	return datos
