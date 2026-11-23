class_name OpcionesPintura
extends RefCounted
## Qué se puede elegir en los pasos «Pintura» y «Producto» del asistente de la práctica, con la pieza elegida.
## Sin nodos ni estado: lo usan EleccionPractica, las pantallas de ui/asistente/ y los tests.
##
##   - Sistemas: los de la lista del asistente (data/asistente/) cuyas capas tienen TODAS al menos un producto
##     que admite la pieza (productos_permitidos de data/piezas/).
##   - Productos de una capa: los de CapaSistema.productos_posibles() que admite la pieza.
##   - Lleva color: la capa tiene algún producto que tapa (ConfiguracionContraste.opacidad_minima_color).
##   - Colores de una capa: los de data/colores/ que valen para alguno de sus productos que tapan
##     (PaletaColores.vale_para: imprimación o acabado).
##   - Regla de contraste (Fede): un color solo se puede elegir si contrasta (ContrasteColores) con la
##     superficie sobre la que se pinta la capa. La de la primera capa es la pieza tal como estará en la sesión:
##     con varias capas, el aluminio desnudo (AjustesPintura.color_metal); con una sola, lo que hay debajo de
##     ese producto (AjustesPintura.fondo: la imprimación bajo el esmalte o el aparejo; el aluminio bajo la
##     imprimación o el anclaje). Para las demás capas, el color de la de debajo (el elegido; si es
##     transparente, lo que se ve a través de ella). Si aún no se sabe (la de debajo no tiene color elegido),
##     no se limita.
##   - Siempre queda al menos un color para cada capa: un color con el que la capa de encima se quedaría sin ningún
##     color con contraste sale apagado también (MOTIVO_SIN_SALIDA).
##   - Un producto de una capa con color solo se puede elegir si admite ese color y, en la primera capa, si el
##     color contrasta con lo que habrá debajo de ESE producto.
##
## colores[k]: índice de data/colores/ elegido para la capa k (-1 = ninguno); productos[k]: id del producto
## elegido para la capa k ("" = ninguno).

const MOTIVO_SIN_CONTRASTE_PIEZA := &"sin_contraste_pieza"
const MOTIVO_SIN_CONTRASTE_CAPA := &"sin_contraste_capa"
const MOTIVO_NO_ADMITE_COLOR := &"no_admite_color"
## El color contrasta, pero con él la capa de encima se quedaría sin ningún color con contraste.
const MOTIVO_SIN_SALIDA := &"sin_salida"


## Los sistemas de `ids` (en ese orden) que la pieza admite.
static func sistemas_para(pieza: FichaPieza, ids: PackedStringArray) -> Array[SistemaPintado]:
	var lista: Array[SistemaPintado] = []
	for id in ids:
		if not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_SISTEMAS, id)):
			continue
		var sistema := Fichas.sistema(id)
		if sistema != null and admite_sistema(pieza, sistema):
			lista.append(sistema)
	return lista


static func admite_sistema(pieza: FichaPieza, sistema: SistemaPintado) -> bool:
	if sistema == null or sistema.numero_capas() == 0 or not sistema.validar().is_empty():
		return false
	for k in sistema.numero_capas():
		if productos_de_capa(pieza, sistema, k).is_empty():
			return false
	return true


## Productos que se pueden dar en la capa k con esta pieza (el de partida de la capa el primero; si la pieza pide
## uno de ellos, ese va el primero).
static func productos_de_capa(pieza: FichaPieza, sistema: SistemaPintado, k: int) -> Array[FichaProducto]:
	var lista: Array[FichaProducto] = []
	var capa := sistema.capa(k) if sistema != null else null
	if capa == null:
		return lista
	for id in capa.productos_posibles():
		if pieza != null and not pieza.admite_producto(id):
			continue
		if not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, id)):
			continue
		var ficha := Fichas.producto(id)
		if ficha == null:
			continue
		if pieza != null and id == pieza.producto_id:
			lista.push_front(ficha)
		else:
			lista.append(ficha)
	return lista


## true si el producto tapa lo bastante para llevar color.
static func tapa(producto: FichaProducto, config: ConfiguracionContraste) -> bool:
	return producto != null and producto.opacidad_maxima >= config.opacidad_minima_color


static func capa_lleva_color(pieza: FichaPieza, sistema: SistemaPintado, k: int, config: ConfiguracionContraste) -> bool:
	for p in productos_de_capa(pieza, sistema, k):
		if tapa(p, config):
			return true
	return false


## Índices de data/colores/ que se ofrecen para la capa k (los que valen para alguno de sus productos que tapan), en
## el orden de la paleta.
static func colores_de_capa(pieza: FichaPieza, sistema: SistemaPintado, k: int, paleta: PaletaColores,
		config: ConfiguracionContraste) -> PackedInt32Array:
	var lista := PackedInt32Array()
	if paleta == null:
		return lista
	var productos := productos_de_capa(pieza, sistema, k).filter(func(p: FichaProducto) -> bool: return tapa(p, config))
	for c in paleta.cantidad():
		for p: FichaProducto in productos:
			if paleta.vale_para(c, p):
				lista.append(c)
				break
	return lista


