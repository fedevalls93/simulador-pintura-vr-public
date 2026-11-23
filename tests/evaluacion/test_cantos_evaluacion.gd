extends GutTest
## Evaluación de los cantos (evaluation/CantosMapa, ZonasMapa y el ángulo en MetricasTecnica).
##
## - Los cantos de la chapa están en el mapa (pieces/ConstructorLamina) como una franja
##   pegada al contorno, fuera de los rectángulos de las zonas: cuentan en la zona de al
##   lado (cobertura, sin cubrir), no en una zona "resto".
## - Pintar el canto en la bisectriz (a ~45°) no cuenta como pistola inclinada.
## - Una pieza pintada bien (pasadas de frente + una pasada a 45° en cada canto) no tiene
##   zonas sin cubrir en las aristas; pintada solo de frente, el canto queda sin cubrir.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")
const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")

## Pieza pintada de verdad: placa de 16 × 12 cm y 3 mm de grosor, mapa de 192 texels sobre
## 20 cm (texels de 1 mm: el canto ocupa unos 3).
const ANCHO_M := 0.16
const ALTO_M := 0.12
const ESPESOR_M := 0.003
const LADO_UV_M := 0.2
const LADO_MAPA := 192
const DISTANCIA_M := 0.125
const VELOCIDAD_M_S := 0.45


# --- Unitarios con el mapa de la fábrica (1 × 0,5 m, texels de 1 cm) ----------

func test_distancia_al_borde() -> void:
	var mapa := Fabrica.mapa_uniforme(20.0)
	var distancia := CantosMapa.distancia_al_borde_m(mapa)
	assert_almost_eq(distancia[mapa.indice(0, 25)], 0.005, 1e-6, "texel del borde: medio texel")
	assert_almost_eq(distancia[mapa.indice(3, 25)], 0.035, 1e-6, "a 3 texels del borde")
	assert_almost_eq(distancia[mapa.indice(50, 47)], 0.025, 1e-6, "cerca del borde de abajo")
	assert_gt(distancia[mapa.indice(50, 25)], 0.2, "el centro está lejos")


func test_muestras_que_apuntan_a_un_canto() -> void:
	var mapa := Fabrica.mapa_uniforme(20.0)
	var muestras: Array[TelemetriaPistola] = [
		Fabrica.muestra(0.0, 0.5, 0.004, 0.15, Vector3.ZERO, true, 45.0),   # a 4 mm del borde de abajo
		Fabrica.muestra(0.1, 0.5, 0.25, 0.15, Vector3.ZERO, true, 45.0),    # en el centro
		Fabrica.muestra(0.2, 0.996, 0.25, 0.15, Vector3.ZERO, false, 45.0), # junto al borde, sin pintar
	]
	assert_eq(CantosMapa.muestras_en_canto(mapa, muestras, 0.01), PackedByteArray([1, 0, 0]))
	assert_eq(CantosMapa.muestras_en_canto(mapa, muestras, 0.0), PackedByteArray([0, 0, 0]), "distancia 0: ninguna")


## Una franja de 2 cm alrededor del panel queda fuera de los rectángulos de las zonas (como
## los cantos de verdad): con la distancia de canto se une a la zona de al lado.
func test_la_franja_del_canto_cuenta_en_la_zona_de_al_lado() -> void:
	var pieza := Fabrica.pieza()
	# Zonas solo dentro de u 0,02–0,98, v 0,04–0,96 (2 cm por cada lado); "borde" de 3 cm por dentro.
	pieza.zonas[0].regiones_uv = [Rect2(0.02, 0.04, 0.96, 0.92)] as Array[Rect2]
	pieza.zonas[1].regiones_uv = [Rect2(0.02, 0.04, 0.96, 0.06), Rect2(0.02, 0.90, 0.96, 0.06),
			Rect2(0.02, 0.04, 0.03, 0.92), Rect2(0.95, 0.04, 0.03, 0.92)] as Array[Rect2]
	var mapa := Fabrica.mapa_uniforme(20.0)
	var sin_unir := ZonasMapa.desde_pieza(pieza, mapa)
	assert_eq(sin_unir.id(sin_unir.zona_de(mapa.indice(0, 25))), ZonasMapa.ID_RESTO, "sin distancia: resto")
	var unidas := ZonasMapa.desde_pieza(pieza, mapa, 0.02)
	for i in mapa.num_texels():
		assert_ne(unidas.id(unidas.zona_de(i)), ZonasMapa.ID_RESTO, "ningún texel en 'resto'")
	assert_eq(unidas.id(unidas.zona_de(mapa.indice(0, 25))), "borde", "el canto izquierdo va con el borde")
	assert_eq(unidas.id(unidas.zona_de(mapa.indice(50, 0))), "borde", "el canto de arriba va con el borde")
	assert_eq(unidas.id(unidas.zona_de(mapa.indice(50, 25))), "general")


