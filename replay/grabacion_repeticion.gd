class_name GrabacionRepeticion
extends RefCounted
## Una práctica grabada para verla otra vez: toda la telemetría de la pistola,
## qué pieza, producto y pistola se usaron, dónde estaba la pieza y los defectos
## de la evaluación con el momento en que se produjo cada uno.
##
## Con la telemetría basta para reproducir la práctica: la pistola se recoloca
## muestra a muestra y la pintura se vuelve a depositar con el mismo modelo de
## paint/ (el mapa de espesor sigue siendo la única fuente de verdad: no se
## guardan imágenes de la pieza, se recalculan).
##
## Se guarda en un fichero comprimido junto al informe del alumno:
##   <carpeta del alumno>/intento_003_<pieza>_<fecha>.json         (informe)
##   <carpeta del alumno>/intento_003_<pieza>_<fecha>.repeticion   (esta grabación)
## Los tiempos son los de la telemetría: segundos desde el inicio de la práctica,
## los mismos que el "momento" de cada defecto del informe.

const FORMATO := "simulador-pintura-vr/repeticion"
const VERSION := 1
const EXTENSION := "repeticion"
## Columnas de GrabacionTelemetria (gun/) que se guardan, con su tipo.
const COLUMNAS := {
	"tiempos_s": TYPE_PACKED_FLOAT64_ARRAY,
	"posiciones_m": TYPE_PACKED_VECTOR3_ARRAY,
	"direcciones": TYPE_PACKED_VECTOR3_ARRAY,
	"velocidades_m_s": TYPE_PACKED_VECTOR3_ARRAY,
	"aperturas_gatillo": TYPE_PACKED_FLOAT32_ARRAY,
	"gatillos_pulsados": TYPE_PACKED_BYTE_ARRAY,
	"caudales_ml_min": TYPE_PACKED_FLOAT32_ARRAY,
	"apunta_a_pieza": TYPE_PACKED_BYTE_ARRAY,
	"distancias_superficie_m": TYPE_PACKED_FLOAT32_ARRAY,
	"angulos_normal_grados": TYPE_PACKED_FLOAT32_ARRAY,
	"puntos_impacto_m": TYPE_PACKED_VECTOR3_ARRAY,
	"normales_superficie": TYPE_PACKED_VECTOR3_ARRAY,
	"ejes_abanico": TYPE_PACKED_VECTOR3_ARRAY,
	"anchuras_abanico_m": TYPE_PACKED_FLOAT32_ARRAY,
	"altos_abanico_m": TYPE_PACKED_FLOAT32_ARRAY,
	"regulaciones_caudal": TYPE_PACKED_FLOAT32_ARRAY,
	"regulaciones_abanico": TYPE_PACKED_FLOAT32_ARRAY,
}
## Texels alrededor del centro de un defecto en los que se busca un punto de la
## pieza si el centro cae fuera (mancha en forma de anillo, borde).
const RADIO_BUSQUEDA_TEXELS := 4

var id_sesion: String = ""
var alumno: String = ""
## Número de intento del alumno (0 = desconocido).
var intento: int = 0
## Fecha y hora ISO 8601 del final de la práctica.
var fecha_iso: String = ""
## "aprendizaje" o "examen".
var modo: String = ""
var pieza_id: String = ""
var producto_id: String = ""
var pistola_id: String = ""
## Nota de la práctica (−1 = sin nota).
var nota: float = -1.0
var nota_maxima: float = 0.0
## Velocidad de pasada correcta con el equipo con que se pintó (m/s) y anchura de la ventana
## óptima (± %), tal como los calculó la evaluación. 0 = grabación sin ellos (antigua).
var velocidad_correcta_m_s: float = 0.0
var velocidad_tolerancia_pct: float = 0.0
## Dónde estaba la malla pintable de la pieza (coordenadas globales) al pintar.
## La telemetría está en coordenadas globales: la pieza de la repetición se pone aquí.
var transformacion_pieza: Transform3D = Transform3D.IDENTITY
var tiene_transformacion_pieza: bool = false
## Todas las muestras de la pistola, por columnas (tipo de gun/).
var telemetria: GrabacionTelemetria = GrabacionTelemetria.new()
## Defectos de la evaluación, en el mismo orden que en el informe (y con el mismo
## número). Claves: tipo, titulo, descripcion, causa, zona, severidad,
## momento_s (−1 = no se sabe) y, si se conoce, posicion_m (punto de la pieza).
var marcas: Array[Dictionary] = []
## «Dejar secar» durante la práctica: (muestras grabadas en ese momento, segundos). Al reproducir,
## cada salto de tiempo se da justo después de su muestra (la pintura seca igual).
var secados: PackedVector2Array = PackedVector2Array()

