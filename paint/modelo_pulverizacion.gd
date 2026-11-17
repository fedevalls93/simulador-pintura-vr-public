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
##
## Presión de aire: condiciones(presion) da los factores de la muestra (eficiencia,
## anchura del abanico, humedad de llegada) y las distancias de pulverizado seco,
## que se aplican con la presión de esa muestra (ver CondicionesPulverizacion).

## El abanico de cada instante sale de la telemetría de la pistola: su eje mayor
## (eje_abanico, que dice si va en horizontal o en vertical) y sus medidas con el
## regulador de abanico aplicado (anchura_abanico_m y alto_abanico_m). Si una
## muestra no trae medidas, se usan las de la ficha de la pistola.

## Floats por subpaso en el formato que usan los motores (3 × vec4 en GPU):
##   [px, py, pz, dt_s,  dx, dy, dz, caudal_ml_min,  ux, uy, uz, aspecto]
## p = boquilla (m), d = eje (unitario), u = eje mayor del abanico (⟂ d) multiplicado
## por el semieje mayor a la distancia de referencia (m); aspecto = semieje menor /
## semieje mayor. Así cada subpaso lleva el abanico real (orientación y regulador).
const FLOATS_POR_SUBPASO := 12

## Semieje mayor y relación de aspecto de la ficha (si la telemetría no trae el abanico).
var semieje_ref_m: float
var distancia_ref_m: float
var radio_boquilla_m: float
var relacion_aspecto: float
var sigma_relativa: float
var eficiencia_base: float
var perdida_eficiencia_por_m: float
var distancia_maxima_m: float
var fraccion_paso_subpaso: float
var subpasos_maximos: int
var intervalo_maximo_s: float
## Fracción del semieje (0–1) en la que la gaussiana cae suavemente a cero en el borde.
var suavizado_borde: float
## Presión de aire (ver AjustesPintura, grupo "Presión de aire" y "Distancia").
var presion_recomendada_bar: float
var presion_minima_bar: float
var presion_maxima_bar: float
var exponente_presion_eficiencia: float
var exponente_presion_seco: float
var exponente_presion_humedad: float
var exponente_presion_abanico: float
var exponente_presion_piel_naranja: float
var distancia_inicio_seco_m: float
var distancia_seco_total_m: float
var distancia_humeda_m: float
var distancia_muy_humeda_m: float
var humedad_maxima_cerca: float

## Asimetría del abanico (0–1; boquilla sucia, rutina de preparación de la fase 3d): el reparto se inclina a lo largo del eje mayor, de
## modo que un lado carga (1 + a) veces y el otro (1 − a) veces lo normal en su borde (a = 0: abanico simétrico). Una inclinación
## lineal no cambia la masa total del abanico. Igual en shaders/deposito.glsl (par.m[4].w).
var asimetria_abanico: float = 0.0

## Distancia de Mahalanobis² del borde del abanico (el abanico es la elipse a × b).
var corte_mahalanobis2: float
## Distancia de Mahalanobis (en sigmas) donde empieza la caída del borde y donde acaba.
var inicio_borde: float
var fin_borde: float
## 1 / (masa de la gaussiana recortada y suavizada): renormaliza el reparto.
var normalizacion_recorte: float


