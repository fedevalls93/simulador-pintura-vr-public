extends GutTest
## Presupuesto de dibujo de la escena principal en el menú con el preset de las Pico
## (primera prueba con gafas: 24 FPS en el menú, limitado por la GPU). Cuenta lo que
## se ve con CosteEscena, que funciona sin tarjeta. Las cifras de llamadas de dibujo y
## triángulos con tarjeta salen de tests/rendimiento/medicion_escena_pico.gd.

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_coste_escena.json"
const CARPETA_RECUPERACION := "user://tests/recuperacion_coste_escena"
## Medido el 5 nov 2026: 77 mallas y ~2900 triángulos en el menú. Si se pasa mucho
## de aquí, algo nuevo se está dibujando en el menú de las Pico: mirarlo antes de subirlo.
const MAX_MALLAS := 110
## 12 nov 2026: 6000 → 10000 al poner la pistola definitiva (≤ 7.000 triángulos en la versión
## Pico, con el detalle horneado en un mapa de normales; gun/README.md); sin ella el menú sigue en
## ~1500. PENDIENTE VALIDAR (gafas): que con la pistola a la vista se mantengan los 72 FPS
## (docs/pruebas-pendientes-gafas.md).
## 12 nov 2026: 10000 → 14000 con la cabina de Blender (versión Pico: ~2.300 triángulos, una sola
## malla con 2 materiales y sin sombreado; las mallas del menú bajan de 77 a 19). Medido: ~10.100.
## 18 nov 2026: 14000 → 14500 con el cartel de titulaciones de la pared izquierda (booth/cartel_titulaciones.gd: UNA malla más, letras planas
## sin sombreado, sin luces ni transparencia; 3.437 triángulos). Medido: 20 mallas y ~13.340 triángulos. PENDIENTE VALIDAR (gafas): FPS con el
## cartel a la vista (docs/pruebas-pendientes-gafas.md).
## 18 nov 2026 (2): con los cuatro ciclos y el centro completos el cartel pasa a 10.565 triángulos: 14500 → 21000 (medido ~20.500).
const MAX_TRIANGULOS := 21000

var _preset_original: PresetCalidad


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	GestorSesion.restablecer()


func after_all() -> void:
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(CARPETA_RECUPERACION)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	_preset_original = Calidad.preset_actual


func after_each() -> void:
	Calidad.aplicar(_preset_original)


## Escena principal en el menú con el preset indicado. Devuelve el recuento.
func _contar_menu(id_preset: String) -> Dictionary:
	Calidad.aplicar(Calidad.cargar_preset(id_preset))
	var vista := SubViewport.new()
	vista.size = Vector2i(320, 180)
	add_child_autofree(vista)
	var principal := ESCENA.instantiate()
	# En las Pico no hay ventana del profesor (en headless tampoco se crea).
	(principal.get_node("InterfazSesion") as InterfazSesion).mostrar_panel_profesor = false
	vista.add_child(principal)
	await get_tree().process_frame
	await get_tree().process_frame
	var recuento := CosteEscena.contar(principal)
	gut.p("Menú con '%s': %s" % [id_preset, str(recuento)])
	return recuento


func test_el_menu_de_las_pico_cabe_en_el_presupuesto() -> void:
	var r := await _contar_menu(Calidad.PRESET_PICO)
	assert_eq(r.luces, 1, "una sola luz en tiempo real")
	assert_eq(r.direccionales, 1, "la luz simple de la cabina")
	assert_eq(r.focos + r.omnidireccionales, 0, "sin focos ni puntos de luz")
	assert_eq(r.luces_con_sombra, 0, "sin sombras dinámicas")
	assert_eq(r.sondas_reflejos, 0, "sin sonda de reflejos")
	assert_eq(r.decals, 0, "sin decals en el menú (la niebla de overspray va apagada en las Pico)")
	assert_eq(r.particulas, 0, "sin partículas")
	assert_eq(r.volumenes_niebla, 0, "sin niebla volumétrica")
	assert_eq(r.subvistas_cada_frame, 0, "el panel de menú no se redibuja en cada frame")
	assert_lte(r.mallas, MAX_MALLAS)
	assert_lte(r.triangulos, MAX_TRIANGULOS)


