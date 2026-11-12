extends Node
## Comprobación de que ningún menú se corta (tools/comprobar_menus.sh): pone cada menú en
## su panel con el tamaño del preset de las Pico (tests/ui/recorrido_menus.gd) y mira que
## cada control visible quede dentro del panel o dentro de una lista que se desplaza
## (tests/ui/encaje_menus.gd). Escribe una tabla y sale con código 1 si algo se corta.
## Lo mismo comprueba tests/ui/test_navegacion_menus.gd en tools/check.sh.

const Recorrido := preload("res://tests/ui/recorrido_menus.gd")
const Encaje := preload("res://tests/ui/encaje_menus.gd")
const Legibilidad := preload("res://tests/ui/legibilidad_menus.gd")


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
