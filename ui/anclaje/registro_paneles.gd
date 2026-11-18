class_name RegistroPaneles
extends RefCounted
## Registro único de los paneles de menú que se anclan a la pared de la cabina. Cada uno tiene su
## anclaje en data/anclaje_paneles/ y lleva el componente AnclajePanel.
##
## tests/ui/test_anclaje_paneles.gd recorre todos los PanelMenu3D de una partida y falla si
## aparece uno que ni está aquí (con su componente) ni es el menú de mano.
##
## Paneles del registro (un mismo PanelMenu3D puede ser varios: el principal enseña el menú, la
## práctica o la feria, cada uno con su sitio):
##   portada   el menú principal de la portada (portada/).
##   menu      el panel principal en el menú: alumno, pieza, trabajo, equipo, práctica rápida,
##             recuperar, repeticiones, resultados, tutorial y editor de fichas.
##   practica  el panel principal mientras se pinta (reloj, ayudas y cobertura en directo).
##   feria     el panel principal en el modo feria.
##   pausa     el menú de pausa (inicio, ajustes y confirmar).
##
## FUERA del registro, a propósito: el MENÚ DE MANO (ui/mano/, el de la muñeca del mando libre:
## manómetro, caudal, abanico y lectura en vivo). Nace en la muñeca y va con ella; no se suelta
## ni se acopla (agarrable = false), así que no tiene anclaje. Se reconoce porque no es agarrable.
## El «asa» (el botón «Volver a la pared» que cada AnclajePanel pone bajo su panel mientras está suelto) es
## un panelito de ese componente, no un panel de menú: no cuenta (es_asa()).
## La ventana del profesor (PanelProfesor) es una ventana del PC, no un panel 3D.

const PORTADA := &"portada"
const MENU := &"menu"
const PRACTICA := &"practica"
const FERIA := &"feria"
const PAUSA := &"pausa"
const IDS: Array[StringName] = [PORTADA, MENU, PRACTICA, FERIA, PAUSA]


## El componente de anclaje de un panel (null si no lo lleva).
static func anclaje_de(panel: PanelMenu3D) -> AnclajePanel:
	return panel.anclaje if panel != null else null


## true si es el panelito del botón «Volver a la pared» de un componente de anclaje.
static func es_asa(panel: PanelMenu3D) -> bool:
	return panel != null and panel.has_meta(AnclajePanel.META_ASA)


## true si el panel es de los que no se anclan (el menú de mano): no es agarrable y no es un asa.
static func es_excepcion(panel: PanelMenu3D) -> bool:
	return panel != null and not panel.agarrable and not es_asa(panel)


## Los paneles de una partida que incumplen el registro: ni llevan el componente ni son el menú de mano.
static func sin_componente(arbol: SceneTree) -> Array[PanelMenu3D]:
	var salida: Array[PanelMenu3D] = []
	for nodo in arbol.get_nodes_in_group(PanelMenu3D.GRUPO):
		var panel := nodo as PanelMenu3D
		if panel != null and panel.anclaje == null and not es_excepcion(panel) and not es_asa(panel):
			salida.append(panel)
	return salida
