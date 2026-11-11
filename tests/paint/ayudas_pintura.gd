extends RefCounted
## Utilidades compartidas por los tests de paint/ (no es un test: no empieza por test_).
##
## Las fichas se crean aquí, no se leen de data/, para que Fede pueda cambiar
## los valores por defecto sin romper los tests.

const ANCHO_PANEL_M := 1.0
const ALTO_PANEL_M := 0.5
const DISTANCIA_M := 0.15
const FRECUENCIA_HZ := 90.0

# Borde del abanico (en sigmas) calculado una vez para ventana().
static var _inicio_borde := -1.0
static var _fin_borde := -1.0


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


static func producto() -> FichaProducto:
	var p := FichaProducto.new()
	p.id = "producto_prueba"
	p.nombre = "Imprimación de prueba"
	p.tipo = "imprimacion"
	p.solidos_volumen_pct = 35.0
	p.espesor_seco_objetivo_um = 20.0
	p.espesor_seco_min_um = 15.0
	p.espesor_seco_max_um = 25.0
	# Aplicación: 1 mano, 10 min de oreo y la viscosidad de referencia de data/ajustes_pintura/
	# (el umbral de descuelgue no cambia por la viscosidad).
	p.manos_recomendadas = 1
	p.tiempo_oreo_s = 600.0
	p.viscosidad_ford4_s = AjustesPintura.por_defecto().viscosidad_referencia_ford4_s
	p.espesor_cubricion_total_um = 20.0
	return p


static func pieza(resolucion: int) -> FichaPieza:
	var p := FichaPieza.new()
	p.id = "panel_prueba"
	p.nombre = "Panel de prueba"
	p.origen = "procedural"
	p.generador = "panel_plano"
	p.dimensiones_m = Vector3(ANCHO_PANEL_M, ALTO_PANEL_M, 0.002)
	p.resolucion_mapa_espesor = resolucion
	p.producto_id = "imprimacion_epoxi"
	p.criterios_evaluacion_id = "por_defecto"
	return p


static func ajustes() -> AjustesPintura:
	return AjustesPintura.por_defecto().duplicate() as AjustesPintura


static func modelo() -> ModeloPulverizacion:
	return ModeloPulverizacion.crear(pistola(), ajustes())


## Calidad de pintura para tests: oclusión sí (en una pieza plana no cambia nada),
## bordes y niebla según se pida. Valores fijos, no los de data/.
static func calidad(oclusion: bool = true, bordes: bool = false, niebla: bool = false) -> CalidadPintura:
	var c := CalidadPintura.new()
	c.id = "calidad_prueba"
	c.oclusion_activada = oclusion
	c.resolucion_oclusion = 128
	c.efectos_bordes_activados = bordes
	c.niebla_overspray_activada = niebla
	c.resolucion_niebla = 48
	c.frecuencia_niebla_hz = 5.0
	c.frecuencia_acabado_hz = 30.0
	c.muestras_descuelgue = 24
	return c


## Configuración de motor para tests (ConfiguracionMotor) con los criterios de data/.
static func configuracion(oclusion: bool = true, bordes: bool = false) -> ConfiguracionMotor:
	return ConfiguracionMotor.crear(ajustes(), calidad(oclusion, bordes), producto(), pieza(65),
			Fichas.criterios("por_defecto"))


## SuperficiePintable con el motor de CPU sobre una malla, ya inicializada.
## El llamador debe añadir `malla` al árbol (add_child_autofree) antes: aquí se
## añade la superficie como hija de la malla.
static func superficie_en(malla: MeshInstance3D, lado: int, calidad_: CalidadPintura,
		cpu: bool = true, producto_: FichaProducto = null) -> SuperficiePintable:
	var superficie := SuperficiePintable.new()
	superficie.escuchar_bus = false
	superficie.forzar_cpu = cpu
	superficie.ajustes = ajustes()
	superficie.calidad = calidad_
	malla.add_child(superficie)
	superficie.inicializar(pieza(lado), producto_ if producto_ != null else producto(), pistola())
	return superficie


