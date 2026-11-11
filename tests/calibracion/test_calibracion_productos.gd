extends GutTest
## Calibración: ¿el simulador da el espesor de la hoja técnica de cada producto?
##
## LEE LAS FICHAS REALES DE data/ (productos, pistolas, ajustes de pintura, criterios), a
## diferencia del resto de tests, que fabrican las suyas. Si Fede cambia un valor y uno de
## estos tests falla, no es un fallo del código: es la señal de que ese valor ya no cuadra
## con la hoja técnica (el mensaje dice cuál y por cuánto). Qué comprueba:
##   1. Las fichas están completas, con su fuente, la marca PENDIENTE VALIDAR y sin marcas comerciales.
##   2. Una mano bien dada (distancia óptima, 50 % de solape, boquilla y presión de la ficha) da
##      el espesor por mano de la ficha a una velocidad de taller (30–60 cm/s).
##   3. Con una boquilla o una presión fuera de la hoja técnica sale el defecto esperado.
##   4. Una práctica bien hecha en el nivel Medio saca buena nota.
## Cada mano se pinta con el motor de CPU (lento): unos 3 s la mano rápida, 5–14 s la chapa completa.

const Banco := preload("res://tests/calibracion/banco_calibracion.gd")

const PRODUCTOS := ["anclaje_wash_primer", "imprimacion_epoxi", "aparejo_2k", "base_bicapa", "barniz_2k", "acabado_poliuretano"]
const PISTOLAS := ["hvlp_gravedad_1_3", "hvlp_gravedad_economica_1_3"]
const PISTOLA_DE_SERIE := "hvlp_gravedad_1_3"
## Velocidades de pasada de taller (CLAUDE.md: óptima 0,3–0,6 m/s).
const VELOCIDAD_MINIMA_M_S := 0.30
const VELOCIDAD_MAXIMA_M_S := 0.60
## Velocidad con la que se pinta la mano de prueba antes de ajustarla.
const VELOCIDAD_PRUEBA_M_S := 0.45
## Equipo fuera de la hoja técnica de todos los productos (boquilla de la pistola; presión del regulador).
const BOQUILLA_GRANDE_MM := 1.7
const PRESION_BAJA_BAR := 1.0
const PRESION_ALTA_BAR := 3.5
## Marcas comerciales que no pueden salir en lo que ve el alumno (nombre de productos y pistolas).
const MARCAS := ["akzo", "ppg", "sherwin", "mipa", "celerol", "mankiewicz", "glasurit", "basf", "baslac", "sikkens",
		"lesonal", "aerodur", "eclipse", "aviox", "iwata", "sata", "jat", "jet ", "4cr", "axalta", "standox", "u-pol",
		"desoto", "deft", "alumigrip", "weg", "spies"]

var _cache := {}


# --- Ayudas --------------------------------------------------------------------

## Mano de prueba (a VELOCIDAD_PRUEBA_M_S) de un producto con una pistola, y la velocidad que da
## exactamente el espesor por mano de la ficha: la que calcula core/velocidad_correcta.gd (la misma
## que usan la bola guía y la nota). De la mano de prueba sale además la velocidad "empírica" (el espesor
## es inversamente proporcional a la velocidad: el doble de rápido, la mitad de espesor), para comprobar
## que la fórmula y el motor coinciden (tests/calibracion/test_velocidad_correcta.gd lo hace pintando a
## la velocidad calculada).
func _base(id_producto: String, id_pistola: String) -> Dictionary:
	var clave := "%s/%s" % [id_producto, id_pistola]
	if _cache.has(clave):
		return _cache[clave]
	var producto := Fichas.producto(id_producto)
	var pistola := Fichas.pistola(id_pistola)
	var manos := producto.manos_recomendadas
	var objetivo_mano := producto.espesor_seco_objetivo_um / manos
	var r := Banco.pintar(self, producto, pistola, {"velocidad_m_s": VELOCIDAD_PRUEBA_M_S})
	var base := {
		"producto": producto, "pistola": pistola, "manos": manos, "objetivo_mano_um": objetivo_mano,
		"prueba": r,
		"velocidad_correcta_m_s": Banco.velocidad_correcta(producto, pistola, {"velocidad_m_s": VELOCIDAD_PRUEBA_M_S}),
		"velocidad_empirica_m_s": VELOCIDAD_PRUEBA_M_S * float(r["seco_medio_um"]) / objetivo_mano,
	}
	_cache[clave] = base
	return base


func _maximo(capas: Dictionary, clave: String) -> float:
	var m := 0.0
	for v: float in capas.get(clave, PackedFloat32Array()):
		m = maxf(m, v)
	return m


func _texto(valor: float) -> String:
	return String.num(valor, 2)


# --- 1. Las fichas ---------------------------------------------------------------

