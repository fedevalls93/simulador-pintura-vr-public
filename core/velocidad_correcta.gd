class_name VelocidadCorrecta
extends RefCounted
## Velocidad de pasada con la que una mano deposita el espesor seco objetivo del producto,
## calculada con lo mismo que usa la pintura (no es un valor fijo).
##
## Lo usan la bola guía del tutorial y de las ayudas, la ventana de velocidad de la nota
## (CriteriosEvaluacion), los textos de ayuda y el informe.
##
## Por qué sale así. En una pasada recta a velocidad v, la pintura que sale por la boquilla
## (caudal Q) y llega a la pieza (eficiencia η) se reparte por el abanico, cuyo reparto
## (ModeloPulverizacion: gaussiana elíptica) está normalizado para sumar 1. Con pasadas
## paralelas separadas una distancia s, el espesor húmedo medio de la mano es
##     h_húmedo = Q/60 · η / (v · s)        (1 ml sobre 1 m² son 1 µm)
## sin que importe la forma del reparto: la forma solo dice lo uniforme que queda (las rayas),
## no cuánta pintura hay de media. Se despeja v con
##     h_húmedo = espesor seco objetivo de la mano · 100 / sólidos en volumen
## y estos datos, todos los de paint/ y gun/ (el espesor depende de ellos tal cual):
##   - Q: caudal máximo de la ficha de la pistola × pomo de caudal × (boquilla / de serie)^exponente,
##     con el gatillo a fondo (CalculosPistola.caudal_ml_min);
##   - η: eficiencia base × efecto de la presión de aire × exp(−pérdida · (z − z_ref))
##     (ModeloPulverizacion.eficiencia_a), a la distancia óptima z;
##   - s: franja del abanico a esa distancia (anchura de la ficha × pomo de abanico, en línea
##     recta con la distancia: lo mismo que mide la evaluación) × (1 − solape);
##   - el abanico va perpendicular al avance (la técnica correcta).
## Un test pinta con el motor de paint/ a esta velocidad y comprueba que sale el espesor
## (tests/calibracion/test_velocidad_correcta.gd): si el motor cambia, ese test avisa.
##
## El espesor por mano es el objetivo entre las manos recomendadas del producto
## (FichaProducto.manos_recomendadas): el acabado se da en dos. Si se pinta una capa fina
## (CriteriosEvaluacion.tipo_mano), es el objetivo de capa fina del producto en una mano:
## sale más deprisa (o con menos caudal).


