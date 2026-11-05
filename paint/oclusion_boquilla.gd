class_name OclusionBoquilla
extends RefCounted
## Oclusión: la pintura solo llega a lo que "ve" la boquilla (referencia en CPU).
##
## Es la definición "oficial": shaders/oclusion.glsl (mapa de profundidad) y
## shaders/deposito.glsl (visibilidad) hacen las mismas cuentas.
##
## En cada muestra de telemetría se calcula un mapa de profundidad desde la
## boquilla (la del subpaso central), como el "shadow map" de una luz puesta en la
## boquilla:
##   - Marco: origen en la boquilla p, eje d de la pistola, eje mayor u del abanico
##     y w = d × u. Un punto q de la pieza está en z = (q − p)·d y en las
##     "tangentes" x = (q − p)·u / z, y = (q − p)·w / z, dentro de [−T, T].
##   - Cada texel de la pieza (con área) se "estampa" en las celdas que tapa (su
##     lado proyectado, como mucho RADIO_HUELLA_MAXIMO celdas alrededor) guardando
##     la menor z: lo más cercano a la boquilla en esa dirección.
##   - Un texel recibe pintura si no hay nada más cerca en su celda, con un margen
##     que crece con la inclinación de la superficie (si no, una superficie se
##     taparía a sí misma). La transición es suave (sombra con penumbra): la nube
##     de pintura no sale de un punto.
## No usa la malla ni la tarjeta gráfica para "dibujar": sale de la geometría
## horneada (MapaGeometria), así que se prueba en headless.

## Por delante de esto (m) un punto no se proyecta (igual que el corte del depósito).
const DISTANCIA_MINIMA_M := 1e-4
## Inclinación máxima (tangente) que se tiene en cuenta en el margen.
const TANGENTE_MAXIMA := 8.0
## Celdas que, como mucho, se estampan a cada lado de la de un texel.
const RADIO_HUELLA_MAXIMO := 4
## Floats del marco: (p, T), (d, N), (u, celda). Igual que o0–o2 en shaders/deposito.glsl.
const FLOATS_MARCO := 12

var resolucion: int = 0
var sesgo_m: float = 0.0
var sesgo_pendiente: float = 0.0
var huella: float = 0.0
## Lado (m) de un texel sin área (relleno), para el margen.
var lado_medio_m: float = 0.0
## Menor z (m) de cada celda (INF = vacía). resolucion × resolucion, fila a fila.
var profundidad := PackedFloat32Array()
## Marco de la última muestra (FLOATS_MARCO floats).
var marco := PackedFloat32Array()

var _posiciones := PackedVector3Array()
var _lados := PackedFloat32Array()


## Lado (m) de un texel para la oclusión: √área, o el lado medio si es de relleno.
static func lado_texel(area_m2: float, lado_medio: float) -> float:
	return sqrt(area_m2) if area_m2 > 0.0 else lado_medio


func preparar(geometria: MapaGeometria, c: ConfiguracionMotor) -> void:
	resolucion = c.resolucion_oclusion
	sesgo_m = c.sesgo_oclusion_m
	sesgo_pendiente = c.sesgo_oclusion_pendiente
	huella = c.huella_oclusion
	lado_medio_m = geometria.lado_medio_m()
	profundidad.resize(resolucion * resolucion)
	_posiciones.clear()
	_lados.clear()
	for i in geometria.ancho * geometria.alto:
		var area := geometria.area_m2(i)
		if area > 0.0:
			_posiciones.append(geometria.posicion(i))
			_lados.append(sqrt(area))


