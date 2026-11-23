extends GutTest
## Piezas aeronáuticas generadas por código (pieces/generadores/): forma real de
## cada pieza (diámetro, revolución, perfil NACA 2412, borde de salida, esquinas
## redondeadas, curvatura), UV con densidad de texel uniforme, zonas críticas donde
## deben estar, soporte y altura de trabajo, colisión en la capa "piezas" y menú.
##
## Las comprobaciones comunes a todas las piezas (caja envolvente, UV en [0, 1],
## orientación de los triángulos, zona de bordes) están en
## tests/test_generadores_piezas.gd, que recorre todas las fichas de data/piezas/.

const PIEZAS := ["seccion_fuselaje", "carenado_motor", "borde_ataque", "aleron", "puerta_inspeccion", "compuerta_tren"]
const SOPORTES := {
	"seccion_fuselaje": PiezaGenerada.SOPORTE_GIRATORIO,
	"carenado_motor": PiezaGenerada.SOPORTE_CABALLETE,
	"borde_ataque": PiezaGenerada.SOPORTE_CABALLETE,
	"aleron": PiezaGenerada.SOPORTE_COLGADOR,
	"puerta_inspeccion": PiezaGenerada.SOPORTE_CABALLETE,
	"compuerta_tren": PiezaGenerada.SOPORTE_CABALLETE,
}
## Deformación máxima de las UV (1 = densidad de texel perfecta). Las piezas
## desarrollables son exactas salvo redondeo; el capó (revolución) es exacto en
## área en la superficie curva y los triángulos planos se separan un poco de ella.
const DEFORMACION_DESARROLLABLE := 0.01
const DEFORMACION_REVOLUCION := 0.03
const ESCENA_PUESTO := preload("res://pieces/puesto_pieza.tscn")

var _generadas := {}


func before_all() -> void:
	for id in PIEZAS:
		var ficha := Fichas.pieza(id)
		if ficha != null:
			_generadas[id] = CatalogoPiezas.generar(ficha)


func after_all() -> void:
	GestorSesion.restablecer()


# --- Ayudas -------------------------------------------------------------------

func _zona(ficha: FichaPieza, id_zona: String) -> ZonaEvaluacion:
	for zona in ficha.zonas:
		if zona.id == id_zona:
			return zona
	return null


func _arrays(id: String, superficie: int = 0) -> Array:
	return (_generadas[id] as PiezaGenerada).malla.surface_get_arrays(superficie)


## Índices (sin repetir) de los vértices de la chapa pintable (sin remaches ni cabezas).
func _vertices_chapa(id: String) -> PackedInt32Array:
	var indices: PackedInt32Array = _arrays(id)[Mesh.ARRAY_INDEX]
	var vistos := {}
	for k in (_generadas[id] as PiezaGenerada).indices_rejilla:
		vistos[indices[k]] = true
	return PackedInt32Array(vistos.keys())


## Índices de los vértices de las cabezas (remaches, cierres, bisagras) de la superficie 0.
func _vertices_cabezas(id: String) -> PackedInt32Array:
	var chapa := _vertices_chapa(id)
	var maximo := -1
	for k in chapa:
		maximo = maxi(maximo, k)
	# Después de las cabezas van los cantos de la chapa (PiezaGenerada.vertices_sin_cantos).
	return PackedInt32Array(range(maximo + 1, (_generadas[id] as PiezaGenerada).vertices_sin_cantos))


## Área de los triángulos de la chapa pintable (m²).
func _area_chapa(id: String) -> float:
	var arrays := _arrays(id)
	var posiciones: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var area := 0.0
	for k in range(0, (_generadas[id] as PiezaGenerada).indices_rejilla, 3):
		var a := posiciones[indices[k]]
		area += (posiciones[indices[k + 1]] - a).cross(posiciones[indices[k + 2]] - a).length() * 0.5
	return area


## Centro de la circunferencia que pasa por tres puntos de un plano YZ.
func _circuncentro_yz(a: Vector3, b: Vector3, c: Vector3) -> Vector2:
	var p := Vector2(a.y, a.z)
	var q := Vector2(b.y, b.z)
	var r := Vector2(c.y, c.z)
	var d := 2.0 * (p.x * (q.y - r.y) + q.x * (r.y - p.y) + r.x * (p.y - q.y))
	var ux := (p.length_squared() * (q.y - r.y) + q.length_squared() * (r.y - p.y) + r.length_squared() * (p.y - q.y)) / d
	var uy := (p.length_squared() * (r.x - q.x) + q.length_squared() * (p.x - r.x) + r.length_squared() * (q.x - p.x)) / d
	return Vector2(ux, uy)


