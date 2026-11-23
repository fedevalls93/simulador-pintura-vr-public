extends GutTest
## Pintura de los cantos (motor de CPU, piezas del generador "panel_plano" de pieces/).
##
## Un canto se pinta con la pistola en la bisectriz, a 45° de la cara y del canto: el
## abanico reparte pintura en los dos. Se compara una pasada así con la misma pasada de
## frente sobre la cara plana (la referencia): el canto, su arista y la cara de al lado
## deben recibir al menos AjustesPintura.fraccion_minima_canto_45 de la referencia.
## Dos piezas: una chapa de 1,6 mm (el canto de verdad) y un taco de 3 cm (una caja: el
## canto es una cara entera, como en un perfil).

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
const VELOCIDAD_M_S := 0.45
## La pasada recorre ±6 cm alrededor de y = 0 (la fila que se mide): más que el abanico a lo
## largo de la pasada, así esa fila recibe la pasada entera.
const RECORRIDO_M := 0.06
## Lo que se mide de la cara: de 1 mm a 10 mm de la arista.
const CARA_DESDE_M := 0.001
const CARA_HASTA_M := 0.01
## Canto desbarbado con un redondeo de 0,5 mm (el de las fichas de data/piezas/ al escribir el test).
const RADIO_CANTO_M := 0.0005


## Ficha de una placa de ancho × alto × espesor (generador panel_plano) con mapa de `lado` texels.
func _ficha(ancho: float, alto: float, espesor: float, lado_uv: float, lado: int) -> FichaPieza:
	var ficha := Ayudas.pieza(lado)
	ficha.dimensiones_m = Vector3(ancho, alto, espesor)
	ficha.parametros_generador = {"ancho_m": ancho, "alto_m": alto, "espesor_chapa_m": espesor, "lado_uv_m": lado_uv,
			"radio_canto_m": RADIO_CANTO_M}
	return ficha


func _superficie(ficha: FichaPieza) -> SuperficiePintable:
	var malla := MeshInstance3D.new()
	malla.mesh = CatalogoPiezas.generar(ficha).malla
	add_child_autofree(malla)
	var superficie := SuperficiePintable.new()
	superficie.escuchar_bus = false
	superficie.forzar_cpu = true
	superficie.ajustes = Ayudas.ajustes()
	# Oclusión y efectos de bordes y cantos activados, como en el PC y en las Pico.
	superficie.calidad = Ayudas.calidad(true, true)
	malla.add_child(superficie)
	assert_true(superficie.inicializar(ficha, Ayudas.producto(), Ayudas.pistola()))
	return superficie


## Pasada vertical (a lo largo de y) a 15 cm de `punto`, con la pistola apuntando a él en la
## dirección −normal_apunte y el eje mayor del abanico horizontal (perpendicular a la pasada).
func _pasada_vertical(superficie: SuperficiePintable, punto: Vector3, normal_apunte: Vector3) -> void:
	var direccion := -normal_apunte.normalized()
	var eje_abanico := Vector3.UP.cross(direccion).normalized()
	var desde := punto + normal_apunte.normalized() * Ayudas.DISTANCIA_M + Vector3(0, RECORRIDO_M, 0)
	var hasta := desde - Vector3(0, 2.0 * RECORRIDO_M, 0)
	var muestras := roundi(2.0 * RECORRIDO_M / VELOCIDAD_M_S * Ayudas.FRECUENCIA_HZ)
	for i in muestras + 1:
		var t := Ayudas.telemetria(i / Ayudas.FRECUENCIA_HZ, desde.lerp(hasta, float(i) / muestras), direccion,
				true, 200.0, eje_abanico)
		t.velocidad_m_s = Vector3(0, -VELOCIDAD_M_S, 0)
		superficie.depositar(t)