func test_en_el_pc_sigue_la_iluminacion_completa() -> void:
	var r := await _contar_menu(Calidad.PRESET_PC)
	assert_eq(r.focos, 6, "los 6 focos del techo")
	assert_eq(r.direccionales, 0, "sin la luz simple de las Pico")
	assert_eq(r.sondas_reflejos, 0, "los reflejos salen de la panorámica de la cabina, sin sonda")
	assert_gt(r.luces_con_sombra, 0, "con sombras")


# --- Mesa de preparación (fase 3d, PR 3d-1) -----------------------------------------------------
# docs/propuesta-fase-3d.md, apartado 3.7: durante la rutina, ≤ 18 mallas y ≤ 3.000 triángulos MÁS que el menú de hoy, material sin
# sombreado, pocos materiales y ninguna luz, sombra ni partícula nuevas; y PINTANDO, 0 más (la mesa se oculta al empezar la cuenta atrás).
## 25 nov 2026: 3000 → 4000 con los vasos medidores de una proporción cada uno (data/rutina/vasos/): sus números (de tanda y la proporción en
## grande) van en la letra de los menús, Barlow Condensed (~50 triángulos por cifra; los de segmentos de antes costaban ~10), sobre placas. Las
## reglas de diluyente no llevan números. Medido con el peor vaso (el 4:1 del wash primer): +3.530. PENDIENTE VALIDAR (gafas): 72 FPS en la mesa
## (docs/pruebas-pendientes-gafas.md).
const MAX_MALLAS_MESA := 18
const MAX_TRIANGULOS_MESA := 4000
## Materiales de la mesa: de vértices (todo lo opaco, con las escalas, los niveles y las etiquetas de los botes como geometría), vidrio, líquido del
## vaso (shader que ensancha el tronco de cono), el chorro (del líquido y de la purga: un solo material que cambia de color), el cartón de pruebas
## (el material de pintura de paint/ en su cara y uno de cartón sin sombreado detrás; sustituye al papel de la probeta) y las bolas de las manos con la
## zona de agarre de la pistola (transparencia por tramado).
## 25 nov 2026: 7 → 8 con el de lo impreso en el vaso medidor (el mismo de color por vértice, pero solo por su cara de fuera: sin él, lo del otro lado
## del vaso se veía del revés a través del vidrio). Opaco y sin sombreado.
const MAX_MATERIALES_MESA := 8
## Etiquetas 3D (Label3D: no las cuenta CosteEscena): termómetro, cronómetro y cifras de Fácil, la barra de «limpio» de Fácil, las etiquetas planas de
## la botella de diluyente y la de disolvente, el cartel del pulsador, el cartel del gancho y el título y el texto de la guía (las de los botes
## redondos y las escalas del vaso son geometría). La propuesta (3.7) no limita las etiquetas: cada una es una llamada de dibujo en la pasada opaca.
## 25 nov 2026: 10 → 11 con el cartel del pulsador «Cartón nuevo» (el cronómetro grande de la copa es el de antes, cambiado de sitio).
const MAX_ETIQUETAS_MESA := 11
## Objetos con transparencia visibles a la vez (docs/propuesta-fase-3d.md, apartado 3.7): solo el vaso de mezcla. Los textos 3D van en la pasada opaca.
const MAX_TRANSPARENTES_MESA := 1


func _montar_principal(id_preset: String) -> Node3D:
	Calidad.aplicar(Calidad.cargar_preset(id_preset))
	var vista := SubViewport.new()
	vista.size = Vector2i(320, 180)
	add_child_autofree(vista)
	var principal := ESCENA.instantiate()
	(principal.get_node("InterfazSesion") as InterfazSesion).mostrar_panel_profesor = false
	vista.add_child(principal)
	await get_tree().process_frame
	await get_tree().process_frame
	GestorSesion.descartar_intento_recuperable()
	return principal


