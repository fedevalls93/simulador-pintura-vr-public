extends RefCounted
## Fabrica pasos del tutorial y telemetría sintética para los tests de tutorial/.
## No es un test. Reutiliza el escenario de tests/evaluacion/fabrica_sesiones.gd:
## panel plano de 1 × 0,5 m en el plano z = 0 (x de 0 a 1, y de 0 a 0,5, normal +Z),
## pistola de prueba (abanico de 22 cm a 15 cm) y criterios de prueba
## (distancia óptima 15–20 cm, velocidad 0,3–0,6 m/s, ángulo ±10°, solape 50 ± 15 %).
## Los umbrales de los pasos se fijan aquí para que los tests no dependan de los
## valores que Fede ajuste en data/tutorial/.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")
const HZ := 90.0


static func criterios() -> CriteriosEvaluacion:
	return Fabrica.criterios()


static func pistola() -> FichaPistola:
	return Fabrica.pistola()


static func pieza() -> FichaPieza:
	return Fabrica.pieza()


static func paso_distancia() -> PasoTutorialDistancia:
	var p := PasoTutorialDistancia.new()
	p.id = "distancia"
	p.titulo = "Distancia"
	p.pieza_id = "panel_plano"
	p.segundos_seguidos = 3.0
	p.margen_salida_s = 0.3
	p.exigir_angulo = true
	p.exigir_gatillo_suelto = true
	return p


static func paso_pasada() -> PasoTutorialPasada:
	var p := PasoTutorialPasada.new()
	p.id = "pasada_recta"
	p.titulo = "Pasada recta"
	p.pieza_id = "panel_plano"
	p.guia_ritmo = true
	p.linea_guia = PasoTutorial.LINEA_CENTRO
	p.pasadas_buenas_seguidas = 2
	p.fraccion_minima_ancho_pieza = 0.8
	p.variacion_velocidad_maxima_pct = 25.0
	p.desviacion_lateral_maxima_m = 0.03
	p.inclinacion_maxima_grados = 10.0
	p.exigir_gatillo_fuera_de_pieza = true
	p.exigir_distancia_aceptable = true
	return p


static func paso_solape() -> PasoTutorialSolape:
	var p := PasoTutorialSolape.new()
	p.id = "solape"
	p.titulo = "Solape"
	p.pieza_id = "panel_plano"
	p.guia_ritmo = true
	p.linea_guia = PasoTutorial.LINEA_SIGUIENTE
	p.reiniciar_linea_al_final = true
	p.pares_buenos_seguidos = 2
	p.fraccion_minima_ancho_pieza = 0.8
	return p


static func paso_pieza() -> PasoTutorialPieza:
	var p := PasoTutorialPieza.new()
	p.id = "pieza_entera"
	p.titulo = "Pieza entera"
	p.pieza_id = "panel_plano"
	p.guia_ritmo = true
	p.linea_guia = PasoTutorial.LINEA_SIGUIENTE
	p.nota_minima = 5.0
	p.porcentaje_en_tolerancia_minimo = 60.0
	p.porcentaje_sin_cubrir_maximo = 5.0
	return p


static func ficha(ruta_progreso: String) -> FichaTutorial:
	var f := FichaTutorial.new()
	f.id = "prueba"
	f.nombre = "Tutorial de prueba"
	f.pasos = [paso_distancia(), paso_pasada(), paso_solape(), paso_pieza()] as Array[PasoTutorial]
	f.exigir_orden = true
	f.ruta_progreso = ruta_progreso
	f.prolongacion_linea_m = 0.08
	f.fraccion_abanico_primera_pasada = 0.0
	return f


static func comprobador(paso: PasoTutorial) -> ComprobadorPasoTutorial:
	return ComprobadorPasoTutorial.crear(paso, criterios(), pistola(), pieza())


# --- Telemetría ---------------------------------------------------------------

## Pistola quieta en (x, y) a "distancia", "duracion" segundos.
static func quieta(muestras: Array[TelemetriaPistola], t0: float, x: float, y: float, distancia: float,
		duracion: float, gatillo: bool = false, angulo_grados: float = 0.0) -> float:
	var t := t0
	for k in roundi(duracion * HZ):
		muestras.append(Fabrica.muestra(t, x, y, distancia, Vector3.ZERO, gatillo, angulo_grados))
		t += 1.0 / HZ
	return t


## Pasada horizontal de fuera a fuera del panel (gatillo apretado en x = −0,1 y
## soltado en x = 1,1, en el sentido de la marcha), a la velocidad dada.
static func pasada_buena(muestras: Array[TelemetriaPistola], t0: float, y: float, ida: bool = true,
		velocidad: float = 0.45, distancia: float = 0.175) -> float:
	var desde := -0.15 if ida else Fabrica.ANCHO_PANEL + 0.15
	var hasta := Fabrica.ANCHO_PANEL + 0.15 if ida else -0.15
	var on := -0.1 if ida else Fabrica.ANCHO_PANEL + 0.1
	var off := Fabrica.ANCHO_PANEL + 0.1 if ida else -0.1
	var t := Fabrica.pasada(muestras, t0, y, desde, hasta, velocidad, distancia, on, off)
	# Un rato quieto con el gatillo suelto al final, fuera de la pieza.
	return quieta(muestras, t, hasta, y, distancia, 0.3)


## Pasada de izquierda a derecha con la forma y la velocidad que se quiera:
## y_de(x) da la altura y v_de(x) la velocidad en cada punto. Gatillo como en pasada_buena().
static func pasada_libre(muestras: Array[TelemetriaPistola], t0: float, y_de: Callable, v_de: Callable,
		distancia: float = 0.175, x_on: float = -0.1, x_off: float = 1.1) -> float:
	var t := t0
	var x := -0.15
	while x <= Fabrica.ANCHO_PANEL + 0.15:
		var v: float = v_de.call(x)
		var y: float = y_de.call(x)
		var siguiente_x := x + v / HZ
		var vy := (float(y_de.call(siguiente_x)) - y) * HZ
		var gatillo := x >= x_on and x <= x_off
		muestras.append(Fabrica.muestra(t, x, y, distancia, Vector3(v, vy, 0.0), gatillo))
		t += 1.0 / HZ
		x = siguiente_x
	return quieta(muestras, t, x, float(y_de.call(x)), distancia, 0.3)


## Pasa las muestras por un analizador y un comprobador, como hace el controlador.
static func alimentar(muestras: Array[TelemetriaPistola], analizador: AnalizadorPasadasTutorial,
		comprobador: ComprobadorPasoTutorial = null) -> Array[Dictionary]:
	var pasadas: Array[Dictionary] = []
	for m in muestras:
		var nuevas: Array[Dictionary] = []
		if analizador != null:
			nuevas = analizador.anadir_muestra(m)
		if comprobador != null:
			comprobador.registrar_telemetria(m)
			for p in nuevas:
				comprobador.registrar_pasada(p)
		pasadas.append_array(nuevas)
	return pasadas
