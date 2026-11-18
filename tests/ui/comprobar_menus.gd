extends Node
## Comprobación de que ningún menú se corta (tools/comprobar_menus.sh): pone cada menú en
## su panel con el tamaño del preset de las Pico (tests/ui/recorrido_menus.gd) y mira que
## cada control visible quede dentro del panel o dentro de una lista que se desplaza
## (tests/ui/encaje_menus.gd). Escribe una tabla y sale con código 1 si algo se corta.
## Lo mismo comprueba tests/ui/test_navegacion_menus.gd en tools/check.sh.

const Recorrido := preload("res://tests/ui/recorrido_menus.gd")
const Encaje := preload("res://tests/ui/encaje_menus.gd")
const Legibilidad := preload("res://tests/ui/legibilidad_menus.gd")
const Anclaje := preload("res://tests/ui/anclaje_cabina.gd")
## Del panel acoplado tiene que verse al menos esta fracción de la superficie (y el centro) desde los ojos,
## con cualquier pieza y la pistola en cualquiera de las dos manos.
const FRACCION_MIN_VISIBLE := 0.8


func _ready() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	var recorrido: Node = Recorrido.new()
	add_child(recorrido)
	await recorrido.montar()
	var fallos := 0
	var criterios := ConfiguracionLegibilidad.por_defecto()
	for error in criterios.validar():
		print("  - data/legibilidad: " + error)
		fallos += 1
	print("")
	print("Mínimos (data/legibilidad): texto %.1f°, título %.1f°, botón %.1f°, aire %d %% del lado menor." % [
			criterios.texto_min_grados, criterios.titulo_min_grados, criterios.boton_alto_min_grados,
			roundi(criterios.margen_texto_min_fraccion * 100.0)])
	# Lo más pequeño que se ve de cada panel del registro entre todas sus pantallas (ángulos con la distancia real
	# a su pared): perfil -> {texto, titulo, boton}.
	var minimos := {}
	print("Menú | Panel (maqueta / dibujado en las Pico) | Controles | Listas desplazables | ¿Desplaza ahora? | Atrás | Aceptar | Ojos→panel | Texto / título / botón (°, menores) | Resultado")
	for id in Recorrido.ids():
		var m: Dictionary = await recorrido.mostrar(id)
		var panel: PanelMenu3D = m["panel"]
		var raiz: Control = m["raiz"]
		var marco: MarcoMenu = m["marco"]
		var tamano := Vector2(panel.tamano_maqueta())
		var problemas := Encaje.problemas(raiz, tamano)
		problemas.append_array(Encaje.problemas_de_desplazamiento(raiz, m["id"]))
		var distancia := Legibilidad.distancia_ojos_m(m["id"], panel, recorrido.principal, criterios)
		problemas.append_array(Legibilidad.problemas(raiz, panel, distancia, criterios))
		var menores := Legibilidad.resumen(raiz, panel, distancia, criterios)
		var perfil := Legibilidad.perfil_de(m["id"], panel, recorrido.interfaz)
		if perfil != &"":
			var previo: Dictionary = minimos.get(perfil, {&"texto": INF, &"titulo": INF, &"boton": INF})
			for tipo: StringName in previo:
				previo[tipo] = minf(float(previo[tipo]), float(menores[tipo]))
			minimos[perfil] = previo
		fallos += problemas.size()
		print("%s | %d × %d / %d × %d px | %d | %d | %s | %s | %s | %.2f m | %s | %s" % [
				m["nombre"], panel.tamano_maqueta().x, panel.tamano_maqueta().y, panel.resolucion_px.x, panel.resolucion_px.y,
				Encaje.contar(raiz), Encaje.desplazables(raiz).size(),
				"sí" if marco != null and marco.hay_desplazamiento() else "no",
				"sí" if marco != null and marco.boton_atras.visible else "no",
				"sí" if marco != null and marco.boton_aceptar.visible else "no", distancia,
				"%s / %s / %s" % [_grados(menores[&"texto"]), _grados(menores[&"titulo"]), _grados(menores[&"boton"])],
				("NO CABE (documentado: le faltan %d px de alto)" % ceili(Encaje.exceso_px(raiz)) if Encaje.NO_CABEN.has(m["id"]) and problemas.is_empty()
				else "CABE Y SE LEE" if problemas.is_empty() else "NO CUMPLE")])
		for p in problemas:
			print("    - " + p)
	print("")
	fallos += await _paneles_anclados(recorrido, criterios, minimos)
	recorrido.desmontar()
	print("")
	if not Encaje.NO_CABEN.is_empty():
		print("Pantallas que no caben ni a 60° × 45° (se quedan con desplazamiento; se dicen en el PR):")
		for id: StringName in Encaje.NO_CABEN:
			print("  - %s: %s" % [Recorrido.MENUS.get(id, id), Encaje.NO_CABEN[id]])
		print("")
	if fallos == 0:
		print("[comprobar_menus] Ninguna pantalla se corta, y todas se ven enteras sin desplazar salvo las documentadas arriba; se cumplen los mínimos de data/legibilidad.")
	else:
		print("[comprobar_menus] FALLO: %d problemas (se corta algo o no se cumple un mínimo de legibilidad)." % fallos)
	get_tree().quit(0 if fallos == 0 else 1)