## Mallas visibles con un material con transparencia (cuestan más en la GPU de las Pico: se ordenan y se mezclan) y textos 3D que no van en la
## pasada opaca.
func _transparentes_visibles(raiz: Node) -> int:
	var total := 0
	for nodo: Node in raiz.find_children("*", "", true, false):
		if (nodo is MeshInstance3D or nodo is MultiMeshInstance3D) and (nodo as Node3D).is_visible_in_tree():
			var m := (nodo as GeometryInstance3D).material_override as BaseMaterial3D
			# Solo la transparencia con mezcla (ordenada y con lectura del fondo). El tramado (alpha hash) y el recorte (scissor) se dibujan en la
			# pasada opaca: no cuestan eso.
			if m != null and (m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS):
				total += 1
		elif nodo is Label3D and (nodo as Label3D).is_visible_in_tree() and not (nodo as Label3D).text.is_empty():
			if (nodo as Label3D).alpha_cut == Label3D.ALPHA_CUT_DISABLED:
				total += 1
	return total


func _etiquetas_visibles(raiz: Node) -> int:
	var total := 0
	for nodo: Node in raiz.find_children("*", "Label3D", true, false):
		if (nodo as Label3D).is_visible_in_tree() and not (nodo as Label3D).text.is_empty():
			total += 1
	return total


func test_la_mesa_de_preparacion_cabe_en_el_presupuesto_de_las_pico() -> void:
	GestorSesion.restablecer()
	var principal := await _montar_principal(Calidad.PRESET_PICO)
	var mesa := principal.get("rutina") as ControladorRutina
	assert_eq(CosteEscena.contar(mesa).mallas, 0, "en el menú de hoy, la mesa no dibuja nada")
	# El menú de hoy, con su pieza en el caballete (lo que ya se dibuja sin la mesa).
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	# El peor vaso: el 4:1 del wash primer (5 tandas con reglas hasta el 60 % en 3 columnas).
	GestorSesion.seleccionar_producto("anclaje_wash_primer")
	GestorSesion.establecer_dificultad("facil")
	await get_tree().process_frame
	await get_tree().process_frame
	var antes := CosteEscena.contar(principal)
	var interfaz := principal.get("interfaz") as InterfazSesion
	interfaz.menu.mostrar_equipo()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(mesa.abierta, "«Antes de pintar» enseña la mesa")
	# Peor caso: Fácil (columna iluminada y cifras), el vaso con líquido (con su anillo), la copa llena y tapada (el orificio iluminado y el exceso
	# en el canal), el vaso de recogida con mezcla, el depósito de la pistola con pintura, las bolas de las manos con la zona de agarre de la pistola
	# y una lata vertiendo (chorro visible). Con la pistola colgada del gancho (con el cartel).
	var cfg := mesa.configuracion
	mesa.abrir(GestorSesion.producto_mesa(), 20.0, true, {"base": 200.0, "endurecedor": 66.0, "mesa": {
			"vaso": {ModeloMezcla.BASE: 100.0, ModeloMezcla.ENDURECEDOR: 33.0}, "deposito": {ModeloMezcla.BASE: 150.0, ModeloMezcla.ENDURECEDOR: 50.0},
			"copa": {ModeloMezcla.BASE: 40.0, ModeloMezcla.ENDURECEDOR: 13.0}, "recogida": {ModeloMezcla.BASE: 30.0, ModeloMezcla.ENDURECEDOR: 10.0}}})
	mesa.copa().recibir({ModeloMezcla.BASE: 150.0})
	var lata := mesa.objeto(ControladorRutina.ID_LATA_BASE)
	var punto := mesa.pose_objeto(ControladorRutina.ID_LATA_BASE) * lata.punto_agarre
	var tapa := EntradaMano.crear(&"izquierda", Transform3D(Basis.IDENTITY, mesa.orificio_copa()), 0.0)
	mesa.procesar(0.014, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, punto), 0.0), tapa])
	mesa.procesar(0.014, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, punto), 1.0), tapa])
	var inclinada := Basis(Vector3.BACK, -deg_to_rad(90.0))
	var pico := Vertido.punto_pico(Transform3D(inclinada, Vector3.ZERO), cfg.radio_lata_m, cfg.alto_lata_m)
	var objetivo := Transform3D(inclinada, mesa.centro_vaso() + Vector3(0.0, 0.12, 0.0) - pico)
	mesa.procesar(0.014, [EntradaMano.crear(&"derecha", objetivo * lata.desfase.affine_inverse(), 1.0), tapa])
	assert_true(mesa.copa().esta_llena() and mesa.copa().tapada, "el peor caso tiene la copa llena y tapada (avisos de la copa a la vista)")
	var con_mesa := CosteEscena.contar(principal)
	# Solo la mesa y sus objetos: sin la pistola, que cuelga del gancho pero ya se dibujaba en la mano.
	var pistola := principal.get("pistola") as Pistola
	pistola.visible = false
	var solo_mesa := CosteEscena.contar(mesa)
	pistola.visible = true
	gut.p("Menú de las Pico: %s" % str(antes))
	gut.p("Con la mesa (peor caso): %s" % str(con_mesa))
	gut.p("Solo la mesa: %s · etiquetas 3D visibles: %d" % [str(solo_mesa), _etiquetas_visibles(mesa)])
	assert_lte(con_mesa.mallas - antes.mallas, MAX_MALLAS_MESA, "≤ 18 mallas más que el menú de hoy")
	assert_lte(con_mesa.triangulos - antes.triangulos, MAX_TRIANGULOS_MESA, "≤ 4.000 triángulos más")
	assert_lte(con_mesa.materiales - antes.materiales, MAX_MATERIALES_MESA, "pocos materiales nuevos")
	assert_eq(con_mesa.luces, antes.luces, "ni una luz más")
	assert_eq(con_mesa.luces_con_sombra, antes.luces_con_sombra, "ni una sombra más")
	assert_eq(con_mesa.particulas, antes.particulas, "ni una partícula más")
	assert_eq(con_mesa.decals, antes.decals)
	assert_eq(con_mesa.sondas_reflejos, antes.sondas_reflejos)
	# El cartón de pruebas se pinta con el material de la pieza (paint/, con luz: hay que ver el abanico como en la pieza); lo demás, sin sombreado.
	assert_lte(solo_mesa.materiales_por_pixel, 1, "los objetos de la mesa, sin sombreado (salvo la pintura del cartón)")
	assert_lte(_etiquetas_visibles(mesa), MAX_ETIQUETAS_MESA, "pocas etiquetas 3D")
	assert_lte(_transparentes_visibles(mesa), MAX_TRANSPARENTES_MESA, "un solo objeto con transparencia a la vez (el vaso)")
	assert_true((mesa.get_node("Chorro") as Node3D).visible, "el peor caso tiene el chorro a la vista")
	assert_eq(solo_mesa.subvistas, 0, "sin subvistas nuevas")


