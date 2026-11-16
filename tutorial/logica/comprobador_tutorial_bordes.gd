class_name ComprobadorTutorialBordes
extends ComprobadorPasoTutorial
## Paso «Bordes primero» (PasoTutorialBordes): primero el contorno (cantos y esquinas) y
## después la superficie plana.
##
## Con cada muestra en la que sale pintura hacia la pieza se mira dónde apunta la pistola, en
## coordenadas de la pieza (origen en el centro, X a la derecha, Y hacia arriba; la pieza mide
## dimensiones_m de su ficha):
##   - dentro de la franja del contorno (a menos de anchura_franja_bordes_m del borde): ese
##     tramo del contorno queda repasado;
##   - más adentro: es la superficie plana. Cuando se lleva ahí segundos_plano_para_empezar,
##     se apunta qué parte del contorno estaba repasada en ese momento.
## El paso se decide con la evaluación normal al pulsar TERMINAR (como el de la pieza entera).
## Es lógica pura: la transformación de la pieza la pone ControladorTutorial (o el test).

const FASE_BORDES := &"bordes"
const FASE_PLANO := &"plano"

## De coordenadas globales a las de la pieza (la inversa de la transformación de la pieza).
## Sin ponerla, se usan las globales (piezas en el origen, tests).
var transformacion_inversa: Transform3D = Transform3D.IDENTITY
## Tramos del contorno: 1 = repasado. Empiezan en la esquina de arriba a la izquierda y van
## en el sentido de las agujas del reloj (arriba, derecha, abajo, izquierda).
var tramos: PackedByteArray = PackedByteArray()
## Parte del contorno repasada (0–1) cuando se empezó la superficie plana; −1 = aún no.
var contorno_al_empezar_plano: float = -1.0
## Segundos pintando la superficie plana.
var segundos_plano: float = 0.0
var evaluado: bool = false
## Cada condición: {"texto", "cumple", "pista"} (como el paso de la pieza entera).
var condiciones: Array[Dictionary] = []
var consejos: PackedStringArray = PackedStringArray()

var _ancho: float = 0.0
var _alto: float = 0.0
var _longitud_tramos: PackedFloat32Array = PackedFloat32Array()
var _ultimo_tiempo_s: float = -1.0


func _p() -> PasoTutorialBordes:
	return paso as PasoTutorialBordes


func _preparar() -> void:
	_ancho = pieza.dimensiones_m.x if pieza != null else 0.0
	_alto = pieza.dimensiones_m.y if pieza != null else 0.0
	var perimetro := 2.0 * (_ancho + _alto)
	var n := maxi(ceili(perimetro / maxf(_p().longitud_tramo_m, 0.001)), 4)
	tramos.resize(n)
	tramos.fill(0)


func se_supera_en_directo() -> bool:
	return false


## La fase en que está el alumno: primero los bordes; la superficie plana desde que la empieza.
func fase() -> StringName:
	return FASE_PLANO if contorno_al_empezar_plano >= 0.0 else FASE_BORDES


## true si ya toca la superficie plana: el contorno está repasado o ya la ha empezado.
func toca_plano() -> bool:
	return fase() == FASE_PLANO or contorno_repasado() >= _p().fraccion_contorno_minima


## Parte del contorno repasada (0–1).
func contorno_repasado() -> float:
	if tramos.is_empty():
		return 0.0
	var hechos := 0
	for t in tramos:
		hechos += t
	return float(hechos) / tramos.size()


func progreso() -> float:
	if superado():
		return 1.0
	var bordes := clampf(contorno_repasado() / maxf(_p().fraccion_contorno_minima, 0.01), 0.0, 1.0)
	return 0.5 * bordes + (0.4 if fase() == FASE_PLANO else 0.0)


