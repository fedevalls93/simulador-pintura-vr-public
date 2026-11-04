class_name ModeloPulverizacion
extends RefCounted
## Modelo físico de depósito de la pistola (referencia en CPU).
##
## Es la definición "oficial" del modelo: el shader de GPU (shaders/deposito.glsl)
## implementa exactamente las mismas fórmulas y los tests comparan ambos.
##
## Abanico: cono elíptico con vértice en la boquilla. A una distancia z (m) a lo
## largo del eje, el semieje mayor de la elipse es
##     a(z) = sqrt((semieje_ref · z / z_ref)² + radio_boquilla²)
## (cono de lados rectos que nunca es más estrecho que la boquilla) y el menor
## b(z) = relación_aspecto · a(z).
##
## Reparto dentro del abanico: gaussiana elíptica (Kwok 1991) con
## σx = sigma_relativa · a(z), σy = sigma_relativa · b(z). Se anula en el borde
## de la elipse del abanico con una caída suave (la última fracción
## `suavizado_borde` del semieje, para que el borde no sea un escalón) y se
## renormaliza para que su integral sobre el plano sea 1.
## Como el área del abanico crece con z², el espesor cae con la ley inversa al
## cuadrado de la distancia, "atenuada" cerca de la boquilla por radio_boquilla.
##
## Tasa de crecimiento del espesor húmedo en un punto de la pieza (µm/s):
##     caudal_ml_min / 60 · eficiencia(z) · G(x, y; z) · cos θ
## con G en 1/m², θ el ángulo entre el eje de la pistola y la normal, y
##     eficiencia(z) = clamp(eficiencia_base · exp(-perdida · (z - z_ref)), 0, 1).
## (1 ml/s repartido sobre 1 m² son 1 µm/s: por eso no hacen falta más factores.)

## Floats por subpaso en el formato que usan los motores (3 × vec4 en GPU):
##   [px, py, pz, dt_s,  dx, dy, dz, caudal_ml_min,  ux, uy, uz, 0]
## p = boquilla (m), d = eje (unitario), u = eje mayor del abanico (unitario, ⟂ d).
const FLOATS_POR_SUBPASO := 12

var semieje_ref_m: float
var distancia_ref_m: float
var radio_boquilla_m: float
var relacion_aspecto: float
var sigma_relativa: float
var eficiencia_base: float
var perdida_eficiencia_por_m: float
var distancia_maxima_m: float
var abanico_vertical: bool
var fraccion_paso_subpaso: float
var subpasos_maximos: int
var intervalo_maximo_s: float
## Fracción del semieje (0–1) en la que la gaussiana cae suavemente a cero en el borde.
var suavizado_borde: float

## Distancia de Mahalanobis² del borde del abanico (el abanico es la elipse a × b).
var corte_mahalanobis2: float
## Distancia de Mahalanobis (en sigmas) donde empieza la caída del borde y donde acaba.
var inicio_borde: float
var fin_borde: float
## 1 / (masa de la gaussiana recortada y suavizada): renormaliza el reparto.
var normalizacion_recorte: float


static func crear(pistola: FichaPistola, ajustes: AjustesPintura) -> ModeloPulverizacion:
	var modelo := ModeloPulverizacion.new()
	modelo.semieje_ref_m = pistola.anchura_abanico_m * 0.5
	modelo.distancia_ref_m = pistola.distancia_referencia_m
	modelo.radio_boquilla_m = pistola.diametro_boquilla_mm * 0.0005
	modelo.relacion_aspecto = pistola.relacion_aspecto_abanico
	modelo.sigma_relativa = pistola.sigma_relativa_abanico
	modelo.eficiencia_base = pistola.eficiencia_transferencia_base
	modelo.perdida_eficiencia_por_m = ajustes.perdida_eficiencia_por_m
	modelo.distancia_maxima_m = ajustes.distancia_maxima_m
	modelo.abanico_vertical = ajustes.abanico_vertical
	modelo.fraccion_paso_subpaso = ajustes.fraccion_paso_subpaso
	modelo.subpasos_maximos = ajustes.subpasos_maximos
	modelo.intervalo_maximo_s = ajustes.intervalo_maximo_s
	modelo.suavizado_borde = clampf(ajustes.suavizado_borde_abanico, 0.0, 1.0)
	modelo.fin_borde = 1.0 / modelo.sigma_relativa
	modelo.inicio_borde = modelo.fin_borde * (1.0 - modelo.suavizado_borde)
	modelo.corte_mahalanobis2 = modelo.fin_borde * modelo.fin_borde
	modelo.normalizacion_recorte = 1.0 / masa_radial(modelo.inicio_borde, modelo.fin_borde)
	return modelo


