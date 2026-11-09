extends GutTest
## La velocidad de pasada correcta (core/velocidad_correcta.gd) frente al motor de pintura real.
##
## La función calcula con fórmulas la velocidad a la que una mano deposita el espesor seco objetivo
## del producto por mano. Aquí se pinta con el motor de paint/ (CPU) a esa velocidad y se mide el
## espesor que sale: tiene que coincidir. Si alguien cambia el motor (caudal, eficiencia, abanico…)
## y no la función, estos tests avisan. Lee las fichas reales de data/ (productos y pistolas), como
## tests/calibracion/test_calibracion_productos.gd.

const Banco := preload("res://tests/calibracion/banco_calibracion.gd")

const PRODUCTOS := ["anclaje_wash_primer", "imprimacion_epoxi", "aparejo_2k", "base_bicapa", "barniz_2k", "acabado_poliuretano"]
const PISTOLAS := ["hvlp_gravedad_1_3", "hvlp_gravedad_economica_1_3"]
## Lo que se permite que el motor se aleje de la fórmula (fracción del espesor): la discretización del
## mapa de 64 texels y de los pasos de tiempo.
const MARGEN := 0.03


func _texto(valor: float) -> String:
	return String.num(valor, 3)


## Pinta una mano a la velocidad correcta de esas opciones y devuelve {velocidad, medido, objetivo}.
func _pintar(id_producto: String, id_pistola: String, opciones: Dictionary = {}) -> Dictionary:
	var producto := Fichas.producto(id_producto)
	var pistola := Fichas.pistola(id_pistola)
	var v := Banco.velocidad_correcta(producto, pistola, opciones)
	var o := opciones.duplicate()
	o["velocidad_m_s"] = v
	var r := Banco.pintar(self, producto, pistola, o)
	var manos := AjustesPintura.por_defecto().manos_recomendadas(producto)
	return {"velocidad": v, "medido": float(r["seco_medio_um"]), "objetivo": producto.espesor_seco_objetivo_um / manos, "resultado": r}


func _comprobar(c: Dictionary, que: String) -> void:
	assert_gt(float(c["velocidad"]), 0.0, "%s: no se ha podido calcular la velocidad" % que)
	assert_almost_eq(float(c["medido"]), float(c["objetivo"]), MARGEN * float(c["objetivo"]),
			"%s: a la velocidad correcta (%s m/s) el motor deposita %s µm secas y la mano debería dar %s" % [
				que, _texto(float(c["velocidad"])), _texto(float(c["medido"])), _texto(float(c["objetivo"]))])


# --- Cada producto con cada pistola ------------------------------------------------------------

func test_a_la_velocidad_correcta_el_motor_deposita_el_espesor_por_mano_de_cada_producto() -> void:
	for id_pistola in PISTOLAS:
		for id in PRODUCTOS:
			_comprobar(_pintar(id, id_pistola), "%s con %s" % [id, id_pistola])


# --- Si el alumno cambia el equipo, la velocidad correcta lo sigue -----------------------------------

func test_con_otra_boquilla_otro_pomo_de_caudal_o_de_abanico_sigue_dando_el_espesor() -> void:
	var casos := {
		"boquilla de 1,5 mm": {"boquilla_mm": 1.5},
		"boquilla de 1,2 mm": {"boquilla_mm": 1.2},
		"pomo de caudal al 60 %": {"regulacion_caudal": 0.6},
		"pomo de abanico al 60 %": {"regulacion_abanico": 0.6},
		"caudal al 70 % y abanico al 80 %": {"regulacion_caudal": 0.7, "regulacion_abanico": 0.8},
	}
	for nombre: String in casos:
		_comprobar(_pintar("acabado_poliuretano", "hvlp_gravedad_1_3", casos[nombre]), nombre)


func test_con_otra_presion_sigue_dando_el_espesor() -> void:
	# Más aire: más rebote (llega menos pintura) y abanico algo más ancho. La separación entre pasadas es
	# la que mide la evaluación (sin el efecto de la presión sobre el abanico), que es lo que ve el alumno.
	for presion in [1.5, 2.0, 2.5, 3.0]:
		_comprobar(_pintar("acabado_poliuretano", "hvlp_gravedad_1_3", {"presion_bar": presion, "separacion_segun_evaluacion": true}),
				"presión de %s bar" % presion)


func test_con_otra_distancia_y_otro_solape_sigue_dando_el_espesor() -> void:
	var producto := Fichas.producto("imprimacion_epoxi")
	var pistola := Fichas.pistola("hvlp_gravedad_1_3")
	for caso: Dictionary in [{"distancia_m": 0.15, "solape_pct": 50.0}, {"distancia_m": 0.2, "solape_pct": 40.0}, {"distancia_m": 0.175, "solape_pct": 60.0}]:
		var v := Banco.velocidad_correcta(producto, pistola, caso)
		var o := caso.duplicate()
		o["velocidad_m_s"] = v
		var r := Banco.pintar(self, producto, pistola, o)
		assert_almost_eq(float(r["seco_medio_um"]), producto.espesor_seco_objetivo_um, MARGEN * producto.espesor_seco_objetivo_um,
				"%s: a %s m/s deposita %s µm" % [caso, _texto(v), _texto(float(r["seco_medio_um"]))])