func _contiene_marca(texto: String) -> String:
	var minuscula := texto.to_lower()
	for marca: String in MARCAS:
		if minuscula.contains(marca):
			return marca
	return ""


func test_las_fichas_de_producto_estan_completas_y_con_su_fuente() -> void:
	var ajustes := AjustesPintura.por_defecto()
	var ids := Fichas.listar(Fichas.CARPETA_PRODUCTOS)
	var pistola := Fichas.pistola(PISTOLA_DE_SERIE)
	for id in PRODUCTOS:
		assert_true(ids.has(id), "%s: falta la ficha en data/productos/" % id)
		var producto := Fichas.producto(id)
		assert_eq(producto.validar(), PackedStringArray(), "%s: ficha incoherente" % id)
		assert_eq(_contiene_marca(producto.nombre), "", "%s: el nombre («%s») lleva una marca comercial" % [id, producto.nombre])
		assert_gt(producto.precio_eur_litro, 0.0, "%s: sin precio" % id)
		assert_gt(producto.cov_g_l, 0.0, "%s: sin COV" % id)
		assert_false(producto.boquillas_adecuadas_mm.is_empty(), "%s: sin boquillas" % id)
		assert_gt(producto.presion_recomendada_bar, 0.0, "%s: sin rango de presión" % id)
		assert_true(producto.presion_en_rango(ajustes.presion_aire_bar),
				"%s: la presión con la que se empieza a pintar (%s bar) queda fuera de su rango" % [id, _texto(ajustes.presion_aire_bar)])
		# Datos de la hoja técnica sin campo propio.
		for clave in ["boquilla_calibracion_mm", "oreo_entre_manos_min", "viscosidad", "relacion_mezcla", "distancia_pistola_cm"]:
			assert_true(producto.has_meta(clave), "%s: falta metadata/%s" % [id, clave])
		var boquilla := Banco.boquilla_de(producto, pistola)
		assert_true(producto.boquilla_adecuada(boquilla), "%s: la boquilla de calibración (%s) no es adecuada" % [id, _texto(boquilla)])
		assert_true(pistola.boquillas().has(boquilla), "%s: la pistola de serie no tiene la boquilla %s" % [id, _texto(boquilla)])
		# Manos, oreo, viscosidad, poder cubriente y capa fina (Fase 2): campos propios de la ficha.
		assert_true(producto.validar().is_empty(), "%s: %s" % [id, " ".join(producto.validar())])
		var oreo_min: Vector2 = producto.get_meta("oreo_entre_manos_min")
		if producto.manos_recomendadas > 1:
			assert_between(producto.tiempo_oreo_s / 60.0, oreo_min.x, oreo_min.y,
					"%s: el oreo (%s min) no está en el rango de la hoja técnica" % [id, _texto(producto.tiempo_oreo_s / 60.0)])
		if not producto.capa_anterior_id.is_empty():
			assert_not_null(Fichas.producto(producto.capa_anterior_id), "%s: la capa anterior «%s» no existe" % [id, producto.capa_anterior_id])
		# Fuente y marca de validación junto a los valores (comentarios del propio fichero).
		var texto := FileAccess.get_file_as_string(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, id))
		assert_true(texto.contains("https://"), "%s: sin enlace a la fuente" % id)
		assert_true(texto.contains("PENDIENTE VALIDAR (Fede)"), "%s: sin la marca PENDIENTE VALIDAR (Fede)" % id)


func test_las_fichas_de_pistola_tienen_fuente_y_nombre_sin_marcas() -> void:
	for id in PISTOLAS:
		var pistola := Fichas.pistola(id)
		assert_eq(pistola.validar(), PackedStringArray(), "%s: ficha incoherente" % id)
		assert_eq(_contiene_marca(pistola.nombre + " " + pistola.tipo), "", "%s: lleva una marca comercial" % id)
		assert_true(pistola.boquillas().has(pistola.diametro_boquilla_mm), "%s: sin su boquilla de serie" % id)
		var texto := FileAccess.get_file_as_string(Fichas.ruta(Fichas.CARPETA_PISTOLAS, id))
		assert_true(texto.contains("https://"), "%s: sin enlace a la fuente" % id)
		assert_true(texto.contains("PENDIENTE VALIDAR (Fede)"), "%s: sin la marca PENDIENTE VALIDAR (Fede)" % id)
	var sesion := load("res://data/sesion/por_defecto.tres") as ConfiguracionSesion
	assert_eq(sesion.pistola_id, PISTOLA_DE_SERIE, "la sesión usa la pistola calibrada")