## Datos del cálculo (para mostrarlos y para los tests):
##   "velocidad_m_s"            la velocidad buscada (0 si faltan datos)
##   "caudal_ml_min"            caudal con el gatillo a fondo y ese equipo
##   "eficiencia"               fracción de la pintura que llega a la pieza a esa distancia
##   "franja_m", "separacion_m" anchura del abanico y separación entre pasadas
##   "manos", "objetivo_seco_mano_um", "objetivo_humedo_mano_um"
##   "distancia_m", "solape_pct"
static func detalle(producto: FichaProducto, pistola: FichaPistola, equipo: EquipoPulverizacion,
		distancia_m: float, solape_pct: float, ajustes_pintura: AjustesPintura = null,
		ajustes_pistola: AjustesPistola = null, tipo_mano: String = CriteriosEvaluacion.MANO_NORMAL) -> Dictionary:
	var datos := {
		"velocidad_m_s": 0.0, "caudal_ml_min": 0.0, "eficiencia": 0.0, "franja_m": 0.0, "separacion_m": 0.0,
		"manos": 1, "objetivo_seco_mano_um": 0.0, "objetivo_humedo_mano_um": 0.0,
		"distancia_m": distancia_m, "solape_pct": solape_pct,
	}
	if producto == null or pistola == null or distancia_m <= 0.0 or solape_pct < 0.0 or solape_pct >= 100.0:
		return datos
	if producto.solidos_volumen_pct <= 0.0 or producto.espesor_seco_objetivo_um <= 0.0 \
			or pistola.distancia_referencia_m <= 0.0 or pistola.sigma_relativa_abanico <= 0.0:
		return datos
	if equipo == null:
		equipo = EquipoPulverizacion.new()
	if ajustes_pintura == null:
		ajustes_pintura = AjustesPintura.por_defecto()
	if ajustes_pistola == null:
		ajustes_pistola = AjustesPistola.por_defecto()

	var capa_fina := tipo_mano == CriteriosEvaluacion.MANO_CAPA_FINA and producto.admite_capa_fina()
	var manos := 1 if capa_fina else maxi(producto.manos_recomendadas, 1)
	var seco_mano := producto.capa_fina_objetivo_um if capa_fina else producto.espesor_seco_objetivo_um / manos
	var humedo_mano := producto.seco_a_humedo_um(seco_mano)
	var caudal := CalculosPistola.caudal_ml_min(pistola, ajustes_pistola, 1.0, equipo.regulacion_caudal, equipo.boquilla_mm)
	var modelo := ModeloPulverizacion.crear(pistola, ajustes_pintura)
	var presion := equipo.presion_bar if equipo.presion_bar > 0.0 else ajustes_pintura.presion_aire_bar
	var eficiencia := modelo.eficiencia_a(distancia_m, modelo.condiciones(presion).factor_eficiencia)
	var franja := CalculosPistola.anchura_abanico_m(pistola, equipo.regulacion_abanico) * distancia_m / pistola.distancia_referencia_m
	var separacion := franja * (1.0 - solape_pct / 100.0)
	datos["caudal_ml_min"] = caudal
	datos["eficiencia"] = eficiencia
	datos["franja_m"] = franja
	datos["separacion_m"] = separacion
	datos["manos"] = manos
	datos["objetivo_seco_mano_um"] = seco_mano
	datos["objetivo_humedo_mano_um"] = humedo_mano
	if humedo_mano > 0.0 and separacion > 0.0:
		datos["velocidad_m_s"] = caudal / 60.0 * eficiencia / (separacion * humedo_mano)
	return datos


## La velocidad correcta (m/s) con ese equipo y a esa distancia y solape. 0 si faltan datos.
static func calcular(producto: FichaProducto, pistola: FichaPistola, equipo: EquipoPulverizacion,
		distancia_m: float, solape_pct: float, ajustes_pintura: AjustesPintura = null,
		ajustes_pistola: AjustesPistola = null, tipo_mano: String = CriteriosEvaluacion.MANO_NORMAL) -> float:
	return float(detalle(producto, pistola, equipo, distancia_m, solape_pct, ajustes_pintura, ajustes_pistola,
			tipo_mano)["velocidad_m_s"])


## La velocidad correcta con la distancia óptima y el solape de unos criterios de evaluación
## (los de la práctica, con su tipo de mano). Es la que usan la nota, la bola guía y los textos.
static func para_criterios(producto: FichaProducto, pistola: FichaPistola, equipo: EquipoPulverizacion,
		criterios: CriteriosEvaluacion, ajustes_pintura: AjustesPintura = null, ajustes_pistola: AjustesPistola = null) -> float:
	if criterios == null:
		return 0.0
	return calcular(producto, pistola, equipo, distancia_optima_m(producto, criterios), criterios.solape_objetivo_pct,
			ajustes_pintura, ajustes_pistola, criterios.tipo_mano)


## Distancia óptima de pulverizado (m): la de la hoja técnica del producto si la trae
## (metadata/distancia_pistola_cm, mínimo y máximo) y, si no, el centro del rango óptimo de
## los criterios de evaluación.
static func distancia_optima_m(producto: FichaProducto, criterios: CriteriosEvaluacion) -> float:
	if producto != null and producto.has_meta("distancia_pistola_cm"):
		var rango: Variant = producto.get_meta("distancia_pistola_cm")
		if rango is Vector2 and (rango as Vector2).x > 0.0 and (rango as Vector2).y >= (rango as Vector2).x:
			return ((rango as Vector2).x + (rango as Vector2).y) * 0.005
	if criterios != null:
		return (criterios.distancia_optima_min_m + criterios.distancia_optima_max_m) * 0.5
	return 0.0
