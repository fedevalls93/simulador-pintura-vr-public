extends GutTest
## Oclusión: la pintura solo llega a lo que ve la boquilla (OclusionBoquilla, motor de CPU).

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
const LADO := 129


func _superficie(malla_: Mesh, oclusion: bool, transformacion := Transform3D.IDENTITY) -> SuperficiePintable:
	var malla := MeshInstance3D.new()
	malla.mesh = malla_
	malla.transform = transformacion
	add_child_autofree(malla)
	var superficie := Ayudas.superficie_en(malla, LADO, Ayudas.calidad(oclusion))
	assert_true(superficie.esta_lista())
	return superficie


## Muestras con la pistola quieta en `boquilla` apuntando a `objetivo`, abanico con su eje mayor en eje_abanico.
func _pulverizar(superficie: SuperficiePintable, boquilla: Vector3, objetivo: Vector3, eje_abanico: Vector3,
		duracion_s: float = 0.5, frecuencia_hz: float = 10.0) -> void:
	for i in roundi(duracion_s * frecuencia_hz) + 1:
		superficie.depositar(Ayudas.telemetria(i / frecuencia_hz, boquilla, objetivo - boquilla, true, 200.0, eje_abanico))


## Espesor medio (µm) de los texels del panel (z ≈ 0) entre x0 y x1 en la franja |y| < 2 cm.
func _media_panel(superficie: SuperficiePintable, x0: float, x1: float) -> float:
	var espesor := superficie.obtener_mapa_espesor().get_data().to_float32_array()
	var geometria: MapaGeometria = superficie._geometria
	var suma := 0.0
	var cuenta := 0
	for i in espesor.size():
		if geometria.area_m2(i) <= 0.0:
			continue
		var p := geometria.posicion(i)
		if absf(p.z) < 1e-4 and p.x > x0 and p.x < x1 and absf(p.y) < 0.02:
			suma += espesor[i]
			cuenta += 1
	assert_gt(cuenta, 0, "hay texels del panel entre x = %s y %s" % [x0, x1])
	return suma / maxi(cuenta, 1)


func test_la_aleta_tapa_lo_que_queda_detras() -> void:
	# Pistola a la derecha de la aleta, pintando en diagonal hacia la izquierda:
	# el panel detrás de la aleta (x entre −8,6 y 0 cm) queda en sombra. Pegado a la
	# base de la aleta el margen contra autosombras deja pasar algo (crece con el
	# tamaño del texel: aquí 6 mm, en las piezas reales < 1 mm), así que se mide a
	# partir de 3 cm de la base.
	var boquilla := Vector3(0.12, 0.0, 0.12)
	var objetivo := Vector3(-0.03, 0.0, 0.0)
	var con := _superficie(Ayudas.malla_panel_con_aleta(), true)
	var sin := _superficie(Ayudas.malla_panel_con_aleta(), false)
	for superficie: SuperficiePintable in [con, sin]:
		_pulverizar(superficie, boquilla, objetivo, Vector3.RIGHT)
	var sombra_con := _media_panel(con, -0.075, -0.03)
	var sombra_sin := _media_panel(sin, -0.075, -0.03)
	assert_gt(sombra_sin, 20.0, "sin oclusión la pintura atraviesa la aleta")
	assert_lt(sombra_con, sombra_sin * 0.02, "con oclusión, detrás de la aleta no llega pintura")
	# Delante de la aleta (lado de la pistola) no cambia nada.
	assert_almost_eq(_media_panel(con, 0.01, 0.06), _media_panel(sin, 0.01, 0.06), _media_panel(sin, 0.01, 0.06) * 1e-3)
	# La aleta (cara que mira a la pistola) sí recibe pintura.
	var espesor := con.obtener_mapa_espesor().get_data().to_float32_array()
	var aleta := 0.0
	for i in espesor.size():
		var p: Vector3 = con._geometria.posicion(i)
		if con._geometria.area_m2(i) > 0.0 and absf(p.x) < 1e-4 and p.z > 0.01 and absf(p.y) < 0.02:
			aleta = maxf(aleta, espesor[i])
	assert_gt(aleta, 20.0, "la aleta recibe la pintura que tapa")
	assert_lt(con.contabilidad()["pintura_depositada_ml"], sin.contabilidad()["pintura_depositada_ml"])


