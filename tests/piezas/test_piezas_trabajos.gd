extends GutTest
## Tabla pieza → trabajos (docs/propuesta-menus.md, «Decisiones aprobadas» del 16 nov 2026).
##
## Un trabajo (data/trabajos/) es un producto suelto o un sistema de capas (data/sistemas/). Un
## producto encaja con una pieza si está en sus productos_permitidos; un sistema, si están TODAS sus
## capas. Este test fija la tabla que ha revisado Fede: si alguien cambia productos_permitidos, un
## sistema o un trabajo, falla y dice qué pieza ha cambiado. También comprueba que cada pieza tiene
## un espesor objetivo coherente para todo lo que admite (producto suelto y cada capa de cada
## sistema) y que el modo feria sigue usando su pieza y su producto.

## Trabajos aprobados: id del trabajo → [producto o sistema, id en data/]. Es la lista que revisó
## Fede (sin cuatricapa y sin el sistema de 2 capas): data/trabajos/ tiene que ser exactamente esta.
const TRABAJOS := {
	"anclaje": ["producto", "anclaje_wash_primer"],
	"imprimacion_epoxi": ["producto", "imprimacion_epoxi"],
	"aparejo": ["producto", "aparejo_2k"],
	"acabado_monocapa": ["producto", "acabado_poliuretano"],
	"bicapa": ["sistema", "bicapa"],
	"tricapa": ["sistema", "tricapa"],
	"aeronautico": ["sistema", "aeronautico"],
}

## La tabla de docs/propuesta-menus.md (en el orden de TRABAJOS).
const TABLA := {
	"aleron": ["imprimacion_epoxi", "acabado_monocapa", "bicapa", "tricapa"],
	"borde_ataque": ["imprimacion_epoxi", "acabado_monocapa"],
	"carenado_motor": ["imprimacion_epoxi", "acabado_monocapa"],
	"compuerta_tren": ["imprimacion_epoxi", "acabado_monocapa"],
	"panel_carenado": ["imprimacion_epoxi", "acabado_monocapa", "bicapa", "tricapa"],
	"panel_plano": ["anclaje", "imprimacion_epoxi", "aparejo", "acabado_monocapa", "aeronautico"],
	"panel_remachado": ["anclaje", "imprimacion_epoxi", "aparejo", "acabado_monocapa", "aeronautico"],
	"puerta_inspeccion": ["imprimacion_epoxi", "acabado_monocapa"],
	"seccion_fuselaje": ["imprimacion_epoxi", "acabado_monocapa"],
}


static func _admite_sistema(pieza: FichaPieza, sistema: SistemaPintado) -> bool:
	for i in sistema.numero_capas():
		if not pieza.admite_producto(sistema.capa(i).producto_id):
			return false
	return true


static func _trabajos_de(pieza: FichaPieza) -> Array:
	var salida := []
	for id: String in TRABAJOS:
		var tipo: String = TRABAJOS[id][0]
		var ref: String = TRABAJOS[id][1]
		var admite := pieza.admite_producto(ref) if tipo == "producto" else _admite_sistema(pieza, Fichas.sistema(ref))
		if admite:
			salida.append(id)
	return salida


func test_los_productos_y_sistemas_de_los_trabajos_existen_y_son_validos() -> void:
	for id: String in TRABAJOS:
		var tipo: String = TRABAJOS[id][0]
		var ref: String = TRABAJOS[id][1]
		if tipo == "producto":
			assert_not_null(Fichas.producto(ref), "%s: falta el producto %s" % [id, ref])
		else:
			var sistema := Fichas.sistema(ref)
			assert_not_null(sistema, "%s: falta el sistema %s" % [id, ref])
			if sistema != null:
				assert_eq(sistema.validar(), PackedStringArray(), "%s: sistema incoherente" % id)


func test_la_tabla_pieza_trabajos_es_la_revisada() -> void:
	var piezas := Fichas.listar(Fichas.CARPETA_PIEZAS)
	assert_eq(piezas.size(), TABLA.size(), "hay piezas nuevas o quitadas: actualizar la tabla y docs/propuesta-menus.md")
	for id in piezas:
		assert_true(TABLA.has(id), "%s: pieza sin fila en la tabla pieza → trabajos" % id)
		if TABLA.has(id):
			assert_eq(_trabajos_de(Fichas.pieza(id)), TABLA[id], "%s: sus trabajos han cambiado" % id)


func test_data_trabajos_es_la_lista_aprobada() -> void:
	var ids := Fichas.listar(Fichas.CARPETA_TRABAJOS)
	var aprobados := PackedStringArray(TRABAJOS.keys())
	aprobados.sort()
	assert_eq(ids, aprobados, "data/trabajos/ no es la lista aprobada (¿un trabajo de más o de menos?)")
	for id: String in TRABAJOS:
		var ficha := Fichas.trabajo(id)
		assert_not_null(ficha, id)
		if ficha == null:
			continue
		assert_eq(ficha.id, id)
		assert_eq(ficha.validar(), PackedStringArray(), "%s: ficha incorrecta" % id)
		if TRABAJOS[id][0] == "producto":
			assert_eq(ficha.producto_id, TRABAJOS[id][1], "%s apunta a otro producto" % id)
			assert_eq(ficha.sistema_id, "")
		else:
			assert_eq(ficha.sistema_id, TRABAJOS[id][1], "%s apunta a otro sistema" % id)
			assert_eq(ficha.producto_id, "")


func test_el_menu_ofrece_a_cada_pieza_los_trabajos_de_la_tabla() -> void:
	# Lo que sale en el paso «¿Qué trabajo vas a hacer?» (Fichas.trabajos_de_pieza) es la tabla revisada.
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var pieza := Fichas.pieza(id)
		var ofrecidos := []
		for ficha in Fichas.trabajos_de_pieza(pieza):
			ofrecidos.append(ficha.id)
		var esperados: Array = (TABLA[id] as Array).duplicate()
		assert_eq(ofrecidos.size(), esperados.size(), "%s: el menú no ofrece lo de la tabla" % id)
		for trabajo: String in esperados:
			assert_true(ofrecidos.has(trabajo), "%s: el menú no ofrece %s" % [id, trabajo])
		# Y el que pide la pieza va el primero.
		assert_eq(Fichas.trabajos_de_pieza(pieza)[0].producto_id, pieza.producto_id,
				"%s: el que pide la pieza debe ir el primero" % id)


func test_cada_trabajo_sale_en_alguna_pieza() -> void:
	for trabajo: String in TRABAJOS:
		var piezas := PackedStringArray()
		for id: String in TABLA:
			if (TABLA[id] as Array).has(trabajo):
				piezas.append(id)
		assert_false(piezas.is_empty(), "%s: no sale en ninguna pieza" % trabajo)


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