func test_el_angulo_de_45_grados_en_un_canto_es_correcto() -> void:
	var c := Fabrica.criterios()
	c.angulo_extra_canto_grados = 45.0
	var muestras: Array[TelemetriaPistola] = []
	Fabrica.pasada(muestras, 0.0, 0.004, -0.1, 1.1, 0.45, 0.15, -0.05, 1.05, 45.0)
	var dts := MetricasTecnica.duraciones(muestras, c)
	var en_canto := PackedByteArray()
	en_canto.resize(muestras.size())
	en_canto.fill(1)
	var en_el_canto: Dictionary = MetricasTecnica.calcular(muestras, dts, c, Fabrica.pistola(), en_canto)["resumen"]
	assert_almost_eq(float(en_el_canto["angulo_pct_correcto"]), 100.0, 1e-3, "45° en el canto: correcto")
	assert_almost_eq(float(en_el_canto["angulo_medio_grados"]), 0.0, 1e-3, "lo que pasa de 45°")
	var en_la_cara: Dictionary = MetricasTecnica.calcular(muestras, dts, c, Fabrica.pistola())["resumen"]
	assert_almost_eq(float(en_la_cara["angulo_pct_correcto"]), 0.0, 1e-3, "45° en una cara: inclinada")
	# En el canto también se pasa: 60° son 15° más que la bisectriz.
	var muy_inclinada: Array[TelemetriaPistola] = []
	Fabrica.pasada(muy_inclinada, 0.0, 0.004, -0.1, 1.1, 0.45, 0.15, -0.05, 1.05, 60.0)
	var pasada: Dictionary = MetricasTecnica.calcular(muy_inclinada, MetricasTecnica.duraciones(muy_inclinada, c), c,
			Fabrica.pistola(), en_canto)["resumen"]
	assert_almost_eq(float(pasada["angulo_pct_correcto"]), 0.0, 1e-3, "60° en el canto: inclinada")


func test_criterios_de_data_tienen_tolerancia_de_canto() -> void:
	var c := Fichas.criterios("por_defecto")
	assert_gt(c.angulo_extra_canto_grados, 0.0)
	assert_gt(c.distancia_canto_m, 0.0)
	assert_true(c.validar().is_empty(), " ".join(c.validar()))


# --- Pieza pintada de verdad (motor de CPU) ------------------------------------

## Ficha de la placa con sus zonas: "general" (la cara) y "bordes" (franja de 1,5 cm, crítica).
func _ficha() -> FichaPieza:
	var ficha := Ayudas.pieza(LADO_MAPA)
	ficha.dimensiones_m = Vector3(ANCHO_M, ALTO_M, ESPESOR_M)
	ficha.parametros_generador = {"ancho_m": ANCHO_M, "alto_m": ALTO_M, "espesor_chapa_m": ESPESOR_M, "lado_uv_m": LADO_UV_M,
			"radio_canto_m": 0.0005}
	var cara := Rect2(Vector2(LADO_UV_M - ANCHO_M, LADO_UV_M - ALTO_M) * 0.5 / LADO_UV_M, Vector2(ANCHO_M, ALTO_M) / LADO_UV_M)
	var franja := 0.015 / LADO_UV_M
	var general := ZonaEvaluacion.new()
	general.id = "general"
	general.nombre = "Toda la chapa"
	general.tipo = "general"
	general.peso = 1.0
	general.regiones_uv = [cara] as Array[Rect2]
	var bordes := ZonaEvaluacion.new()
	bordes.id = "bordes"
	bordes.nombre = "Bordes"
	bordes.tipo = "borde"
	bordes.peso = 1.5
	bordes.critica = true
	bordes.regiones_uv = [Rect2(cara.position, Vector2(cara.size.x, franja)),
			Rect2(Vector2(cara.position.x, cara.end.y - franja), Vector2(cara.size.x, franja)),
			Rect2(cara.position, Vector2(franja, cara.size.y)),
			Rect2(Vector2(cara.end.x - franja, cara.position.y), Vector2(franja, cara.size.y))] as Array[Rect2]
	ficha.zonas = [general, bordes] as Array[ZonaEvaluacion]
	return ficha


