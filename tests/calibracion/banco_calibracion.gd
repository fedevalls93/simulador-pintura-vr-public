extends RefCounted
## Banco de calibración: pinta manos completas sobre el panel plano con el código real de
## paint/ (motor de CPU) y las fichas reales de data/ (producto, pistola, ajustes de
## pintura, pieza, criterios), y mide el espesor y la nota que salen.
##
## A diferencia de los demás tests, aquí SÍ se leen las fichas de data/: la idea es que,
## cuando Fede cambie un valor, estos tests avisen de si algo deja de cuadrar con la hoja
## técnica del producto (no es un fallo del código: es una señal para revisar el valor).
## No es un test: no empieza por test_.

const PIEZA_ID := "panel_plano"
const FRECUENCIA_HZ := 90.0
## Mapa de espesor de la práctica. El motor de CPU es lento (en las gafas pinta la GPU): la mano
## rápida usa 64 texels de lado (unos 10 mm) y la completa, que se evalúa por zonas, también 64.
const LADO_MAPA_RAPIDO := 64
const LADO_MAPA_COMPLETO := 64
## Zona de medida (mano "rápida"): el centro de la chapa, ±6 cm a lo largo de la pasada y una
## separación entre pasadas entera (así la media es exacta: el reparto es periódico).
const MEDIDA_X_M := 0.06
## Una mano "completa" cubre toda la chapa de 60 × 40 cm (para evaluar la nota).
const ANCHO_PIEZA_M := 0.6
const ALTO_PIEZA_M := 0.4


## Valores de una mano "bien dada": a la distancia óptima, con el 50 % de solape y con la boquilla y
## la presión recomendadas del producto (0 = las de la ficha).
static func opciones_buenas() -> Dictionary:
	return {
		"velocidad_m_s": 0.45,
		"distancia_m": 0.125,
		"solape_pct": 50.0,
		"boquilla_mm": 0.0,
		"presion_bar": 0.0,
		"regulacion_caudal": 1.0,
		"regulacion_abanico": 1.0,
		# true: la separación entre pasadas sale de la franja que mide la evaluación (sin el efecto de la
		# presión sobre el abanico), que es lo que ve el alumno; false: la franja real del motor.
		"separacion_segun_evaluacion": false,
		"manos": 1,
		"pausa_entre_manos_s": 0.0,
		"completa": false,    # false: solo la zona de medida (rápido); true: toda la chapa
		# Pasadas colocadas como la línea guía del tutorial (PlanificadorPasadasTutorial) en vez de una
		# rejilla que sobra por arriba y por abajo. Solo con "completa".
		"lineas_guia": false,
		# Imperfecciones de un alumno (vacío = pasadas perfectas). Ver perturbaciones_*().
		"ruido": {},
		# Parada con el gatillo apretado en el centro de la pasada número "parada_pasada" (0 = la
		# primera) de la primera mano, durante "parada_s" segundos (0 = sin parada).
		"parada_s": 0.0,
		"parada_pasada": 0,
	}


## Un alumno que sigue la bola guía y la línea amarilla: velocidad constante con un 6 % de error por
## pasada y un 8 % de vaivén dentro de ella, a 12,5 ± 1,5 cm, a ± 1 cm de la línea y un poco inclinado.
static func perturbaciones_siguiendo_la_guia(semilla: int = 1) -> Dictionary:
	return {
		"semilla": semilla,
		"velocidad_pasada_pct": 6.0, "velocidad_dentro_pct": 8.0,
		"distancia_pasada_m": 0.015, "distancia_dentro_m": 0.01,
		"posicion_y_m": 0.01, "angulo_medio_grados": 4.0, "angulo_variacion_grados": 2.0,
	}


## Un principiante decente que no sigue la guía: la velocidad cambia un 22 % de una pasada a otra y se
## mueve ±25 % dentro de cada una, la distancia va de 8,5 a 16,5 cm (± 4 cm), las pasadas se ponen a ojo
## (± 2,5 cm de donde tocaba) y la pistola va inclinada unos 9°. Es una suposición de cómo pinta quien
## empieza: entre alumnos con este perfil, la nota de una práctica varía de 4 a 8,5 en Fácil.
static func perturbaciones_principiante(semilla: int = 1) -> Dictionary:
	return {
		"semilla": semilla,
		"velocidad_pasada_pct": 22.0, "velocidad_dentro_pct": 25.0,
		"distancia_pasada_m": 0.04, "distancia_dentro_m": 0.025,
		"posicion_y_m": 0.025, "angulo_medio_grados": 9.0, "angulo_variacion_grados": 4.0,
	}


