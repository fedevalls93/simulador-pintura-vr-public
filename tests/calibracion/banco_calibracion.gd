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
		"distancia_m": 0.175,
		"solape_pct": 50.0,
		"boquilla_mm": 0.0,
		"presion_bar": 0.0,
		"regulacion_caudal": 1.0,
		"manos": 1,
		"pausa_entre_manos_s": 0.0,
		"completa": false,    # false: solo la zona de medida (rápido); true: toda la chapa
	}


## La boquilla (mm) con la que se calibra el producto: la de su ficha (metadata/boquilla_calibracion_mm).
static func boquilla_de(producto: FichaProducto, pistola: FichaPistola) -> float:
	return float(producto.get_meta("boquilla_calibracion_mm", pistola.diametro_boquilla_mm))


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
	var franja: float = pistola.anchura_abanico_a(float(o["distancia_m"])) * superficie.condiciones_pulverizado().factor_abanico
	var separacion: float = franja * (1.0 - float(o["solape_pct"]) / 100.0)
	var muestras: Array[TelemetriaPistola] = []
	var t := 0.0
	var completa: bool = bool(o["completa"])
	for k in int(o["manos"]):
		t = _mano_en_zigzag(superficie, muestras, t, pistola, caudal, float(o["velocidad_m_s"]), float(o["distancia_m"]),
				separacion, franja, completa)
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


## Pasadas horizontales de lado a lado (empiezan y terminan fuera de lo que se mide, con el gatillo
## a fondo todo el rato). Rápida: solo las filas que hacen falta para la zona de medida. Completa: de
## arriba abajo de toda la chapa. Devuelve el tiempo final.
static func _mano_en_zigzag(superficie: SuperficiePintable, muestras: Array[TelemetriaPistola], t0: float,
		pistola: FichaPistola, caudal: float, velocidad: float, distancia: float, separacion: float,
		franja: float, completa: bool) -> float:
	var t := t0
	var ida := true
	var semi_x := (ANCHO_PIEZA_M * 0.5 + 0.12) if completa else (MEDIDA_X_M + 0.1)
	# Filas: las que alcanzan la zona de medida (±media franja) más una de margen a cada lado.
	var semi_y := (ALTO_PIEZA_M * 0.5 + 0.1) if completa else (separacion * 0.5 + franja * 0.5 + separacion)
	var y := semi_y
	while y > -semi_y - 1e-6:
		var x0 := -semi_x if ida else semi_x
		var x1 := semi_x if ida else -semi_x
		var n := roundi(absf(x1 - x0) / velocidad * FRECUENCIA_HZ)
		for i in n + 1:
			var f := float(i) / n
			var m := _muestra(t, Vector3(lerpf(x0, x1, f), y, distancia), caudal, pistola, distancia)
			m.velocidad_m_s = Vector3(signf(x1 - x0) * velocidad, 0, 0)
			superficie.depositar(m)
			muestras.append(m)
			t += 1.0 / FRECUENCIA_HZ
		y -= separacion
		ida = not ida
		# Cambio de fila con el gatillo suelto: avanza el reloj sin pintar.
		var suelta := _muestra(t, Vector3(x1, y, distancia), 0.0, pistola, distancia)
		suelta.gatillo_pulsado = false
		suelta.apertura_gatillo = 0.0
		suelta.apunta_a_pieza = false
		suelta.velocidad_m_s = Vector3(0, -0.5, 0)
		superficie.depositar(suelta)
		muestras.append(suelta)
		t += 0.4
	return t


static func _muestra(t: float, boquilla: Vector3, caudal: float, pistola: FichaPistola, distancia: float) -> TelemetriaPistola:
	var m := TelemetriaPistola.new()
	m.tiempo_s = t
	m.posicion_boquilla_m = boquilla
	m.direccion = Vector3.FORWARD
	m.eje_abanico = Vector3.UP
	m.anchura_abanico_m = pistola.anchura_abanico_m
	m.alto_abanico_m = pistola.anchura_abanico_m * pistola.relacion_aspecto_abanico
	m.regulacion_abanico = 1.0
	m.regulacion_caudal = 1.0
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