func registrar_telemetria(muestra: TelemetriaPistola) -> void:
	var dt := 0.0
	if _ultimo_tiempo_s >= 0.0:
		dt = clampf(muestra.tiempo_s - _ultimo_tiempo_s, 0.0, 0.1)
	_ultimo_tiempo_s = muestra.tiempo_s
	if not muestra.gatillo_pulsado or not muestra.apunta_a_pieza or muestra.caudal_ml_min <= 0.0:
		return
	var p := transformacion_inversa * muestra.punto_impacto_m
	var dx := _ancho / 2.0 - absf(p.x)
	var dy := _alto / 2.0 - absf(p.y)
	if minf(dx, dy) < -_p().anchura_franja_bordes_m:
		return
	if minf(dx, dy) <= _p().anchura_franja_bordes_m:
		var k := tramo_de(Vector2(p.x, p.y))
		if k >= 0 and tramos[k] == 0:
			tramos[k] = 1
			if fase() == FASE_BORDES and contorno_repasado() >= _p().fraccion_contorno_minima:
				_avisar("Contorno repasado (%s). Ahora la superficie plana: sigue la línea amarilla." % FormatoUI.porcentaje(
					100.0 * contorno_repasado()), TONO_BIEN)
		return
	segundos_plano += dt
	if fase() == FASE_BORDES and segundos_plano >= _p().segundos_plano_para_empezar:
		contorno_al_empezar_plano = contorno_repasado()
		if contorno_al_empezar_plano >= _p().fraccion_contorno_minima:
			_avisar("Bien: empiezas la superficie plana con el %s del contorno repasado." % FormatoUI.porcentaje(
				100.0 * contorno_al_empezar_plano), TONO_BIEN)
		else:
			_avisar("Has empezado la superficie plana con solo el %s del contorno repasado (mínimo %s): primero los bordes." % [
				FormatoUI.porcentaje(100.0 * contorno_al_empezar_plano), FormatoUI.porcentaje(100.0 * _p().fraccion_contorno_minima)],
				TONO_MAL)


## Tramo del contorno más cercano a un punto (coordenadas de la pieza, m). −1 si no hay pieza.
func tramo_de(punto: Vector2) -> int:
	if tramos.is_empty() or _ancho <= 0.0 or _alto <= 0.0:
		return -1
	var a := _ancho / 2.0
	var b := _alto / 2.0
	var x := clampf(punto.x, -a, a)
	var y := clampf(punto.y, -b, b)
	# Distancia a cada lado y posición a lo largo del contorno (desde arriba a la izquierda).
	var lados := [
		[b - y, x + a],
		[a - x, _ancho + (b - y)],
		[y + b, _ancho + _alto + (a - x)],
		[x + a, 2.0 * _ancho + _alto + (y + b)],
	]
	var mejor: Array = lados[0]
	for lado: Array in lados:
		if float(lado[0]) < float(mejor[0]):
			mejor = lado
	var perimetro := 2.0 * (_ancho + _alto)
	var s := fposmod(float(mejor[1]), perimetro)
	return clampi(floori(s / perimetro * tramos.size()), 0, tramos.size() - 1)


## Punto del centro de la franja a lo largo del contorno (coordenadas de la pieza) en la
## fracción f (0–1) del perímetro. Para dibujar la guía.
func punto_contorno(f: float) -> Vector2:
	var banda := _p().anchura_franja_bordes_m / 2.0
	var a := _ancho / 2.0 - banda
	var b := _alto / 2.0 - banda
	var lados := [Vector2(-a, b), Vector2(a, b), Vector2(a, -b), Vector2(-a, -b), Vector2(-a, b)]
	var longitudes := PackedFloat32Array([2.0 * a, 2.0 * b, 2.0 * a, 2.0 * b])
	var total := 4.0 * (a + b)
	var s := fposmod(f, 1.0) * total
	for k in 4:
		if s <= longitudes[k] or k == 3:
			return lados[k].lerp(lados[k + 1], clampf(s / maxf(longitudes[k], 1e-6), 0.0, 1.0))
		s -= longitudes[k]
	return lados[0]


## Las cuatro esquinas del centro de la franja (coordenadas de la pieza).
func esquinas() -> Array[Vector2]:
	var banda := _p().anchura_franja_bordes_m / 2.0
	var a := _ancho / 2.0 - banda
	var b := _alto / 2.0 - banda
	return [Vector2(-a, b), Vector2(a, b), Vector2(a, -b), Vector2(-a, -b)]


## Altura (coordenadas de la pieza) de la línea guía de los bordes de arriba (+1) o abajo (−1).
func altura_borde(lado: int) -> float:
	return signf(lado) * (_alto / 2.0 - _p().anchura_franja_bordes_m / 2.0)