## Marco del mapa de profundidad para los subpasos de una muestra:
## boquilla y ejes del subpaso central y semiancho T que cubre todos los abanicos.
##   T = (1 + margen) · máx(semieje / distancia_ref) + recorrido / distancia_ref + giro
static func marco_de(subpasos: PackedFloat32Array, distancia_ref_m: float, margen: float,
		resolucion_: int) -> PackedFloat32Array:
	var n := ModeloPulverizacion.numero_subpasos(subpasos)
	var f := ModeloPulverizacion.FLOATS_POR_SUBPASO
	@warning_ignore("integer_division")
	var m := (n / 2) * f
	var p := Vector3(subpasos[m], subpasos[m + 1], subpasos[m + 2])
	var d := Vector3(subpasos[m + 4], subpasos[m + 5], subpasos[m + 6]).normalized()
	var u := Vector3(subpasos[m + 8], subpasos[m + 9], subpasos[m + 10]).normalized()
	var abanico := 0.0
	for s in n:
		var b := s * f
		abanico = maxf(abanico, Vector3(subpasos[b + 8], subpasos[b + 9], subpasos[b + 10]).length())
	var u_final := (n - 1) * f
	var recorrido := Vector3(subpasos[0], subpasos[1], subpasos[2]).distance_to(
			Vector3(subpasos[u_final], subpasos[u_final + 1], subpasos[u_final + 2]))
	var giro := Vector3(subpasos[4], subpasos[5], subpasos[6]).angle_to(
			Vector3(subpasos[u_final + 4], subpasos[u_final + 5], subpasos[u_final + 6]))
	var t := (1.0 + margen) * abanico / distancia_ref_m + recorrido / distancia_ref_m + giro
	return PackedFloat32Array([p.x, p.y, p.z, t, d.x, d.y, d.z, float(resolucion_),
			u.x, u.y, u.z, 2.0 * t / resolucion_])


## Rellena el mapa de profundidad para un marco (ver marco_de).
func calcular(marco_: PackedFloat32Array) -> void:
	marco = marco_
	profundidad.fill(INF)
	var p := Vector3(marco[0], marco[1], marco[2])
	var t := marco[3]
	var d := Vector3(marco[4], marco[5], marco[6])
	var u := Vector3(marco[8], marco[9], marco[10])
	var w := d.cross(u)
	var celda := marco[11]
	var n := resolucion
	for k in _posiciones.size():
		var r := _posiciones[k] - p
		var z := r.dot(d)
		if z <= DISTANCIA_MINIMA_M:
			continue
		var cx := (r.dot(u) / z + t) / celda
		var cy := (r.dot(w) / z + t) / celda
		var h := huella * _lados[k] / (z * celda)
		if cx + h < 0.0 or cy + h < 0.0 or cx - h >= n or cy - h >= n:
			continue
		var ix := floori(cx)
		var iy := floori(cy)
		var i0 := maxi(floori(cx - h), maxi(ix - RADIO_HUELLA_MAXIMO, 0))
		var i1 := mini(floori(cx + h), mini(ix + RADIO_HUELLA_MAXIMO, n - 1))
		var j0 := maxi(floori(cy - h), maxi(iy - RADIO_HUELLA_MAXIMO, 0))
		var j1 := mini(floori(cy + h), mini(iy + RADIO_HUELLA_MAXIMO, n - 1))
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var c := j * n + i
				if z < profundidad[c]:
					profundidad[c] = z


## Fracción (0–1) de la pintura que llega a un punto de la pieza con esta normal.
## lado: el del texel (lado_texel). 1 si el punto queda fuera del mapa.
func visibilidad(punto: Vector3, normal: Vector3, lado: float) -> float:
	var p := Vector3(marco[0], marco[1], marco[2])
	var t := marco[3]
	var d := Vector3(marco[4], marco[5], marco[6])
	var u := Vector3(marco[8], marco[9], marco[10])
	var celda := marco[11]
	var r := punto - p
	var z := r.dot(d)
	if z <= DISTANCIA_MINIMA_M:
		return 1.0
	var cx := (r.dot(u) / z + t) / celda
	var cy := (r.dot(d.cross(u)) / z + t) / celda
	if cx < 0.0 or cy < 0.0 or cx >= resolucion or cy >= resolucion:
		return 1.0
	var z_delante := profundidad[floori(cy) * resolucion + floori(cx)]
	if z_delante == INF:
		return 1.0
	return 1.0 - smoothstep(1.0, 2.0, (z - z_delante) / sesgo(z, r, normal, lado))


## Margen (m) antes de considerar que algo tapa el punto: constante más una parte
## que crece con la inclinación de la superficie respecto al rayo de la boquilla.
func sesgo(z: float, r: Vector3, normal: Vector3, lado: float) -> float:
	var coseno := absf(normal.dot(r.normalized()))
	var tangente := minf(sqrt(maxf(1.0 - coseno * coseno, 0.0)) / maxf(coseno, 1e-6), TANGENTE_MAXIMA)
	return sesgo_m + sesgo_pendiente * (z * marco[11] + lado) * tangente