## Espesores de la fila y ≈ 0 junto al canto derecho (x = borde) de una placa con la cara en z = frente:
##   "cara": los de la cara a CARA_DESDE_M–CARA_HASTA_M de la arista
##   "arista": los que están a menos de medio milímetro de la arista (en la cara o en el canto)
##   "canto": los del canto hasta CARA_HASTA_M de la arista (en la chapa, todo el canto)
func _medir(superficie: SuperficiePintable, borde: float, frente: float) -> Dictionary:
	var mapa := superficie.obtener_mapa()
	var lado_texel := sqrt(mapa.area_total_m2() / _texels_con_area(mapa))
	var medidas := {"cara": PackedFloat32Array(), "arista": PackedFloat32Array(), "canto": PackedFloat32Array()}
	for i in mapa.num_texels():
		if mapa.area_m2[i] <= 0.0:
			continue
		var p := mapa.posicion_m[i]
		if absf(p.y) > lado_texel * 0.75:
			continue
		var en_cara := absf(p.z - frente) < 1e-4
		var en_canto := absf(p.x - borde) < 1e-4
		var a_la_arista := Vector2(borde - p.x, frente - p.z).length()
		if not en_cara and not en_canto:
			continue
		if a_la_arista < 0.0005:
			medidas["arista"].append(mapa.humedo_um[i])
		if en_canto and a_la_arista <= CARA_HASTA_M:
			medidas["canto"].append(mapa.humedo_um[i])
		elif en_cara and a_la_arista >= CARA_DESDE_M and a_la_arista <= CARA_HASTA_M:
			medidas["cara"].append(mapa.humedo_um[i])
	return medidas


func _texels_con_area(mapa: MapaEspesor) -> int:
	var n := 0
	for a in mapa.area_m2:
		if a > 0.0:
			n += 1
	return n


## Espesor de la pasada de frente en el centro de la cara (la referencia).
func _referencia(ficha: FichaPieza, frente: float) -> float:
	var superficie := _superficie(ficha)
	_pasada_vertical(superficie, Vector3(0, 0, frente), Vector3.BACK)
	var mapa := superficie.obtener_mapa()
	var mejor := 0.0
	for i in mapa.num_texels():
		var p := mapa.posicion_m[i]
		if mapa.area_m2[i] > 0.0 and absf(p.z - frente) < 1e-4 and Vector2(p.x, p.y).length() < 0.002:
			mejor = maxf(mejor, mapa.humedo_um[i])
	return mejor


func _media(valores: PackedFloat32Array) -> float:
	var suma := 0.0
	for v in valores:
		suma += v
	return suma / valores.size() if not valores.is_empty() else 0.0


func _minimo(valores: PackedFloat32Array) -> float:
	var m := INF
	for v in valores:
		m = minf(m, v)
	return m


## Pasada a 45° en el canto derecho de la placa y comprobación frente a la referencia.
func _comprobar_canto(ficha: FichaPieza, cara_completa_del_canto: bool) -> void:
	# La cara está en el frente de la caja de la pieza y el canto derecho en su lado +X.
	var caja := CatalogoPiezas.generar(ficha).malla.get_aabb()
	var frente := caja.end.z
	var borde := caja.end.x
	var referencia := _referencia(ficha, frente)
	assert_gt(referencia, 0.0)
	var superficie := _superficie(ficha)
	_pasada_vertical(superficie, Vector3(borde, 0, frente), Vector3(1, 0, 1))
	var medidas := _medir(superficie, borde, frente)
	var x := Ayudas.ajustes().fraccion_minima_canto_45
	for clave: String in ["cara", "arista", "canto"]:
		assert_false((medidas[clave] as PackedFloat32Array).is_empty(), "hay texels de %s en la fila medida" % clave)
	var cara := _minimo(medidas["cara"])
	var arista := _minimo(medidas["arista"])
	# En la chapa el canto es una franja de 1,6 mm que acaba en la arista trasera (borde libre, donde la
	# película se adelgaza de verdad: AjustesPintura.adelgazamiento_canto): cuenta su media. En el taco, el
	# canto es otra cara: cuenta su mínimo en el primer centímetro, como en la cara.
	var canto: float = _minimo(medidas["canto"]) if cara_completa_del_canto else _media(medidas["canto"])
	var texto := "referencia %.1f µm; cara %.1f, arista %.1f, canto %.1f µm" % [referencia, cara, arista, canto]
	gut.p(texto)
	assert_gte(cara, x * referencia, "cara junto al canto: " + texto)
	assert_gte(arista, x * referencia, "arista: " + texto)
	assert_gte(canto, x * referencia, "canto: " + texto)
	# Y el canto no se carga de más: nada por encima de la pasada de frente (sin riesgo de descolgar por pintar el canto).
	for clave: String in ["cara", "arista", "canto"]:
		for v in medidas[clave]:
			assert_lte(v, 1.1 * referencia, "%s sin sobrecarga: %s" % [clave, texto])


