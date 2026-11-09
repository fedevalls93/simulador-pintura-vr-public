class_name ComprobadorTutorialPasada
extends ComprobadorPasoTutorial
## Paso 2 (PasoTutorialPasada): pasadas rectas a velocidad constante.
##
## Cada pasada terminada se valora con problemas_de(); sin problemas es "buena".
## Se supera con paso.pasadas_buenas_seguidas buenas sin ninguna mala en medio.

## Pasadas buenas seguidas ahora mismo.
var buenas_seguidas: int = 0
## Mejor racha del intento.
var mejor_racha: int = 0
## Problemas de la última pasada (vacío = buena).
var ultimos_problemas: PackedStringArray = PackedStringArray()


func _p() -> PasoTutorialPasada:
	return paso as PasoTutorialPasada


func progreso() -> float:
	if superado():
		return 1.0
	return clampf(float(buenas_seguidas) / _p().pasadas_buenas_seguidas, 0.0, 1.0)


func registrar_pasada(pasada: Dictionary) -> void:
	super(pasada)
	if superado():
		return
	ultimos_problemas = problemas_de(pasada)
	if ultimos_problemas.is_empty():
		buenas_seguidas += 1
		mejor_racha = maxi(mejor_racha, buenas_seguidas)
		if buenas_seguidas >= _p().pasadas_buenas_seguidas:
			_marcar_superado()
			_avisar("¡Conseguido! %d pasadas buenas seguidas." % buenas_seguidas, TONO_BIEN)
		else:
			_avisar("¡Pasada buena! (%s a %s). Llevas %d de %d." % [
				_cm(float(pasada["distancia_media_m"])), FormatoUI.velocidad(float(pasada["velocidad_media_m_s"])),
				buenas_seguidas, _p().pasadas_buenas_seguidas], TONO_BIEN)
	else:
		buenas_seguidas = 0
		_avisar(ultimos_problemas[0], TONO_MAL)


## Lo que está mal en una pasada, de lo más importante a lo menos (vacío = buena).
func problemas_de(pasada: Dictionary) -> PackedStringArray:
	var problemas := PackedStringArray()
	var longitud: float = pasada["longitud_m"]
	var minima := longitud_minima_m()
	if longitud < minima:
		problemas.append("Pasada corta (%s): cruza la pieza de lado a lado (mínimo %s)." % [_cm(floorf(longitud * 100.0) / 100.0), _cm(minima)])
	if _p().exigir_gatillo_fuera_de_pieza:
		if pasada.get("arranque_sobre_pieza", false):
			problemas.append("Aprieta el gatillo antes de entrar en la pieza, no encima.")
		if pasada.get("parada_sobre_pieza", false):
			problemas.append("Suelta el gatillo después de salir de la pieza, no encima.")
	var inclinacion: float = pasada.get("inclinacion_grados", 0.0)
	if inclinacion > _p().inclinacion_maxima_grados:
		problemas.append("Pasada torcida (%s): muévete en horizontal, siguiendo la línea." % FormatoUI.grados(inclinacion))
	var desviacion: float = pasada.get("desviacion_lateral_m", 0.0)
	if desviacion > _p().desviacion_lateral_maxima_m:
		problemas.append("La pasada se ondula (se separa %s de la recta): mueve el brazo recto, sin girar la muñeca." % _cm(desviacion))
	var v: float = pasada["velocidad_media_m_s"]
	# La velocidad buena depende del equipo: la bola azul va a ella.
	var rango_v := _rango_velocidad(criterios.velocidad_optima_min_m_s, criterios.velocidad_optima_max_m_s)
	if v < criterios.velocidad_optima_min_m_s:
		problemas.append("Demasiado lenta (%s): ve más rápido, a %s. Sigue la bola azul." % [FormatoUI.velocidad(v), rango_v])
	elif v > criterios.velocidad_optima_max_m_s:
		problemas.append("Demasiado rápida (%s): ve más despacio, a %s. Sigue la bola azul." % [FormatoUI.velocidad(v), rango_v])
	var variacion: float = pasada.get("variacion_velocidad_pct", 0.0)
	if variacion > _p().variacion_velocidad_maxima_pct:
		problemas.append("Velocidad irregular (varía un %s): mantén el mismo ritmo de principio a fin." % FormatoUI.porcentaje(variacion))
	if _p().exigir_distancia_aceptable:
		var d: float = pasada["distancia_media_m"]
		var rango_d := _rango_cm(criterios.distancia_optima_min_m, criterios.distancia_optima_max_m)
		if d < criterios.distancia_aceptable_min_m:
			problemas.append("Demasiado cerca (%s de media): aléjate hasta %s." % [_cm(d), rango_d])
		elif d > criterios.distancia_aceptable_max_m:
			problemas.append("Demasiado lejos (%s de media): acércate hasta %s." % [_cm(d), rango_d])
	return problemas


## Recorrido mínimo de una pasada sobre la pieza (m).
func longitud_minima_m() -> float:
	var ancho := pieza.dimensiones_m.x if pieza != null else 0.0
	return maxf(_p().fraccion_minima_ancho_pieza * ancho, criterios.longitud_minima_pasada_m)


func texto_progreso() -> String:
	return "%d de %d pasadas buenas seguidas" % [mini(buenas_seguidas, _p().pasadas_buenas_seguidas), _p().pasadas_buenas_seguidas]


func lineas_resultado() -> PackedStringArray:
	var lineas := PackedStringArray()
	lineas.append("Mejor racha: %d de %d pasadas buenas seguidas (has hecho %d)." % [
		mini(mejor_racha, _p().pasadas_buenas_seguidas), _p().pasadas_buenas_seguidas, pasadas_hechas])
	if not superado():
		if pasadas_hechas == 0:
			lineas.append("No se ha detectado ninguna pasada: aprieta el gatillo fuera de la pieza, crúzala y suéltalo al salir.")
		elif not ultimos_problemas.is_empty():
			lineas.append("Última pasada: %s" % ultimos_problemas[0])
	return lineas


func resumen() -> Dictionary:
	var datos := super()
	datos["mejor_racha"] = mejor_racha
	datos["objetivo"] = _p().pasadas_buenas_seguidas
	return datos