## Factor (0–1) que anula la gaussiana en el borde del abanico.
## rho: distancia de Mahalanobis (en sigmas) al centro.
static func ventana_borde(rho: float, inicio: float, fin: float) -> float:
	if fin <= inicio:
		return 1.0 if rho <= fin else 0.0
	return 1.0 - smoothstep(inicio, fin, rho)


## Masa de la gaussiana elíptica normalizada dentro del abanico, con la caída del borde:
## ∫₀^fin exp(-ρ²/2) · ventana(ρ) · ρ dρ (regla de Simpson). Sin recorte valdría 1.
static func masa_radial(inicio: float, fin: float) -> float:
	var n := 2000
	var h := fin / n
	var suma := 0.0
	for i in n + 1:
		var rho := i * h
		var f := exp(-0.5 * rho * rho) * ventana_borde(rho, inicio, fin) * rho
		var peso := 1.0 if i == 0 or i == n else (4.0 if i % 2 == 1 else 2.0)
		suma += peso * f
	return suma * h / 3.0


## Semieje mayor del abanico (m) a la distancia z (m).
func semieje_mayor_m(z: float) -> float:
	var cono := semieje_ref_m * z / distancia_ref_m
	return sqrt(cono * cono + radio_boquilla_m * radio_boquilla_m)


## Desviaciones típicas (m) de la gaussiana a la distancia z: (eje mayor, eje menor).
func sigmas_m(z: float) -> Vector2:
	var sigma_mayor := sigma_relativa * semieje_mayor_m(z)
	return Vector2(sigma_mayor, sigma_mayor * relacion_aspecto)


## Fracción de la pintura emitida que llega a la pieza a la distancia z (0–1).
func eficiencia_a(z: float) -> float:
	return clampf(eficiencia_base * exp(-perdida_eficiencia_por_m * (z - distancia_ref_m)), 0.0, 1.0)


## Eje mayor del abanico para un eje de pistola dado (unitario y perpendicular a él).
## La telemetría no trae el giro de la pistola sobre su eje: se supone que la
## pistola va "derecha" (su arriba es el arriba del mundo).
func eje_mayor_para(direccion: Vector3) -> Vector3:
	var d := direccion.normalized()
	var arriba := Vector3.UP - d * d.dot(Vector3.UP)
	if arriba.length_squared() < 1e-6:
		# Pistola apuntando en vertical: el "arriba" de la pistola es -Z del mundo.
		arriba = Vector3.FORWARD - d * d.dot(Vector3.FORWARD)
	arriba = arriba.normalized()
	return arriba if abanico_vertical else d.cross(arriba).normalized()


## Tasa de crecimiento del espesor húmedo (µm/s) en un punto de la superficie.
## punto y normal de la superficie; boquilla, eje (unitario) y eje mayor (unitario ⟂ eje).
func tasa_um_s(punto: Vector3, normal: Vector3, boquilla: Vector3, eje: Vector3,
		eje_mayor: Vector3, caudal_ml_min: float) -> float:
	var r := punto - boquilla
	var z := r.dot(eje)
	if z <= 1e-4 or z > distancia_maxima_m:
		return 0.0
	var coseno := -normal.dot(eje)
	if coseno <= 0.0:
		return 0.0
	var x := r.dot(eje_mayor)
	var y := r.dot(eje.cross(eje_mayor))
	var sigmas := sigmas_m(z)
	var m2 := (x * x) / (sigmas.x * sigmas.x) + (y * y) / (sigmas.y * sigmas.y)
	if m2 > corte_mahalanobis2:
		return 0.0
	var ventana := ventana_borde(sqrt(m2), inicio_borde, fin_borde)
	var g := exp(-0.5 * m2) * ventana * normalizacion_recorte / (TAU * sigmas.x * sigmas.y)
	return caudal_ml_min / 60.0 * eficiencia_a(z) * g * coseno


