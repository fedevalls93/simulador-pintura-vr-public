extends Node
## Comprobación de que ningún menú se corta (tools/comprobar_menus.sh): pone cada menú en
## su panel con el tamaño del preset de las Pico (tests/ui/recorrido_menus.gd) y mira que
## cada control visible quede dentro del panel o dentro de una lista que se desplaza
## (tests/ui/encaje_menus.gd). Escribe una tabla y sale con código 1 si algo se corta.
## Lo mismo comprueba tests/ui/test_navegacion_menus.gd en tools/check.sh.

const Recorrido := preload("res://tests/ui/recorrido_menus.gd")
const Encaje := preload("res://tests/ui/encaje_menus.gd")


func _ready() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	var recorrido: Node = Recorrido.new()
	add_child(recorrido)
	await recorrido.montar()
	var fallos := 0
	print("")
	print("Menú | Panel (maqueta / dibujado en las Pico) | Controles | Listas desplazables | ¿Desplaza ahora? | Atrás | Aceptar | Resultado")
	for id in Recorrido.ids():
		var m: Dictionary = await recorrido.mostrar(id)
		var panel: PanelMenu3D = m["panel"]
		var raiz: Control = m["raiz"]
		var marco: MarcoMenu = m["marco"]
		var tamano := Vector2(panel.tamano_maqueta())
		var problemas := Encaje.problemas(raiz, tamano)
		fallos += problemas.size()
		print("%s | %d × %d / %d × %d px | %d | %d | %s | %s | %s | %s" % [
				m["nombre"], panel.tamano_maqueta().x, panel.tamano_maqueta().y, panel.resolucion_px.x, panel.resolucion_px.y,
				Encaje.contar(raiz), Encaje.desplazables(raiz).size(),
				"sí" if marco != null and marco.hay_desplazamiento() else "no",
				"sí" if marco != null and marco.boton_atras.visible else "no",
				"sí" if marco != null and marco.boton_aceptar.visible else "no",
				"CABE" if problemas.is_empty() else "SE CORTA"])
		for p in problemas:
			print("    - " + p)
	recorrido.desmontar()
	print("")
	if fallos == 0:
		print("[comprobar_menus] Todo cabe: ningún control queda fuera de su panel ni de una lista desplazable.")
	else:
		print("[comprobar_menus] FALLO: %d controles se cortan." % fallos)
	get_tree().quit(0 if fallos == 0 else 1)
