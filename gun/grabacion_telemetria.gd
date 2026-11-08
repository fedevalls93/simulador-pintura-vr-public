class_name GrabacionTelemetria
extends RefCounted
## Toda la telemetría de una sesión, muestra a muestra, para la evaluación.
##
## Se guarda por columnas (un array empaquetado por campo) y no como una lista
## de objetos: 10 minutos a 90 muestras/s son ~54 000 muestras y así ocupan
## unos 6 MB en lugar de decenas.
##
## Los arrays son públicos para que evaluation/ los recorra sin copiar;
## solo se deben leer, y antes de leerlos hay que llamar a consolidar(). Para una
## muestra suelta: muestra(i).
##
## Mientras se graba, las muestras van a bloques de MUESTRAS_POR_BLOQUE (arrays
## pequeños): así añadir una muestra nunca obliga a copiar la grabación entera.
## Un array empaquetado que crece se copia entero cada vez que dobla su tamaño:
## con 17 columnas y varias grabaciones a la vez, en una práctica larga eso eran
## varios ms en un solo frame de las gafas (docs/rendimiento.md, «Práctica larga»).
## consolidar() junta los bloques en los arrays públicos (una vez, al leer);
## instantanea() da los bloques sin juntar para hacerlo en otro hilo.

const CABECERA_CSV := [
	"tiempo_s",
	"posicion_x_m", "posicion_y_m", "posicion_z_m",
	"direccion_x", "direccion_y", "direccion_z",
	"velocidad_x_m_s", "velocidad_y_m_s", "velocidad_z_m_s", "rapidez_m_s",
	"apertura_gatillo", "gatillo_pulsado", "caudal_ml_min",
	"apunta_a_pieza", "distancia_superficie_m", "angulo_normal_grados",
	"impacto_x_m", "impacto_y_m", "impacto_z_m",
	"normal_x", "normal_y", "normal_z",
	"eje_abanico_x", "eje_abanico_y", "eje_abanico_z",
	"anchura_abanico_m", "alto_abanico_m", "regulacion_caudal", "regulacion_abanico",
]
## Muestras de cada bloque mientras se graba (a 72 Hz, unos 14 s).
const MUESTRAS_POR_BLOQUE := 1024
## Columnas (nombres de los arrays públicos), en orden.
const COLUMNAS := ["tiempos_s", "posiciones_m", "direcciones", "velocidades_m_s", "aperturas_gatillo",
	"gatillos_pulsados", "caudales_ml_min", "apunta_a_pieza", "distancias_superficie_m",
	"angulos_normal_grados", "puntos_impacto_m", "normales_superficie", "ejes_abanico",
	"anchuras_abanico_m", "altos_abanico_m", "regulaciones_caudal", "regulaciones_abanico"]

var tiempos_s := PackedFloat64Array()
var posiciones_m := PackedVector3Array()
var direcciones := PackedVector3Array()
var velocidades_m_s := PackedVector3Array()
var aperturas_gatillo := PackedFloat32Array()
## 1 = sale pintura, 0 = no.
var gatillos_pulsados := PackedByteArray()
var caudales_ml_min := PackedFloat32Array()
## 1 = el eje corta la pieza, 0 = no.
var apunta_a_pieza := PackedByteArray()
var distancias_superficie_m := PackedFloat32Array()
var angulos_normal_grados := PackedFloat32Array()
var puntos_impacto_m := PackedVector3Array()
var normales_superficie := PackedVector3Array()
var ejes_abanico := PackedVector3Array()
var anchuras_abanico_m := PackedFloat32Array()
var altos_abanico_m := PackedFloat32Array()
var regulaciones_caudal := PackedFloat32Array()
var regulaciones_abanico := PackedFloat32Array()


## Bloques llenos aún sin juntar a los arrays públicos (cada uno, una GrabacionTelemetria).
var _bloques: Array[GrabacionTelemetria] = []
## Bloque que se está llenando (null si no hay).
var _cola: GrabacionTelemetria = null
## Muestras en _bloques y _cola.
var _sin_juntar: int = 0


## Añade una muestra (también eje y medidas del abanico y reguladores). Va al bloque
## en curso: coste constante, sin copiar lo ya grabado.
func anadir(muestra: TelemetriaPistola) -> void:
	if _cola == null:
		_cola = GrabacionTelemetria.new()
	_cola.anadir_directo(muestra)
	_sin_juntar += 1
	if _cola.tiempos_s.size() >= MUESTRAS_POR_BLOQUE:
		_bloques.append(_cola)
		_cola = null


