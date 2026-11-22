extends GutTest
## Regla de contraste de colores (Fede): ContrasteColores, OpcionesPintura y data/contraste_colores/.
##   - Los cálculos (ΔE CIE76 y relación de luminancias) dan lo esperado.
##   - Un color sin contraste con la superficie sale apagado (con su motivo), nunca quitado de la lista.
##   - Para CADA pieza, CADA color que puede tener la pieza en la sesión (lo que hay debajo de cada producto de la
##     primera capa) y CADA sistema, hay al menos un color con contraste; y en cada capa, con cualquier color
##     elegido debajo, siempre queda al menos un color elegible.

var _config: ConfiguracionContraste
var _paleta: PaletaColores


func before_all() -> void:
	_config = ConfiguracionContraste.por_defecto()
	_paleta = PaletaColores.por_defecto()


func test_la_configuracion_de_data_es_valida() -> void:
	assert_eq(_config.validar(), PackedStringArray())
	assert_eq(FichaAsistente.cargar("practica").validar(RegistroPasosAsistente.ids()), PackedStringArray())


func test_delta_e_y_luminancia() -> void:
	assert_almost_eq(ContrasteColores.delta_e(Color.WHITE, Color.WHITE), 0.0, 0.001)
	assert_almost_eq(ContrasteColores.delta_e(Color.BLACK, Color.WHITE), 100.0, 0.5, "negro–blanco: ΔE 100")
	assert_almost_eq(ContrasteColores.relacion_luminancia(Color.BLACK, Color.WHITE), 21.0, 0.01)
	assert_almost_eq(ContrasteColores.relacion_luminancia(Color.RED, Color.RED), 1.0, 0.001)
	var lab := ContrasteColores.lab(Color(1, 0, 0))
	assert_almost_eq(lab.x, 53.2, 0.5, "rojo puro: L* 53")
	assert_almost_eq(lab.y, 80.1, 0.5)
	assert_almost_eq(lab.z, 67.2, 0.5)


func test_la_regla_usa_cualquiera_de_las_dos_condiciones() -> void:
	var config := ConfiguracionContraste.new()
	config.delta_e_minimo = 1000.0
	config.luminancia_minima = 3.0
	assert_true(ContrasteColores.hay_contraste(Color.BLACK, Color.WHITE, config), "por luminancia")
	config.delta_e_minimo = 40.0
	config.luminancia_minima = 100.0
	assert_true(ContrasteColores.hay_contraste(Color(0.7, 0.1, 0.1), Color(0.1, 0.5, 0.1), config), "por ΔE")
	assert_false(ContrasteColores.hay_contraste(Color(0.8, 0.8, 0.8), Color(0.82, 0.8, 0.8), config), "casi iguales")


## El ejemplo de Fede: si la pieza sale amarilla, el amarillo no se puede elegir. Con el esmalte de una capa, la
## pieza es la imprimación epoxi (verde amarillenta): los amarillos salen apagados, con su motivo.
func test_sobre_una_pieza_amarilla_el_amarillo_sale_apagado() -> void:
	var pieza := Fichas.pieza("aleron")
	var sistema := Fichas.sistema("capa_unica")
	var esmalte := Fichas.producto("acabado_poliuretano")
	var fondo := OpcionesPintura.superficie_pieza(sistema, esmalte)
	assert_eq(fondo, Fichas.producto("imprimacion_epoxi").color, "el esmalte de una capa va sobre la imprimación")
	var amarillo := _paleta.nombres.find("Amarillo seguridad")
	assert_false(ContrasteColores.hay_contraste(_paleta.colores[amarillo], fondo, _config))
	var estado := OpcionesPintura.estado_producto(sistema, 0, esmalte, PackedInt32Array([amarillo]), _paleta, _config)
	assert_false(bool(estado["elegible"]), "con amarillo, el esmalte (sobre la epoxi) no se puede elegir")
	assert_eq(estado["motivo"], OpcionesPintura.MOTIVO_SIN_CONTRASTE_PIEZA)
	# En una sola capa, el amarillo cromato tampoco: ni sobre la epoxi ni (con la imprimación) sobre el aluminio... salvo
	# que contraste con alguno. El estado lo dice y el color sigue en la lista.
	var cromato := _paleta.nombres.find("Amarillo cromato")
	assert_true(OpcionesPintura.colores_de_capa(pieza, sistema, 0, _paleta, _config).has(cromato), "nunca se quita de la lista")
	# Bicapa: la base va sobre el aluminio (gris claro): el blanco no se puede elegir.
	var blanco := _paleta.nombres.find("Blanco")
	var bicapa := Fichas.sistema("bicapa")
	var e := OpcionesPintura.estado_color(pieza, bicapa, 0, blanco, PackedInt32Array(), PackedStringArray(), _paleta, _config)
	assert_false(bool(e["elegible"]), "blanco sobre aluminio: sin contraste")
	assert_eq(e["motivo"], OpcionesPintura.MOTIVO_SIN_CONTRASTE_PIEZA)