static func _grados(valor: float) -> String:
	return "—" if is_inf(valor) else "%.2f" % valor


## Tabla de los paneles anclados a la pared (RegistroPaneles): dónde están, de qué tamaño, cuánto se leen con la
## distancia real a su pared y si algo los tapa. Devuelve cuántos problemas hay.
func _paneles_anclados(recorrido: Node, criterios: ConfiguracionLegibilidad, minimos: Dictionary) -> int:
	var interfaz: InterfazSesion = recorrido.interfaz
	var config := interfaz.configuracion_anclajes
	var contexto := interfaz.contexto_anclaje()
	var fallos := 0
	for error in config.validar():
		print("  - data/anclaje_paneles: " + error)
		fallos += 1
	var acoplados := Anclaje.acoplados(interfaz)
	var puesto: PuestoPieza = recorrido.principal.get("puesto")
	var rutina: Node3D = recorrido.principal.get("rutina")
	# Lo mínimo que se ve de cada panel con todas las piezas y las dos manos.
	var visibles := {}
	for id: StringName in RegistroPaneles.IDS:
		visibles[id] = {"fraccion": 1.0, "centro": true, "donde": ""}
	for derecha in [true, false]:
		rutina.call("colocar", Anclaje.marco_del_puesto(recorrido.principal), derecha)
		for pieza_id in Fichas.listar(Fichas.CARPETA_PIEZAS):
			puesto.montar_pieza(Fichas.pieza(pieza_id))
			await get_tree().process_frame
			var cajas := Anclaje.cajas_que_tapan(puesto, rutina)
			for id: StringName in RegistroPaneles.IDS:
				var vis := Anclaje.visibilidad(acoplados[id], Anclaje.tamano_m(id, interfaz), contexto.ojos(), cajas)
				var previo: Dictionary = visibles[id]
				if float(vis["fraccion"]) < float(previo["fraccion"]) or not vis["centro"]:
					visibles[id] = {"fraccion": vis["fraccion"], "centro": previo["centro"] and vis["centro"],
							"donde": "%s, pistola a la %s" % [pieza_id, "derecha" if derecha else "izquierda"]}
	print("Paneles anclados a la pared (ojos de pie en su sitio de la cabina, %.2f m de altura):" % contexto.ojos().y)
	print("Panel | Pared | Ojos→panel | Tamaño en la pared (ancho × alto) | Hasta (m) | Texto / título / botón (°, menores) | Se ve (centro / superficie) | Resultado")
	for id: StringName in RegistroPaneles.IDS:
		var t: Transform3D = acoplados[id]
		var tamano := Anclaje.tamano_m(id, interfaz)
		var escala := t.basis.get_scale().x
		var problemas := Anclaje.problemas_de_encaje(id, t, tamano, contexto, config)
		var vis: Dictionary = visibles[id]
		if not vis["centro"] or float(vis["fraccion"]) < FRACCION_MIN_VISIBLE:
			problemas.append("%s: lo tapan (centro %s, %d %% visible; el peor caso: %s)." % [id, "visible" if vis["centro"] else "TAPADO",
					roundi(float(vis["fraccion"]) * 100.0), vis["donde"]])
		# La feria no está en el recorrido de menús: sus mínimos los comprueba tests/feria/test_legibilidad_feria.gd.
		var menores: Dictionary = minimos.get(id, {&"texto": INF, &"titulo": INF, &"boton": INF})
		var altura_max := t.origin.y + tamano.y * escala * 0.5 + (PanelMenu3D.MARCO_MARGEN_M + PanelMenu3D.ACENTO_ALTO_M) * escala
		print("%s | %s | %.2f m | %.2f × %.2f m | %.2f | %s / %s / %s | %s / %d %% | %s" % [
				id, config.pared_de(id), contexto.ojos().distance_to(t.origin), tamano.x * escala, tamano.y * escala, altura_max,
				_grados(menores[&"texto"]), _grados(menores[&"titulo"]), _grados(menores[&"boton"]) + (" (ver tests/feria/)" if id == RegistroPaneles.FERIA else ""),
				"sí" if vis["centro"] else "NO", roundi(float(vis["fraccion"]) * 100.0),
				"CABE, SE LEE Y SE VE" if problemas.is_empty() else "NO CUMPLE"])
		for p in problemas:
			print("    - " + p)
		fallos += problemas.size()
	print("El menú de mano NO está en el registro: va en la muñeca del mando libre y no se suelta ni se acopla (%.2f m de los ojos)." % criterios.distancia_menu_mano_vr_m)
	return fallos