## Junta los bloques a los arrays públicos. Hay que llamarla antes de leer los
## arrays directamente (las funciones de esta clase ya lo hacen). Si no hay nada
## pendiente no hace nada.
func consolidar() -> void:
	if _sin_juntar == 0:
		return
	var partes := _bloques.duplicate()
	if _cola != null:
		partes.append(_cola)
	for nombre: String in COLUMNAS:
		var columna: Variant = get(nombre)
		for bloque: GrabacionTelemetria in partes:
			columna.append_array(bloque.get(nombre))
		set(nombre, columna)
	_bloques.clear()
	_cola = null
	_sin_juntar = 0


## Lo grabado hasta ahora, sin juntar (barato: no copia datos). Para juntarlo en otro
## hilo con GrabacionTelemetria.desde_instantanea() sin tocar esta grabación (que el
## hilo principal puede seguir usando). Lo que se añada después no sale.
func instantanea() -> Array:
	var partes: Array = [self.columnas_base()]
	for bloque: GrabacionTelemetria in _bloques:
		partes.append(bloque.columnas_base())
	if _cola != null:
		# El bloque en curso puede seguir creciendo: se copia (como mucho MUESTRAS_POR_BLOQUE).
		var copia := {}
		for nombre: String in COLUMNAS:
			copia[nombre] = _cola.get(nombre).duplicate()
		partes.append(copia)
	return partes


## Los arrays públicos tal como están (sin los bloques pendientes), por nombre.
func columnas_base() -> Dictionary:
	var columnas := {}
	for nombre: String in COLUMNAS:
		columnas[nombre] = get(nombre)
	return columnas


## Grabación nueva con todo lo de una instantanea(). Solo datos: vale en otro hilo.
static func desde_instantanea(partes: Array) -> GrabacionTelemetria:
	var g := GrabacionTelemetria.new()
	for nombre: String in COLUMNAS:
		var columna: Variant = g.get(nombre)
		for parte: Dictionary in partes:
			columna.append_array(parte[nombre])
		g.set(nombre, columna)
	return g


## Instante de la última muestra (s); -INF si no hay ninguna. No junta los bloques.
func ultimo_tiempo_s() -> float:
	if _cola != null and not _cola.tiempos_s.is_empty():
		return _cola.tiempos_s[_cola.tiempos_s.size() - 1]
	if not _bloques.is_empty():
		var ultimo := _bloques[_bloques.size() - 1]
		return ultimo.tiempos_s[ultimo.tiempos_s.size() - 1]
	return tiempos_s[tiempos_s.size() - 1] if not tiempos_s.is_empty() else -INF


## Todas las muestras como objetos (para evaluation/). Solo datos: vale en otro hilo.
func a_muestras() -> Array[TelemetriaPistola]:
	consolidar()
	var lista: Array[TelemetriaPistola] = []
	lista.resize(tamano())
	for i in lista.size():
		lista[i] = muestra(i)
	return lista


## Añade la muestra directamente a los arrays públicos (sin bloques). Para los bloques
## y para quien construye una grabación ya cerrada.
func anadir_directo(muestra: TelemetriaPistola) -> void:
	tiempos_s.append(muestra.tiempo_s)
	posiciones_m.append(muestra.posicion_boquilla_m)
	direcciones.append(muestra.direccion)
	velocidades_m_s.append(muestra.velocidad_m_s)
	aperturas_gatillo.append(muestra.apertura_gatillo)
	gatillos_pulsados.append(1 if muestra.gatillo_pulsado else 0)
	caudales_ml_min.append(muestra.caudal_ml_min)
	apunta_a_pieza.append(1 if muestra.apunta_a_pieza else 0)
	distancias_superficie_m.append(muestra.distancia_superficie_m)
	angulos_normal_grados.append(muestra.angulo_normal_grados)
	puntos_impacto_m.append(muestra.punto_impacto_m)
	normales_superficie.append(muestra.normal_superficie)
	ejes_abanico.append(muestra.eje_abanico)
	anchuras_abanico_m.append(muestra.anchura_abanico_m)
	altos_abanico_m.append(muestra.alto_abanico_m)
	regulaciones_caudal.append(muestra.regulacion_caudal)
	regulaciones_abanico.append(muestra.regulacion_abanico)


## Número de muestras grabadas (también las que aún están en bloques).
func tamano() -> int:
	return tiempos_s.size() + _sin_juntar


