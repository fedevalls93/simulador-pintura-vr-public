extends PasoAsistente
## Paso «Producto»: una sola pantalla partida en tantas zonas como capas tiene el sistema elegido (1 = toda la
## pantalla, 2 = dos mitades, 3 = tres columnas, 4 = cuatro zonas en 2 × 2). Cada zona es la lista de productos que
## valen para esa capa con esta pieza (OpcionesPintura); el que pide la pieza lo dice, y uno que no admite el color
## elegido para la capa (o que, en la primera capa, deja la pieza sin contraste con él) sale apagado con el motivo.
## Si una capa solo tiene un producto, ya sale elegido. Siguiente se enciende con un producto en cada capa.

## Capa -> {id del producto -> botón}.
var botones_producto: Dictionary = {}
## Capa -> zona (para los tests y el recorrido).
var zonas: Array[Control] = []


func construir() -> void:
	var sistema := eleccion.sistema()
	if sistema == null:
		return
	var n := sistema.numero_capas()
	var columnas := 2 if n == 4 else n
	var rejilla := ComponentesUI.rejilla(columnas, 18)
	rejilla.name = "Zonas"
	rejilla.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in n:
		var zona := _zona(sistema, k, n)
		zonas.append(zona)
		rejilla.add_child(zona)
	add_child(rejilla)
	_refrescar()


func listo() -> bool:
	return eleccion.productos_listos()


func pista() -> String:
	return texto("falta_producto")


func _zona(sistema: SistemaPintado, k: int, n: int) -> Control:
	var tarjeta := ComponentesUI.tarjeta()
	tarjeta.name = "Capa_%d" % k
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	tarjeta.add_child(columna)
	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation", 10)
	var indice := eleccion.color_de(k)
	if indice >= 0:
		cabecera.add_child(ComponentesUI.muestra_color(eleccion.paleta.colores[indice], 26.0))
	var rotulo := ComponentesUI.etiqueta(texto("capa") % (k + 1) if n > 1 else sistema.nombre.to_upper(), "Rotulo")
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cabecera.add_child(rotulo)
	columna.add_child(cabecera)
	# Con una sola capa la zona ocupa toda la pantalla: los productos en dos columnas.
	var lista := ComponentesUI.rejilla(2 if n == 1 else 1, 8)
	var grupo := ButtonGroup.new()
	var de_capa := {}
	var pieza := eleccion.pieza()
	for producto in eleccion.productos_de_capa(k):
		var detalle := texto("pide_la_pieza") if pieza != null and producto.id == pieza.producto_id else ""
		var b := ComponentesUI.opcion(producto.nombre, detalle, grupo)
		b.name = "Producto_%d_%s" % [k, producto.id]
		b.set_meta(&"detalle_fijo", detalle)
		b.pressed.connect(_elegir.bind(k, producto.id))
		de_capa[producto.id] = b
		lista.add_child(b)
	botones_producto[k] = de_capa
	columna.add_child(lista)
	return tarjeta


func _elegir(k: int, id: String) -> void:
	eleccion.elegir_producto(k, id)
	_refrescar()
	avisar_cambio()


func _refrescar() -> void:
	for k: int in botones_producto:
		for id: String in botones_producto[k]:
			var b: Button = botones_producto[k][id]
			var estado := eleccion.estado_producto(k, Fichas.producto(id))
			var elegible := bool(estado["elegible"])
			b.disabled = not elegible
			b.set_pressed_no_signal(eleccion.producto_de(k) == id)
			var detalle := b.find_child("Detalle", true, false) as Label
			detalle.text = str(b.get_meta(&"detalle_fijo")) if elegible else texto(String(estado["motivo"]))
			detalle.add_theme_color_override("font_color", TemaIndustrial.TEXTO_SECUNDARIO if elegible else TemaIndustrial.AVISO)