func test_ninguna_pieza_ofrece_mas_productos_de_los_que_caben_en_el_menu() -> void:
	# El paso «Producto» del menú mide 731 px con 3 productos y 975 px con 6 (el panel tiene 800 px).
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var pieza := Fichas.pieza(id)
		assert_lte(pieza.productos_permitidos.size(), 3, "%s: más de 3 productos no caben en el menú" % id)
		for producto_id in pieza.productos_permitidos:
			assert_true(Fichas.listar(Fichas.CARPETA_PRODUCTOS).has(producto_id), "%s: producto «%s» inexistente" % [id, producto_id])
	var ofrecidos := {}
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		for producto_id in Fichas.pieza(id).productos_permitidos:
			ofrecidos[producto_id] = true
	for id in PRODUCTOS:
		assert_true(ofrecidos.has(id), "%s: ninguna pieza lo ofrece, no se puede elegir en el menú" % id)


# --- 2. Una mano correcta da el espesor de la ficha ----------------------------

func test_una_mano_correcta_da_el_espesor_por_mano_de_la_ficha_a_velocidad_de_taller() -> void:
	for id_pistola in PISTOLAS:
		for id in PRODUCTOS:
			var b := _base(id, id_pistola)
			var v: float = b["velocidad_correcta_m_s"]
			assert_almost_eq(v, float(b["velocidad_empirica_m_s"]), 0.03 * v,
					"%s con %s: la fórmula de la velocidad correcta (%s m/s) y la mano de prueba del motor (%s m/s) no coinciden" % [
						id, id_pistola, _texto(v), _texto(float(b["velocidad_empirica_m_s"]))])
			assert_between(v, VELOCIDAD_MINIMA_M_S, VELOCIDAD_MAXIMA_M_S,
					"%s con %s: el espesor por mano de la ficha (%s µm secas) sale a %s m/s, fuera de 0,30–0,60 m/s. Con la boquilla %s mm y a 0,45 m/s da %s µm: sube o baja el caudal, el abanico, los sólidos o el espesor de la ficha" % [
						id, id_pistola, _texto(b["objetivo_mano_um"]), _texto(v), _texto(b["prueba"]["boquilla_mm"]), _texto(b["prueba"]["seco_medio_um"])])


func test_a_la_mitad_del_rango_de_velocidades_las_manos_dan_el_espesor_dentro_de_tolerancia() -> void:
	# A 0,45 m/s (la mitad de 0,3–0,6) las manos recomendadas suman un espesor dentro de [mínimo, máximo].
	for id in PRODUCTOS:
		var b := _base(id, PISTOLA_DE_SERIE)
		var producto: FichaProducto = b["producto"]
		var total: float = float(b["prueba"]["seco_medio_um"]) * int(b["manos"])
		assert_between(total, producto.espesor_seco_min_um, producto.espesor_seco_max_um,
				"%s: %d mano(s) a 0,45 m/s dan %s µm, fuera de su tolerancia (%s–%s µm)" % [
					id, int(b["manos"]), _texto(total), _texto(producto.espesor_seco_min_um), _texto(producto.espesor_seco_max_um)])


# --- 3. Equipo fuera de la hoja técnica → defecto ------------------------------

func test_la_mano_correcta_no_descuelga() -> void:
	# A la velocidad correcta (la que da el espesor por mano de la ficha). Desde la Fase 2 el umbral depende
	# de la viscosidad: la epoxi (14 s en copa Ford 4) descuelga con un 12 % menos de película, y una mano a
	# 0,45 m/s (un 24 % más lenta que su velocidad correcta, 0,59 m/s) ya la roza.
	for id in PRODUCTOS:
		var b := _base(id, PISTOLA_DE_SERIE)
		var capas: Dictionary = Banco.pintar(self, b["producto"], b["pistola"], {"velocidad_m_s": b["velocidad_correcta_m_s"]})["capas"]
		assert_eq(_maximo(capas, "exceso_fluido_max_um"), 0.0, "%s: la mano correcta tiene película de más" % id)
		assert_eq(_maximo(capas, "descuelgue_m"), 0.0, "%s: la mano correcta descuelga" % id)


func test_una_boquilla_demasiado_grande_descuelga() -> void:
	for id in PRODUCTOS:
		var b := _base(id, PISTOLA_DE_SERIE)
		var producto: FichaProducto = b["producto"]
		assert_false(producto.boquilla_adecuada(BOQUILLA_GRANDE_MM), "%s: la boquilla de prueba (%s mm) ya es adecuada" % [id, _texto(BOQUILLA_GRANDE_MM)])
		var r := Banco.pintar(self, producto, b["pistola"], {"velocidad_m_s": b["velocidad_correcta_m_s"], "boquilla_mm": BOQUILLA_GRANDE_MM})
		assert_gt(float(r["caudal_ml_min"]), float(b["prueba"]["caudal_ml_min"]), "%s: la boquilla grande da más caudal" % id)
		assert_gt(float(r["seco_medio_um"]), 1.2 * float(b["objetivo_mano_um"]), "%s: con %s mm la mano debería salir bastante más gruesa" % [id, _texto(BOQUILLA_GRANDE_MM)])
		assert_gt(_maximo(r["capas"], "exceso_fluido_max_um"), 0.0, "%s: con %s mm debería sobrar película fluida" % [id, _texto(BOQUILLA_GRANDE_MM)])
		assert_gt(_maximo(r["capas"], "descuelgue_m"), 0.0, "%s: con %s mm debería haber descuelgue" % [id, _texto(BOQUILLA_GRANDE_MM)])


