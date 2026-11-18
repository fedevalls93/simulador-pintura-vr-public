extends RefCounted
## Comprobaciones de los paneles anclados a la pared de la cabina, con la escena principal montada
## (core/principal.tscn). Las usan tests/ui/test_anclaje_paneles.gd y tools/comprobar_menus.sh:
##   - el panel acoplado CABE en su pared (no pasa del chaflán del techo ni del suelo, ni se sale
##     de la pared por los lados);
##   - NINGUNO queda detrás de la pieza, del caballete o del puesto de preparación: ni su centro ni
##     sus cuatro rincones, vistos desde los ojos del alumno de pie.
## Sin nodos propios.

## Holgura (m) del extremo del rayo para no contar la propia pared.
const HOLGURA_M := 0.06


## Tamaño del panel (m, sin escala) que hace de ese panel del registro.
static func tamano_m(id: StringName, interfaz: InterfazSesion) -> Vector2:
	if id == RegistroPaneles.PAUSA:
		return interfaz.tamano_pausa_m
	if id == RegistroPaneles.PORTADA:
		return Portada.PANEL_TAMANO_M
	return interfaz.panel.tamano_m


## Dónde queda cada panel acoplado: id -> Transform3D (con escala), para los ojos de referencia.
static func acoplados(interfaz: InterfazSesion) -> Dictionary:
	var contexto := interfaz.contexto_anclaje()
	var salida := {}
	for id: StringName in RegistroPaneles.IDS:
		salida[id] = CalculoAnclaje.transformacion_acoplada(contexto, interfaz.configuracion_anclajes, interfaz.configuracion_anclajes.ficha(id))
	return salida


## Problemas de encaje en la pared de un panel acoplado (vacío = cabe).
static func problemas_de_encaje(id: StringName, transformacion: Transform3D, tamano: Vector2, contexto: ContextoAnclaje,
		config: ConfiguracionAnclajes) -> PackedStringArray:
	var salida := PackedStringArray()
	var escala := transformacion.basis.get_scale().x
	var extra := (PanelMenu3D.MARCO_MARGEN_M + PanelMenu3D.ACENTO_ALTO_M) * escala
	var mitad := tamano * escala * 0.5
	var arriba := transformacion.origin.y + mitad.y + extra
	var abajo := transformacion.origin.y - mitad.y - extra
	if arriba > contexto.altura_pared_m + 0.001:
		salida.append("%s: llega a %.2f m y la pared recta acaba en %.2f m (el techo se dobla en chaflán)." % [id, arriba, contexto.altura_pared_m])
	if abajo < contexto.interior.position.y - 0.001:
		salida.append("%s: baja a %.2f m, por debajo del suelo." % [id, abajo])
	# A lo largo de la pared: cabe entre sus esquinas.
	var derecha := transformacion.basis.x.normalized()
	for signo: float in [-1.0, 1.0]:
		var borde := transformacion.origin + derecha * (mitad.x + extra) * signo
		if not contexto.interior.grow(0.001).has_point(borde):
			salida.append("%s: se sale de la cabina por un lado (%s)." % [id, borde])
	return salida


## El marco del puesto de preparación (pared izquierda, bajo el cartel) de la escena principal montada.
static func marco_del_puesto(principal: Node3D) -> Transform3D:
	var cabina: Cabina = principal.get("cabina")
	var rutina: ControladorRutina = principal.get("rutina")
	return ColocacionPuesto.marco(cabina.obtener_punto_cartel(), cabina.obtener_aabb_interior().position.y, rutina.configuracion)


## Las cajas de lo que puede taparle un panel al alumno: la pieza y el caballete (todo el puesto) y la
## mesa de preparación con sus latas, vaso y copa. Globales, una por malla visible o no. No cuenta el
## poste del gancho de la pistola (6 cm de ancho, junto a la cadera de quien tiene la pistola en esa mano).
static func cajas_que_tapan(puesto: Node3D, rutina: Node3D) -> Array[AABB]:
	var cajas: Array[AABB] = []
	for raiz: Node3D in [puesto, rutina]:
		if raiz == null:
			continue
		for nodo in raiz.find_children("*", "MeshInstance3D", true, false):
			var malla := nodo as MeshInstance3D
			if malla.mesh == null or _es_del_gancho(malla, raiz):
				continue
			cajas.append(malla.global_transform * malla.get_aabb())
	return cajas


static func _es_del_gancho(malla: Node, raiz: Node) -> bool:
	var nodo := malla
	while nodo != null and nodo != raiz:
		if nodo.name == &"Gancho":
			return true
		nodo = nodo.get_parent()
	return false


## Cuántos puntos de una rejilla de columnas × filas sobre el panel (con su centro) se ven desde los ojos:
## fracción 0–1 y si el centro se ve. Un punto «no se ve» si alguna caja corta el rayo de los ojos a él.
static func visibilidad(transformacion: Transform3D, tamano: Vector2, ojos: Vector3, cajas: Array[AABB],
		columnas: int = 7, filas: int = 5) -> Dictionary:
	var vistos := 0
	var total := 0
	var centro_visto := true
	var mitad := tamano * 0.5
	for f in filas:
		for c in columnas:
			var local := Vector3(lerpf(-mitad.x, mitad.x, c / float(columnas - 1)), lerpf(-mitad.y, mitad.y, f / float(filas - 1)), 0.0)
			var punto := transformacion * local
			var fin := punto + (ojos - punto).normalized() * HOLGURA_M
			var tapado := false
			for caja in cajas:
				if caja.intersects_segment(ojos, fin) != null:
					tapado = true
					break
			total += 1
			vistos += 0 if tapado else 1
			if tapado and c == columnas / 2 and f == filas / 2:
				centro_visto = false
	return {"fraccion": vistos / float(total), "centro": centro_visto}