var _tramos_gatillo: PackedVector2Array = PackedVector2Array()
var _tramos_calculados_para: int = -1


## Ruta de la grabación que acompaña a un informe: mismo nombre, otra extensión.
static func ruta_junto_a_informe(ruta_informe: String) -> String:
	if ruta_informe.is_empty():
		return ""
	return "%s.%s" % [ruta_informe.get_basename(), EXTENSION]


func esta_vacia() -> bool:
	return telemetria.esta_vacia()


func tamano() -> int:
	return telemetria.tamano()


## Primer instante grabado (s).
func inicio_s() -> float:
	telemetria.consolidar()
	return telemetria.tiempos_s[0] if not esta_vacia() else 0.0


## Último instante grabado (s).
func fin_s() -> float:
	telemetria.consolidar()
	return telemetria.tiempos_s[tamano() - 1] if not esta_vacia() else 0.0


func duracion_s() -> float:
	return fin_s() - inicio_s()


## Cuántas muestras tienen un tiempo menor o igual que t (las que ya han pasado).
func muestras_hasta(t: float) -> int:
	telemetria.consolidar()
	return telemetria.tiempos_s.bsearch(t, false)


## La pistola en el instante t, interpolando entre las dos muestras que lo rodean
## (para que a cámara lenta se mueva con suavidad). El gatillo y el caudal son los
## de la muestra anterior: la pintura se deposita muestra a muestra.
func muestra_en(t: float) -> TelemetriaPistola:
	telemetria.consolidar()
	var n := tamano()
	if n == 0:
		return null
	var k := muestras_hasta(t) - 1
	if k < 0:
		return telemetria.muestra(0)
	if k >= n - 1:
		return telemetria.muestra(n - 1)
	var m := telemetria.muestra(k)
	var t0 := telemetria.tiempos_s[k]
	var t1 := telemetria.tiempos_s[k + 1]
	var f := clampf((t - t0) / (t1 - t0), 0.0, 1.0) if t1 > t0 else 0.0
	if f <= 0.0:
		return m
	var j := k + 1
	m.tiempo_s = t
	m.posicion_boquilla_m = m.posicion_boquilla_m.lerp(telemetria.posiciones_m[j], f)
	m.direccion = _interpolar_direccion(m.direccion, telemetria.direcciones[j], f)
	# El abanico es simétrico: u y −u son el mismo eje.
	var eje_b := telemetria.ejes_abanico[j]
	if m.eje_abanico.dot(eje_b) < 0.0:
		eje_b = -eje_b
	m.eje_abanico = _interpolar_direccion(m.eje_abanico, eje_b, f)
	m.velocidad_m_s = m.velocidad_m_s.lerp(telemetria.velocidades_m_s[j], f)
	m.apertura_gatillo = lerpf(m.apertura_gatillo, telemetria.aperturas_gatillo[j], f)
	m.anchura_abanico_m = lerpf(m.anchura_abanico_m, telemetria.anchuras_abanico_m[j], f)
	m.alto_abanico_m = lerpf(m.alto_abanico_m, telemetria.altos_abanico_m[j], f)
	if m.apunta_a_pieza and telemetria.apunta_a_pieza[j] == 1:
		m.distancia_superficie_m = lerpf(m.distancia_superficie_m, telemetria.distancias_superficie_m[j], f)
		m.angulo_normal_grados = lerpf(m.angulo_normal_grados, telemetria.angulos_normal_grados[j], f)
		m.punto_impacto_m = m.punto_impacto_m.lerp(telemetria.puntos_impacto_m[j], f)
		m.normal_superficie = _interpolar_direccion(m.normal_superficie, telemetria.normales_superficie[j], f)
	return m