## Panel vertical en el plano XY centrado en el origen, cara delantera hacia +Z.
## UV: u = 0 en x = -ancho/2; v = 0 arriba (y = +alto/2), así que "abajo" en el
## mundo es "v creciente" en el mapa. uv_min/uv_max permiten dejar márgenes vacíos.
static func malla_panel(ancho_m: float = ANCHO_PANEL_M, alto_m: float = ALTO_PANEL_M,
		uv_min: Vector2 = Vector2.ZERO, uv_max: Vector2 = Vector2.ONE) -> ArrayMesh:
	var x0 := -ancho_m * 0.5
	var x1 := ancho_m * 0.5
	var y0 := -alto_m * 0.5
	var y1 := alto_m * 0.5
	var vertices := PackedVector3Array([
		Vector3(x0, y1, 0), Vector3(x1, y1, 0), Vector3(x1, y0, 0), Vector3(x0, y0, 0)])
	var uvs := PackedVector2Array([
		uv_min, Vector2(uv_max.x, uv_min.y), uv_max, Vector2(uv_min.x, uv_max.y)])
	var normales := PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	# Sentido horario visto desde +Z (cara delantera en Godot).
	var indices := PackedInt32Array([0, 1, 2, 0, 2, 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malla


## Índice del texel del panel (de malla_panel con UV completas) que contiene el punto (x, y).
static func texel_de(x: float, y: float, lado: int) -> int:
	var u := (x + ANCHO_PANEL_M * 0.5) / ANCHO_PANEL_M
	var v := (ALTO_PANEL_M * 0.5 - y) / ALTO_PANEL_M
	var tx := clampi(floori(u * lado), 0, lado - 1)
	var ty := clampi(floori(v * lado), 0, lado - 1)
	return ty * lado + tx


## Muestra de la pistola de prueba con el abanico abierto del todo y su eje mayor
## en vertical (pistola "derecha", para pasadas horizontales) salvo que se diga otro.
static func telemetria(tiempo_s: float, boquilla: Vector3, direccion: Vector3 = Vector3.FORWARD,
		pulsado: bool = true, caudal_ml_min: float = 200.0, eje_abanico: Vector3 = Vector3.UP) -> TelemetriaPistola:
	var t := TelemetriaPistola.new()
	t.tiempo_s = tiempo_s
	t.posicion_boquilla_m = boquilla
	t.direccion = direccion.normalized()
	t.eje_abanico = eje_abanico
	t.anchura_abanico_m = pistola().anchura_abanico_m
	t.alto_abanico_m = pistola().anchura_abanico_m * pistola().relacion_aspecto_abanico
	t.regulacion_abanico = 1.0
	t.regulacion_caudal = 1.0
	t.gatillo_pulsado = pulsado
	t.apertura_gatillo = 1.0 if pulsado else 0.0
	t.caudal_ml_min = caudal_ml_min if pulsado else 0.0
	t.apunta_a_pieza = true
	t.distancia_superficie_m = DISTANCIA_M
	return t


## Pistola quieta en `boquilla` durante `duracion_s`, muestras a `frecuencia_hz`.
static func pulverizar_quieta(superficie: SuperficiePintable, boquilla: Vector3, duracion_s: float,
		frecuencia_hz: float = FRECUENCIA_HZ, t0: float = 0.0) -> void:
	var muestras := roundi(duracion_s * frecuencia_hz)
	for i in muestras + 1:
		superficie.depositar(telemetria(t0 + i / frecuencia_hz, boquilla))


## Pasada recta de `desde` a `hasta` a `velocidad_m_s`, muestras a `frecuencia_hz`.
static func pasada(superficie: SuperficiePintable, desde: Vector3, hasta: Vector3, velocidad_m_s: float,
		frecuencia_hz: float = FRECUENCIA_HZ) -> void:
	var duracion := desde.distance_to(hasta) / velocidad_m_s
	var muestras := roundi(duracion * frecuencia_hz)
	for i in muestras + 1:
		var f := float(i) / muestras
		var t := telemetria(i / frecuencia_hz, desde.lerp(hasta, f))
		t.velocidad_m_s = (hasta - desde).normalized() * velocidad_m_s
		superficie.depositar(t)


## Sigma del eje mayor (m) a la distancia z, calculada aquí sin usar el modelo.
static func sigma_mayor_m(z: float) -> float:
	var p := pistola()
	var semieje := sqrt(pow(p.anchura_abanico_m * 0.5 * z / p.distancia_referencia_m, 2.0)
			+ pow(p.diametro_boquilla_mm * 0.0005, 2.0))
	return p.sigma_relativa_abanico * semieje


## Caída del borde del abanico, calculada aquí sin usar el modelo:
## 1 hasta inicio, 0 desde fin, smoothstep entre medias (rho en sigmas).
static func ventana(rho: float) -> float:
	if _fin_borde < 0.0:
		_fin_borde = 1.0 / pistola().sigma_relativa_abanico
		_inicio_borde = _fin_borde * (1.0 - ajustes().suavizado_borde_abanico)
	var fin := _fin_borde
	var inicio := _inicio_borde
	if rho >= fin:
		return 0.0
	if rho <= inicio:
		return 1.0
	var t := (rho - inicio) / (fin - inicio)
	return 1.0 - t * t * (3.0 - 2.0 * t)


## Integral numérica (trapecios, muy fina) de f(rho) entre 0 y el borde del abanico.
static func integral_hasta_el_borde(f: Callable) -> float:
	var fin := 1.0 / pistola().sigma_relativa_abanico
	var n := 20000
	var h := fin / n
	var suma: float = 0.5 * (f.call(0.0) + f.call(fin))
	for i in range(1, n):
		suma += f.call(i * h)
	return suma * h


## Tasa esperada en el centro del abanico (µm/s), calculada aquí sin usar el
## modelo, con la pistola perpendicular a una distancia z:
##   caudal/60 · eficiencia / (2π σx σy · masa), masa = ∫ exp(-ρ²/2) · ventana(ρ) · ρ dρ
static func tasa_centro_esperada(z: float, eficiencia: float) -> float:
	var p := pistola()
	var sigma_mayor := sigma_mayor_m(z)
	var sigma_menor := sigma_mayor * p.relacion_aspecto_abanico
	var masa := integral_hasta_el_borde(func(rho: float) -> float: return exp(-0.5 * rho * rho) * ventana(rho) * rho)
	var g := 1.0 / (2.0 * PI * sigma_mayor * sigma_menor * masa)
	return p.caudal_maximo_ml_min / 60.0 * eficiencia * g


## Malla con varios rectángulos planos, cada uno con su trozo de UV.
## caras: Array de diccionarios {"esquinas": [a, b, c, d] (sentido horario visto
## desde la cara delantera), "normal": Vector3, "uv": Rect2}. a ↔ uv.position,
## b ↔ (uv.end.x, uv.position.y), c ↔ uv.end, d ↔ (uv.position.x, uv.end.y).
static func malla_caras(caras: Array) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for cara: Dictionary in caras:
		var base := vertices.size()
		var esquinas: Array = cara["esquinas"]
		var uv: Rect2 = cara["uv"]
		for k in 4:
			vertices.append(esquinas[k])
			normales.append(cara["normal"])
		uvs.append_array([uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)])
		indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malla


## Rectángulo vertical paralelo al plano XY a la altura z, de x0 a x1 y de y0 a y1
## (cara delantera hacia +Z), con su trozo de UV.
static func cara_frontal(x0: float, x1: float, y0: float, y1: float, z: float, uv: Rect2) -> Dictionary:
	return {"esquinas": [Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(x1, y0, z), Vector3(x0, y0, z)],
			"normal": Vector3.BACK, "uv": uv}


## Panel de 1 × 0,5 m (z = 0) con una aleta perpendicular en x = 0 que sobresale
## `altura` hacia la pistola (cara visible hacia +X). Panel en u 0–0,75, aleta en u 0,8–1.
static func malla_panel_con_aleta(altura: float = 0.05) -> ArrayMesh:
	var panel := cara_frontal(-0.5, 0.5, -0.25, 0.25, 0.0, Rect2(0.0, 0.0, 0.75, 1.0))
	var aleta := {"esquinas": [Vector3(0.0, 0.25, altura), Vector3(0.0, 0.25, 0.0), Vector3(0.0, -0.25, 0.0),
			Vector3(0.0, -0.25, altura)], "normal": Vector3.RIGHT, "uv": Rect2(0.8, 0.0, 0.2, 1.0)}
	return malla_caras([panel, aleta])