## Muestra de la pistola en `boquilla` apuntando en `direccion`, con lo que mide gun/ (rayo):
## si apunta a la cara (plano z = frente, dentro de la placa) o a un canto (`apunta_a_canto`: el
## punto apuntado, con la normal de la cara), su punto de impacto, distancia y ángulo.
func _muestra(t: float, boquilla: Vector3, direccion: Vector3, velocidad: Vector3, eje_abanico: Vector3,
		frente: float, apunta_a_canto: Variant = null) -> TelemetriaPistola:
	var m := Ayudas.telemetria(t, boquilla, direccion, true, 200.0, eje_abanico)
	m.velocidad_m_s = velocidad
	m.normal_superficie = Vector3.BACK
	var impacto: Vector3 = apunta_a_canto if apunta_a_canto != null else boquilla + direccion * ((boquilla.z - frente) / -direccion.z)
	m.apunta_a_pieza = absf(impacto.x) <= ANCHO_M * 0.5 and absf(impacto.y) <= ALTO_M * 0.5
	m.punto_impacto_m = impacto
	m.distancia_superficie_m = boquilla.distance_to(impacto)
	m.angulo_normal_grados = rad_to_deg((-direccion).angle_to(Vector3.BACK))
	return m


## Pasada recta de `desde` a `hasta` (la boquilla) con la pistola en `direccion`.
func _pasada(superficie: SuperficiePintable, muestras: Array[TelemetriaPistola], t0: float, desde: Vector3,
		hasta: Vector3, direccion: Vector3, frente: float, canto_desde: Variant = null, canto_hasta: Variant = null) -> float:
	var avance := (hasta - desde).normalized()
	var eje_abanico := avance.cross(direccion).normalized()
	var n := roundi(desde.distance_to(hasta) / VELOCIDAD_M_S * Ayudas.FRECUENCIA_HZ)
	var t := t0
	for i in n + 1:
		var f := float(i) / n
		var canto: Variant = null if canto_desde == null else (canto_desde as Vector3).lerp(canto_hasta, f)
		var m := _muestra(t, desde.lerp(hasta, f), direccion, avance * VELOCIDAD_M_S, eje_abanico, frente, canto)
		superficie.depositar(m)
		muestras.append(m)
		t += 1.0 / Ayudas.FRECUENCIA_HZ
	return t + 0.5


## Pinta la placa: pasadas horizontales de frente (de fuera a fuera) y, si se pide, una pasada a
## 45° (en la bisectriz) a lo largo de cada canto. Devuelve el resultado de la evaluación.
func _pintar_y_evaluar(con_cantos: bool) -> ResultadoEvaluacionCompleto:
	var ficha := _ficha()
	var generada := CatalogoPiezas.generar(ficha)
	var frente := generada.malla.get_aabb().end.z
	var malla := MeshInstance3D.new()
	malla.mesh = generada.malla
	add_child_autofree(malla)
	var superficie := SuperficiePintable.new()
	superficie.escuchar_bus = false
	superficie.forzar_cpu = true
	superficie.ajustes = Ayudas.ajustes()
	superficie.calidad = Ayudas.calidad(true, true)
	malla.add_child(superficie)
	assert_true(superficie.inicializar(ficha, Ayudas.producto(), Ayudas.pistola()))
	var muestras: Array[TelemetriaPistola] = []
	var t := 0.0
	var fuera := ANCHO_M * 0.5 + 0.12
	var lado := 1.0
	for y: float in [0.03, -0.03]:
		t = _pasada(superficie, muestras, t, Vector3(-fuera * lado, y, frente + DISTANCIA_M),
				Vector3(fuera * lado, y, frente + DISTANCIA_M), Vector3.FORWARD, frente)
		lado = -lado
	if con_cantos:
		var a := ANCHO_M * 0.5
		var b := ALTO_M * 0.5
		var largo := 0.1
		# [punto de la arista donde empieza, donde acaba, hacia fuera del canto]
		for canto: Array in [[Vector3(a, b, frente), Vector3(a, -b, frente), Vector3.RIGHT],
				[Vector3(-a, -b, frente), Vector3(-a, b, frente), Vector3.LEFT],
				[Vector3(-a, b, frente), Vector3(a, b, frente), Vector3.UP],
				[Vector3(a, -b, frente), Vector3(-a, -b, frente), Vector3.DOWN]]:
			var bisectriz: Vector3 = ((canto[2] as Vector3) + Vector3.BACK).normalized()
			var avance: Vector3 = ((canto[1] as Vector3) - (canto[0] as Vector3)).normalized()
			var desde: Vector3 = canto[0] - avance * largo
			var hasta: Vector3 = canto[1] + avance * largo
			t = _pasada(superficie, muestras, t, desde + bisectriz * DISTANCIA_M, hasta + bisectriz * DISTANCIA_M,
					-bisectriz, frente, desde, hasta)
	var sesion := DatosSesionEvaluacion.new()
	sesion.id_sesion = "cantos"
	sesion.alumno = "Prueba"
	sesion.intento = 1
	sesion.fecha_iso = "2026-11-23T10:00:00"
	sesion.pieza = ficha
	sesion.producto = Ayudas.producto()
	sesion.pistola = Ayudas.pistola()
	sesion.criterios = Fichas.criterios("por_defecto")
	sesion.muestras = muestras
	var mapa := superficie.obtener_mapa(sesion.criterios.resolucion_mapa_evaluacion)
	var resultado := Evaluador.evaluar(sesion, mapa)
	assert_not_null(resultado)
	return resultado