## La boquilla (mm) con la que se calibra el producto: la de su ficha (metadata/boquilla_calibracion_mm).
static func boquilla_de(producto: FichaProducto, pistola: FichaPistola) -> float:
	return float(producto.get_meta("boquilla_calibracion_mm", pistola.diametro_boquilla_mm))


## El equipo con el que pinta pintar() con estas opciones (boquilla de calibración del producto y presión
## recomendada del producto si no se piden otras, y los pomos pedidos).
static func equipo_de(producto: FichaProducto, pistola: FichaPistola, opciones: Dictionary = {}) -> EquipoPulverizacion:
	var o := opciones_buenas()
	o.merge(opciones, true)
	var equipo := EquipoPulverizacion.new()
	equipo.boquilla_mm = float(o["boquilla_mm"]) if float(o["boquilla_mm"]) > 0.0 else boquilla_de(producto, pistola)
	equipo.presion_bar = float(o["presion_bar"]) if float(o["presion_bar"]) > 0.0 else producto.presion_recomendada_bar
	equipo.regulacion_caudal = float(o["regulacion_caudal"])
	equipo.regulacion_abanico = float(o["regulacion_abanico"])
	return equipo


## La velocidad correcta (core/velocidad_correcta.gd) para lo que pinta pintar() con estas opciones: a su
## distancia y con su solape.
static func velocidad_correcta(producto: FichaProducto, pistola: FichaPistola, opciones: Dictionary = {}) -> float:
	var o := opciones_buenas()
	o.merge(opciones, true)
	return VelocidadCorrecta.calcular(producto, pistola, equipo_de(producto, pistola, opciones),
			float(o["distancia_m"]), float(o["solape_pct"]))


## Pinta "manos" manos en zigzag y devuelve las medidas:
##   humedo_medio_um, seco_medio_um   media sobre la zona de medida, de todas las manos juntas
##   humedo_min_um, humedo_max_um     extremos en esa zona (rayas entre pasadas)
##   caudal_ml_min, anchura_franja_m, separacion_m
##   pintura_gastada_ml, eficiencia
##   capas (CapasPintura) y mapa (MapaEspesor a 256), muestras (telemetría) y pieza
static func pintar(escena: Node, producto: FichaProducto, pistola: FichaPistola, opciones: Dictionary = {},
		ajustes_pistola: AjustesPistola = null) -> Dictionary:
	var o := opciones_buenas()
	o.merge(opciones, true)
	if ajustes_pistola == null:
		ajustes_pistola = load("res://data/ajustes_pistola/por_defecto.tres") as AjustesPistola
	var pieza := Fichas.pieza(PIEZA_ID).duplicate() as FichaPieza
	pieza.resolucion_mapa_espesor = LADO_MAPA_COMPLETO if bool(o["completa"]) else LADO_MAPA_RAPIDO
	var generada := CatalogoPiezas.generar(pieza)
	var malla := MeshInstance3D.new()
	malla.mesh = generada.malla
	escena.add_child(malla)
	var superficie := SuperficiePintable.new()
	superficie.escuchar_bus = false
	superficie.forzar_cpu = true
	superficie.ajustes = AjustesPintura.por_defecto()
	superficie.calidad = _calidad()
	malla.add_child(superficie)
	if not superficie.inicializar(pieza, producto, pistola):
		return {}
	# Presión de aire: la recomendada del producto (la de la práctica empieza en AjustesPintura.presion_aire_bar,
	# que es la misma en todos los productos de data/).
	var presion: float = float(o["presion_bar"]) if float(o["presion_bar"]) > 0.0 else producto.presion_recomendada_bar
	superficie.establecer_presion_aire(presion)
	var boquilla: float = float(o["boquilla_mm"]) if float(o["boquilla_mm"]) > 0.0 else boquilla_de(producto, pistola)
	superficie.establecer_boquilla(boquilla)
	var caudal: float = CalculosPistola.caudal_ml_min(pistola, ajustes_pistola, 1.0, float(o["regulacion_caudal"]), boquilla)
	var franja: float = CalculosPistola.anchura_abanico_m(pistola, float(o["regulacion_abanico"])) \
			* float(o["distancia_m"]) / pistola.distancia_referencia_m
	if not bool(o["separacion_segun_evaluacion"]):
		franja *= superficie.condiciones_pulverizado().factor_abanico
	var separacion: float = franja * (1.0 - float(o["solape_pct"]) / 100.0)
	var ruido := Ruido.new(o["ruido"] as Dictionary)
	var muestras: Array[TelemetriaPistola] = []
	var t := 0.0
	var completa: bool = bool(o["completa"])
	for k in int(o["manos"]):
		var parada := {"pasada": int(o["parada_pasada"]), "s": float(o["parada_s"])} if k == 0 else {}
		t = _mano_en_zigzag(superficie, muestras, t, pistola, caudal, float(o["velocidad_m_s"]), float(o["distancia_m"]),
				separacion, franja, completa, float(o["regulacion_caudal"]), float(o["regulacion_abanico"]),
				bool(o["lineas_guia"]), ruido, parada)
		t += float(o["pausa_entre_manos_s"])
	var mapa := superficie.obtener_mapa(0)
	malla.queue_free()
	var resultado := _medir(mapa, producto, separacion)
	resultado["caudal_ml_min"] = caudal
	resultado["boquilla_mm"] = boquilla
	resultado["anchura_franja_m"] = franja
	resultado["separacion_m"] = separacion
	resultado["pintura_gastada_ml"] = superficie.contabilidad()["pintura_emitida_ml"]
	resultado["eficiencia"] = superficie.eficiencia_transferencia()
	resultado["capas"] = mapa.get_meta(CapasPintura.META, {})
	resultado["mapa"] = mapa
	resultado["muestras"] = muestras
	resultado["pieza"] = pieza
	resultado["tiempo_final_s"] = t
	return resultado


