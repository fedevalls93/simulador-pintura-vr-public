class_name ComprobadorTutorialDistancia
extends ComprobadorPasoTutorial
## Paso 1 (PasoTutorialDistancia): mantener la boquilla a la distancia óptima
## (y perpendicular, si se pide) durante unos segundos seguidos.
##
## Una salida del rango más corta que paso.margen_salida_s no reinicia la cuenta
## (temblores), pero ese rato tampoco cuenta.

## Segundos seguidos que lleva ahora en el rango.
var seguido_s: float = 0.0
## Mejor racha del intento (s).
var mejor_s: float = 0.0

var _fuera_s: float = 0.0
var _tiempo_anterior: float = NAN


func _p() -> PasoTutorialDistancia:
	return paso as PasoTutorialDistancia


func progreso() -> float:
	if superado():
		return 1.0
	return clampf(seguido_s / _p().segundos_seguidos, 0.0, 1.0) if _p().segundos_seguidos > 0.0 else 0.0


func registrar_telemetria(muestra: TelemetriaPistola) -> void:
	if muestra == null or superado():
		return
	var dt := 0.0
	if not is_nan(_tiempo_anterior):
		dt = clampf(muestra.tiempo_s - _tiempo_anterior, 0.0, criterios.intervalo_maximo_muestra_s)
	_tiempo_anterior = muestra.tiempo_s
	var problema := problema_de(muestra)
	if problema.is_empty():
		seguido_s += dt
		_fuera_s = 0.0
	else:
		_fuera_s += dt
		if _fuera_s > _p().margen_salida_s:
			seguido_s = 0.0
	mejor_s = maxf(mejor_s, seguido_s)
	if seguido_s >= _p().segundos_seguidos:
		_marcar_superado()
		_avisar("¡Conseguido! Has mantenido la distancia %s." % _segundos(seguido_s), TONO_BIEN)
	elif problema.is_empty():
		_avisar("¡Así! Mantén la pistola quieta: %s de %s." % [_segundos(seguido_s), _segundos(_p().segundos_seguidos)], TONO_BIEN)
	else:
		_avisar(problema, TONO_MAL)


## Qué le falta a una muestra para contar (vacío = está bien).
func problema_de(muestra: TelemetriaPistola) -> String:
	if _p().exigir_gatillo_suelto and muestra.gatillo_pulsado:
		return "Suelta el gatillo: en este paso solo se apunta, sin pintar."
	if not muestra.apunta_a_pieza:
		return "Apunta a la pieza."
	var d := muestra.distancia_superficie_m
	var rango := _rango_cm(criterios.distancia_optima_min_m, criterios.distancia_optima_max_m)
	if d < criterios.distancia_optima_min_m:
		return "Demasiado cerca (%s): aléjate hasta %s." % [_cm(d), rango]
	if d > criterios.distancia_optima_max_m:
		return "Demasiado lejos (%s): acércate hasta %s." % [_cm(d), rango]
	if _p().exigir_angulo and absf(muestra.angulo_normal_grados) > criterios.angulo_maximo_grados:
		return "Pistola inclinada (%s): ponla perpendicular a la chapa (máximo %s)." % [
			FormatoUI.grados(absf(muestra.angulo_normal_grados)), FormatoUI.grados(criterios.angulo_maximo_grados)]
	return ""


func texto_progreso() -> String:
	return "%s de %s seguidos" % [_segundos(minf(seguido_s, _p().segundos_seguidos)), _segundos(_p().segundos_seguidos)]


func lineas_resultado() -> PackedStringArray:
	var lineas := PackedStringArray()
	lineas.append("Mejor racha a %s: %s de %s." % [
		_rango_cm(criterios.distancia_optima_min_m, criterios.distancia_optima_max_m),
		_segundos(minf(mejor_s, _p().segundos_seguidos)), _segundos(_p().segundos_seguidos)])
	if not superado() and not aviso.is_empty() and tono_aviso == TONO_MAL:
		lineas.append("Lo último: %s" % aviso)
	return lineas


func resumen() -> Dictionary:
	var datos := super()
	datos["mejor_s"] = snappedf(mejor_s, 0.01)
	datos["objetivo_s"] = _p().segundos_seguidos
	return datos