## Espesor seco (µm) de los texels de canto del mapa evaluado (más atrás que la cara).
func _seco_cantos(r: ResultadoEvaluacionCompleto) -> PackedFloat32Array:
	var frente := -INF
	for i in r.mapa.num_texels():
		if r.mapa.area_m2[i] > 0.0:
			frente = maxf(frente, r.mapa.posicion_m[i].z)
	var valores := PackedFloat32Array()
	for i in r.mapa.num_texels():
		if r.mapa.area_m2[i] > 0.0 and r.mapa.posicion_m[i].z < frente - 0.0005:
			valores.append(r.espesor_seco_um[i])
	return valores


func _zona(r: ResultadoEvaluacionCompleto, id: String) -> Dictionary:
	for zona: Dictionary in r.zonas:
		if zona["id"] == id:
			return zona
	return {}


func test_pieza_pintada_bien_a_45_grados_sin_zonas_sin_cubrir_en_las_aristas() -> void:
	var r := _pintar_y_evaluar(true)
	var cantos := _seco_cantos(r)
	assert_gt(cantos.size(), 100, "el canto está en el mapa evaluado")
	var sin_cubrir := 0
	for seco in cantos:
		if seco < r.umbral_sin_cubrir_um:
			sin_cubrir += 1
	assert_eq(sin_cubrir, 0, "ningún texel del canto sin cubrir")
	for defecto: Dictionary in r.defectos:
		assert_ne(defecto["tipo"], "sin_cubrir", "defecto sin cubrir: %s" % defecto.get("descripcion", ""))
	for zona: Dictionary in r.zonas:
		assert_ne(zona["id"], ZonasMapa.ID_RESTO, "los cantos no van a una zona 'resto'")
	assert_almost_eq(float(_zona(r, "bordes")["sin_cubrir_pct"]), 0.0, 1e-6)
	# Las pasadas a 45° en los cantos no cuentan como pistola inclinada.
	assert_gt(float(r.tecnica["angulo_pct_correcto"]), 99.0, "ángulo correcto todo el tiempo")


func test_pintada_solo_de_frente_el_canto_queda_sin_cubrir() -> void:
	var r := _pintar_y_evaluar(false)
	var cantos := _seco_cantos(r)
	var sin_cubrir := 0
	for seco in cantos:
		if seco < r.umbral_sin_cubrir_um:
			sin_cubrir += 1
	assert_gt(sin_cubrir, cantos.size() * 0.5, "de frente al canto no le llega pintura (coseno 0)")
	assert_gt(float(_zona(r, "bordes")["sin_cubrir_pct"]), 0.0, "y cuenta en la zona de los bordes")
	var hay_defecto := false
	for defecto: Dictionary in r.defectos:
		hay_defecto = hay_defecto or defecto["tipo"] == "sin_cubrir"
	assert_true(hay_defecto, "sale el defecto «falta de cubrición»")