## Evalúa lo pintado con las fichas de data/ (pieza, producto, pistola, criterios del nivel de dificultad).
static func evaluar(resultado: Dictionary, producto: FichaProducto, pistola: FichaPistola,
		dificultad_id: String = "medio") -> ResultadoEvaluacionCompleto:
	var pieza: FichaPieza = resultado["pieza"]
	var sesion := DatosSesionEvaluacion.new()
	sesion.id_sesion = "calibracion"
	sesion.alumno = "Calibración"
	sesion.intento = 1
	sesion.fecha_iso = "2026-11-09T10:00:00"
	sesion.pieza = pieza
	sesion.producto = producto
	sesion.pistola = pistola
	sesion.criterios = Fichas.criterios_con_dificultad(pieza.criterios_evaluacion_id, dificultad_id)
	sesion.dificultad_id = dificultad_id
	sesion.boquilla_mm = float(resultado["boquilla_mm"])
	# Como RegistroSesion: los ajustes de pintura de data/ (viscosidad de referencia, curva de cubrición).
	sesion.ajustes_pintura = AjustesPintura.por_defecto()
	var muestras: Array[TelemetriaPistola] = resultado["muestras"]
	sesion.muestras = muestras
	return Evaluador.evaluar(sesion, resultado["mapa"])


static func _calidad() -> CalidadPintura:
	var c := CalidadPintura.new()
	c.id = "calidad_calibracion"
	c.oclusion_activada = true
	c.resolucion_oclusion = 128
	c.efectos_bordes_activados = false
	c.niebla_overspray_activada = false
	c.resolucion_niebla = 48
	c.frecuencia_niebla_hz = 5.0
	c.frecuencia_acabado_hz = 30.0
	c.muestras_descuelgue = 24
	return c


