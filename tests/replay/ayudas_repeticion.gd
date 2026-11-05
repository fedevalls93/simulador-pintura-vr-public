extends RefCounted
## Utilidades compartidas por los tests de replay/ (no es un test: no empieza por test_).
## Fabrican telemetría de pasadas sobre una pieza plana y resultados de evaluación.

const HZ := 90.0
## La cara pintable de las piezas planas está en z = +espesor/2 (pieces/: cara hacia +Z).
const MEDIO_ESPESOR_M := 0.001


## Una muestra con la pistola perpendicular a la pieza, a `distancia_m` del punto
## `local` (x, y en metros sobre la cara, coordenadas de la malla).
static func muestra(transformacion: Transform3D, local: Vector2, t: float, velocidad: Vector3,
		gatillo: bool, pistola: FichaPistola, distancia_m: float = 0.15) -> TelemetriaPistola:
	var normal := transformacion.basis.z.normalized()
	var punto := transformacion * Vector3(local.x, local.y, MEDIO_ESPESOR_M)
	var m := TelemetriaPistola.new()
	m.tiempo_s = t
	m.posicion_boquilla_m = punto + normal * distancia_m
	m.direccion = -normal
	m.eje_abanico = transformacion.basis.y.normalized()
	m.velocidad_m_s = velocidad
	m.apertura_gatillo = 1.0 if gatillo else 0.0
	m.gatillo_pulsado = gatillo
	m.caudal_ml_min = pistola.caudal_maximo_ml_min if gatillo else 0.0
	m.apunta_a_pieza = true
	m.distancia_superficie_m = distancia_m
	m.angulo_normal_grados = 0.0
	m.punto_impacto_m = punto
	m.normal_superficie = normal
	m.anchura_abanico_m = pistola.anchura_abanico_m
	m.alto_abanico_m = pistola.anchura_abanico_m * pistola.relacion_aspecto_abanico
	m.regulacion_caudal = 1.0
	m.regulacion_abanico = 1.0
	return m


## Añade a `muestras` un tramo recto de `desde` a `hasta` (m, sobre la cara) a una rapidez dada.
static func tramo(muestras: Array[TelemetriaPistola], transformacion: Transform3D, desde: Vector2, hasta: Vector2,
		rapidez_m_s: float, gatillo: bool, pistola: FichaPistola) -> void:
	var t0 := _siguiente_tiempo(muestras)
	var duracion := desde.distance_to(hasta) / rapidez_m_s
	var pasos := maxi(ceili(duracion * HZ), 1)
	var direccion := transformacion.basis * Vector3(hasta.x - desde.x, hasta.y - desde.y, 0.0).normalized()
	for i in pasos + 1:
		var f := float(i) / pasos
		muestras.append(muestra(transformacion, desde.lerp(hasta, f), t0 + i / HZ, direccion * rapidez_m_s, gatillo, pistola))


## Añade una parada de `segundos` en un punto (con el gatillo como se diga).
static func parada(muestras: Array[TelemetriaPistola], transformacion: Transform3D, en: Vector2, segundos: float,
		gatillo: bool, pistola: FichaPistola) -> void:
	var t0 := _siguiente_tiempo(muestras)
	for i in ceili(segundos * HZ):
		muestras.append(muestra(transformacion, en, t0 + i / HZ, Vector3.ZERO, gatillo, pistola))


## Grabación con unas muestras ya hechas.
static func grabacion(muestras: Array[TelemetriaPistola], pieza_id: String = "panel_plano",
		transformacion: Transform3D = Transform3D.IDENTITY) -> GrabacionRepeticion:
	var g := GrabacionRepeticion.new()
	g.id_sesion = "sesion_prueba"
	g.alumno = "Alumna de Prueba"
	g.intento = 2
	g.pieza_id = pieza_id
	g.producto_id = "imprimacion_epoxi"
	g.pistola_id = "hvlp_gravedad_1_3"
	g.transformacion_pieza = transformacion
	g.tiene_transformacion_pieza = true
	for m in muestras:
		g.telemetria.anadir(m)
	return g


## Recorrido típico: entra con el gatillo suelto, una pasada pintando, sale, y una
## parada de 1,5 s pintando (descuelgue). Unos 4 s a 90 Hz.
static func recorrido_tipico(transformacion: Transform3D, pistola: FichaPistola) -> Array[TelemetriaPistola]:
	var muestras: Array[TelemetriaPistola] = []
	tramo(muestras, transformacion, Vector2(-0.45, 0.08), Vector2(-0.4, 0.08), 0.45, false, pistola)
	tramo(muestras, transformacion, Vector2(-0.4, 0.08), Vector2(0.4, 0.08), 0.45, true, pistola)
	tramo(muestras, transformacion, Vector2(0.4, 0.08), Vector2(0.1, -0.08), 0.6, false, pistola)
	parada(muestras, transformacion, Vector2(0.1, -0.08), 1.5, true, pistola)
	tramo(muestras, transformacion, Vector2(0.1, -0.08), Vector2(0.45, -0.08), 0.6, false, pistola)
	return muestras


## Resultado de evaluación con dos defectos: uno con momento y otro sin él.
static func resultado(id_sesion: String, momento_s: float, ruta_informe: String = "") -> ResultadoEvaluacionCompleto:
	var r := ResultadoEvaluacionCompleto.new()
	r.id_sesion = id_sesion
	r.alumno = "Alumna de Prueba"
	r.intento = 3
	r.fecha_iso = "2026-11-05T10:20:30"
	r.nota = 6.4
	r.nota_maxima = 10.0
	r.defectos.append({
		"tipo": "descuelgue", "causa": "te paraste 1,5 s a 15 cm",
		"descripcion": "Descuelgue en toda la chapa (4,0 cm², hasta 300 µm): te paraste 1,5 s a 15 cm",
		"posicion_uv": Vector2(0.6, 0.6), "severidad": 0.8, "zona": "Toda la chapa", "momento_s": momento_s,
	})
	r.defectos.append({
		"tipo": "sin_cubrir", "causa": "ninguna pasada llegó a esta zona",
		"descripcion": "Zona sin cubrir en toda la chapa (30,0 cm²): ninguna pasada llegó a esta zona",
		"posicion_uv": Vector2(0.2, 0.7), "severidad": 0.5, "zona": "Toda la chapa", "momento_s": -1.0,
	})
	if not ruta_informe.is_empty():
		r.rutas_informe = {"json": ruta_informe}
	return r


static func _siguiente_tiempo(muestras: Array[TelemetriaPistola]) -> float:
	return muestras[muestras.size() - 1].tiempo_s + 1.0 / HZ if not muestras.is_empty() else 1.0 / HZ


## Borra una carpeta de user:// con todo lo que tenga.
static func borrar(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for sub in dir.get_directories():
		borrar(ruta.path_join(sub))
	for fichero in dir.get_files():
		dir.remove(fichero)
	DirAccess.remove_absolute(ruta)
