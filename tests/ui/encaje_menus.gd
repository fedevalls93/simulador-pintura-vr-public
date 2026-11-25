extends RefCounted
## Comprueba que un menú no se corta: cada control visible queda dentro de su panel o
## dentro de un contenedor que se desplaza (ScrollContainer). En horizontal no se puede
## desplazar (los menús solo se desplazan en vertical): ahí todo tiene que caber.
## Sin nodos propios: lo usan tests/ui/test_navegacion_menus.gd y tools/comprobar_menus.sh.

## Margen que se tolera (px de la maqueta) por redondeos de los contenedores.
const TOLERANCIA_PX := 1.5
## Lo que se tolera de contenido fuera de una lista antes de decir que necesita desplazarse (px).
const UMBRAL_DESPLAZAMIENTO_PX := 1.0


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


## Cuánto se queda fuera de la vista, en px de la maqueta, de cada lista desplazable visible de
## `raiz` (la del marco y las de dentro). Vacío = todo se ve a la vez, sin desplazar. Una lista
## «necesita desplazarse» si su contenido es más alto que ella. Son las líneas que hace falta
## agrandar el panel: «Se corta» (problemas()) es otra cosa, y esto es más estricto.
static func desbordes(raiz: Control) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	for lista in desplazables(raiz):
		var barra := lista.get_v_scroll_bar()
		var exceso := barra.max_value - barra.page
		if exceso > UMBRAL_DESPLAZAMIENTO_PX:
			salida.append({"lista": lista, "nombre": _nombre(lista, raiz), "exceso_px": exceso})
	return salida


## Pantallas que NO caben en su panel ni ocupando unos 60° × 45° a su distancia (es el máximo que
## se puede pedir sin que el alumno tenga que girar la cabeza) con la letra en los mínimos de
## data/legibilidad/. Se quedan con desplazamiento como red de seguridad (nunca se inventan
## pestañas ni páginas) y se dicen en el PR con su contenido. id del recorrido -> por qué.
## Si una de ellas pasa a caber, el comprobador falla hasta que se quite de aquí.
const NO_CABEN := {
	&"resultados": "nota con 5 apartados, 8 cifras con semáforo, los 3 consejos con su motivo, los descuentos de la nota (hasta 5), los defectos (hasta 4) con su causa y el resumen de ahorro: unos 1.500 px de alto de letra legible donde el panel da unos 620.",
	&"resultados_mesa": "lo mismo que «resultados» más las líneas de la rutina de la mesa (mezcla, vaso, copa, depósito, purga, prueba de abanico, trapo antiestático) y el aviso de repetir con la misma mezcla.",
	&"editor_fichas": "17 campos de un producto, cada uno con su nombre, su valor, − / + y el valor original de data/, más la lista de productos.",
	&"editor_pistolas": "campos de una pistola (caudal, abanico, sigma…) con su valor y − / +, más la lista de pistolas.",
	&"editor_sistemas": "4 campos del sistema y 5 por cada capa (el aeronáutico lleva varias), cada uno con su valor y − / +.",
}


## Problemas de «necesita desplazarse» del menú `id` en texto (vacío = no hace falta desplazar nada,
## o es una de NO_CABEN). Una de NO_CABEN que ya cabe es un problema: hay que quitarla de la lista.
static func problemas_de_desplazamiento(raiz: Control, id: StringName = &"") -> PackedStringArray:
	var salida := PackedStringArray()
	var faltas := desbordes(raiz)
	if NO_CABEN.has(id):
		if faltas.is_empty():
			salida.append("«%s» está en NO_CABEN pero ya se ve entera: quítala de la lista de pantallas que no caben." % id)
		return salida
	for d in faltas:
		salida.append("%s necesita desplazarse: le faltan %d px de alto para verse entera." % [
				d["nombre"], ceili(float(d["exceso_px"]))])
	return salida


## Px de alto que le faltan al menú para verse entero sin desplazar (0 = se ve entero).
static func exceso_px(raiz: Control) -> float:
	var mayor := 0.0
	for d in desbordes(raiz):
		mayor = maxf(mayor, float(d["exceso_px"]))
	return mayor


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