## Imperfecciones de un alumno, reproducibles (misma semilla = mismas manos). Cada pasada
## tiene su error de velocidad, distancia y posición, y dentro de ella la velocidad y la distancia
## vaivén suavemente.
class Ruido:
	var activo := false
	var rng := RandomNumberGenerator.new()
	var velocidad_pasada := 0.0
	var velocidad_dentro := 0.0
	var distancia_pasada := 0.0
	var distancia_dentro := 0.0
	var posicion_y := 0.0
	var angulo_medio := 0.0
	var angulo_variacion := 0.0

	func _init(datos: Dictionary) -> void:
		activo = not datos.is_empty()
		if not activo:
			return
		rng.seed = int(datos.get("semilla", 1))
		velocidad_pasada = float(datos.get("velocidad_pasada_pct", 0.0)) / 100.0
		velocidad_dentro = float(datos.get("velocidad_dentro_pct", 0.0)) / 100.0
		distancia_pasada = float(datos.get("distancia_pasada_m", 0.0))
		distancia_dentro = float(datos.get("distancia_dentro_m", 0.0))
		posicion_y = float(datos.get("posicion_y_m", 0.0))
		angulo_medio = float(datos.get("angulo_medio_grados", 0.0))
		angulo_variacion = float(datos.get("angulo_variacion_grados", 0.0))

	## Número con la forma de una campana de media 0 y desviación 1 (suma de tres uniformes), acotado a ±2,5.
	func campana() -> float:
		return clampf((rng.randf() + rng.randf() + rng.randf() - 1.5) * 2.0, -2.5, 2.5)


## Pasadas horizontales de lado a lado (empiezan y terminan fuera de lo que se mide, con el gatillo
## a fondo todo el rato). Rápida: solo las filas que hacen falta para la zona de medida. Completa: de
## arriba abajo de toda la chapa (con "lineas_guia", en las alturas del planificador del tutorial).
## Con ruido, cada pasada lleva su velocidad, su distancia y su altura imperfectas. Con "parada"
## ({"pasada": k, "s": segundos}), la pistola se queda quieta con el gatillo apretado al pasar por el
## centro de la pasada k. Devuelve el tiempo final.
static func _mano_en_zigzag(superficie: SuperficiePintable, muestras: Array[TelemetriaPistola], t0: float,
		pistola: FichaPistola, caudal: float, velocidad: float, distancia: float, separacion: float,
		franja: float, completa: bool, reg_caudal: float, reg_abanico: float, lineas_guia: bool,
		ruido: Ruido, parada: Dictionary = {}) -> float:
	var t := t0
	var ida := true
	# Salen y entran fuera de la pieza, como un alumno que aprieta y suelta el gatillo fuera de ella: 12 cm fuera
	# (la línea guía del tutorial sigue 8 cm fuera de cada lado) y, en la mano rápida, 5 cm (más que la mitad
	# del abanico a lo largo del avance), para que la vuelta no deje pintura doble dentro de la pieza.
	var margen := 0.05 if not completa else (0.08 if lineas_guia else 0.12)
	var semi_x := ANCHO_PIEZA_M * 0.5 + margen
	var alturas := PackedFloat32Array()
	if completa and lineas_guia:
		alturas = PlanificadorPasadasTutorial.alturas_previstas(ALTO_PIEZA_M, franja, 100.0 * (1.0 - separacion / franja), 0.0)
	else:
		# Filas: las que alcanzan la zona de medida (±media franja) más una de margen a cada lado.
		var semi_y := (ALTO_PIEZA_M * 0.5 + 0.1) if completa else (separacion * 0.5 + franja * 0.5 + separacion)
		var y_fila := semi_y
		while y_fila > -semi_y - 1e-6:
			alturas.append(y_fila)
			y_fila -= separacion
	for k in alturas.size():
		var y: float = alturas[k]
		var v_pasada := velocidad
		var d_pasada := distancia
		var fase_v := 0.0
		var fase_d := 0.0
		if ruido.activo:
			y += ruido.posicion_y * ruido.campana()
			v_pasada = velocidad * maxf(1.0 + ruido.velocidad_pasada * ruido.campana(), 0.3)
			d_pasada = clampf(distancia + ruido.distancia_pasada * ruido.campana(), 0.08, 0.35)
			fase_v = ruido.rng.randf() * TAU
			fase_d = ruido.rng.randf() * TAU
		var x0 := -semi_x if ida else semi_x
		var x1 := semi_x if ida else -semi_x
		var sentido := signf(x1 - x0)
		var x := x0
		var final_pasada := false
		while not final_pasada:
			var avance := absf(x - x0) / absf(x1 - x0)
			var v := v_pasada
			var d := d_pasada
			var angulo := 0.0
			if ruido.activo:
				v = v_pasada * (1.0 + ruido.velocidad_dentro * sin(TAU * 1.5 * avance + fase_v))
				d = clampf(d_pasada + ruido.distancia_dentro * sin(TAU * 1.0 * avance + fase_d), 0.06, 0.4)
				angulo = absf(ruido.angulo_medio + ruido.angulo_variacion * ruido.campana())
			var m := _muestra(t, Vector3(x, y, d), caudal, pistola, d, reg_caudal, reg_abanico)
			m.velocidad_m_s = Vector3(sentido * v, 0, 0)
			m.angulo_normal_grados = angulo
			superficie.depositar(m)
			muestras.append(m)
			t += 1.0 / FRECUENCIA_HZ
			var x_siguiente := x + sentido * v / FRECUENCIA_HZ
			if not parada.is_empty() and k == int(parada["pasada"]) and float(parada["s"]) > 0.0 \
					and x * sentido < 0.0 and x_siguiente * sentido >= 0.0:
				# Se para en el centro de la pieza con el gatillo apretado.
				var quieta_hasta := t + float(parada["s"])
				while t < quieta_hasta:
					var q := _muestra(t, Vector3(0.0, y, d), caudal, pistola, d, reg_caudal, reg_abanico)
					q.velocidad_m_s = Vector3.ZERO
					q.angulo_normal_grados = angulo
					superficie.depositar(q)
					muestras.append(q)
					t += 1.0 / FRECUENCIA_HZ
			x = x_siguiente
			final_pasada = (x - x1) * sentido >= 0.0
		ida = not ida
		# Cambio de fila con el gatillo suelto: avanza el reloj sin pintar.
		var y_siguiente: float = alturas[k + 1] if k + 1 < alturas.size() else y - separacion
		var suelta := _muestra(t, Vector3(x1, y_siguiente, distancia), 0.0, pistola, distancia, reg_caudal, reg_abanico)
		suelta.gatillo_pulsado = false
		suelta.apertura_gatillo = 0.0
		suelta.apunta_a_pieza = false
		suelta.velocidad_m_s = Vector3(0, -0.5, 0)
		superficie.depositar(suelta)
		muestras.append(suelta)
		t += 0.4
	return t