func test_una_presion_baja_da_mas_espesor_y_descuelga() -> void:
	for id in PRODUCTOS:
		var b := _base(id, PISTOLA_DE_SERIE)
		var producto: FichaProducto = b["producto"]
		assert_lt(PRESION_BAJA_BAR, producto.presion_minima_bar, "%s: la presión baja de prueba ya está en su rango" % id)
		var r := Banco.pintar(self, producto, b["pistola"], {"velocidad_m_s": b["velocidad_correcta_m_s"], "presion_bar": PRESION_BAJA_BAR})
		assert_gt(float(r["seco_medio_um"]), 1.2 * float(b["objetivo_mano_um"]), "%s: con %s bar la mano debería salir más gruesa (menos rebote)" % [id, _texto(PRESION_BAJA_BAR)])
		assert_gt(_maximo(r["capas"], "exceso_fluido_max_um"), 0.0, "%s: con %s bar debería sobrar película fluida" % [id, _texto(PRESION_BAJA_BAR)])
		assert_gt(_maximo(r["capas"], "descuelgue_m"), 0.0, "%s: con %s bar debería haber descuelgue" % [id, _texto(PRESION_BAJA_BAR)])


func test_una_presion_alta_da_menos_espesor() -> void:
	for id in PRODUCTOS:
		var b := _base(id, PISTOLA_DE_SERIE)
		var producto: FichaProducto = b["producto"]
		assert_gt(PRESION_ALTA_BAR, producto.presion_maxima_bar, "%s: la presión alta de prueba ya está en su rango" % id)
		var r := Banco.pintar(self, producto, b["pistola"], {"velocidad_m_s": b["velocidad_correcta_m_s"], "presion_bar": PRESION_ALTA_BAR})
		assert_lt(float(r["seco_medio_um"]), 0.85 * float(b["objetivo_mano_um"]), "%s: con %s bar la mano debería salir más fina (más rebote)" % [id, _texto(PRESION_ALTA_BAR)])
		assert_eq(_maximo(r["capas"], "descuelgue_m"), 0.0, "%s: con %s bar no debería descolgar" % [id, _texto(PRESION_ALTA_BAR)])


# --- 4. Una práctica bien hecha saca buena nota ---------------------------------

func test_una_practica_bien_hecha_en_nivel_medio_saca_buena_nota() -> void:
	for id in PRODUCTOS:
		var b := _base(id, PISTOLA_DE_SERIE)
		var producto: FichaProducto = b["producto"]
		var pistola: FichaPistola = b["pistola"]
		# Las manos recomendadas, esperando entre una y otra lo que pide el producto.
		var r := Banco.pintar(self, producto, pistola, {
			"velocidad_m_s": b["velocidad_correcta_m_s"], "completa": true, "manos": b["manos"],
			"pausa_entre_manos_s": producto.tiempo_oreo_s + 30.0})
		var evaluacion := Banco.evaluar(r, producto, pistola, "medio")
		var criterios := Fichas.criterios_con_dificultad("por_defecto", "medio")
		assert_gte(evaluacion.nota, criterios.umbral_bien,
				"%s: una práctica bien hecha saca %s, menos de «bien» (%s)" % [id, _texto(evaluacion.nota), _texto(criterios.umbral_bien)])
		assert_between(evaluacion.espesor_medio_um, producto.espesor_seco_min_um, producto.espesor_seco_max_um,
				"%s: espesor medio fuera de tolerancia" % id)
		assert_almost_eq(evaluacion.espesor_medio_um, producto.espesor_seco_objetivo_um, 0.08 * producto.espesor_seco_objetivo_um,
				"%s: el espesor medio se aleja del objetivo de la ficha" % id)
		assert_gte(evaluacion.porcentaje_en_tolerancia, 90.0, "%s: poca superficie en tolerancia" % id)
		assert_eq(evaluacion.porcentaje_sin_cubrir, 0.0, "%s: queda superficie sin cubrir" % id)
		assert_eq(evaluacion.motivo_tope_nota, "", "%s: la nota sale limitada" % id)
		for defecto in evaluacion.defectos:
			assert_ne(str(defecto.get("tipo", "")), "descuelgue", "%s: una práctica bien hecha no debería descolgar" % id)
