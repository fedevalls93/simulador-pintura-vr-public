class_name PunteroMenu
extends RefCounted
## Lógica común de los punteros de menú (rayo del mando y ratón).
##
## Cada frame se le pasa el rayo (origen y dirección globales); busca el panel
## más cercano que corta y le envía movimiento, pulsaciones y rueda.

## Panel al que apunta ahora (null si ninguno).
var panel: PanelMenu3D = null
## Último impacto: {"distancia", "pixel", "punto"} o {}.
var impacto: Dictionary = {}
var pulsado: bool = false


## Panel más cercano que corta el rayo entre los del grupo "paneles_menu".
## Devuelve {"panel": PanelMenu3D, "distancia", "pixel", "punto"} o {}.
static func buscar_panel(arbol: SceneTree, origen: Vector3, direccion: Vector3, distancia_maxima: float = INF) -> Dictionary:
	var mejor := {}
	for nodo in arbol.get_nodes_in_group(PanelMenu3D.GRUPO):
		var candidato := nodo as PanelMenu3D
		if candidato == null or not candidato.interactivo:
			continue
		var corte := candidato.interseccion_rayo(origen, direccion)
		if corte.is_empty() or float(corte["distancia"]) > distancia_maxima:
			continue
		if mejor.is_empty() or float(corte["distancia"]) < float(mejor["distancia"]):
			mejor = corte
			mejor["panel"] = candidato
	return mejor


## Actualiza con el rayo de este frame. Devuelve el impacto ({} si no hay).
func actualizar(arbol: SceneTree, origen: Vector3, direccion: Vector3, distancia_maxima: float = INF) -> Dictionary:
	var encontrado := buscar_panel(arbol, origen, direccion, distancia_maxima)
	var nuevo: PanelMenu3D = encontrado.get("panel", null)
	if nuevo != panel and panel != null and is_instance_valid(panel):
		if pulsado:
			panel.enviar_boton(Vector2(-1000.0, -1000.0), false)
		panel.enviar_salida()
		if pulsado:
			pulsado = false
	panel = nuevo
	impacto = encontrado
	if panel != null:
		panel.enviar_movimiento(encontrado["pixel"], pulsado)
	return impacto


## Aprieta (true) o suelta (false) el botón. Devuelve true si había un panel debajo.
func pulsar(estado: bool) -> bool:
	if panel == null or not is_instance_valid(panel) or impacto.is_empty():
		pulsado = false
		return false
	if estado == pulsado:
		return true
	pulsado = estado
	panel.enviar_boton(impacto["pixel"], estado)
	return true


func rueda(hacia_arriba: bool) -> bool:
	if panel == null or not is_instance_valid(panel) or impacto.is_empty():
		return false
	panel.enviar_rueda(impacto["pixel"], hacia_arriba)
	return true