## Lo que hay debajo del producto en la primera capa (la pieza tal como estará en la sesión).
static func superficie_pieza(sistema: SistemaPintado, producto: FichaProducto) -> Color:
	var ajustes := AjustesPintura.por_defecto()
	if sistema != null and sistema.numero_capas() > 1:
		# GestorSesion pinta la primera capa de un sistema sobre el aluminio (sin capa anterior).
		return ajustes.color_metal
	return ajustes.fondo(producto)["color"]


## Colores que puede tener la superficie sobre la que se pinta la capa k (k ≥ 1). Vacío = aún no se sabe (no limita).
static func superficies_bajo(pieza: FichaPieza, sistema: SistemaPintado, k: int, colores: PackedInt32Array,
		productos: PackedStringArray, paleta: PaletaColores, config: ConfiguracionContraste) -> PackedColorArray:
	var salida := PackedColorArray()
	var j := k - 1
	if j < 0:
		return salida
	var elegido := colores[j] if j < colores.size() else -1
	if elegido >= 0 and paleta != null and elegido < paleta.cantidad():
		salida.append(paleta.colores[elegido])
		return salida
	var candidatos := productos_de_capa(pieza, sistema, j)
	var id_elegido := productos[j] if j < productos.size() else ""
	if not id_elegido.is_empty():
		candidatos = candidatos.filter(func(p: FichaProducto) -> bool: return p.id == id_elegido)
	for p: FichaProducto in candidatos:
		if tapa(p, config):
			# Una capa que tapa y aún no tiene color elegido: no se sabe qué color tendrá.
			return PackedColorArray()
	# Todas transparentes: se ve lo de debajo de ellas.
	if j == 0:
		for p: FichaProducto in candidatos:
			salida.append(superficie_pieza(sistema, p))
		return salida
	return superficies_bajo(pieza, sistema, j, colores, productos, paleta, config)


## ¿Se puede elegir el color `indice` para la capa k? {"elegible": bool, "motivo": StringName (vacío si se puede)}.
static func estado_color(pieza: FichaPieza, sistema: SistemaPintado, k: int, indice: int, colores: PackedInt32Array,
		productos: PackedStringArray, paleta: PaletaColores, config: ConfiguracionContraste) -> Dictionary:
	var color: Color = paleta.colores[indice]
	var debajo := superficies_bajo(pieza, sistema, k, colores, productos, paleta, config) if k > 0 else PackedColorArray()
	for p in productos_de_capa(pieza, sistema, k):
		if not tapa(p, config) or not paleta.vale_para(indice, p):
			continue
		var superficies := PackedColorArray([superficie_pieza(sistema, p)]) if k == 0 else debajo
		if _contrasta_con_todas(color, superficies, config):
			if not _queda_color_encima(pieza, sistema, k, indice, colores, productos, paleta, config):
				return {"elegible": false, "motivo": MOTIVO_SIN_SALIDA}
			return {"elegible": true, "motivo": &""}
	return {"elegible": false, "motivo": MOTIVO_SIN_CONTRASTE_PIEZA if k == 0 else MOTIVO_SIN_CONTRASTE_CAPA}


## Con el color `indice` en la capa k, ¿le queda algún color elegible a la siguiente capa que lleva color? (Las de
## encima de ella se miran sin elegir: lo que se hubiera elegido allí se vuelve a comprobar después.)
static func _queda_color_encima(pieza: FichaPieza, sistema: SistemaPintado, k: int, indice: int, colores: PackedInt32Array,
		productos: PackedStringArray, paleta: PaletaColores, config: ConfiguracionContraste) -> bool:
	var j := k + 1
	while j < sistema.numero_capas() and not capa_lleva_color(pieza, sistema, j, config):
		j += 1
	if j >= sistema.numero_capas():
		return true
	var supuestos := PackedInt32Array()
	supuestos.resize(sistema.numero_capas())
	for m in supuestos.size():
		supuestos[m] = colores[m] if m < k and m < colores.size() else -1
	supuestos[k] = indice
	for c in colores_de_capa(pieza, sistema, j, paleta, config):
		if bool(estado_color(pieza, sistema, j, c, supuestos, productos, paleta, config)["elegible"]):
			return true
	return false


## ¿Se puede elegir el producto para la capa k con el color elegido para ella? Mismo formato que estado_color().
static func estado_producto(sistema: SistemaPintado, k: int, producto: FichaProducto, colores: PackedInt32Array,
		paleta: PaletaColores, config: ConfiguracionContraste) -> Dictionary:
	var indice := colores[k] if k < colores.size() else -1
	if indice < 0 or paleta == null or indice >= paleta.cantidad():
		return {"elegible": true, "motivo": &""}
	if not tapa(producto, config) or not paleta.vale_para(indice, producto):
		return {"elegible": false, "motivo": MOTIVO_NO_ADMITE_COLOR}
	if k == 0 and not ContrasteColores.hay_contraste(paleta.colores[indice], superficie_pieza(sistema, producto), config):
		return {"elegible": false, "motivo": MOTIVO_SIN_CONTRASTE_PIEZA}
	return {"elegible": true, "motivo": &""}


static func _contrasta_con_todas(color: Color, superficies: PackedColorArray, config: ConfiguracionContraste) -> bool:
	for s in superficies:
		if not ContrasteColores.hay_contraste(color, s, config):
			return false
	return true