## Intervalos en los que salía pintura: (inicio_s, fin_s) de cada uno. Para la
## línea de tiempo. Se calcula una vez (y otra si cambia la telemetría).
func tramos_gatillo() -> PackedVector2Array:
	if _tramos_calculados_para == tamano():
		return _tramos_gatillo
	telemetria.consolidar()
	_tramos_gatillo = PackedVector2Array()
	var inicio := -1.0
	for i in tamano():
		var pulsado := telemetria.gatillos_pulsados[i] == 1
		if pulsado and inicio < 0.0:
			inicio = telemetria.tiempos_s[i]
		elif not pulsado and inicio >= 0.0:
			_tramos_gatillo.append(Vector2(inicio, telemetria.tiempos_s[i]))
			inicio = -1.0
	if inicio >= 0.0:
		_tramos_gatillo.append(Vector2(inicio, fin_s()))
	_tramos_calculados_para = tamano()
	return _tramos_gatillo


## Toma del resultado de la evaluación la nota, el alumno y los defectos (con su
## momento y, si el resultado trae el mapa de espesor, su punto sobre la pieza).
func anadir_resultado(resultado: ResultadoEvaluacion) -> void:
	if resultado == null:
		return
	nota = resultado.nota
	nota_maxima = resultado.nota_maxima
	var con_velocidad := resultado as ResultadoEvaluacionCompleto
	if con_velocidad != null:
		velocidad_correcta_m_s = con_velocidad.velocidad_correcta_m_s
		velocidad_tolerancia_pct = con_velocidad.velocidad_tolerancia_pct
	if not resultado.fecha_iso.is_empty():
		fecha_iso = resultado.fecha_iso
	var mapa: MapaEspesor = null
	var completo := resultado as ResultadoEvaluacionCompleto
	if completo != null:
		if not completo.alumno.is_empty():
			alumno = completo.alumno
		intento = completo.intento
		mapa = completo.mapa
	marcas.clear()
	for defecto: Dictionary in resultado.defectos:
		var tipo := str(defecto.get("tipo", ""))
		var marca := {
			"tipo": tipo,
			"titulo": str(DetectorDefectos.NOMBRES.get(tipo, tipo.capitalize())),
			"descripcion": str(defecto.get("descripcion", defecto.get("causa", ""))),
			"causa": str(defecto.get("causa", "")),
			"zona": str(defecto.get("zona", "")),
			"severidad": float(defecto.get("severidad", 0.0)),
			"momento_s": float(defecto.get("momento_s", -1.0)),
		}
		var uv: Variant = defecto.get("posicion_uv", null)
		if uv is Vector2 and mapa != null:
			var punto := punto_de_pieza(mapa, uv)
			if not is_nan(punto.x):
				marca["posicion_m"] = punto
		marcas.append(marca)


## Momento (s) de la marca k; −1 si no se sabe o no existe.
func momento_marca(k: int) -> float:
	if k < 0 or k >= marcas.size():
		return -1.0
	return float(marcas[k].get("momento_s", -1.0))