func test_chapa_de_1_6_mm_pintada_a_45_grados_en_el_canto() -> void:
	# Mapa de 512 sobre 17 cm: texels de 0,33 mm, el canto ocupa unos 5.
	_comprobar_canto(_ficha(0.16, 0.12, 0.0016, 0.17, 512), false)


func test_caja_pintada_a_45_grados_en_la_arista() -> void:
	# Taco de 3 cm: el canto es una cara de 3 cm (como una caja o un perfil). Texels de 0,9 mm.
	_comprobar_canto(_ficha(0.16, 0.12, 0.03, 0.24, 256), true)


## Pintar una cara de frente da lo mismo que antes de pintar los cantos: el espesor en la línea
## central de una pasada es el de la cuenta del modelo (la de test_superficie_pintable.gd).
func test_la_pasada_de_frente_no_cambia() -> void:
	var ficha := _ficha(0.16, 0.12, 0.0016, 0.17, 256)
	var referencia := _referencia(ficha, CatalogoPiezas.generar(ficha).malla.get_aabb().end.z)
	var p := Ayudas.pistola()
	var sigma_mayor := Ayudas.sigma_mayor_m(Ayudas.DISTANCIA_M)
	var j := Ayudas.integral_hasta_el_borde(func(rho: float) -> float: return exp(-0.5 * rho * rho) * Ayudas.ventana(rho))
	var masa := Ayudas.integral_hasta_el_borde(func(rho: float) -> float: return exp(-0.5 * rho * rho) * Ayudas.ventana(rho) * rho)
	var esperado := p.caudal_maximo_ml_min * p.eficiencia_transferencia_base / 60.0 * j / (PI * masa * sigma_mayor * VELOCIDAD_M_S)
	assert_almost_eq(referencia, esperado, esperado * 0.02)


## El factor de arista no depende de la resolución del mapa: la curvatura medida se limita a
## 1 / radio_minimo_arista_m. Antes, la arista del canto recibía menos cuanto más fino el mapa.
func test_el_factor_de_la_arista_no_depende_de_la_resolucion() -> void:
	var c := Ayudas.configuracion(false, true)
	var minimo_permitido := FactorGeometria.factor_curvatura(1.0 / c.radio_minimo_arista_m, c)
	assert_almost_eq(FactorGeometria.factor_curvatura(1e9, c), minimo_permitido, 1e-6, "curvatura enorme = la del radio mínimo")
	assert_almost_eq(FactorGeometria.factor_curvatura(0.0, c), 1.0, 1e-6, "en un plano, 1")
	var minimos := []
	for lado in [128, 512]:
		var generada := CatalogoPiezas.generar(_ficha(0.16, 0.12, 0.0016, 0.17, lado))
		var caja := generada.malla.get_aabb()
		var geometria := MapaGeometria.new()
		assert_true(geometria.hornear(generada.malla, Transform3D.IDENTITY, lado, lado, 0, 2))
		var factor := FactorGeometria.calcular(geometria, c)
		# Texels de la cara (no del canto ni de su borde libre trasero) junto a la arista derecha.
		var minimo := INF
		for i in geometria.ancho * geometria.alto:
			var p := geometria.posicion(i)
			if geometria.area_m2(i) > 0.0 and absf(p.z - caja.end.z) < 1e-4 and p.x > caja.end.x - 0.002 and absf(p.y) < 0.03:
				minimo = minf(minimo, factor[i])
		minimos.append(minimo)
	gut.p("factor mínimo junto a la arista: %s (permitido %.2f)" % [minimos, minimo_permitido])
	for m: float in minimos:
		assert_gte(m, minimo_permitido - 1e-4)
