extends RefCounted
## Fabrica fichas, mapas de espesor y telemetría sintéticos para los tests de
## evaluation/. Todo se crea aquí (no se leen las fichas de data/) para que los
## tests no dependan de los valores que Fede ajuste.
##
## Escenario: panel plano de 1 × 0,5 m en el plano z = 0, normal +Z.
##   x de 0 a 1 m, y de 0 a 0,5 m. UV: u = x, v = 1 − 2y (v crece hacia abajo).
##   Mapa de 100 × 50 texels: cada texel es 1 cm × 1 cm.
##   Zonas de la ficha: "general" (todo el panel) y "borde" (franja de 3 cm,
##   peso 2 y crítica), que va después y por eso manda donde se solapan.
## La pistola está en z = distancia, apuntando a −Z, con el abanico en vertical.

const HZ := 90.0
const ANCHO_PANEL := 1.0
const ALTO_PANEL := 0.5


# --- Fichas -------------------------------------------------------------------

## Sólidos al 50 %: húmedo = 2 × seco. Seco objetivo 20 µm (15–25).
static func producto() -> FichaProducto:
	var p := FichaProducto.new()
	p.id = "producto_prueba"
	p.nombre = "Producto de prueba"
	p.solidos_volumen_pct = 50.0
	p.espesor_seco_objetivo_um = 20.0
	p.espesor_seco_min_um = 15.0
	p.espesor_seco_max_um = 25.0
	return p


static func pieza() -> FichaPieza:
	var p := FichaPieza.new()
	p.id = "panel_prueba"
	p.nombre = "Panel de prueba"
	p.generador = "panel_plano"
	p.dimensiones_m = Vector3(ANCHO_PANEL, ALTO_PANEL, 0.002)
	p.resolucion_mapa_espesor = 100
	p.producto_id = "producto_prueba"
	p.criterios_evaluacion_id = "por_defecto"
	var general := ZonaEvaluacion.new()
	general.id = "general"
	general.nombre = "Toda la chapa"
	general.tipo = "general"
	general.peso = 1.0
	general.regiones_uv = [Rect2(0.0, 0.0, 1.0, 1.0)] as Array[Rect2]
	var borde := ZonaEvaluacion.new()
	borde.id = "borde"
	borde.nombre = "Borde"
	borde.tipo = "borde"
	borde.peso = 2.0
	borde.critica = true
	# 3 cm: 0,03 en u (1 m) y 0,06 en v (0,5 m).
	borde.regiones_uv = [Rect2(0.0, 0.0, 1.0, 0.06), Rect2(0.0, 0.94, 1.0, 0.06),
			Rect2(0.0, 0.0, 0.03, 1.0), Rect2(0.97, 0.0, 0.03, 1.0)] as Array[Rect2]
	p.zonas = [general, borde] as Array[ZonaEvaluacion]
	return p


## Abanico de 22 cm a 15 cm: a 17,5 cm mide 25,67 cm.
static func pistola() -> FichaPistola:
	var p := FichaPistola.new()
	p.id = "pistola_prueba"
	p.nombre = "Pistola de prueba"
	p.diametro_boquilla_mm = 1.3
	p.caudal_maximo_ml_min = 200.0
	p.distancia_referencia_m = 0.15
	p.anchura_abanico_m = 0.22
	p.relacion_aspecto_abanico = 0.25
	p.sigma_relativa_abanico = 0.4
	p.eficiencia_transferencia_base = 0.65
	return p