## Punto de la pieza (coordenadas globales) en la posición UV de un mapa de espesor.
## Si ese texel cae fuera de la pieza, el más cercano que esté dentro (hasta
## RADIO_BUSQUEDA_TEXELS). Vector3(NAN, …) si no hay ninguno o el mapa no tiene posiciones.
static func punto_de_pieza(mapa: MapaEspesor, uv: Vector2) -> Vector3:
	var sin_punto := Vector3(NAN, NAN, NAN)
	if mapa == null or mapa.ancho <= 0 or mapa.alto <= 0 or mapa.posicion_m.size() != mapa.num_texels():
		return sin_punto
	var cx := clampi(floori(uv.x * mapa.ancho), 0, mapa.ancho - 1)
	var cy := clampi(floori(uv.y * mapa.alto), 0, mapa.alto - 1)
	var mejor := -1
	var mejor_d2 := INF
	for dy in range(-RADIO_BUSQUEDA_TEXELS, RADIO_BUSQUEDA_TEXELS + 1):
		for dx in range(-RADIO_BUSQUEDA_TEXELS, RADIO_BUSQUEDA_TEXELS + 1):
			var x := cx + dx
			var y := cy + dy
			if x < 0 or y < 0 or x >= mapa.ancho or y >= mapa.alto:
				continue
			var i := mapa.indice(x, y)
			var d2 := float(dx * dx + dy * dy)
			if mapa.pertenece_a_pieza(i) and d2 < mejor_d2:
				mejor = i
				mejor_d2 = d2
	return mapa.posicion_m[mejor] if mejor >= 0 else sin_punto


# --- Fichero -------------------------------------------------------------------------

func a_diccionario() -> Dictionary:
	telemetria.consolidar()
	var columnas := {}
	for nombre: String in COLUMNAS:
		columnas[nombre] = telemetria.get(nombre)
	return _diccionario_con(columnas)


func _diccionario_con(columnas: Variant) -> Dictionary:
	return {
		"formato": FORMATO,
		"version": VERSION,
		"id_sesion": id_sesion,
		"alumno": alumno,
		"intento": intento,
		"fecha_iso": fecha_iso,
		"modo": modo,
		"pieza_id": pieza_id,
		"producto_id": producto_id,
		"pistola_id": pistola_id,
		"nota": nota,
		"nota_maxima": nota_maxima,
		"velocidad_correcta_m_s": velocidad_correcta_m_s,
		"velocidad_tolerancia_pct": velocidad_tolerancia_pct,
		"transformacion_pieza": transformacion_pieza,
		"tiene_transformacion_pieza": tiene_transformacion_pieza,
		"telemetria": columnas,
		"marcas": marcas.duplicate(true),
		"secados": secados,
	}


## Segundos dejados secar justo después de la muestra número "muestras" (0 si ninguno).
func secado_tras(muestras: int) -> float:
	var total := 0.0
	for secado in secados:
		if int(secado.x) == muestras:
			total += secado.y
	return total