func esta_vacia() -> bool:
	return tamano() == 0


## Tiempo entre la primera y la última muestra (s).
func duracion_s() -> float:
	consolidar()
	if tiempos_s.size() < 2:
		return 0.0
	return tiempos_s[tiempos_s.size() - 1] - tiempos_s[0]


## Reconstruye la muestra número i (0 = la primera). null si no existe.
func muestra(i: int) -> TelemetriaPistola:
	consolidar()
	if i < 0 or i >= tamano():
		return null
	var m := TelemetriaPistola.new()
	m.tiempo_s = tiempos_s[i]
	m.posicion_boquilla_m = posiciones_m[i]
	m.direccion = direcciones[i]
	m.velocidad_m_s = velocidades_m_s[i]
	m.apertura_gatillo = aperturas_gatillo[i]
	m.gatillo_pulsado = gatillos_pulsados[i] == 1
	m.caudal_ml_min = caudales_ml_min[i]
	m.apunta_a_pieza = apunta_a_pieza[i] == 1
	m.distancia_superficie_m = distancias_superficie_m[i]
	m.angulo_normal_grados = angulos_normal_grados[i]
	m.punto_impacto_m = puntos_impacto_m[i]
	m.normal_superficie = normales_superficie[i]
	m.eje_abanico = ejes_abanico[i]
	m.anchura_abanico_m = anchuras_abanico_m[i]
	m.alto_abanico_m = altos_abanico_m[i]
	m.regulacion_caudal = regulaciones_caudal[i]
	m.regulacion_abanico = regulaciones_abanico[i]
	return m


## Borra todas las muestras.
func limpiar() -> void:
	_bloques.clear()
	_cola = null
	_sin_juntar = 0
	tiempos_s.clear()
	posiciones_m.clear()
	direcciones.clear()
	velocidades_m_s.clear()
	aperturas_gatillo.clear()
	gatillos_pulsados.clear()
	caudales_ml_min.clear()
	apunta_a_pieza.clear()
	distancias_superficie_m.clear()
	angulos_normal_grados.clear()
	puntos_impacto_m.clear()
	normales_superficie.clear()
	ejes_abanico.clear()
	anchuras_abanico_m.clear()
	altos_abanico_m.clear()
	regulaciones_caudal.clear()
	regulaciones_abanico.clear()


## Texto CSV: una fila por muestra, separador "," y punto decimal.
func a_csv() -> String:
	consolidar()
	var lineas := PackedStringArray()
	lineas.append(",".join(PackedStringArray(CABECERA_CSV)))
	for i in tamano():
		lineas.append(_fila_csv(i))
	return "\n".join(lineas) + "\n"


## Guarda el CSV en la ruta indicada (p. ej. "user://telemetria.csv").
func guardar_csv(ruta: String) -> Error:
	var fichero := FileAccess.open(ruta, FileAccess.WRITE)
	if fichero == null:
		return FileAccess.get_open_error()
	fichero.store_string(a_csv())
	fichero.close()
	return OK


func _fila_csv(i: int) -> String:
	var v := velocidades_m_s[i]
	var campos := PackedStringArray()
	campos.append(_num(tiempos_s[i]))
	_anadir_vector(campos, posiciones_m[i])
	_anadir_vector(campos, direcciones[i])
	_anadir_vector(campos, v)
	campos.append(_num(v.length()))
	campos.append(_num(aperturas_gatillo[i]))
	campos.append(str(gatillos_pulsados[i]))
	campos.append(_num(caudales_ml_min[i]))
	campos.append(str(apunta_a_pieza[i]))
	campos.append(_num(distancias_superficie_m[i]))
	campos.append(_num(angulos_normal_grados[i]))
	_anadir_vector(campos, puntos_impacto_m[i])
	_anadir_vector(campos, normales_superficie[i])
	_anadir_vector(campos, ejes_abanico[i])
	campos.append(_num(anchuras_abanico_m[i]))
	campos.append(_num(altos_abanico_m[i]))
	campos.append(_num(regulaciones_caudal[i]))
	campos.append(_num(regulaciones_abanico[i]))
	return ",".join(campos)


static func _anadir_vector(campos: PackedStringArray, v: Vector3) -> void:
	campos.append(_num(v.x))
	campos.append(_num(v.y))
	campos.append(_num(v.z))


static func _num(x: float) -> String:
	return "%.6f" % x