## Los valores de CLAUDE.md y, para el resto, los de data/evaluacion/por_defecto.tres
## en el momento de escribir los tests (copiados para que Fede pueda cambiar aquel).
static func criterios() -> CriteriosEvaluacion:
	var c := CriteriosEvaluacion.new()
	c.id = "criterios_prueba"
	c.distancia_optima_min_m = 0.15
	c.distancia_optima_max_m = 0.20
	c.distancia_aceptable_min_m = 0.12
	c.distancia_aceptable_max_m = 0.25
	# Velocidad correcta 0,45 m/s con ± 33,3 %: la ventana de 0,3 a 0,6 m/s (fija para que los tests no
	# dependan del equipo; con 0 Evaluador la calcularía con el equipo de la sesión).
	c.velocidad_correcta_m_s = 0.45
	c.velocidad_tolerancia_pct = 100.0 / 3.0
	c.solape_objetivo_pct = 50.0
	c.solape_tolerancia_pct = 15.0
	c.angulo_maximo_grados = 10.0
	c.factor_descuelgue = 2.0
	c.fraccion_sin_cubrir = 0.1
	c.nota_maxima = 10.0
	c.peso_espesor = 0.35
	c.peso_uniformidad = 0.2
	c.peso_tecnica = 0.25
	c.peso_eficiencia = 0.1
	c.peso_defectos = 0.1
	c.coeficiente_variacion_maximo = 0.5
	c.fraccion_eficiencia_buena = 1.0
	c.peso_tecnica_distancia = 0.3
	c.peso_tecnica_velocidad = 0.25
	c.peso_tecnica_angulo = 0.15
	c.peso_tecnica_solape = 0.2
	c.peso_tecnica_gatillo = 0.1
	c.credito_distancia_aceptable = 0.5
	c.intervalo_maximo_muestra_s = 0.25
	c.velocidad_minima_direccion_m_s = 0.05
	c.angulo_cambio_pasada_grados = 60.0
	c.longitud_minima_pasada_m = 0.15
	c.angulo_maximo_pasadas_paralelas_grados = 30.0
	c.pausa_nueva_mano_s = 20.0
	c.retroceso_nueva_mano_franjas = 1.0
	c.area_minima_defecto_cm2 = 2.0
	c.area_severidad_maxima_pct = 5.0
	c.maximo_defectos_por_tipo = 5
	c.penalizacion_defectos = {"descuelgue": 0.5, "exceso_espesor": 0.2, "falta_espesor": 0.2, "sin_cubrir": 0.4,
			"piel_naranja": 0.15, "pulverizado_seco": 0.25, "mota": 0.2}
	c.agrupacion_radio_m = 0.03
	c.agrupacion_densidad_minima_dm2 = 1.0
	c.agrupacion_numero_minimo = 2
	c.piel_naranja_distancia_m = 0.25
	c.piel_naranja_factor_velocidad = 1.5
	c.piel_naranja_fraccion_minima = 0.5
	c.pulverizado_seco_fraccion_minima = 0.5
	c.pulverizado_seco_margen_presion_bar = 0.0
	c.longitud_minima_chorrera_m = 0.005
	c.puntos_chorrera = 0.3
	c.puntos_chorrera_por_cm = 0.15
	c.puntos_chorreras_maximo = 3.0
	c.velocidad_parada_m_s = 0.05
	c.tiempo_parada_causa_s = 0.5
	c.pasadas_excesivas = 3
	c.aplicar_tope_zona_critica = true
	c.porcentaje_sin_cubrir_zona_critica = 5.0
	c.nota_tope_zona_critica = 4.5
	c.umbral_apto = 5.0
	c.umbral_bien = 7.0
	c.umbral_excelente = 9.0
	c.numero_recomendaciones = 3
	c.perdida_minima_recomendacion = 0.1
	c.resolucion_mapa_evaluacion = 256
	c.carpeta_informes = "user://informes_prueba"
	return c


## Sesión con las fichas de prueba y la telemetría dada.
static func sesion(muestras: Array[TelemetriaPistola]) -> DatosSesionEvaluacion:
	var s := DatosSesionEvaluacion.new()
	s.id_sesion = "sesion_prueba"
	s.alumno = "Alumno de Prueba"
	s.intento = 1
	s.fecha_iso = "2026-11-04T10:20:30"
	s.pieza = pieza()
	s.producto = producto()
	s.pistola = pistola()
	s.criterios = criterios()
	s.muestras = muestras
	return s


# --- Mapas de espesor ---------------------------------------------------------

