extends RefCounted
## Ayuda de los tests: maneja el asistente de la práctica (ui/asistente/) de un MenuSesion. Lo que no prueba el
## asistente en sí (la pintura, la rutina, la colocación…) llega así al resumen o a empezar sin repetir los pasos.
## Uso: const Conductor := preload("res://tests/ui/conductor_asistente.gd")


static func asistente(menu: MenuSesion) -> AsistentePasos:
	return menu.pantalla_actual as AsistentePasos


static func paso(menu: MenuSesion) -> PasoAsistente:
	var a := asistente(menu)
	return a.paso_actual if a != null else null


## Rellena toda la elección (como si se eligiera pantalla a pantalla) y deja el asistente en el resumen.
## productos: el de cada capa (vacío = el primero que valga); el color de cada capa, el primero que valga con ese
## producto. Devuelve false si algo no se ha podido elegir.
static func elegir_todo(menu: MenuSesion, nombre: String, pieza_id: String, sistema_id: String = "capa_unica",
		productos: PackedStringArray = PackedStringArray(), modo: StringName = &"aprendizaje", dificultad: String = "") -> bool:
	var a := asistente(menu)
	if a == null:
		return false
	var e := menu.eleccion
	e.preparar_para(nombre, {})
	if not dificultad.is_empty():
		e.elegir_dificultad(dificultad)
	e.elegir_modo(modo)
	e.elegir_pieza(pieza_id)
	EventBus.pieza_seleccionada.emit(Fichas.pieza(pieza_id))
	e.elegir_sistema(sistema_id)
	if e.sistema_id != sistema_id:
		return false
	for k in e.numero_capas():
		var quiero := productos[k] if k < productos.size() else ""
		if not elegir_capa(e, k, quiero):
			return false
	a.ir_a(menu.ficha_asistente.numero_pasos() - 1)
	return a.paso_actual.listo()


## Elige el color (si la capa lo lleva) y el producto de la capa k: el producto pedido (o el primero que valga) con
## el primer color que valga para él.
static func elegir_capa(e: EleccionPractica, k: int, producto_id: String = "") -> bool:
	var productos := e.productos_de_capa(k).map(func(p: FichaProducto) -> String: return p.id)
	if not producto_id.is_empty():
		productos = [producto_id]
	if not e.lleva_color(k):
		for id: String in productos:
			if e.elegir_producto(k, id):
				return true
		return false
	for indice in e.colores_de_capa(k):
		if not e.elegir_color(k, indice):
			continue
		for id: String in productos:
			if e.elegir_producto(k, id):
				return true
	return false


## Pulsa «Empezar» en el resumen.
static func empezar(menu: MenuSesion) -> void:
	var a := asistente(menu)
	a.ir_a(menu.ficha_asistente.numero_pasos() - 1)
	a.boton_aceptar.pressed.emit()


## Todo elegido y «Empezar»: deja la práctica en «Antes de pintar» (con la rutina) o en la cuenta atrás.
static func llegar_a_empezar(menu: MenuSesion, nombre: String, pieza_id: String, sistema_id: String = "capa_unica",
		productos: PackedStringArray = PackedStringArray(), modo: StringName = &"aprendizaje") -> bool:
	if not elegir_todo(menu, nombre, pieza_id, sistema_id, productos, modo):
		return false
	empezar(menu)
	return true