## Coordenadas desarrolladas (s, t) en metros de un punto UV de la pieza.
func _st(id: String, uv: Vector2, desarrollo: Vector2) -> Vector2:
	var lado := (_generadas[id] as PiezaGenerada).metros_por_unidad_uv
	return uv * lado - (Vector2(lado, lado) - desarrollo) * 0.5


# --- Comunes a las seis piezas --------------------------------------------------

func test_fichas_completas_y_coherentes() -> void:
	var listadas := Fichas.listar(Fichas.CARPETA_PIEZAS)
	var configuracion := load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion
	for id in PIEZAS:
		assert_true(listadas.has(id), "falta la ficha data/piezas/%s.tres" % id)
		var ficha := Fichas.pieza(id)
		assert_not_null(ficha)
		if ficha == null:
			continue
		assert_eq(ficha.validar(), PackedStringArray(), "%s: ficha válida" % id)
		assert_eq(ficha.origen, "procedural")
		assert_true(CatalogoPiezas.existe_generador(ficha.generador), "%s: generador '%s'" % [id, ficha.generador])
		assert_not_null(Fichas.producto(ficha.producto_id), "%s: producto '%s'" % [id, ficha.producto_id])
		assert_true(ficha.admite_producto(ficha.producto_id))
		assert_between(ficha.altura_trabajo_m, configuracion.altura_soporte_min_m, configuracion.altura_soporte_max_m,
			"%s: altura de trabajo dentro del rango que se ofrece al alumno" % id)
		assert_gte(ficha.zonas_criticas().size(), 2, "%s: bordes y al menos otra zona crítica" % id)
		assert_not_null(_generadas.get(id), "%s: se genera" % id)


func test_densidad_de_texel_uniforme() -> void:
	for id in PIEZAS:
		var generada: PiezaGenerada = _generadas[id]
		var arrays := _arrays(id)
		var posiciones: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var lado := generada.metros_por_unidad_uv
		var peor := 0.0
		var sin_area := 0
		for k in range(0, generada.indices_rejilla, 3):
			var a := indices[k]
			var b := indices[k + 1]
			var c := indices[k + 2]
			var area_3d := (posiciones[b] - posiciones[a]).cross(posiciones[c] - posiciones[a]).length() * 0.5
			var area_uv := absf((uvs[b] - uvs[a]).cross(uvs[c] - uvs[a])) * 0.5 * lado * lado
			if area_uv <= 0.0:
				sin_area += 1
			else:
				peor = maxf(peor, absf(sqrt(area_3d / area_uv) - 1.0))
		var limite := DEFORMACION_REVOLUCION if id == "carenado_motor" else DEFORMACION_DESARROLLABLE
		assert_eq(sin_area, 0, "%s: triángulos sin área en UV" % id)
		assert_lt(peor, limite, "%s: deformación de las UV %.4f" % [id, peor])


func test_zonas_dentro_de_la_pieza_y_visibles_en_la_evaluacion() -> void:
	var lado_evaluacion := 256
	for id in PIEZAS:
		var ficha := Fichas.pieza(id)
		var uvs: PackedVector2Array = _arrays(id)[Mesh.ARRAY_TEX_UV]
		var isla := Rect2(uvs[0], Vector2.ZERO)
		for uv in uvs:
			isla = isla.expand(uv)
		for zona in ficha.zonas:
			for region in zona.regiones_uv:
				assert_true(isla.grow(0.0005).encloses(region), "%s/%s: región %s fuera de la pieza %s" % [id, zona.id, region, isla])
			var mascara := zona.rasterizar(lado_evaluacion)
			assert_false(mascara.is_invisible(), "%s/%s: la zona desaparece en el mapa de evaluación" % [id, zona.id])


func test_remaches_y_cabezas_en_sus_zonas() -> void:
	for id in PIEZAS:
		var ficha := Fichas.pieza(id)
		var generada: PiezaGenerada = _generadas[id]
		var uvs: PackedVector2Array = _arrays(id)[Mesh.ARRAY_TEX_UV]
		# Zonas en las que puede haber cabezas: remaches, cierres, bisagras, herrajes.
		var particulares: Array[ZonaEvaluacion] = []
		for zona in ficha.zonas:
			if zona.tipo == "remaches" or zona.tipo == "otra":
				particulares.append(zona)
		assert_false(particulares.is_empty(), "%s: zona de remaches o de herrajes" % id)
		var fuera := 0
		for k in _vertices_cabezas(id):
			var dentro := false
			for zona in particulares:
				dentro = dentro or zona.contiene_uv(uvs[k])
			if not dentro:
				fuera += 1
		assert_eq(fuera, 0, "%s: vértices de cabezas fuera de las zonas de remaches/herrajes" % id)
		assert_gt(generada.remaches_uv.size(), 0, "%s: tiene remaches o cierres" % id)