## Panel con todo el espesor seco a "seco_um".
static func mapa_uniforme(seco_um: float) -> MapaEspesor:
	var mapa := MapaEspesor.crear(100, 50, Vector2(ANCHO_PANEL, ALTO_PANEL), producto().solidos_volumen_pct / 100.0)
	mapa.configurar_plano(Vector3(0.0, ALTO_PANEL, 0.0), Vector3(ANCHO_PANEL, 0.0, 0.0), Vector3(0.0, -ALTO_PANEL, 0.0))
	rellenar(mapa, Rect2i(0, 0, 100, 50), seco_um)
	return mapa


## Zonas de la ficha de prueba sobre un mapa.
static func zonas(mapa: MapaEspesor) -> ZonasMapa:
	return ZonasMapa.desde_pieza(pieza(), mapa)


## Pone espesor seco "seco_um" (µm) en un rectángulo de texels.
static func rellenar(mapa: MapaEspesor, rect: Rect2i, seco_um: float) -> void:
	var humedo := producto().seco_a_humedo_um(seco_um)
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			mapa.humedo_um[y * mapa.ancho + x] = humedo


## Texel (x, y) que corresponde a un punto del panel en metros.
static func texel(x_m: float, y_m: float) -> Vector2i:
	return Vector2i(floori(x_m * 100.0), floori((ALTO_PANEL - y_m) * 100.0))


## Fila de texels de una pasada a la altura y_m.
static func fila(y_m: float) -> int:
	return texel(0.0, y_m).y


# --- Telemetría ---------------------------------------------------------------

## Una muestra. "x", "y" en metros del panel; la pistola a "distancia" de él.
static func muestra(t: float, x: float, y: float, distancia: float, velocidad: Vector3, gatillo: bool,
		angulo_grados: float = 0.0) -> TelemetriaPistola:
	var m := TelemetriaPistola.new()
	m.tiempo_s = t
	m.posicion_boquilla_m = Vector3(x, y, distancia)
	var giro := deg_to_rad(angulo_grados)
	m.direccion = Vector3(sin(giro), 0.0, -cos(giro))
	m.velocidad_m_s = velocidad
	m.gatillo_pulsado = gatillo
	m.apertura_gatillo = 1.0 if gatillo else 0.0
	m.caudal_ml_min = 200.0 if gatillo else 0.0
	m.apunta_a_pieza = x >= 0.0 and x <= ANCHO_PANEL and y >= 0.0 and y <= ALTO_PANEL
	m.distancia_superficie_m = distancia / cos(giro)
	m.angulo_normal_grados = angulo_grados
	m.punto_impacto_m = Vector3(x, y, 0.0)
	m.normal_superficie = Vector3(0, 0, 1)
	# Abanico abierto del todo y en vertical: técnica correcta para pasadas horizontales.
	m.eje_abanico = Vector3.UP
	m.anchura_abanico_m = pistola().anchura_abanico_m
	m.alto_abanico_m = pistola().anchura_abanico_m * pistola().relacion_aspecto_abanico
	m.regulacion_caudal = 1.0
	m.regulacion_abanico = 1.0
	return m


## Pasada horizontal a la altura y de x_desde a x_hasta. El gatillo va pulsado
## entre x_gatillo_on y x_gatillo_off (en el sentido de la marcha).
## Devuelve el tiempo final.
static func pasada(muestras: Array[TelemetriaPistola], t0: float, y: float, x_desde: float, x_hasta: float,
		velocidad: float, distancia: float, x_gatillo_on: float, x_gatillo_off: float,
		angulo_grados: float = 0.0) -> float:
	var sentido := signf(x_hasta - x_desde)
	var paso := velocidad / HZ
	var n := ceili(absf(x_hasta - x_desde) / paso)
	var t := t0
	for k in n + 1:
		var x := x_desde + sentido * minf(paso * k, absf(x_hasta - x_desde))
		var avance := (x - x_gatillo_on) * sentido
		var gatillo := avance >= 0.0 and (x_gatillo_off - x) * sentido >= 0.0
		muestras.append(muestra(t, x, y, distancia, Vector3(sentido * velocidad, 0, 0), gatillo, angulo_grados))
		t += 1.0 / HZ
	return t