## Una copia con los mismos valores (para usarla en otro hilo sin compartirla con quien sigue cambiando la original: la mancha de la
## probeta de la rutina de preparación).
func copiar() -> ModeloPulverizacion:
	var copia := ModeloPulverizacion.new()
	for propiedad: Dictionary in get_property_list():
		if int(propiedad["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			copia.set(propiedad["name"], get(propiedad["name"]))
	return copia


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
	modelo.fraccion_paso_subpaso = ajustes.fraccion_paso_subpaso
	modelo.subpasos_maximos = ajustes.subpasos_maximos
	modelo.intervalo_maximo_s = ajustes.intervalo_maximo_s
	modelo.suavizado_borde = clampf(ajustes.suavizado_borde_abanico, 0.0, 1.0)
	modelo.fin_borde = 1.0 / modelo.sigma_relativa
	modelo.inicio_borde = modelo.fin_borde * (1.0 - modelo.suavizado_borde)
	modelo.corte_mahalanobis2 = modelo.fin_borde * modelo.fin_borde
	modelo.normalizacion_recorte = 1.0 / masa_radial(modelo.inicio_borde, modelo.fin_borde)
	modelo.presion_recomendada_bar = ajustes.presion_recomendada_bar
	modelo.presion_minima_bar = ajustes.presion_minima_bar
	modelo.presion_maxima_bar = ajustes.presion_maxima_bar
	modelo.exponente_presion_eficiencia = ajustes.exponente_presion_eficiencia
	modelo.exponente_presion_seco = ajustes.exponente_presion_seco
	modelo.exponente_presion_humedad = ajustes.exponente_presion_humedad
	modelo.exponente_presion_abanico = ajustes.exponente_presion_abanico
	modelo.exponente_presion_piel_naranja = ajustes.exponente_presion_piel_naranja
	modelo.distancia_inicio_seco_m = ajustes.distancia_inicio_seco_m
	modelo.distancia_seco_total_m = ajustes.distancia_seco_total_m
	modelo.distancia_humeda_m = ajustes.distancia_humeda_m
	modelo.distancia_muy_humeda_m = ajustes.distancia_muy_humeda_m
	modelo.humedad_maxima_cerca = ajustes.humedad_maxima_cerca
	return modelo


## Cómo pulveriza la pistola con esta presión de aire (bar; se recorta al rango admitido).
##   eficiencia × (recomendada / p) ^ exponente_eficiencia
##   abanico    × (p / recomendada) ^ exponente_abanico
##   humedad    × (recomendada / p) ^ exponente_humedad
##   distancias de pulverizado seco × (recomendada / p) ^ exponente_seco
## Con la presión recomendada todos los factores valen exactamente 1.
func condiciones(presion_bar: float) -> CondicionesPulverizacion:
	var c := CondicionesPulverizacion.new()
	c.presion_bar = clampf(presion_bar, presion_minima_bar, presion_maxima_bar)
	var r := presion_recomendada_bar / c.presion_bar
	c.factor_eficiencia = pow(r, exponente_presion_eficiencia)
	c.factor_abanico = pow(1.0 / r, exponente_presion_abanico)
	c.factor_humedad = pow(r, exponente_presion_humedad)
	c.factor_piel_naranja = pow(r, exponente_presion_piel_naranja)
	var factor_seco := pow(r, exponente_presion_seco)
	c.inicio_seco_m = distancia_inicio_seco_m * factor_seco
	c.fin_seco_m = distancia_seco_total_m * factor_seco
	c.distancia_humeda_m = distancia_humeda_m
	c.distancia_muy_humeda_m = distancia_muy_humeda_m
	c.humedad_maxima_cerca = humedad_maxima_cerca
	return c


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


## Semieje mayor del abanico (m) a la distancia z (m). semieje_ref: semieje a la
## distancia de referencia (≤ 0 = el de la ficha).
func semieje_mayor_m(z: float, semieje_ref: float = -1.0) -> float:
	var cono := (semieje_ref if semieje_ref > 0.0 else semieje_ref_m) * z / distancia_ref_m
	return sqrt(cono * cono + radio_boquilla_m * radio_boquilla_m)


## Desviaciones típicas (m) de la gaussiana a la distancia z: (eje mayor, eje menor).
## semieje_ref y aspecto ≤ 0 = los de la ficha.
func sigmas_m(z: float, semieje_ref: float = -1.0, aspecto: float = -1.0) -> Vector2:
	var sigma_mayor := sigma_relativa * semieje_mayor_m(z, semieje_ref)
	return Vector2(sigma_mayor, sigma_mayor * (aspecto if aspecto > 0.0 else relacion_aspecto))


## Fracción de la pintura emitida que llega a la pieza a la distancia z (0–1).
## factor: el de la presión de aire (CondicionesPulverizacion.factor_eficiencia).
func eficiencia_a(z: float, factor: float = 1.0) -> float:
	return clampf(eficiencia_base * factor * exp(-perdida_eficiencia_por_m * (z - distancia_ref_m)), 0.0, 1.0)


## Eje mayor del abanico (unitario y perpendicular al eje de la pistola): el de la
## telemetría (eje_abanico) sin la parte que vaya a lo largo de "direccion". Solo si
## viene vacío o paralelo al eje (datos incompletos) se toma una perpendicular cualquiera.
static func eje_mayor_de(eje_abanico: Vector3, direccion: Vector3) -> Vector3:
	var d := direccion.normalized()
	var u := eje_abanico - d * d.dot(eje_abanico)
	if u.length_squared() < 1e-8:
		u = Vector3.UP - d * d.dot(Vector3.UP)
		if u.length_squared() < 1e-8:
			u = Vector3.RIGHT - d * d.dot(Vector3.RIGHT)
	return u.normalized()


## Abanico de una muestra: (semieje mayor a la distancia de referencia en m,
## relación de aspecto). Los de la telemetría, con el regulador de abanico aplicado,
## o los de la ficha si la muestra no los trae.
func abanico_de(telemetria: TelemetriaPistola) -> Vector2:
	if telemetria.anchura_abanico_m > 0.0 and telemetria.alto_abanico_m > 0.0:
		return Vector2(telemetria.anchura_abanico_m * 0.5,
				minf(telemetria.alto_abanico_m / telemetria.anchura_abanico_m, 1.0))
	return Vector2(semieje_ref_m, relacion_aspecto)


## Tasa de crecimiento del espesor húmedo (µm/s) en un punto de la superficie.
## punto y normal de la superficie; boquilla, eje (unitario) y eje mayor (unitario ⟂ eje).
## semieje_ref (m, a la distancia de referencia) y aspecto: el abanico (≤ 0 = el de la ficha).
## factor_eficiencia: el de la presión de aire (1 = presión recomendada).
func tasa_um_s(punto: Vector3, normal: Vector3, boquilla: Vector3, eje: Vector3,
		eje_mayor: Vector3, caudal_ml_min: float, semieje_ref: float = -1.0, aspecto: float = -1.0,
		factor_eficiencia: float = 1.0) -> float:
	var r := punto - boquilla
	var z := r.dot(eje)
	if z <= 1e-4 or z > distancia_maxima_m:
		return 0.0
	var coseno := -normal.dot(eje)
	if coseno <= 0.0:
		return 0.0
	var x := r.dot(eje_mayor)
	var y := r.dot(eje.cross(eje_mayor))
	var sigmas := sigmas_m(z, semieje_ref, aspecto)
	var m2 := (x * x) / (sigmas.x * sigmas.x) + (y * y) / (sigmas.y * sigmas.y)
	if m2 > corte_mahalanobis2:
		return 0.0
	var ventana := ventana_borde(sqrt(m2), inicio_borde, fin_borde)
	var g := exp(-0.5 * m2) * ventana * normalizacion_recorte / (TAU * sigmas.x * sigmas.y)
	if asimetria_abanico != 0.0:
		# sigmas.x ÷ sigma_relativa = semieje mayor a esta distancia.
		g *= maxf(1.0 + asimetria_abanico * x * sigma_relativa / sigmas.x, 0.0)
	return caudal_ml_min / 60.0 * eficiencia_a(z, factor_eficiencia) * g * coseno


## Caudal (ml/min) que sale de la pistola en una muestra.
static func caudal_de(telemetria: TelemetriaPistola) -> float:
	return telemetria.caudal_ml_min if telemetria.gatillo_pulsado else 0.0


## Divide el intervalo entre dos muestras de telemetría en subpasos.
## La pose, el abanico y el caudal se interpolan linealmente (regla del trapecio).
## factor_abanico: el de la presión de aire (multiplica la anchura del abanico).
## Devuelve un array vacío si no sale pintura en todo el intervalo.
func subpasos(anterior: TelemetriaPistola, actual: TelemetriaPistola, factor_abanico: float = 1.0) -> PackedFloat32Array:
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
	var abanico_a := abanico_de(anterior)
	var abanico_b := abanico_de(actual)
	abanico_a.x *= factor_abanico
	abanico_b.x *= factor_abanico
	# El abanico es simétrico: u y −u son el mismo; se alinean para interpolar.
	var eje_abanico_a := anterior.eje_abanico
	var eje_abanico_b := actual.eje_abanico
	if eje_abanico_a.dot(eje_abanico_b) < 0.0:
		eje_abanico_b = -eje_abanico_b
	# Distancia típica a la superficie para dimensionar los subpasos.
	var z := actual.distancia_superficie_m if actual.apunta_a_pieza else distancia_ref_m
	z = clampf(z, 0.01, distancia_maxima_m)
	var recorrido := anterior.posicion_boquilla_m.distance_to(actual.posicion_boquilla_m) \
			+ dir_a.angle_to(dir_b) * z
	var sigma_menor := minf(sigmas_m(z, abanico_a.x, abanico_a.y).y, sigmas_m(z, abanico_b.x, abanico_b.y).y)
	var paso := fraccion_paso_subpaso * sigma_menor
	var n := clampi(ceili(recorrido / paso), 1, subpasos_maximos)
	resultado.resize(n * FLOATS_POR_SUBPASO)
	for i in n:
		var f := (i + 0.5) / n
		var p := anterior.posicion_boquilla_m.lerp(actual.posicion_boquilla_m, f)
		var d := dir_a.lerp(dir_b, f).normalized()
		if d.length_squared() < 0.5:
			d = dir_b
		var abanico := abanico_a.lerp(abanico_b, f)
		var u := eje_mayor_de(eje_abanico_a.lerp(eje_abanico_b, f), d) * abanico.x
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
		resultado[b + 11] = abanico.y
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


## Parámetros del modelo para el shader de depósito (20 floats, 5 × vec4), con las
## condiciones de la muestra (presión de aire):
##   m0 = (distancia_ref, radio_boquilla, distancia_maxima, ·)
##   m1 = (sigma_relativa, corte_mahalanobis², normalizacion_recorte, eficiencia_base × factor)
##   m2 = (perdida_por_m, inicio_borde, fin_borde, ·)
##   m3 = (inicio_seco, fin_seco, distancia_humeda, distancia_muy_humeda)
##   m4 = (humedad_maxima_cerca, factor_humedad, ·, asimetria_abanico)
## Los huecos (·) los rellena MotorPinturaGPU (ver shaders/deposito.glsl). Las medidas
## del abanico no van aquí: viajan en cada subpaso (ver FLOATS_POR_SUBPASO).
func parametros_gpu(c: CondicionesPulverizacion) -> PackedFloat32Array:
	return PackedFloat32Array([
		distancia_ref_m, radio_boquilla_m, distancia_maxima_m, 0.0,
		sigma_relativa, corte_mahalanobis2, normalizacion_recorte, eficiencia_base * c.factor_eficiencia,
		perdida_eficiencia_por_m, inicio_borde, fin_borde, 0.0,
		c.inicio_seco_m, c.fin_seco_m, c.distancia_humeda_m, c.distancia_muy_humeda_m,
		c.humedad_maxima_cerca, c.factor_humedad, 0.0, asimetria_abanico,
	])