func test_una_placa_delante_recoge_toda_la_pintura() -> void:
	# Placa de 30 × 30 cm a 5 cm delante del panel: el abanico (a 15 cm) cae entero
	# en la placa. Sin oclusión la pintura "atraviesa" la placa y se cuenta dos veces.
	var panel := Ayudas.cara_frontal(-0.5, 0.5, -0.25, 0.25, 0.0, Rect2(0.0, 0.0, 0.6, 1.0))
	var placa := Ayudas.cara_frontal(-0.15, 0.15, -0.15, 0.15, 0.05, Rect2(0.65, 0.0, 0.35, 1.0))
	var con := _superficie(Ayudas.malla_caras([panel, placa]), true)
	var sin := _superficie(Ayudas.malla_caras([panel, placa]), false)
	var boquilla := Vector3(0.0, 0.0, 0.2)
	for superficie: SuperficiePintable in [con, sin]:
		_pulverizar(superficie, boquilla, Vector3.ZERO, Vector3.UP, 1.0)
	assert_almost_eq(con.eficiencia_transferencia(), 0.65, 0.65 * 0.02, "solo la placa recibe pintura")
	var cuentas_sin := sin.contabilidad()
	assert_gt(cuentas_sin["pintura_depositada_ml"], cuentas_sin["pintura_emitida_ml"],
			"sin oclusión se depositaría más pintura de la que sale")
	assert_lt(_media_panel(con, -0.05, 0.05), 1e-3, "el panel detrás de la placa queda limpio")


func test_una_superficie_inclinada_no_se_tapa_a_si_misma() -> void:
	# Panel girado 60°: con oclusión debe recibir exactamente lo mismo que sin ella.
	var giro := Transform3D(Basis(Vector3.UP, deg_to_rad(60.0)), Vector3.ZERO)
	var con := _superficie(Ayudas.malla_panel(), true, giro)
	var sin := _superficie(Ayudas.malla_panel(), false, giro)
	for superficie: SuperficiePintable in [con, sin]:
		_pulverizar(superficie, Vector3(0.0, 0.0, 0.15), Vector3.ZERO, Vector3.UP, 0.5)
	var a := con.obtener_mapa_espesor().get_data().to_float32_array()
	var b := sin.obtener_mapa_espesor().get_data().to_float32_array()
	var peor := 0.0
	for i in a.size():
		peor = maxf(peor, absf(a[i] - b[i]) - 1e-4 * b[i])
	assert_lt(peor, 1e-3, "sin autosombras en una superficie inclinada")
	assert_gt(con.contabilidad()["pintura_depositada_ml"], 0.5)


func test_marco_cubre_el_abanico_y_fuera_se_ve() -> void:
	var modelo := Ayudas.modelo()
	var a := Ayudas.telemetria(0.0, Vector3(0, 0, 0.15))
	var b := Ayudas.telemetria(1.0 / 90.0, Vector3(0.005, 0, 0.15))
	var subpasos := modelo.subpasos(a, b)
	var marco := OclusionBoquilla.marco_de(subpasos, modelo.distancia_ref_m, 0.15, 64)
	assert_eq(marco.size(), OclusionBoquilla.FLOATS_MARCO)
	# El semiancho cubre el abanico (0,11 m a 0,15 m: tangente 0,73) con margen.
	assert_gt(marco[3], 0.11 / 0.15 * 1.1)
	assert_almost_eq(marco[11], 2.0 * marco[3] / 64.0, 1e-6, "tamaño de celda")
	var oclusion := OclusionBoquilla.new()
	oclusion.resolucion = 64
	oclusion.sesgo_m = 0.0015
	oclusion.profundidad.resize(64 * 64)
	oclusion.calcular(marco)
	assert_eq(oclusion.visibilidad(Vector3(0.0, 0.0, -0.2), Vector3.BACK, 0.001), 1.0, "mapa vacío: se ve")
	assert_eq(oclusion.visibilidad(Vector3(2.0, 0.0, 0.0), Vector3.BACK, 0.001), 1.0, "fuera del mapa: se ve")