## Movimiento vertical con el gatillo suelto (cambio de fila fuera de la pieza).
static func bajar(muestras: Array[TelemetriaPistola], t0: float, x: float, y_desde: float, y_hasta: float,
		distancia: float) -> float:
	var velocidad := 0.5
	var paso := velocidad / HZ
	var n := ceili(absf(y_hasta - y_desde) / paso)
	var t := t0
	for k in range(1, n + 1):
		var y := y_desde + signf(y_hasta - y_desde) * paso * k
		muestras.append(muestra(t, x, y, distancia, Vector3(0, -velocidad, 0), false))
		t += 1.0 / HZ
	return t


## Pistola quieta con el gatillo pulsado durante "duracion" segundos.
static func parada(muestras: Array[TelemetriaPistola], t0: float, x: float, y: float, distancia: float,
		duracion: float) -> float:
	var t := t0
	for k in roundi(duracion * HZ):
		muestras.append(muestra(t, x, y, distancia, Vector3.ZERO, true))
		t += 1.0 / HZ
	return t


## Alturas de las pasadas: la primera en y_inicial y bajando "separacion".
static func alturas(y_inicial: float, separacion: float, cuantas: int) -> PackedFloat32Array:
	var ys := PackedFloat32Array()
	for k in cuantas:
		ys.append(y_inicial - separacion * k)
	return ys


## Anchura del abanico de la pistola de prueba a una distancia.
static func anchura_abanico(distancia: float) -> float:
	return pistola().anchura_abanico_a(distancia)


## Pintado en zigzag con buena técnica por defecto: gatillo pulsado antes de
## entrar (x = −0,1) y soltado después de salir (x = 1,1), cambio de fila fuera
## de la pieza con el gatillo suelto. "opciones" permite estropear cada pasada:
##   "velocidades", "distancias", "angulos": un valor por pasada
##   "gatillo_on", "gatillo_off": x (en el sentido de la marcha) donde se aprieta/suelta
##   "sin_soltar": true = no se suelta el gatillo al cambiar de fila
static func zigzag(ys: PackedFloat32Array, opciones: Dictionary = {}) -> Array[TelemetriaPistola]:
	var muestras: Array[TelemetriaPistola] = []
	var t := 0.0
	var ida := true
	var sin_soltar: bool = opciones.get("sin_soltar", false)
	for k in ys.size():
		var v: float = opciones.get("velocidades", [])[k] if opciones.has("velocidades") else 0.45
		var d: float = opciones.get("distancias", [])[k] if opciones.has("distancias") else 0.175
		var a: float = opciones.get("angulos", [])[k] if opciones.has("angulos") else 0.0
		var desde := -0.15 if ida else ANCHO_PANEL + 0.15
		var hasta := ANCHO_PANEL + 0.15 if ida else -0.15
		var on_ida: float = opciones.get("gatillo_on", -0.1)
		var off_ida: float = opciones.get("gatillo_off", ANCHO_PANEL + 0.1)
		var on := on_ida if ida else ANCHO_PANEL - on_ida
		var off := off_ida if ida else ANCHO_PANEL - off_ida
		if sin_soltar:
			on = desde
			off = hasta
		t = pasada(muestras, t, ys[k], desde, hasta, v, d, on, off, a)
		if k < ys.size() - 1:
			if sin_soltar:
				# Cambio de fila con el gatillo pulsado, fuera de la pieza.
				var bajada: Array[TelemetriaPistola] = []
				var t2 := bajar(bajada, t, hasta, ys[k], ys[k + 1], d)
				for m in bajada:
					m.gatillo_pulsado = true
					m.caudal_ml_min = 200.0
				muestras.append_array(bajada)
				t = t2
			else:
				t = bajar(muestras, t, hasta, ys[k], ys[k + 1], d)
		ida = not ida
	return muestras


## Cuatro pasadas al 50 % de solape a 17,5 cm (separación = media anchura de abanico).
static func alturas_buenas() -> PackedFloat32Array:
	return alturas(0.45, anchura_abanico(0.175) / 2.0, 4)