func registrar_resultado(resultado: ResultadoEvaluacion) -> void:
	evaluado = true
	condiciones.clear()
	consejos = PackedStringArray()
	if resultado == null:
		condiciones.append({"texto": "No se ha podido evaluar la pieza: repite el paso.", "cumple": false})
		return
	var p := _p()
	# 1. El orden: bordes antes que la superficie plana.
	var contorno := contorno_al_empezar_plano if contorno_al_empezar_plano >= 0.0 else contorno_repasado()
	condiciones.append({
		"texto": "Contorno repasado antes de la superficie plana: %s (mínimo %s)" % [
			FormatoUI.porcentaje(100.0 * contorno), FormatoUI.porcentaje(100.0 * p.fraccion_contorno_minima)],
		"cumple": contorno >= p.fraccion_contorno_minima,
		"pista": "Empieza por los cantos y las esquinas: recorre todo el contorno amarillo hasta que se ponga verde, y solo después pinta la superficie plana."})
	if p.nota_minima > 0.0:
		condiciones.append({
			"texto": "Nota: %s (mínimo %s)" % [FormatoUI.decimal(resultado.nota, 1), FormatoUI.decimal(p.nota_minima, 1)],
			"cumple": resultado.nota >= p.nota_minima,
			"pista": "Mira los consejos de abajo: son lo que más nota te ha costado."})
	if p.porcentaje_sin_cubrir_maximo < 100.0:
		condiciones.append({
			"texto": "Falta de cubrición: %s (máximo %s)" % [FormatoUI.porcentaje(resultado.porcentaje_sin_cubrir),
				FormatoUI.porcentaje(p.porcentaje_sin_cubrir_maximo)],
			"cumple": resultado.porcentaje_sin_cubrir <= p.porcentaje_sin_cubrir_maximo,
			"pista": "Después de los bordes, cubre toda la superficie plana con pasadas solapadas, de arriba abajo."})
	var sin_cubrir_bordes := _sin_cubrir_bordes(resultado)
	if p.porcentaje_sin_cubrir_bordes_maximo < 100.0 and sin_cubrir_bordes >= 0.0:
		condiciones.append({
			"texto": "Falta de cubrición en los bordes: %s (máximo %s)" % [FormatoUI.porcentaje(sin_cubrir_bordes),
				FormatoUI.porcentaje(p.porcentaje_sin_cubrir_bordes_maximo)],
			"cumple": sin_cubrir_bordes <= p.porcentaje_sin_cubrir_bordes_maximo,
			"pista": "Los cantos se quedan cortos: apunta con el centro del abanico al borde mismo, no por dentro."})
	var todas := true
	for condicion: Dictionary in condiciones:
		todas = todas and bool(condicion["cumple"])
	consejos = resultado.recomendaciones.slice(0, 2)
	if todas:
		_marcar_superado()


## % sin cubrir en las zonas de borde de la pieza (media por área); −1 si la ficha no tiene.
static func _sin_cubrir_bordes(resultado: ResultadoEvaluacion) -> float:
	var completo := resultado as ResultadoEvaluacionCompleto
	if completo == null:
		return -1.0
	var area := 0.0
	var suma := 0.0
	for zona: Dictionary in completo.zonas:
		if str(zona.get("tipo", "")).begins_with("borde"):
			area += float(zona["area_pct"])
			suma += float(zona["area_pct"]) * float(zona["sin_cubrir_pct"])
	return suma / area if area > 0.0 else -1.0


func texto_progreso() -> String:
	if fase() == FASE_BORDES:
		return "Bordes: %s del contorno repasado (mínimo %s) · después, la superficie plana" % [
			FormatoUI.porcentaje(100.0 * contorno_repasado()), FormatoUI.porcentaje(100.0 * _p().fraccion_contorno_minima)]
	return "Superficie plana: %d pasadas · pulsa TERMINAR al acabar" % pasadas_hechas


func lineas_resultado() -> PackedStringArray:
	var lineas := PackedStringArray()
	if not evaluado:
		lineas.append("Pinta primero el contorno y después la superficie plana, y pulsa TERMINAR.")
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
	datos["contorno_antes_del_plano"] = contorno_al_empezar_plano
	datos["contorno_repasado"] = contorno_repasado()
	for condicion: Dictionary in condiciones:
		if not condicion["cumple"]:
			datos["falla"] = condicion["texto"]
			break
	return datos
