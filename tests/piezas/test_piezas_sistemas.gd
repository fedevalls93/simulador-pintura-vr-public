extends GutTest
## Tabla pieza → pintura del asistente de la práctica (pasos «Pintura» y «Producto», data/asistente/practica.tres).
##
## Sustituye a la tabla pieza → trabajos del menú anterior (16 nov 2026), con lo MISMO que se podía pintar: una sola
## capa de un fondo o del esmalte (el sistema «capa_unica»), bicapa, tricapa y el sistema aeronáutico completo. Un
## sistema sale si cada capa tiene algún producto que admita la pieza (productos_permitidos). Si alguien cambia
## productos_permitidos, un sistema o la lista del asistente, falla y dice qué pieza ha cambiado. También comprueba
## que cada pieza tiene un espesor objetivo coherente para todo lo que admite y que el modo feria sigue usando su
## pieza y su producto.

## Por pieza: los sistemas que se ofrecen (en el orden del asistente) y los productos de la capa única.
const TABLA := {
	"aleron": [["capa_unica", "bicapa", "tricapa"], ["acabado_poliuretano", "imprimacion_epoxi"]],
	"borde_ataque": [["capa_unica"], ["imprimacion_epoxi", "acabado_poliuretano"]],
	"carenado_motor": [["capa_unica"], ["acabado_poliuretano", "imprimacion_epoxi"]],
	"compuerta_tren": [["capa_unica"], ["imprimacion_epoxi", "acabado_poliuretano"]],
	"panel_carenado": [["capa_unica", "bicapa", "tricapa"], ["acabado_poliuretano", "imprimacion_epoxi"]],
	"panel_plano": [["capa_unica", "aeronautico"], ["imprimacion_epoxi", "acabado_poliuretano", "anclaje_wash_primer", "aparejo_2k"]],
	"panel_remachado": [["capa_unica", "aeronautico"], ["imprimacion_epoxi", "acabado_poliuretano", "anclaje_wash_primer", "aparejo_2k"]],
	"puerta_inspeccion": [["capa_unica"], ["imprimacion_epoxi", "acabado_poliuretano"]],
	"seccion_fuselaje": [["capa_unica"], ["acabado_poliuretano", "imprimacion_epoxi"]],
}


static func _asistente() -> FichaAsistente:
	return FichaAsistente.cargar("practica")


func test_la_tabla_pieza_pintura_es_la_revisada() -> void:
	var piezas := Fichas.listar(Fichas.CARPETA_PIEZAS)
	assert_eq(piezas.size(), TABLA.size(), "hay piezas nuevas o quitadas: actualizar la tabla y docs/menus.md")
	var ofrecidos := _asistente().sistemas_pintura
	for id in piezas:
		assert_true(TABLA.has(id), "%s: pieza sin fila en la tabla pieza → pintura" % id)
		if not TABLA.has(id):
			continue
		var pieza := Fichas.pieza(id)
		var sistemas := OpcionesPintura.sistemas_para(pieza, ofrecidos).map(func(s: SistemaPintado) -> String: return s.id)
		assert_eq(sistemas, TABLA[id][0], "%s: sus sistemas han cambiado" % id)
		var productos := OpcionesPintura.productos_de_capa(pieza, Fichas.sistema("capa_unica"), 0).map(
				func(p: FichaProducto) -> String: return p.id)
		assert_eq(productos, TABLA[id][1], "%s: los productos de una capa han cambiado" % id)
		assert_eq(productos[0], pieza.producto_id, "%s: el que pide la pieza va el primero" % id)


func test_lo_que_se_podia_pintar_antes_se_sigue_pudiendo_pintar() -> void:
	# Los 7 trabajos del menú anterior: 4 productos sueltos (ahora, la capa única) y 3 sistemas.
	var capa_unica := Fichas.sistema("capa_unica").capa(0).productos_posibles()
	for producto in ["anclaje_wash_primer", "imprimacion_epoxi", "aparejo_2k", "acabado_poliuretano"]:
		assert_true(capa_unica.has(producto), "%s se puede dar como capa única" % producto)
	for sistema in ["bicapa", "tricapa", "aeronautico"]:
		assert_true(_asistente().sistemas_pintura.has(sistema), "%s sigue en el asistente" % sistema)
	for id: String in TABLA:
		for sistema: String in TABLA[id][0]:
			assert_eq(Fichas.sistema(sistema).validar(), PackedStringArray(), "%s es coherente" % sistema)


static func _admite_sistema(pieza: FichaPieza, sistema: SistemaPintado) -> bool:
	return OpcionesPintura.admite_sistema(pieza, sistema)


func test_el_espesor_objetivo_de_cada_pieza_cubre_todo_lo_que_admite() -> void:
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var pieza := Fichas.pieza(id)
		var a_comprobar: Array[FichaProducto] = []
		var nombres := PackedStringArray()
		for producto_id in pieza.productos_permitidos:
			a_comprobar.append(Fichas.producto(producto_id))
			nombres.append(producto_id)
		for sistema in Fichas.sistemas():
			if not _admite_sistema(pieza, sistema):
				continue
			for i in sistema.numero_capas():
				a_comprobar.append(sistema.capa(i).producto_efectivo())
				nombres.append("%s, capa %d" % [sistema.id, i + 1])
		for k in a_comprobar.size():
			var producto := a_comprobar[k]
			assert_not_null(producto, "%s: %s no existe" % [id, nombres[k]])
			if producto == null:
				continue
			var minimo := pieza.minimo_seco_um(producto)
			var objetivo := pieza.objetivo_seco_um(producto)
			var maximo := pieza.maximo_seco_um(producto)
			assert_gt(minimo, 0.0, "%s con %s: mínimo de espesor sin definir" % [id, nombres[k]])
			assert_true(minimo <= objetivo and objetivo <= maximo,
					"%s con %s: debe cumplirse mínimo ≤ objetivo ≤ máximo (%s ≤ %s ≤ %s µm)" % [id, nombres[k], minimo, objetivo, maximo])
			# Si la pieza no fija su propio espesor, manda el del producto (o el de la capa).
			if pieza.espesor_seco_objetivo_um <= 0.0:
				assert_eq(objetivo, producto.espesor_seco_objetivo_um,
						"%s con %s: el objetivo no es el del producto" % [id, nombres[k]])


func test_la_pieza_de_la_feria_sigue_admitiendo_su_producto() -> void:
	var config := ConfiguracionFeria.por_defecto()
	assert_eq(config.pieza_id, "panel_plano", "la feria sigue en el panel plano")
	assert_eq(config.producto_id, "acabado_poliuretano", "la feria sigue con el esmalte monocapa")
	var pieza := Fichas.pieza(config.pieza_id)
	assert_true(pieza.admite_producto(config.producto_id))
	assert_eq(pieza.validar(), PackedStringArray(), "la ficha de la pieza sigue siendo válida")
	assert_eq(pieza.objetivo_seco_um(Fichas.producto(config.producto_id)), 60.0,
			"el reto de la feria se sigue evaluando contra los 60 µm del esmalte")