## Caudal (ml/min) que sale de la pistola en una muestra.
static func caudal_de(telemetria: TelemetriaPistola) -> float:
	return telemetria.caudal_ml_min if telemetria.gatillo_pulsado else 0.0


## Divide el intervalo entre dos muestras de telemetría en subpasos.
## La pose se interpola linealmente y el caudal también (regla del trapecio).
## Devuelve un array vacío si no sale pintura en todo el intervalo.
func subpasos(anterior: TelemetriaPistola, actual: TelemetriaPistola) -> PackedFloat32Array:
	var resultado := PackedFloat32Array()
	if anterior == null:
		return resultado
	var caudal_a := caudal_de(anterior)
	var caudal_b := caudal_de(actual)
	var dt := minf(actual.tiempo_s - anterior.tiempo_s, intervalo_maximo_s)
	if dt <= 0.0 or (caudal_a <= 0.0 and caudal_b <= 0.0):
		return resultado
	var dir_a := anterior.direccion.normalized()
	var dir_b := actual.direccion.normalized()
	# Distancia típica a la superficie para dimensionar los subpasos.
	var z := actual.distancia_superficie_m if actual.apunta_a_pieza else distancia_ref_m
	z = clampf(z, 0.01, distancia_maxima_m)
	var recorrido := anterior.posicion_boquilla_m.distance_to(actual.posicion_boquilla_m) \
			+ dir_a.angle_to(dir_b) * z
	var paso := fraccion_paso_subpaso * sigmas_m(z).y
	var n := clampi(ceili(recorrido / paso), 1, subpasos_maximos)
	resultado.resize(n * FLOATS_POR_SUBPASO)
	for i in n:
		var f := (i + 0.5) / n
		var p := anterior.posicion_boquilla_m.lerp(actual.posicion_boquilla_m, f)
		var d := dir_a.lerp(dir_b, f).normalized()
		if d.length_squared() < 0.5:
			d = dir_b
		var u := eje_mayor_para(d)
		var b := i * FLOATS_POR_SUBPASO
		resultado[b] = p.x
		resultado[b + 1] = p.y
		resultado[b + 2] = p.z
		resultado[b + 3] = dt / n
		resultado[b + 4] = d.x
		resultado[b + 5] = d.y
		resultado[b + 6] = d.z
		resultado[b + 7] = lerpf(caudal_a, caudal_b, f)
		resultado[b + 8] = u.x
		resultado[b + 9] = u.y
		resultado[b + 10] = u.z
		resultado[b + 11] = 0.0
	return resultado


static func numero_subpasos(subpasos_: PackedFloat32Array) -> int:
	@warning_ignore("integer_division")
	return subpasos_.size() / FLOATS_POR_SUBPASO


## Volumen de pintura (ml) que sale por la boquilla durante los subpasos.
static func volumen_emitido_ml(subpasos_: PackedFloat32Array) -> float:
	var total := 0.0
	for i in numero_subpasos(subpasos_):
		var b := i * FLOATS_POR_SUBPASO
		total += subpasos_[b + 7] / 60.0 * subpasos_[b + 3]
	return total


## Parámetros fijos del modelo para el shader de GPU (16 floats, 4 × vec4):
##   p0 = (semieje_ref, distancia_ref, radio_boquilla, relacion_aspecto)
##   p1 = (sigma_relativa, corte_mahalanobis², normalizacion_recorte, eficiencia_base)
##   p2 = (perdida_por_m, distancia_maxima, —, —)
##   p3 = (—, —, inicio_borde, fin_borde)
## Los huecos (—) los rellena MotorPinturaGPU con datos de cada frame.
func parametros_gpu() -> PackedFloat32Array:
	return PackedFloat32Array([
		semieje_ref_m, distancia_ref_m, radio_boquilla_m, relacion_aspecto,
		sigma_relativa, corte_mahalanobis2, normalizacion_recorte, eficiencia_base,
		perdida_eficiencia_por_m, distancia_maxima_m, 0.0, 0.0,
		0.0, 0.0, inicio_borde, fin_borde,
	])
