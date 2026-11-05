class_name ComprobadorTutorialPieza
extends ComprobadorPasoTutorial
## Paso 4 (PasoTutorialPieza): pintar una pieza entera.
##
## En directo solo cuenta las pasadas y dice cómo ha ido el solape de cada una
## (sin castigar: es informativo). El paso se decide con la evaluación normal al
## pulsar TERMINAR: nota, % de superficie en tolerancia y % sin cubrir.

## Pasadas que hacen falta para cubrir la pieza según la línea guía (0 = no se sabe).
var pasadas_previstas: int = 0
## El resultado de la evaluación ya ha llegado.
var evaluado: bool = false
## Cada condición del paso: {"texto": String, "cumple": bool}.
var condiciones: Array[Dictionary] = []
## Consejos de evaluation/ para el alumno (los dos primeros).
var consejos: PackedStringArray = PackedStringArray()


func _p() -> PasoTutorialPieza:
	return paso as PasoTutorialPieza


func se_supera_en_directo() -> bool:
	return false


func progreso() -> float:
	if superado():
		return 1.0
	if pasadas_previstas <= 0:
		return 0.0
	return clampf(float(pasadas_hechas) / pasadas_previstas, 0.0, 1.0)


func registrar_pasada(pasada: Dictionary) -> void:
	super(pasada)
	if not pasada.has("solape_anterior_pct"):
		_avisar("Pasada %d hecha. La siguiente, sobre la línea amarilla." % pasadas_hechas, TONO_NEUTRO)
		return
	var solape := float(pasada["solape_anterior_pct"])
	var bien := absf(solape - criterios.solape_objetivo_pct) <= criterios.solape_tolerancia_pct
	var objetivo := FormatoUI.porcentaje(criterios.solape_objetivo_pct)
	_avisar("Pasada %d: solape %s, %s (objetivo %s)." % [pasadas_hechas, FormatoUI.porcentaje(solape),
		"bien" if bien else "a corregir", objetivo], TONO_BIEN if bien else TONO_MAL)


func registrar_resultado(resultado: ResultadoEvaluacion) -> void:
	evaluado = true
	condiciones.clear()
	consejos = PackedStringArray()
	if resultado == null:
		condiciones.append({"texto": "No se ha podido evaluar la pieza: repite el paso.", "cumple": false})
		return
	var p := _p()
	if p.nota_minima > 0.0:
		condiciones.append({
			"texto": "Nota %s (mínimo %s)" % [FormatoUI.decimal(resultado.nota, 1), FormatoUI.decimal(p.nota_minima, 1)],
			"cumple": resultado.nota >= p.nota_minima})
	if p.porcentaje_en_tolerancia_minimo > 0.0:
		condiciones.append({
			"texto": "Superficie con el espesor correcto: %s (mínimo %s)" % [
				FormatoUI.porcentaje(resultado.porcentaje_en_tolerancia), FormatoUI.porcentaje(p.porcentaje_en_tolerancia_minimo)],
			"cumple": resultado.porcentaje_en_tolerancia >= p.porcentaje_en_tolerancia_minimo})
	if p.porcentaje_sin_cubrir_maximo < 100.0:
		condiciones.append({
			"texto": "Superficie sin cubrir: %s (máximo %s)" % [
				FormatoUI.porcentaje(resultado.porcentaje_sin_cubrir), FormatoUI.porcentaje(p.porcentaje_sin_cubrir_maximo)],
			"cumple": resultado.porcentaje_sin_cubrir <= p.porcentaje_sin_cubrir_maximo})
	var todas := true
	for condicion: Dictionary in condiciones:
		todas = todas and bool(condicion["cumple"])
	consejos = resultado.recomendaciones.slice(0, 2)
	if todas:
		_marcar_superado()


func texto_progreso() -> String:
	if pasadas_previstas > 0:
		return "%d de unas %d pasadas · pulsa TERMINAR al acabar" % [pasadas_hechas, pasadas_previstas]
	return "%d pasadas · pulsa TERMINAR al acabar" % pasadas_hechas


func lineas_resultado() -> PackedStringArray:
	var lineas := PackedStringArray()
	if not evaluado:
		lineas.append("Pinta toda la pieza y pulsa TERMINAR para que se evalúe.")
		return lineas
	for condicion: Dictionary in condiciones:
		lineas.append("%s: %s" % ["Cumple" if condicion["cumple"] else "No cumple", condicion["texto"]])
	for consejo in consejos:
		lineas.append("Consejo: %s" % consejo)
	return lineas


func resumen() -> Dictionary:
	var datos := super()
	for condicion: Dictionary in condiciones:
		if not condicion["cumple"]:
			datos["falla"] = condicion["texto"]
			break
	return datos
