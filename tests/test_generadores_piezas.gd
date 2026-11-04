extends GutTest
## Las piezas de data/piezas/ se generan bien: medidas, UV únicas y con densidad
## de texel uniforme, triángulos bien orientados, remaches y zonas coherentes.

## Tolerancia entre la caja envolvente generada y dimensiones_m de la ficha (m).
const TOLERANCIA_CAJA_M := 0.005
## Margen permitido de deformación de las UV (1 = densidad de texel perfecta).
const DEFORMACION_MAXIMA := 0.05

var _generadas: Dictionary = {}


func before_all() -> void:
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var ficha := Fichas.pieza(id)
		if ficha != null and ficha.origen == "procedural":
			_generadas[id] = CatalogoPiezas.generar(ficha)


func _ficha(id: String) -> FichaPieza:
	return Fichas.pieza(id)


func _zona(ficha: FichaPieza, id_zona: String) -> ZonaEvaluacion:
	for zona in ficha.zonas:
		if zona.id == id_zona:
			return zona
	return null


func test_existen_las_tres_piezas_de_prueba() -> void:
	for id in ["panel_plano", "panel_carenado", "panel_remachado"]:
		assert_true(_generadas.has(id), "falta la ficha procedural '%s'" % id)


func test_cada_ficha_tiene_su_generador() -> void:
	for id in _generadas:
		var ficha := _ficha(id)
		assert_true(CatalogoPiezas.existe_generador(ficha.generador), "%s: generador '%s'" % [id, ficha.generador])
		assert_not_null(_generadas[id], "%s: no se pudo generar" % id)


func test_cada_ficha_tiene_zona_general_y_zonas_criticas() -> void:
	for id in _generadas:
		var ficha := _ficha(id)
		assert_not_null(_zona(ficha, "general"), "%s: falta la zona 'general'" % id)
		assert_false(ficha.zonas_criticas().is_empty(), "%s: debe tener zonas críticas" % id)
		assert_not_null(_zona(ficha, "bordes"), "%s: falta la zona 'bordes'" % id)


func test_medidas_coinciden_con_la_ficha() -> void:
	for id in _generadas:
		var generada: PiezaGenerada = _generadas[id]
		var caja := generada.malla.get_aabb()
		var esperado := _ficha(id).dimensiones_m
		for eje in 3:
			assert_almost_eq(caja.size[eje], esperado[eje], TOLERANCIA_CAJA_M, "%s: eje %d de la caja" % [id, eje])
		assert_almost_eq(caja.get_center().x, 0.0, TOLERANCIA_CAJA_M, "%s: centrada en X" % id)
		assert_almost_eq(caja.get_center().y, 0.0, TOLERANCIA_CAJA_M, "%s: centrada en Y" % id)


func test_dos_superficies_y_uv_dentro_del_cuadrado() -> void:
	for id in _generadas:
		var malla: ArrayMesh = (_generadas[id] as PiezaGenerada).malla
		assert_eq(malla.get_surface_count(), 2, "%s: cara pintable + resto" % id)
		var uvs: PackedVector2Array = malla.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var fuera := 0
		for uv in uvs:
			if uv.x < 0.0 or uv.y < 0.0 or uv.x > 1.0 or uv.y > 1.0:
				fuera += 1
		assert_eq(fuera, 0, "%s: UV de la cara pintable fuera de [0, 1]" % id)
		var uvs_resto: PackedVector2Array = malla.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV]
		assert_eq(uvs_resto[0], ConstructorRejilla.UV_NO_PINTABLE, "%s: la trasera no es pintable" % id)


## Densidad de texel uniforme: cada triángulo mide en 3D lo mismo que en UV × lado.
## Además todos los triángulos tienen la misma orientación en UV (sin pliegues ni solapes)
## y la suma de áreas UV coincide con el área real (sin solapes).
func test_densidad_de_texel_uniforme_y_uv_sin_solapes() -> void:
	for id in _generadas:
		var generada: PiezaGenerada = _generadas[id]
		var arrays := generada.malla.surface_get_arrays(0)
		var posiciones: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var lado := generada.metros_por_unidad_uv
		var peor := 0.0
		var signos := {}
		var area_uv := 0.0
		var area_3d := 0.0
		for k in range(0, generada.indices_rejilla, 3):
			var a := indices[k]
			var b := indices[k + 1]
			var c := indices[k + 2]
			var a3 := (posiciones[b] - posiciones[a]).cross(posiciones[c] - posiciones[a]).length() * 0.5
			var cruz_uv := (uvs[b] - uvs[a]).cross(uvs[c] - uvs[a])
			var auv := absf(cruz_uv) * 0.5 * lado * lado
			signos[signf(cruz_uv)] = true
			area_uv += auv
			area_3d += a3
			if auv > 0.0:
				peor = maxf(peor, absf(sqrt(a3 / auv) - 1.0))
		assert_lt(peor, DEFORMACION_MAXIMA, "%s: deformación de UV %.3f" % [id, peor])
		assert_eq(signos.size(), 1, "%s: todos los triángulos con la misma orientación en UV" % id)
		assert_almost_eq(area_uv, area_3d, area_3d * 0.01, "%s: área UV = área real" % id)


