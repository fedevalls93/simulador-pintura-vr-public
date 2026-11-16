class_name ComprobadorTutorialPieza
extends ComprobadorPasoTutorial
## Paso 4 (PasoTutorialPieza): pintar una pieza entera.
##
## En directo solo cuenta las pasadas y dice cómo ha ido el solape de cada una
## (sin castigar: es informativo). El paso se decide con la evaluación normal al
## pulsar TERMINAR: nota, % sin cubrir y, si la ficha lo pide, % de superficie en tolerancia.
## Si no se supera, dice qué condición ha fallado y con qué valor, y qué repasar.

## Pasadas que hacen falta para cubrir la pieza según la línea guía (0 = no se sabe).
var pasadas_previstas: int = 0
## El resultado de la evaluación ya ha llegado.
var evaluado: bool = false
## Cada condición del paso: {"texto": String, "cumple": bool, "pista": String (qué hacer si falla)}.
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
	# Cada condición dice qué se ha medido, con qué valor y cuál era el límite; si falla,
	# además, qué repasar.
	if p.nota_minima > 0.0:
		condiciones.append({
			"texto": "Nota: %s (mínimo %s)" % [FormatoUI.decimal(resultado.nota, 1), FormatoUI.decimal(p.nota_minima, 1)],
			"cumple": resultado.nota >= p.nota_minima,
			"pista": "Mira los consejos de abajo: son lo que más nota te ha costado."})
	if p.porcentaje_en_tolerancia_minimo > 0.0:
		condiciones.append({
			"texto": "Superficie con el espesor correcto: %s (mínimo %s)" % [
				FormatoUI.porcentaje(resultado.porcentaje_en_tolerancia), FormatoUI.porcentaje(p.porcentaje_en_tolerancia_minimo)],
			"cumple": resultado.porcentaje_en_tolerancia >= p.porcentaje_en_tolerancia_minimo,
			"pista": _pista_espesor(resultado)})
	if p.porcentaje_sin_cubrir_maximo < 100.0:
		condiciones.append({
			"texto": "Falta de cubrición: %s (máximo %s)" % [
				FormatoUI.porcentaje(resultado.porcentaje_sin_cubrir), FormatoUI.porcentaje(p.porcentaje_sin_cubrir_maximo)],
			"cumple": resultado.porcentaje_sin_cubrir <= p.porcentaje_sin_cubrir_maximo,
			"pista": _pista_sin_cubrir(resultado)})
	var todas := true
	for condicion: Dictionary in condiciones:
		todas = todas and bool(condicion["cumple"])
	consejos = resultado.recomendaciones.slice(0, 2)
	if todas:
		_marcar_superado()


## Qué hacer si el espesor medio se sale: ve más despacio o más rápido (sin números fijos:
## la bola azul va a la velocidad que toca con este equipo).
func _pista_espesor(resultado: ResultadoEvaluacion) -> String:
	var completo := resultado as ResultadoEvaluacionCompleto
	if completo == null or completo.espesor_tolerancia_max_um <= 0.0:
		return "Sigue la bola azul: es la velocidad que da el espesor pedido."
	if resultado.espesor_medio_um < completo.espesor_tolerancia_min_um:
		return "La capa ha quedado fina (%s de media, pedido %s–%s): ve más despacio, siguiendo la bola azul." % [
			FormatoUI.micras(resultado.espesor_medio_um), FormatoUI.decimal(completo.espesor_tolerancia_min_um, 0),
			FormatoUI.micras(completo.espesor_tolerancia_max_um)]
	if resultado.espesor_medio_um > completo.espesor_tolerancia_max_um:
		return "La capa ha quedado gruesa (%s de media, pedido %s–%s): ve más rápido y no repases lo ya pintado." % [
			FormatoUI.micras(resultado.espesor_medio_um), FormatoUI.decimal(completo.espesor_tolerancia_min_um, 0),
			FormatoUI.micras(completo.espesor_tolerancia_max_um)]
	return "El espesor medio es correcto pero irregular: mantén el mismo ritmo y el mismo solape en todas las pasadas."


## Dónde repasar si queda superficie sin cubrir: el borde de arriba, el de abajo, los de los
## lados o el centro (donde haya más superficie sin cubrir).
func _pista_sin_cubrir(resultado: ResultadoEvaluacion) -> String:
	match _donde_falta_cubrir(resultado):
		&"arriba":
			return "Repasa el borde de arriba: empieza la primera pasada apuntando al borde."
		&"abajo":
			return "Repasa el borde de abajo: la última pasada tiene que llegar hasta el borde."
		&"lados":
			return "Repasa los bordes de los lados: cruza la pieza entera en cada pasada, de fuera a fuera."
		&"centro":
			return "Repasa el centro: solapa cada pasada con la anterior, sin dejar huecos."
	return "Repasa las zonas que han quedado sin pintar."


## Dónde está lo que no se ha cubierto: &"arriba", &"abajo", &"lados" o &"centro" (el que más
## superficie suma; vacío si no se puede saber). Mira el mapa de espesor de la evaluación con
## la posición de cada texel en la pieza (Y hacia arriba), sea cual sea su origen.
func _donde_falta_cubrir(resultado: ResultadoEvaluacion) -> StringName:
	var completo := resultado as ResultadoEvaluacionCompleto
	if completo == null or completo.mapa == null or completo.espesor_seco_um.is_empty():
		return &""
	if completo.mapa.posicion_m.size() != completo.mapa.num_texels():
		return &""
	var mapa := completo.mapa
	var umbral := completo.umbral_sin_cubrir_um
	var y_min := INF
	var y_max := -INF
	var x_min := INF
	var x_max := -INF
	for i in mapa.num_texels():
		if mapa.pertenece_a_pieza(i):
			y_min = minf(y_min, mapa.posicion_m[i].y)
			y_max = maxf(y_max, mapa.posicion_m[i].y)
			x_min = minf(x_min, mapa.posicion_m[i].x)
			x_max = maxf(x_max, mapa.posicion_m[i].x)
	if y_max <= y_min or x_max <= x_min:
		return &""
	var area := {&"arriba": 0.0, &"abajo": 0.0, &"lados": 0.0, &"centro": 0.0}
	for i in mapa.num_texels():
		if not mapa.pertenece_a_pieza(i) or completo.espesor_seco_um[i] >= umbral:
			continue
		var p := mapa.posicion_m[i]
		var fy := (p.y - (y_min + y_max) * 0.5) / ((y_max - y_min) * 0.5)
		var fx := (p.x - (x_min + x_max) * 0.5) / ((x_max - x_min) * 0.5)
		var zona := &"centro"
		if fy > 0.5:
			zona = &"arriba"
		elif fy < -0.5:
			zona = &"abajo"
		elif absf(fx) > 0.5:
			zona = &"lados"
		area[zona] += mapa.area_m2[i]
	var mejor := &""
	var mayor := 0.0
	for zona: StringName in area:
		if float(area[zona]) > mayor:
			mayor = float(area[zona])
			mejor = zona
	return mejor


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
		if condicion["cumple"]:
			lineas.append("Cumple: %s." % condicion["texto"])
		else:
			lineas.append("No cumple: %s. %s" % [condicion["texto"], condicion.get("pista", "")])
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