func test_la_capa_de_encima_contrasta_con_el_color_de_la_de_debajo() -> void:
	var pieza := Fichas.pieza("panel_plano")
	var sistema := Fichas.sistema("aeronautico")
	# Capa 2 (imprimación epoxi) sobre un anclaje verde epoxi: el verde epoxi no se puede repetir encima.
	var verde := _paleta.nombres.find("Verde epoxi")
	var colores := PackedInt32Array([verde, -1, -1, -1])
	var e := OpcionesPintura.estado_color(pieza, sistema, 1, verde, colores, PackedStringArray(), _paleta, _config)
	assert_false(bool(e["elegible"]))
	assert_eq(e["motivo"], OpcionesPintura.MOTIVO_SIN_CONTRASTE_CAPA)
	# Sin color elegido debajo, no se limita.
	e = OpcionesPintura.estado_color(pieza, sistema, 1, verde, PackedInt32Array(), PackedStringArray(), _paleta, _config)
	assert_true(bool(e["elegible"]))


func test_el_barniz_no_lleva_color_y_deja_ver_lo_de_debajo() -> void:
	var pieza := Fichas.pieza("aleron")
	var bicapa := Fichas.sistema("bicapa")
	assert_true(OpcionesPintura.capa_lleva_color(pieza, bicapa, 0, _config), "la base lleva color")
	assert_false(OpcionesPintura.capa_lleva_color(pieza, bicapa, 1, _config), "el barniz transparente, no")
	assert_true(OpcionesPintura.colores_de_capa(pieza, bicapa, 1, _paleta, _config).is_empty())
	# Tricapa: la intermedia perlada (translúcida) tampoco; lo que hay bajo el barniz es la base.
	var tricapa := Fichas.sistema("tricapa")
	var azul := _paleta.nombres.find("Azul marino")
	var debajo := OpcionesPintura.superficies_bajo(pieza, tricapa, 2, PackedInt32Array([azul, -1, -1]), PackedStringArray(), _paleta, _config)
	assert_eq(debajo, PackedColorArray([_paleta.colores[azul]]), "a través de la intermedia se ve la base")


## Fede: para cada pieza, cada color de pieza posible y cada sistema, existe contraste con al menos un color.
func test_cada_pieza_cada_color_de_pieza_y_cada_sistema_tienen_un_color_con_contraste() -> void:
	var ofrecidos := FichaAsistente.cargar("practica").sistemas_pintura
	var casos := 0
	for pieza_id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var pieza := Fichas.pieza(pieza_id)
		for sistema in OpcionesPintura.sistemas_para(pieza, ofrecidos):
			if not OpcionesPintura.capa_lleva_color(pieza, sistema, 0, _config):
				continue
			# Cada producto de la primera capa deja la pieza de un color en la sesión.
			for producto in OpcionesPintura.productos_de_capa(pieza, sistema, 0):
				if not OpcionesPintura.tapa(producto, _config):
					continue
				var fondo := OpcionesPintura.superficie_pieza(sistema, producto)
				var hay := false
				for c in _paleta.indices_para(producto):
					if ContrasteColores.hay_contraste(_paleta.colores[c], fondo, _config):
						hay = true
				assert_true(hay, "%s, %s, %s: ningún color contrasta con la pieza (%s)" % [pieza_id, sistema.id, producto.id, fondo])
				casos += 1
	assert_gt(casos, 20, "se han comprobado todas las combinaciones")


## Y con cualquier color elegido en las capas de debajo, en cada capa con color queda al menos uno elegible.
func test_siempre_queda_al_menos_un_color_elegible_en_cada_capa() -> void:
	var ofrecidos := FichaAsistente.cargar("practica").sistemas_pintura
	var combinaciones := 0
	for pieza_id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var pieza := Fichas.pieza(pieza_id)
		for sistema in OpcionesPintura.sistemas_para(pieza, ofrecidos):
			combinaciones += _recorrer(pieza, sistema, 0, PackedInt32Array())
	assert_gt(combinaciones, 100, "se han recorrido las combinaciones de colores")


func _recorrer(pieza: FichaPieza, sistema: SistemaPintado, k: int, colores: PackedInt32Array) -> int:
	if k >= sistema.numero_capas():
		return 1
	var siguiente := colores.duplicate()
	siguiente.append(-1)
	if not OpcionesPintura.capa_lleva_color(pieza, sistema, k, _config):
		return _recorrer(pieza, sistema, k + 1, siguiente)
	var elegibles := PackedInt32Array()
	for c in OpcionesPintura.colores_de_capa(pieza, sistema, k, _paleta, _config):
		if bool(OpcionesPintura.estado_color(pieza, sistema, k, c, colores, PackedStringArray(), _paleta, _config)["elegible"]):
			elegibles.append(c)
	assert_false(elegibles.is_empty(), "%s, %s, capa %d con %s debajo: ningún color elegible" % [pieza.id, sistema.id, k + 1, colores])
	var total := 0
	for c in elegibles:
		siguiente[k] = c
		total += _recorrer(pieza, sistema, k + 1, siguiente)
	return total