func test_colision_sin_cabezas_y_con_lo_que_tapa_huecos() -> void:
	for id in PIEZAS:
		var generada: PiezaGenerada = _generadas[id]
		assert_false(generada.caras_colision.is_empty(), "%s: forma de colisión propia" % id)
		assert_eq(generada.caras_colision.size() % 3, 0)
	var fuselaje: PiezaGenerada = _generadas["seccion_fuselaje"]
	var papel := fuselaje.mallas_auxiliares.filter(func(m: Dictionary) -> bool: return m["nombre"] == "ventanilla_enmascarada")
	assert_eq(papel.size(), 1, "la ventanilla está tapada con papel de enmascarar")
	assert_true(papel[0]["colision"], "el rayo de medida choca con el papel (no se cuela por la ventanilla)")


# --- Sección de fuselaje --------------------------------------------------------

func test_fuselaje_cilindro_de_1_5_m_por_1_m() -> void:
	var parametros := Fichas.pieza("seccion_fuselaje").parametros_generador
	var radio := float(parametros["diametro_m"]) * 0.5
	var largo := float(parametros["largo_m"])
	var posiciones: PackedVector3Array = _arrays("seccion_fuselaje")[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = _arrays("seccion_fuselaje")[Mesh.ARRAY_NORMAL]
	var minimo_x := INF
	var maximo_x := -INF
	var y_max := -INF
	var y_min := INF
	var fuera_del_cilindro := 0
	var detras_del_eje := 0
	var normal_no_radial := 0
	for k in _vertices_chapa("seccion_fuselaje"):
		var p := posiciones[k]
		if absf(Vector2(p.y, p.z).length() - radio) > 0.0001:
			fuera_del_cilindro += 1
		if p.z < -0.0001:
			detras_del_eje += 1
		if normales[k].dot(Vector3(0.0, p.y, p.z).normalized()) < 0.999:
			normal_no_radial += 1
		minimo_x = minf(minimo_x, p.x)
		maximo_x = maxf(maximo_x, p.x)
		y_max = maxf(y_max, p.y)
		y_min = minf(y_min, p.y)
	assert_eq(fuera_del_cilindro, 0, "vértices fuera del cilindro de %.2f m de diámetro" % (radio * 2.0))
	assert_eq(detras_del_eje, 0, "la cara pintable es la mitad que mira al alumno")
	assert_eq(normal_no_radial, 0, "normales radiales")
	assert_almost_eq(maximo_x - minimo_x, largo, 0.0001)
	assert_almost_eq(y_max, radio, 0.0001, "llega a la cumbrera")
	assert_almost_eq(y_min, -radio, 0.0001, "llega a la quilla")
	# La otra mitad existe (aluminio, superficie 1): el cilindro está entero.
	var resto: PackedVector3Array = _arrays("seccion_fuselaje", 1)[Mesh.ARRAY_VERTEX]
	var detras := 0
	for p in resto:
		if p.z < -radio * 0.99:
			detras += 1
	assert_gt(detras, 0, "la mitad de atrás también está (sin pintar)")


func test_fuselaje_ventanilla_es_un_hueco_redondeado() -> void:
	var ficha := Fichas.pieza("seccion_fuselaje")
	var parametros := ficha.parametros_generador
	var radio := float(parametros["diametro_m"]) * 0.5
	var largo := float(parametros["largo_m"])
	var centro := Vector2(largo * 0.5 + float(parametros["ventanilla_x_m"]),
		(PI * 0.5 - deg_to_rad(float(parametros["ventanilla_angulo_grados"]))) * radio)
	var semiejes := Vector2(float(parametros["ventanilla_ancho_m"]), float(parametros["ventanilla_alto_m"])) * 0.5
	var radio_esquina := float(parametros["ventanilla_radio_esquina_m"])
	var posiciones: PackedVector3Array = _arrays("seccion_fuselaje")[Mesh.ARRAY_VERTEX]
	var dentro := 0
	var en_contorno := 0
	for k in _vertices_chapa("seccion_fuselaje"):
		var p := posiciones[k]
		var st := Vector2(p.x + largo * 0.5, (PI * 0.5 - atan2(p.y, p.z)) * radio)
		var distancia := AnilloContorno.distancia(st, centro, semiejes, radio_esquina)
		if distancia < -0.0005:
			dentro += 1
		elif absf(distancia) < 0.0005:
			en_contorno += 1
	assert_eq(dentro, 0, "no hay chapa dentro de la ventanilla")
	assert_gt(en_contorno, 100, "el borde de la ventanilla sigue su contorno redondeado")
	var esperada := PI * radio * largo - AnilloContorno.area(semiejes, radio_esquina)
	assert_almost_eq(_area_chapa("seccion_fuselaje"), esperada, esperada * 0.002, "área = media sección − ventanilla")


func test_fuselaje_cuadernas_remachadas() -> void:
	var ficha := Fichas.pieza("seccion_fuselaje")
	var parametros := ficha.parametros_generador
	var generada: PiezaGenerada = _generadas["seccion_fuselaje"]
	var radio := float(parametros["diametro_m"]) * 0.5
	var cuadernas: Array = parametros["cuadernas_x_m"]
	var por_cuaderna := roundi(PI * radio / float(parametros["remache_paso_m"]))
	assert_eq(generada.remaches_uv.size(), cuadernas.size() * por_cuaderna, "remaches de cuaderna en la cara pintable")
	var zona := _zona(ficha, "cuadernas")
	assert_not_null(zona)
	assert_true(zona.critica)
	var fuera_de_cuaderna := 0
	var fuera_de_zona := 0
	for k in generada.remaches_m.size():
		var x := generada.remaches_m[k].x
		var en_cuaderna := false
		for x_cuaderna in cuadernas:
			en_cuaderna = en_cuaderna or absf(x - float(x_cuaderna)) < 0.001
		if not en_cuaderna:
			fuera_de_cuaderna += 1
		if not zona.contiene_uv(generada.remaches_uv[k]):
			fuera_de_zona += 1
	assert_eq(fuera_de_cuaderna, 0, "remaches que no están en una cuaderna")
	assert_eq(fuera_de_zona, 0, "remaches fuera de la zona 'cuadernas'")


func test_fuselaje_en_soporte_giratorio_por_el_eje() -> void:
	var generada: PiezaGenerada = _generadas["seccion_fuselaje"]
	var radio := float(Fichas.pieza("seccion_fuselaje").parametros_generador["diametro_m"]) * 0.5
	assert_eq(generada.soporte, PiezaGenerada.SOPORTE_GIRATORIO)
	assert_eq(generada.puntos_sujecion.size(), 2)
	for punto in generada.puntos_sujecion:
		assert_almost_eq(Vector2(punto.y, punto.z).length(), 0.0, 0.001, "los extremos del eje están en el eje")
	assert_almost_eq(generada.anclaje_m.z, radio, 0.001, "el revestimiento queda en el plano del puesto")


# --- Capó de motor ----------------------------------------------------------------

func test_capo_superficie_de_revolucion() -> void:
	var arrays := _arrays("carenado_motor")
	var posiciones: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	# Vértices de la chapa agrupados por meridiano (misma U): cada grupo es una
	# circunferencia y todas tienen el centro en el mismo eje.
	var grupos := {}
	for k in _vertices_chapa("carenado_motor"):
		var clave := roundi(uvs[k].x * 1e6)
		if not grupos.has(clave):
			grupos[clave] = []
		grupos[clave].append(k)
	assert_gt(grupos.size(), 50)
	var eje: Variant = null
	var peor_radio := 0.0
	var peor_eje := 0.0
	for clave in grupos:
		var lista: Array = grupos[clave]
		lista.sort_custom(func(a: int, b: int) -> bool: return uvs[a].y < uvs[b].y)
		var a := posiciones[lista[0]]
		var b := posiciones[lista[lista.size() / 2]]
		var c := posiciones[lista[lista.size() - 1]]
		var centro := _circuncentro_yz(a, b, c)
		if eje == null:
			eje = centro
		peor_eje = maxf(peor_eje, centro.distance_to(eje))
		var radio := Vector2(a.y, a.z).distance_to(centro)
		for k in lista:
			peor_radio = maxf(peor_radio, absf(Vector2(posiciones[k].y, posiciones[k].z).distance_to(centro) - radio))
	assert_lt(peor_eje, 0.0005, "todos los meridianos giran alrededor del mismo eje")
	assert_lt(peor_radio, 0.0005, "cada fila es una circunferencia")


func test_capo_labio_y_bordes_de_acceso() -> void:
	var ficha := Fichas.pieza("carenado_motor")
	var generada: PiezaGenerada = _generadas["carenado_motor"]
	var normales: PackedVector3Array = _arrays("carenado_motor")[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = _arrays("carenado_motor")[Mesh.ARRAY_TEX_UV]
	var labio := _zona(ficha, "labio")
	var hacia_delante := 0
	var hacia_delante_fuera_del_labio := 0
	var hacia_dentro := 0
	for k in _vertices_chapa("carenado_motor"):
		if normales[k].x < -0.95:
			hacia_delante += 1
			if not labio.contiene_uv(uvs[k]):
				hacia_delante_fuera_del_labio += 1
		if normales[k].z < -0.5:
			hacia_dentro += 1
	assert_eq(hacia_delante_fuera_del_labio, 0, "lo que mira hacia delante es el labio")
	assert_gt(hacia_delante, 0, "el labio de la toma de aire mira hacia delante")
	assert_gt(hacia_dentro, 0, "el labio se enrolla hacia dentro")
	var cierres := _zona(ficha, "cierres")
	assert_eq(generada.remaches_uv.size(), int(ficha.parametros_generador["cierres_numero"]))
	assert_eq(Array(generada.remaches_uv).filter(func(uv: Vector2) -> bool: return not cierres.contiene_uv(uv)).size(), 0,
		"cierres fuera de la línea de cierres")
	# Los nudillos de la bisagra están en el borde superior (zona "bisagra").
	var bisagra := _zona(ficha, "bisagra")
	var nudillos := 0
	for k in _vertices_cabezas("carenado_motor"):
		if bisagra.contiene_uv(uvs[k]):
			nudillos += 1
	assert_gt(nudillos, 100, "hay nudillos de bisagra en el borde superior")


# --- Borde de ataque NACA 2412 -------------------------------------------------------

func test_perfil_naca_2412() -> void:
	var naca := PerfilNaca.desde_codigo("2412")
	assert_almost_eq(naca.curvatura_maxima, 0.02, 1e-6)
	assert_almost_eq(naca.posicion_curvatura, 0.4, 1e-6)
	assert_almost_eq(naca.espesor_relativo, 0.12, 1e-6)
	assert_almost_eq(naca.linea_media(0.4), 0.02, 1e-6, "curvatura máxima del 2 % al 40 %")
	var espesor_maximo := 0.0
	var donde := 0.0
	for k in 1001:
		var x := k / 1000.0
		if 2.0 * naca.semiespesor(x) > espesor_maximo:
			espesor_maximo = 2.0 * naca.semiespesor(x)
			donde = x
	assert_almost_eq(espesor_maximo, 0.12, 0.0005, "espesor máximo del 12 %")
	assert_almost_eq(donde, 0.3, 0.01, "al 30 % de la cuerda")
	# Coordenadas a x = 0,25 (ecuaciones del NACA): extradós (0,2478; 0,0766), intradós (0,2522; −0,0422).
	assert_almost_eq(naca.punto(0.25, true).x, 0.2478, 0.0002)
	assert_almost_eq(naca.punto(0.25, true).y, 0.0766, 0.0002)
	assert_almost_eq(naca.punto(0.25, false).x, 0.2522, 0.0002)
	assert_almost_eq(naca.punto(0.25, false).y, -0.0422, 0.0002)
	assert_null(PerfilNaca.desde_codigo("24A2"))
	assert_push_error("no es un código NACA")


func test_borde_ataque_sigue_el_perfil_real() -> void:
	var parametros := Fichas.pieza("borde_ataque").parametros_generador
	var cuerda := float(parametros["cuerda_m"])
	var naca := PerfilNaca.desde_codigo(str(parametros["perfil"]))
	var generador: GDScript = load(CatalogoPiezas.ruta_generador("borde_ataque"))
	var seccion: PerfilSeccion = generador.seccion_borde_ataque(naca, cuerda,
		float(parametros["extrados_hasta"]), float(parametros["intrados_hasta"]), 0.01)
	# 1. La sección está sobre el perfil analítico (polilínea muy densa, en metros).
	var analitico := PackedVector2Array()
	for k in range(4000, -1, -1):
		analitico.append(naca.punto(pow(k / 4000.0, 2.0) * 0.3, true) * cuerda)
	for k in range(1, 4001):
		analitico.append(naca.punto(pow(k / 4000.0, 2.0) * 0.3, false) * cuerda)
	var peor := 0.0
	var x_max := 0.0
	for punto in seccion.puntos:
		# Sección (z hacia el alumno, y) -> perfil (x hacia atrás, y).
		var en_perfil := Vector2(-punto.x, punto.y)
		x_max = maxf(x_max, en_perfil.x / cuerda)
		var minima := INF
		for k in analitico.size() - 1:
			var cercano := Geometry2D.get_closest_point_to_segment(en_perfil, analitico[k], analitico[k + 1])
			minima = minf(minima, cercano.distance_to(en_perfil))
		peor = maxf(peor, minima)
	assert_lt(peor, 0.00005, "la sección está sobre el perfil NACA 2412 (peor: %.6f m)" % peor)
	assert_almost_eq(x_max, float(parametros["extrados_hasta"]), 0.01, "la chapa llega hasta el 20 % de la cuerda")
	# 2. Cada sección de la malla es esa sección (desplazada al centrar la pieza).
	var posiciones: PackedVector3Array = _arrays("borde_ataque")[Mesh.ARRAY_VERTEX]
	var chapa := _vertices_chapa("borde_ataque")
	var x0 := posiciones[chapa[0]].x
	var columna := PackedVector2Array()
	for k in chapa:
		if absf(posiciones[k].x - x0) < 0.00001:
			columna.append(Vector2(posiciones[k].z, posiciones[k].y))
	assert_eq(columna.size(), seccion.numero(), "una fila de vértices por punto de la sección")
	var desplazamiento := Vector2.ZERO
	for k in columna.size():
		desplazamiento += (columna[k] - seccion.puntos[k]) / columna.size()
	var lejos := 0
	for punto in columna:
		var minima := INF
		for q in seccion.puntos:
			minima = minf(minima, q.distance_to(punto - desplazamiento))
		if minima > 0.00001:
			lejos += 1
	assert_eq(lejos, 0, "la malla reproduce la sección del perfil")
	var normales: PackedVector3Array = _arrays("borde_ataque")[Mesh.ARRAY_NORMAL]
	var morro := chapa[0]
	for k in chapa:
		if posiciones[k].z > posiciones[morro].z:
			morro = k
	assert_almost_eq(normales[morro].z, 1.0, 0.01, "el morro mira al alumno")


func test_borde_ataque_zona_del_morro() -> void:
	var ficha := Fichas.pieza("borde_ataque")
	var zona := _zona(ficha, "borde_ataque")
	assert_not_null(zona)
	assert_true(zona.critica)
	var arrays := _arrays("borde_ataque")
	var posiciones: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var z_max := -INF
	for k in _vertices_chapa("borde_ataque"):
		z_max = maxf(z_max, posiciones[k].z)
	var en_punta := 0
	var fuera := 0
	for k in _vertices_chapa("borde_ataque"):
		# Lo que está a menos de 1 cm de la punta del morro es zona del morro.
		if posiciones[k].z > z_max - 0.01:
			en_punta += 1
			if not zona.contiene_uv(uvs[k]):
				fuera += 1
	assert_gt(en_punta, 0)
	assert_eq(fuera, 0, "puntos de la punta del morro fuera de su zona")


# --- Alerón -------------------------------------------------------------------------

func test_aleron_borde_de_salida_abajo_y_pintable() -> void:
	var parametros := Fichas.pieza("aleron").parametros_generador
	var espesor_salida := float(parametros["espesor_borde_salida_m"])
	var arrays := _arrays("aleron")
	var posiciones: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var caja := (_generadas["aleron"] as PiezaGenerada).malla.get_aabb()
	assert_almost_eq(caja.size.y, float(parametros["cuerda_m"]), 0.001, "cuerda en vertical")
	assert_almost_eq(caja.size.z, float(parametros["espesor_morro_m"]), 0.002, "espesor del morro")
	var abajo := 0
	var arriba := 0
	var cara_de_atras := 0
	var borde_grueso := 0
	for k in _vertices_chapa("aleron"):
		var p := posiciones[k]
		if p.z < -espesor_salida:
			cara_de_atras += 1
		if p.y < caja.position.y + 0.0005 and normales[k].y < -0.9:
			abajo += 1
		if p.y > caja.end.y - 0.0005 and normales[k].y > 0.9:
			arriba += 1
		# Cerca del borde de salida la pieza es tan fina como el borde.
		if p.y < caja.position.y + espesor_salida * 0.5 and absf(p.z) > espesor_salida * 0.5 + 0.0002:
			borde_grueso += 1
	assert_eq(cara_de_atras, 0, "solo se pinta la cara del alumno")
	assert_eq(borde_grueso, 0, "borde de salida de %.1f mm" % (espesor_salida * 1000.0))
	assert_gt(abajo, 0, "el borde de salida (abajo) se pinta")
	assert_gt(arriba, 0, "la cresta del morro (arriba) se pinta")


func test_aleron_colgado_de_sus_herrajes() -> void:
	var generada: PiezaGenerada = _generadas["aleron"]
	var caja := generada.malla.get_aabb()
	var herrajes: Array = Fichas.pieza("aleron").parametros_generador["herrajes_x_m"]
	assert_eq(generada.soporte, PiezaGenerada.SOPORTE_COLGADOR)
	assert_eq(generada.puntos_sujecion.size(), herrajes.size())
	for punto in generada.puntos_sujecion:
		assert_gt(punto.y, caja.end.y, "cuelga de puntos por encima del morro")
	var acero := generada.mallas_auxiliares.filter(func(m: Dictionary) -> bool: return m["nombre"] == "herrajes")
	assert_eq(acero.size(), 1, "herrajes de bisagra (enmascarados)")


# --- Puerta de inspección --------------------------------------------------------------

func test_puerta_esquinas_redondeadas() -> void:
	var parametros := Fichas.pieza("puerta_inspeccion").parametros_generador
	var desarrollo := Vector2(float(parametros["ancho_m"]), float(parametros["alto_m"]))
	var radio_esquina := float(parametros["radio_esquina_m"])
	var uvs: PackedVector2Array = _arrays("puerta_inspeccion")[Mesh.ARRAY_TEX_UV]
	var fuera := 0
	for k in _vertices_chapa("puerta_inspeccion"):
		var st := _st("puerta_inspeccion", uvs[k], desarrollo)
		if AnilloContorno.distancia(st, desarrollo * 0.5, desarrollo * 0.5, radio_esquina) > 0.0002:
			fuera += 1
	assert_eq(fuera, 0, "ningún vértice fuera del contorno redondeado")
	var esperada := AnilloContorno.area(desarrollo * 0.5, radio_esquina)
	assert_almost_eq(_area_chapa("puerta_inspeccion"), esperada, esperada * 0.002, "área con las esquinas redondeadas")


func test_puerta_bisagras_y_cierres() -> void:
	var ficha := Fichas.pieza("puerta_inspeccion")
	var generada: PiezaGenerada = _generadas["puerta_inspeccion"]
	var uvs: PackedVector2Array = _arrays("puerta_inspeccion")[Mesh.ARRAY_TEX_UV]
	var posiciones: PackedVector3Array = _arrays("puerta_inspeccion")[Mesh.ARRAY_VERTEX]
	var bisagras := _zona(ficha, "bisagras")
	var en_bisagras := 0
	var altura_maxima := 0.0
	for k in _vertices_cabezas("puerta_inspeccion"):
		if bisagras.contiene_uv(uvs[k]):
			en_bisagras += 1
			altura_maxima = maxf(altura_maxima, posiciones[k].z)
	assert_gt(en_bisagras, 0, "hay bisagras")
	assert_gt(altura_maxima, float(ficha.parametros_generador["bisagra_nudillo_diametro_m"]) * 0.5,
		"el nudillo sobresale de la puerta")
	var cierres := _zona(ficha, "cierres")
	var numero_cierres := 0
	for uv in generada.remaches_uv:
		if cierres.contiene_uv(uv):
			numero_cierres += 1
	assert_eq(numero_cierres, (ficha.parametros_generador["cierres_t_m"] as Array).size(), "un cierre por posición")


# --- Compuerta de tren ----------------------------------------------------------------

func test_compuerta_curva_con_pestanas() -> void:
	var parametros := Fichas.pieza("compuerta_tren").parametros_generador
	var radio := float(parametros["radio_curvatura_m"])
	var arrays := _arrays("compuerta_tren")
	var posiciones: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	# Tres puntos de la parte curva (normal casi hacia el alumno) de la misma columna.
	var columna: Array = []
	var arriba := 0
	var abajo := 0
	for k in _vertices_chapa("compuerta_tren"):
		if absf(posiciones[k].x) < 0.0001 and normales[k].z > 0.95:
			columna.append(k)
		if normales[k].y > 0.95:
			arriba += 1
		if normales[k].y < -0.95:
			abajo += 1
	columna.sort_custom(func(a: int, b: int) -> bool: return uvs[a].y < uvs[b].y)
	assert_gt(columna.size(), 10)
	var centro := _circuncentro_yz(posiciones[columna[0]], posiciones[columna[columna.size() / 2]],
		posiciones[columna[columna.size() - 1]])
	assert_almost_eq(Vector2(posiciones[columna[0]].y, posiciones[columna[0]].z).distance_to(centro), radio, 0.002,
		"radio de curvatura de la chapa")
	assert_gt(arriba, 0, "pestaña superior (mira hacia arriba) pintable")
	assert_gt(abajo, 0, "pestaña inferior (mira hacia abajo) pintable")


# --- Montaje en el puesto ---------------------------------------------------------------

func test_cada_pieza_en_su_soporte_a_su_altura() -> void:
	GestorSesion.restablecer()
	var puesto: PuestoPieza = ESCENA_PUESTO.instantiate()
	add_child_autofree(puesto)
	for id in PIEZAS:
		var ficha := Fichas.pieza(id)
		var pieza := puesto.montar_pieza(ficha)
		assert_not_null(pieza, id)
		if pieza == null:
			continue
		puesto.establecer_altura(ficha.altura_trabajo_m)
		assert_eq(puesto.tipo_soporte(), SOPORTES[id], "%s: soporte" % id)
		var soporte := puesto.obtener_soporte()
		assert_not_null(soporte, "%s: soporte" % id)
		assert_true(soporte.visible, "%s: soporte visible" % id)
		var caballete := puesto.get_node("Caballete") as Caballete
		assert_eq(caballete.visible, SOPORTES[id] == PiezaGenerada.SOPORTE_CABALLETE, "%s: caballete solo si hace falta" % id)
		var caja := pieza.transform * pieza.obtener_malla().mesh.get_aabb()
		assert_gt(caja.position.y, 0.3, "%s: separada del suelo" % id)
		assert_lt(caja.end.y, 2.0, "%s: alcanzable" % id)
		assert_between(caja.end.z, -0.01, 0.03, "%s: el frente de la pieza en el plano del puesto" % id)
		if SOPORTES[id] == PiezaGenerada.SOPORTE_CABALLETE:
			var z_columna := caballete.position.z - caballete.distancia_brazo_m
			assert_lt(z_columna, caja.position.z - 0.05, "%s: la columna queda detrás de la pieza" % id)
			var sujecion := pieza.transform * pieza.sujecion_m
			assert_almost_eq(caballete.altura_m, sujecion.y, 0.0001, "%s: el caballete sujeta a la altura de la sujeción" % id)
		else:
			assert_gt(soporte.get_child_count(), 0, "%s: el soporte tiene piezas" % id)


func test_el_rayo_de_medida_choca_con_cada_pieza() -> void:
	GestorSesion.restablecer()
	var puesto: PuestoPieza = ESCENA_PUESTO.instantiate()
	add_child_autofree(puesto)
	for id in PIEZAS:
		var ficha := Fichas.pieza(id)
		var pieza := puesto.montar_pieza(ficha)
		puesto.establecer_altura(ficha.altura_trabajo_m)
		var cuerpo := pieza.get_node("Cuerpo") as StaticBody3D
		assert_eq(cuerpo.collision_layer, 1 << (PiezaMontada.CAPA_FISICA_PIEZAS - 1), "%s: capa piezas" % id)
		await wait_physics_frames(2)
		var espacio := puesto.get_world_3d().direct_space_state
		var desde := puesto.to_global(Vector3(0.0, puesto.altura_m, 1.0))
		var hasta := puesto.to_global(Vector3(0.0, puesto.altura_m, -2.0))
		var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, cuerpo.collision_layer)
		var choque := espacio.intersect_ray(consulta)
		assert_false(choque.is_empty(), "%s: el rayo de la pistola encuentra la pieza" % id)
		if not choque.is_empty():
			assert_eq(choque["collider"], cuerpo, "%s: choca con la pieza" % id)
			assert_between(puesto.to_local(choque["position"]).z, -0.05, 0.03, "%s: por delante" % id)


func test_el_menu_ofrece_las_piezas_nuevas() -> void:
	GestorSesion.restablecer()
	var menu := MenuSesion.new()
	menu.size = Vector2(1280, 800)
	add_child_autofree(menu)
	var asistente := menu.pantalla_actual as AsistentePasos
	menu.eleccion.preparar_para("Alumno de prueba", {})
	asistente.ir_a(menu.ficha_asistente.indice(MenuSesion.PASO_PIEZA))
	var pantalla := asistente.paso_actual
	assert_eq(asistente.id_actual(), MenuSesion.PASO_PIEZA, "pantalla de selección de pieza")
	if asistente.id_actual() != MenuSesion.PASO_PIEZA:
		return
	for id in PIEZAS:
		assert_true(pantalla.botones_pieza.has(id), "el menú ofrece '%s'" % id)
		if pantalla.botones_pieza.has(id):
			(pantalla.botones_pieza[id] as Button).pressed.emit()
			assert_eq(GestorSesion.pieza.id, id, "al elegir '%s' queda seleccionada" % id)
			assert_almost_eq(GestorSesion.altura_soporte_m, Fichas.pieza(id).altura_trabajo_m, 0.0001,
				"%s: se pone a su altura de trabajo" % id)
	GestorSesion.restablecer()
