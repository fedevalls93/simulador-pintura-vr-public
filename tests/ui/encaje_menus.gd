extends RefCounted
## Comprueba que un menú no se corta: cada control visible queda dentro de su panel o
## dentro de un contenedor que se desplaza (ScrollContainer). En horizontal no se puede
## desplazar (los menús solo se desplazan en vertical): ahí todo tiene que caber.
## Sin nodos propios: lo usan tests/ui/test_navegacion_menus.gd y tools/comprobar_menus.sh.

## Margen que se tolera (px de la maqueta) por redondeos de los contenedores.
const TOLERANCIA_PX := 1.5


## Problemas del menú cuya raíz es `raiz` (un Control a tamaño completo del panel) en un
## panel de `tamano` px. Vacío = todo cabe o se puede ver desplazando.
static func problemas(raiz: Control, tamano: Vector2) -> PackedStringArray:
	var salida := PackedStringArray()
	var panel := Rect2(Vector2.ZERO, tamano).grow(TOLERANCIA_PX)
	for nodo in [raiz] + raiz.find_children("*", "Control", true, false):
		var control := nodo as Control
		if control == null or not control.is_visible_in_tree() or _sin_tamano(control):
			continue
		var rect := control.get_global_rect()
		var lista := _desplazable_que_lo_contiene(control, raiz)
		if lista == null:
			if not panel.encloses(rect):
				salida.append("%s se sale del panel (%s en un panel de %d × %d px)." % [
						_nombre(control, raiz), _texto_rect(rect), roundi(tamano.x), roundi(tamano.y)])
			continue
		# Dentro de una lista: en vertical se llega desplazando; en horizontal tiene que caber.
		var zona := lista.get_global_rect().grow(TOLERANCIA_PX)
		if rect.position.x < zona.position.x or rect.end.x > zona.end.x:
			salida.append("%s se sale por un lado de su lista desplazable %s (%s; la lista: %s)." % [
					_nombre(control, raiz), _nombre(lista, raiz), _texto_rect(rect), _texto_rect(zona)])
	return salida


## Número de controles visibles comprobados (para el informe).
static func contar(raiz: Control) -> int:
	var n := 0
	for nodo in [raiz] + raiz.find_children("*", "Control", true, false):
		var control := nodo as Control
		if control != null and control.is_visible_in_tree() and not _sin_tamano(control):
			n += 1
	return n


## Listas desplazables visibles dentro de raiz.
static func desplazables(raiz: Control) -> Array[ScrollContainer]:
	var salida: Array[ScrollContainer] = []
	for nodo in raiz.find_children("*", "ScrollContainer", true, false):
		var lista := nodo as ScrollContainer
		if lista != null and lista.is_visible_in_tree():
			salida.append(lista)
	return salida


static func _desplazable_que_lo_contiene(control: Control, raiz: Control) -> ScrollContainer:
	var padre := control.get_parent()
	while padre != null and padre != raiz.get_parent():
		if padre is ScrollContainer:
			return padre as ScrollContainer
		padre = padre.get_parent()
	return null


## Controles de tamaño cero (separadores vacíos, contenedores sin nada): no se ven.
static func _sin_tamano(control: Control) -> bool:
	return control.size.x < 0.5 or control.size.y < 0.5


static func _nombre(control: Control, raiz: Control) -> String:
	var texto := ""
	if control is Button:
		texto = " «%s»" % (control as Button).text
	elif control is Label:
		texto = " «%s»" % (control as Label).text.left(40)
	return "%s%s (%s)" % [control.get_class(), texto, str(raiz.get_path_to(control))]


static func _texto_rect(rect: Rect2) -> String:
	return "x %d–%d, y %d–%d" % [roundi(rect.position.x), roundi(rect.end.x), roundi(rect.position.y), roundi(rect.end.y)]