static func _muestra(t: float, boquilla: Vector3, caudal: float, pistola: FichaPistola, distancia: float,
		reg_caudal: float = 1.0, reg_abanico: float = 1.0) -> TelemetriaPistola:
	var m := TelemetriaPistola.new()
	m.tiempo_s = t
	m.posicion_boquilla_m = boquilla
	m.direccion = Vector3.FORWARD
	m.eje_abanico = Vector3.UP
	m.anchura_abanico_m = CalculosPistola.anchura_abanico_m(pistola, reg_abanico)
	m.alto_abanico_m = CalculosPistola.alto_abanico_m(pistola, reg_abanico)
	m.regulacion_abanico = reg_abanico
	m.regulacion_caudal = reg_caudal
	m.gatillo_pulsado = true
	m.apertura_gatillo = 1.0
	m.caudal_ml_min = caudal
	m.apunta_a_pieza = absf(boquilla.x) <= 0.3 and absf(boquilla.y) <= 0.2
	m.distancia_superficie_m = distancia
	m.angulo_normal_grados = 0.0
	m.punto_impacto_m = Vector3(boquilla.x, boquilla.y, 0.0)
	m.normal_superficie = Vector3.BACK
	return m


## Media del espesor húmedo en la zona de medida: |x| ≤ MEDIDA_X_M y una separación entre pasadas
## entera centrada en y = 0 (el reparto es periódico, así la media no depende de dónde caigan las rayas).
static func _medir(mapa: MapaEspesor, producto: FichaProducto, separacion: float) -> Dictionary:
	var suma := 0.0
	var peso := 0.0
	var minimo := INF
	var maximo := -INF
	var cuantos := 0
	for i in mapa.num_texels():
		if not mapa.pertenece_a_pieza(i):
			continue
		var p := mapa.posicion_m[i]
		if absf(p.x) > MEDIDA_X_M or absf(p.y) > separacion * 0.5:
			continue
		var h := mapa.humedo_um[i]
		var a := mapa.area_m2[i]
		suma += h * a
		peso += a
		minimo = minf(minimo, h)
		maximo = maxf(maximo, h)
		cuantos += 1
	var media := suma / maxf(peso, 1e-9)
	return {
		"humedo_medio_um": media,
		"seco_medio_um": producto.humedo_a_seco_um(media),
		"humedo_min_um": minimo,
		"humedo_max_um": maximo,
		"texels_medidos": cuantos,
	}