# --- Proporcionalidad: lo que se espera de la física ---------------------------------------------------

func test_la_velocidad_correcta_crece_con_el_caudal_y_la_anchura_del_abanico_y_baja_con_el_espesor_pedido() -> void:
	var producto := Fichas.producto("imprimacion_epoxi")
	var pistola := Fichas.pistola("hvlp_gravedad_1_3")
	var base := EquipoPulverizacion.new()
	var v := VelocidadCorrecta.calcular(producto, pistola, base, 0.175, 50.0)
	var mitad_caudal := base.copiar()
	mitad_caudal.regulacion_caudal = 0.5
	assert_almost_eq(VelocidadCorrecta.calcular(producto, pistola, mitad_caudal, 0.175, 50.0), v * 0.5, 0.0001, "la mitad de caudal, la mitad de velocidad")
	var mitad_abanico := base.copiar()
	mitad_abanico.regulacion_abanico = 0.5
	# Con el abanico a la mitad las pasadas van el doble de juntas: la misma pintura sobre la mitad de
	# superficie por pasada, así que hay que ir el doble de rápido para no pasarse de espesor.
	assert_almost_eq(VelocidadCorrecta.calcular(producto, pistola, mitad_abanico, 0.175, 50.0), v * 2.0, 0.0001, "la mitad de abanico, el doble de velocidad")
	var gruesa := producto.duplicate() as FichaProducto
	gruesa.espesor_seco_objetivo_um = producto.espesor_seco_objetivo_um * 2.0
	assert_almost_eq(VelocidadCorrecta.calcular(gruesa, pistola, base, 0.175, 50.0), v * 0.5, 0.0001, "el doble de espesor, la mitad de velocidad")
	# Con más solape las pasadas están más juntas: hay que ir más rápido para no pasarse de espesor.
	assert_gt(VelocidadCorrecta.calcular(producto, pistola, base, 0.175, 60.0), v)
	# Una boquilla más grande da más caudal: se puede (y se debe) ir más rápido.
	var grande := base.copiar()
	grande.boquilla_mm = 1.5
	assert_gt(VelocidadCorrecta.calcular(producto, pistola, grande, 0.175, 50.0), v)
	# Más presión, más rebote: llega menos pintura, hay que ir más despacio.
	var presion_alta := base.copiar()
	presion_alta.presion_bar = 3.0
	assert_lt(VelocidadCorrecta.calcular(producto, pistola, presion_alta, 0.175, 50.0), v)


func test_sin_datos_la_velocidad_correcta_es_cero() -> void:
	var producto := Fichas.producto("imprimacion_epoxi")
	var pistola := Fichas.pistola("hvlp_gravedad_1_3")
	var equipo := EquipoPulverizacion.new()
	assert_eq(VelocidadCorrecta.calcular(null, pistola, equipo, 0.175, 50.0), 0.0)
	assert_eq(VelocidadCorrecta.calcular(producto, null, equipo, 0.175, 50.0), 0.0)
	assert_eq(VelocidadCorrecta.calcular(producto, pistola, equipo, 0.0, 50.0), 0.0)
	assert_eq(VelocidadCorrecta.calcular(producto, pistola, equipo, 0.175, 100.0), 0.0)


# --- El reparto del abanico ------------------------------------------------------------------------------

func test_el_reparto_del_abanico_suma_lo_que_sale_de_la_boquilla_por_la_eficiencia() -> void:
	# La fórmula de la velocidad no depende de la forma del reparto porque este está normalizado: sumando
	# todo el abanico sobre el plano sale caudal × eficiencia (µm de espesor por m² de superficie, por s).
	# Se comprueba integrando el modelo real, a la distancia óptima y a otra, con el abanico girado.
	var pistola := Fichas.pistola("hvlp_gravedad_1_3")
	var modelo := ModeloPulverizacion.crear(pistola, AjustesPintura.por_defecto())
	var caudal := pistola.caudal_maximo_ml_min
	var paso := 0.002
	for z in [0.15, 0.175, 0.22]:
		var a := modelo.semieje_mayor_m(z)
		var b := a * pistola.relacion_aspecto_abanico
		var suma := 0.0
		for ix in range(-ceili(a / paso), ceili(a / paso) + 1):
			for iy in range(-ceili(b / paso), ceili(b / paso) + 1):
				suma += modelo.tasa_um_s(Vector3(ix * paso, iy * paso, 0.0), Vector3.BACK, Vector3(0.0, 0.0, z),
						Vector3.FORWARD, Vector3.RIGHT, caudal) * paso * paso
		var esperado := caudal / 60.0 * modelo.eficiencia_a(z)
		assert_almost_eq(suma, esperado, 0.02 * esperado,
				"a %s cm el reparto del abanico suma %s y la pintura que llega es %s" % [z * 100.0, _texto(suma), _texto(esperado)])