## Reconstruye una grabación de a_diccionario(). null (y aviso) si no es válida.
static func desde_diccionario(datos: Variant) -> GrabacionRepeticion:
	if not datos is Dictionary or str(datos.get("formato", "")) != FORMATO:
		push_warning("GrabacionRepeticion: no es una grabación de repetición.")
		return null
	if int(datos.get("version", 0)) != VERSION:
		push_warning("GrabacionRepeticion: versión %s no soportada (se espera la %d)." % [datos.get("version", "?"), VERSION])
		return null
	var columnas: Variant = datos.get("telemetria")
	if not columnas is Dictionary:
		push_warning("GrabacionRepeticion: falta la telemetría.")
		return null
	var g := GrabacionRepeticion.new()
	var n := -1
	for nombre: String in COLUMNAS:
		var columna: Variant = columnas.get(nombre)
		if typeof(columna) != COLUMNAS[nombre]:
			push_warning("GrabacionRepeticion: la columna '%s' falta o no es del tipo esperado." % nombre)
			return null
		if n >= 0 and columna.size() != n:
			push_warning("GrabacionRepeticion: las columnas de la telemetría no tienen las mismas muestras.")
			return null
		n = columna.size()
		g.telemetria.set(nombre, columna)
	for i in range(1, n):
		if g.telemetria.tiempos_s[i] < g.telemetria.tiempos_s[i - 1]:
			push_warning("GrabacionRepeticion: las muestras no están ordenadas por tiempo.")
			return null
	g.id_sesion = str(datos.get("id_sesion", ""))
	g.alumno = str(datos.get("alumno", ""))
	g.intento = int(datos.get("intento", 0))
	g.fecha_iso = str(datos.get("fecha_iso", ""))
	g.modo = str(datos.get("modo", ""))
	g.pieza_id = str(datos.get("pieza_id", ""))
	g.producto_id = str(datos.get("producto_id", ""))
	g.pistola_id = str(datos.get("pistola_id", ""))
	g.nota = float(datos.get("nota", -1.0))
	g.nota_maxima = float(datos.get("nota_maxima", 0.0))
	g.velocidad_correcta_m_s = float(datos.get("velocidad_correcta_m_s", 0.0))
	g.velocidad_tolerancia_pct = float(datos.get("velocidad_tolerancia_pct", 0.0))
	var transformacion: Variant = datos.get("transformacion_pieza")
	g.tiene_transformacion_pieza = bool(datos.get("tiene_transformacion_pieza", false)) and transformacion is Transform3D
	if g.tiene_transformacion_pieza:
		g.transformacion_pieza = transformacion
	var secados_leidos: Variant = datos.get("secados", PackedVector2Array())
	if secados_leidos is PackedVector2Array:
		g.secados = secados_leidos
	var marcas_leidas: Variant = datos.get("marcas", [])
	if marcas_leidas is Array:
		for marca: Variant in marcas_leidas:
			if marca is Dictionary:
				g.marcas.append(marca)
	return g


## Trabajo para guardar la grabación en otro hilo (TareaSegundoPlano): se lleva una
## instantánea (los bloques de telemetría sin juntar, que ya no cambian, y una copia de
## los datos), así que el hilo principal puede seguir usando la grabación mientras
## tanto. Juntar las columnas, comprimir y escribir (decenas de ms en una práctica
## larga) se hace en el hilo. Devuelve el Error.
func trabajo_guardar(ruta: String) -> Callable:
	return _trabajo_guardar(ruta, _diccionario_con(null), telemetria.instantanea())


static func _trabajo_guardar(ruta: String, datos: Dictionary, partes: Array) -> Callable:
	return func() -> Error:
		datos["telemetria"] = GrabacionTelemetria.desde_instantanea(partes).columnas_base()
		return _escribir(ruta, datos)


## Guarda la grabación (fichero comprimido). Crea la carpeta si no existe.
func guardar(ruta: String) -> Error:
	return _escribir(ruta, a_diccionario())


static func _escribir(ruta: String, datos: Dictionary) -> Error:
	var error := DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	if error != OK:
		return error
	var fichero := FileAccess.open_compressed(ruta, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if fichero == null:
		return FileAccess.get_open_error()
	fichero.store_var(datos)
	fichero.close()
	return OK


## Lee una grabación guardada con guardar(). null (y aviso) si no se puede.
static func cargar(ruta: String) -> GrabacionRepeticion:
	if ruta.is_empty() or not FileAccess.file_exists(ruta):
		push_warning("GrabacionRepeticion: no existe la grabación '%s'." % ruta)
		return null
	var fichero := FileAccess.open_compressed(ruta, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if fichero == null:
		push_warning("GrabacionRepeticion: no se pudo abrir '%s' (%s)." % [ruta, error_string(FileAccess.get_open_error())])
		return null
	var datos: Variant = fichero.get_var()
	fichero.close()
	return desde_diccionario(datos)


static func _interpolar_direccion(a: Vector3, b: Vector3, f: float) -> Vector3:
	var d := a.lerp(b, f)
	return d.normalized() if d.length_squared() > 1e-8 else b