## Godot dibuja la cara delantera con los vértices en sentido horario vistos desde fuera.
func test_triangulos_orientados_hacia_fuera() -> void:
	for id in _generadas:
		var malla: ArrayMesh = (_generadas[id] as PiezaGenerada).malla
		var arrays := malla.surface_get_arrays(0)
		var posiciones: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var mal := 0
		for k in range(0, indices.size(), 3):
			var a := indices[k]
			var b := indices[k + 1]
			var c := indices[k + 2]
			var cruz := (posiciones[b] - posiciones[a]).cross(posiciones[c] - posiciones[a])
			var normal := normales[a] + normales[b] + normales[c]
			if cruz.length() > 1e-12 and cruz.dot(normal) >= 0.0:
				mal += 1
		assert_eq(mal, 0, "%s: triángulos de la cara pintable mal orientados" % id)


func test_la_cara_pintable_mira_al_alumno() -> void:
	for id in _generadas:
		var arrays := (_generadas[id] as PiezaGenerada).malla.surface_get_arrays(0)
		var normales: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var media := Vector3.ZERO
		for n in normales:
			media += n
		assert_gt(media.normalized().z, 0.7, "%s: la cara pintable debe mirar hacia +Z" % id)


func test_area_pintable_razonable() -> void:
	var plano: PiezaGenerada = _generadas["panel_plano"]
	var parametros := _ficha("panel_plano").parametros_generador
	assert_almost_eq(plano.area_pintable_m2, float(parametros["ancho_m"]) * float(parametros["alto_m"]), 0.0001)


func test_remaches_dentro_de_su_zona() -> void:
	var ficha := _ficha("panel_remachado")
	var generada: PiezaGenerada = _generadas["panel_remachado"]
	assert_eq(generada.remaches_uv.size(), int(ficha.parametros_generador["remaches_numero"]))
	var zona_remaches := _zona(ficha, "remaches")
	var zona_pliegue := _zona(ficha, "pliegue")
	assert_not_null(zona_remaches)
	for uv in generada.remaches_uv:
		assert_true(zona_remaches.contiene_uv(uv), "remache en %s fuera de la zona 'remaches'" % uv)
		if zona_pliegue != null:
			assert_false(zona_pliegue.contiene_uv(uv), "remache en %s dentro del nervio" % uv)


## La zona "bordes" cubre todo el contorno de la chapa (y la "general" toda la chapa).
func test_zona_bordes_cubre_el_contorno() -> void:
	for id in _generadas:
		var ficha := _ficha(id)
		var generada: PiezaGenerada = _generadas[id]
		var uvs: PackedVector2Array = generada.malla.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var minimo := Vector2.ONE
		var maximo := Vector2.ZERO
		for uv in uvs:
			minimo = minimo.min(uv)
			maximo = maximo.max(uv)
		var general := _zona(ficha, "general")
		var bordes := _zona(ficha, "bordes")
		var margen := 0.002 / generada.metros_por_unidad_uv
		var interior := Rect2(minimo + Vector2.ONE * margen, maximo - minimo - Vector2.ONE * margen * 2.0)
		var fallos := 0
		for k in 41:
			var t := k / 40.0
			for punto in [Vector2(lerpf(interior.position.x, interior.end.x, t), interior.position.y),
					Vector2(lerpf(interior.position.x, interior.end.x, t), interior.end.y),
					Vector2(interior.position.x, lerpf(interior.position.y, interior.end.y, t)),
					Vector2(interior.end.x, lerpf(interior.position.y, interior.end.y, t))]:
				if not bordes.contiene_uv(punto) or not general.contiene_uv(punto):
					fallos += 1
		assert_eq(fallos, 0, "%s: puntos del contorno fuera de 'bordes' o 'general'" % id)
		assert_false(bordes.contiene_uv((minimo + maximo) * 0.5), "%s: el centro no es borde" % id)


func test_crear_devuelve_pieza_con_colision() -> void:
	var pieza := CatalogoPiezas.crear(_ficha("panel_carenado"))
	assert_not_null(pieza)
	if pieza == null:
		return
	add_child_autofree(pieza)
	assert_true(pieza.is_in_group(PiezaMontada.GRUPO))
	assert_not_null(pieza.obtener_malla())
	var cuerpo := pieza.get_node_or_null("Cuerpo") as StaticBody3D
	assert_not_null(cuerpo, "necesita un StaticBody3D para el rayo de la pistola")
	assert_gt(pieza.metros_por_unidad_uv, 0.0)


func test_generador_inexistente_devuelve_null() -> void:
	var ficha := FichaPieza.new()
	ficha.id = "fantasma"
	ficha.generador = "no_existe"
	assert_null(CatalogoPiezas.generar(ficha))
	assert_push_error("no existe el generador")