func test_pintando_la_mesa_no_dibuja_nada() -> void:
	GestorSesion.restablecer()
	var principal := await _montar_principal(Calidad.PRESET_PICO)
	var config := GestorSesion.configuracion
	var cuenta := config.segundos_cuenta_atras
	var espera := config.segundos_max_espera_preparacion
	config.segundos_cuenta_atras = 0.0
	config.segundos_max_espera_preparacion = 0.0
	var mesa := principal.get("rutina") as ControladorRutina
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.seleccionar_producto("imprimacion_epoxi")
	(principal.get("interfaz") as InterfazSesion).menu.mostrar_equipo()
	await get_tree().process_frame
	assert_true(mesa.abierta)
	GestorSesion.registrar_mezcla(100.0, 33.0, 0.0, 0.0)
	assert_true(GestorSesion.iniciar_sesion())
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	assert_false(mesa.abierta, "pintando, la mesa está cerrada")
	var r := CosteEscena.contar(mesa)
	assert_eq(r.mallas, 0, "0 mallas de la mesa pintando")
	assert_eq(r.triangulos, 0, "0 triángulos de la mesa pintando")
	assert_eq(_etiquetas_visibles(mesa), 0, "ni una etiqueta 3D")
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	config.segundos_cuenta_atras = cuenta
	config.segundos_max_espera_preparacion = espera
