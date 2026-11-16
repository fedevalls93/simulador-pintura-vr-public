extends GutTest
## La causa de un descuelgue o de una chorrera por repasar sin esperar el oreo: «repasaste sin esperar el
## oreo (10 min en este producto)». Sale de la capa "fluido_previo_um" de paint/ (lo que seguía fluido de
## la mano anterior al empezar otra), frente a lo que queda tras el oreo completo.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")
const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")

const OREO_S := 600.0
const UMBRAL_UM := 40.0


func _sesion(oreo_s: float = OREO_S) -> DatosSesionEvaluacion:
	var s := Fabrica.sesion(Fabrica.zigzag(Fabrica.alturas_buenas()))
	s.producto.tiempo_oreo_s = oreo_s
	return s


## Mapa con un descuelgue de 6 × 6 texels y, en él, "previo_um" de película fluida de la mano anterior.
func _mapa(previo_um: float, con_capas: bool = true) -> MapaEspesor:
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(40, 20, 6, 6), 50.0)
	if con_capas:
		var previo := PackedFloat32Array()
		previo.resize(mapa.num_texels())
		for y in range(20, 26):
			for x in range(40, 46):
				previo[y * mapa.ancho + x] = previo_um
		mapa.set_meta(CapasMapa.META, {"fluido_previo_um": previo, "umbral_fluido_descuelgue_um": UMBRAL_UM,
				"presion_aire_bar": 2.0})
	return mapa


func _causa_de(r: ResultadoEvaluacionCompleto, tipo: String) -> String:
	for d: Dictionary in r.defectos:
		if d["tipo"] == tipo:
			return str(d["causa"])
	return ""


func test_repasar_en_humedo_lo_dice_con_el_oreo_del_producto() -> void:
	var fraccion := AjustesPintura.por_defecto().fraccion_fluida_tras_espera
	var r := Evaluador.evaluar(_sesion(), _mapa(UMBRAL_UM * fraccion * 4.0))
	var causa := _causa_de(r, "descuelgue")
	assert_string_contains(causa, "repasaste sin esperar el oreo (10 min en este producto)")


func test_con_el_oreo_de_otro_producto_dice_su_tiempo() -> void:
	var fraccion := AjustesPintura.por_defecto().fraccion_fluida_tras_espera
	var r := Evaluador.evaluar(_sesion(300.0), _mapa(UMBRAL_UM * fraccion * 4.0))
	assert_string_contains(_causa_de(r, "descuelgue"), "(5 min en este producto)")


func test_esperando_el_oreo_no_lo_dice() -> void:
	# Tras el oreo completo queda como mucho la fracción fluida de una mano que justo no descuelga.
	var fraccion := AjustesPintura.por_defecto().fraccion_fluida_tras_espera
	var r := Evaluador.evaluar(_sesion(), _mapa(UMBRAL_UM * fraccion * 0.5))
	assert_false(_causa_de(r, "descuelgue").is_empty(), "el descuelgue sale igual, con sus otras causas")
	assert_false("oreo" in _causa_de(r, "descuelgue"))


func test_un_mapa_sin_capas_no_inventa_la_causa() -> void:
	var r := Evaluador.evaluar(_sesion(), _mapa(0.0, false))
	assert_false("oreo" in _causa_de(r, "descuelgue"))


func test_una_chorrera_por_repasar_sin_esperar_tambien_lo_dice() -> void:
	var fraccion := AjustesPintura.por_defecto().fraccion_fluida_tras_espera
	var mapa := _mapa(UMBRAL_UM * fraccion * 4.0)
	var capas: Dictionary = mapa.get_meta(CapasMapa.META)
	var caida := PackedFloat32Array()
	caida.resize(mapa.num_texels())
	for y in range(20, 26):
		for x in range(40, 46):
			caida[y * mapa.ancho + x] = 0.02
	capas["descuelgue_m"] = caida
	var r := Evaluador.evaluar(_sesion(), mapa)
	assert_string_contains(_causa_de(r, "chorrera"), "repasaste sin esperar el oreo (10 min en este producto)")


func test_pintando_con_el_motor_repasar_sin_esperar_sale_y_esperar_no() -> void:
	# Con el motor de pintura de CPU: tres manos seguidas en el mismo sitio, o con el oreo entero entre ellas.
	var resultados := {}
	for espera_s: float in [25.0, OREO_S]:
		var malla := MeshInstance3D.new()
		malla.mesh = Ayudas.malla_panel()
		add_child_autofree(malla)
		var superficie := Ayudas.superficie_en(malla, 65, Ayudas.calidad())
		var centro := Vector3(0, 0, Ayudas.DISTANCIA_M)
		for mano in 3:
			var t0 := 1.0 + mano * espera_s
			superficie.depositar(Ayudas.telemetria(t0 - 1.0 / 30.0, centro, Vector3.FORWARD, false))
			Ayudas.pulverizar_quieta(superficie, centro, 2.0 / 30.0, 30.0, t0)
			superficie.depositar(Ayudas.telemetria(t0 + 3.0 / 30.0, centro, Vector3.FORWARD, false))
		var s := _sesion()
		s.producto.tiempo_oreo_s = Ayudas.producto().tiempo_oreo_s
		var r := Evaluador.evaluar(s, superficie.obtener_mapa(0))
		var causas := ""
		for d: Dictionary in r.defectos:
			if d["tipo"] == "descuelgue" or d["tipo"] == "chorrera":
				causas += str(d["causa"]) + "|"
		resultados[espera_s] = causas
	assert_string_contains(resultados[25.0], "repasaste sin esperar el oreo (10 min en este producto)",
			"sin esperar: lo dice (%s)" % resultados[25.0])
	assert_false("oreo" in str(resultados[OREO_S]), "esperando el oreo entero no (%s)" % resultados[OREO_S])
