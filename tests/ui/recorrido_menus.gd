extends Node
## Pone, uno a uno, todos los menús del simulador en su panel de verdad, con el tamaño de
## panel del preset de las Pico (data/calidad/pico_standalone.tres: los paneles flotantes
## se dibujan con menos píxeles; la maqueta es la misma en el PC y en las Pico).
## Lo usan tests/ui/test_navegacion_menus.gd, tools/comprobar_menus.sh (¿se corta algo?)
## y tools/capturas.sh navegacion (capturas de docs/capturas/menus/).
##
## Uso:  var r := Recorrido.new(); contenedor.add_child(r); await r.montar()
##       for id in Recorrido.IDS: var m: Dictionary = await r.mostrar(id) ...
##       r.desmontar()
## mostrar() devuelve {"panel": PanelMenu3D, "raiz": Control (contenido del panel),
## "marco": MarcoMenu o null, "nombre": String}.

const ESCENA := preload("res://core/principal.tscn")
const PRESET_PICO := "res://data/calidad/pico_standalone.tres"
const RUTA_HISTORIAL := "user://recorrido_menus/historial.json"
const CARPETA_INFORMES := "user://recorrido_menus/informes"
const CARPETA_RECUPERACION := "user://recorrido_menus/recuperacion"

## Todos los menús, en el orden en que los recorre un alumno (id -> nombre para Fede).
const MENUS := {
	&"portada_inicio": "Portada: menú principal",
	&"portada_ajustes": "Portada: ajustes",
	&"portada_salir": "Portada: salir",
	&"portada_feria": "Portada: ¿activar el modo feria?",
	&"alumno": "Alumno (nombre)",
	&"pieza": "Selección de pieza",
	&"trabajo_fondos": "¿Qué trabajo vas a hacer? (pieza con más fondos)",
	&"trabajo_acabados": "¿Qué trabajo vas a hacer? (pieza con más acabados)",
	&"equipo": "Antes de pintar: 1 lee la ficha",
	&"equipo_boquilla": "Antes de pintar: 2 boquilla",
	&"equipo_mezcla": "Antes de pintar: 3 mezcla (con la mesa)",
	&"equipo_viscosidad": "Antes de pintar: 4 viscosidad (con la copa)",
	&"equipo_presion": "Antes de pintar: 5 presión de aire",
	&"equipo_abanico": "Antes de pintar: 6 abanico",
	&"equipo_mano_color": "Antes de pintar: 7 mano y color",
	&"equipo_rapida": "Antes de pintar desde la práctica rápida (botón Equipo)",
	&"practica_rapida": "Práctica rápida (siguiente alumno)",
	&"recuperar": "Recuperar un intento interrumpido",
	&"repeticiones": "Repetir sesiones (lista)",
	&"tutorial_pasos": "Tutorial: pasos",
	&"tutorial_resultado": "Tutorial: resultado del paso",
	&"resultados": "Resultados e informe",
	&"editor_fichas": "Editor de fichas: productos",
	&"editor_pistolas": "Editor de fichas: pistolas",
	&"editor_sistemas": "Editor de fichas: sistemas de capas",
	&"editor_secado": "Editor de fichas: dejar secar",
	&"pintando": "Pintando: panel de la práctica (aprendizaje)",
	&"pintando_examen": "Pintando: panel de la práctica (examen)",
	&"pintando_capas": "Pintando: sistema de capas",
	&"entre_capas_primera": "Elige la primera capa (sistema aeronáutico, 4 capas)",
	&"entre_capas": "Entre capa y capa (sistema aeronáutico, 4 capas)",
	&"equipo_entre_capas": "Antes de pintar entre capas (Preparar el equipo)",
	&"pintando_oreo": "Pintando: ayuda de oreo (mano anterior húmeda)",
	&"tutorial_pintando": "Tutorial: pintando un paso",
	&"pausa_inicio": "Pausa",
	&"pausa_ajustes": "Pausa: ajustes",
	&"pausa_confirmar": "Pausa: confirmar",
	&"mano_aprendizaje": "Menú de mano (aprendizaje)",
	&"mano_examen": "Menú de mano (examen)",
}
## La raíz: el único sin Atrás.
const RAIZ := &"portada_inicio"
## El panel de la práctica: acoplado a la pared en su sitio de la práctica (data/anclaje_paneles/, panel
## «practica»), no en el del menú: el componente de anclaje lo lleva solo al empezar a pintar.
const PANTALLAS_PRACTICA: Array[StringName] = [&"pintando", &"pintando_examen", &"pintando_capas", &"tutorial_pintando",
		&"pintando_oreo"]

var principal: Node3D = null
var interfaz: InterfazSesion = null
var vista: SubViewport = null
var panel_portada: PanelMenu3D = null
var menu_portada: MenuPrincipal = null
var preset: PresetCalidad = null

var _config_original: ConfiguracionSesion = null
var _duracion_movimiento_original: float = 0.0
var _historial_original: Array[Dictionary] = []


static func ids() -> Array[StringName]:
	var salida: Array[StringName] = []
	for id: StringName in MENUS:
		salida.append(id)
	return salida


## Monta la escena principal (modo escritorio) y el panel de la portada.
func montar() -> void:
	_config_original = GestorSesion.configuracion
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	GestorSesion.restablecer()
	AjustesJugador.establecer_compartidos(AjustesJugador.new(ConfiguracionJugador.por_defecto(), ""))
	preset = load(PRESET_PICO) as PresetCalidad

	vista = SubViewport.new()
	vista.size = Vector2i(1280, 720)
	vista.own_world_3d = true
	add_child(vista)
	principal = ESCENA.instantiate()
	vista.add_child(principal)
	interfaz = principal.get("interfaz") as InterfazSesion
	# Sin animación al mover el panel: las medidas se toman donde queda, no a medio camino.
	_duracion_movimiento_original = interfaz.configuracion_anclajes.duracion_movimiento_s
	interfaz.configuracion_anclajes.duracion_movimiento_s = 0.0
	# Tamaño de panel de las Pico: los flotantes con menos píxeles (misma maqueta).
	for flotante: PanelMenu3D in [interfaz.panel_pausa, interfaz.panel_mano]:
		var maqueta := flotante.tamano_maqueta()
		flotante.establecer_resolucion(Vector2i(roundi(maqueta.x * preset.escala_paneles_flotantes),
				roundi(maqueta.y * preset.escala_paneles_flotantes)))
	for panel_3d: PanelMenu3D in [interfaz.panel, interfaz.panel_pausa, interfaz.panel_mano]:
		panel_3d.establecer_frecuencia_redibujado(preset.frecuencia_panel_menu_hz)

	panel_portada = PanelMenu3D.new()
	panel_portada.name = "PanelPortada"
	panel_portada.tamano_m = Portada.PANEL_TAMANO_M
	panel_portada.resolucion_px = Portada.PANEL_RESOLUCION
	panel_portada.visible = false
	var config_portada := ConfiguracionPortada.por_defecto().duplicate() as ConfiguracionPortada
	config_portada.duracion_transicion_menu_s = 0.0
	menu_portada = MenuPrincipal.new(config_portada, AjustesJugador.compartidos(), true, true)
	panel_portada.establecer_contenido(menu_portada)
	principal.add_child(panel_portada)
	# El de la portada de verdad se monta en portada/portada.gd; aquí, el mismo panel anclado a la
	# misma pared con los datos del principal.
	AnclajePanel.instalar(panel_portada, interfaz.configuracion_anclajes, RegistroPaneles.PORTADA, interfaz.contexto_anclaje)
	panel_portada.anclaje.recolocar()
	await _frames(3)


func desmontar() -> void:
	if interfaz != null and interfaz.configuracion_anclajes != null:
		interfaz.configuracion_anclajes.duracion_movimiento_s = _duracion_movimiento_original
	if GestorSesion.practica_en_marcha():
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	GestorSesion.intento_recuperable = {}
	TareaSegundoPlano.esperar_todas()
	if vista != null:
		vista.queue_free()
		vista = null
	AjustesJugador.establecer_compartidos(null)
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(_config_original if _config_original != null else load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


## Pone un menú a la vista y devuelve dónde está (ver arriba).
func mostrar(id: StringName) -> Dictionary:
	interfaz.cerrar_pausa()
	interfaz.cerrar_menu_mano()
	# Solo se ve el panel de la portada o el principal, para que no se tapen en la pared.
	var es_portada := String(id).begins_with("portada_")
	panel_portada.visible = es_portada
	interfaz.panel.visible = not es_portada
	match id:
		&"portada_inicio", &"portada_ajustes", &"portada_salir", &"portada_feria":
			menu_portada.ir_a({&"portada_inicio": MenuPrincipal.PANTALLA_INICIO,
					&"portada_ajustes": MenuPrincipal.PANTALLA_AJUSTES,
					&"portada_salir": MenuPrincipal.PANTALLA_SALIR,
					&"portada_feria": MenuPrincipal.PANTALLA_FERIA}[id], false, false)
			await _frames(3)
			return _en(panel_portada, menu_portada, menu_portada.marco_activo(), id)
		&"alumno":
			await _al_menu()
			GestorSesion.alumno = ""
			interfaz.menu.ir_a_paso(MenuSesion.PASO_ALUMNO)
		&"pieza":
			await _al_menu()
			GestorSesion.establecer_alumno("Alumno de ejemplo")
			EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
			interfaz.menu.ir_a_paso(MenuSesion.PASO_PIEZA)
		&"trabajo_fondos", &"trabajo_acabados":
			await _con_pieza()
			# Los peores casos de la práctica real: las piezas que más fondos y más acabados ofrecen
			# (cada columna del paso crece con los suyos).
			var grupo := FichaTrabajo.GRUPO_FONDO if id == &"trabajo_fondos" else FichaTrabajo.GRUPO_ACABADO
			EventBus.pieza_seleccionada.emit(_pieza_con_mas_trabajos(grupo))
			await _frames(1)
			interfaz.menu.ir_a_paso(MenuSesion.PASO_TRABAJO)
		&"equipo", &"equipo_boquilla", &"equipo_mezcla", &"equipo_viscosidad", &"equipo_presion", &"equipo_abanico", &"equipo_mano_color":
			await _con_pieza()
			interfaz.menu.ir_a_paso(MenuSesion.PASO_EQUIPO)
			if id != &"equipo":
				(interfaz.menu.pantalla_actual as PantallaEquipo).mostrar_paso(StringName(String(id).trim_prefix("equipo_")))
			# Los peores textos: una boquilla y una presión que no son las de la ficha (avisos en la página y en el pie).
			var pistola := interfaz.menu.pistola as Pistola
			pistola.establecer_boquilla(pistola.ficha_pistola.diametro_boquilla_mm)
			pistola.establecer_presion(pistola.presion_recomendada_bar())
			if id == &"equipo_boquilla":
				pistola.establecer_boquilla(2.0)
			elif id == &"equipo_presion":
				pistola.establecer_presion(pistola.rango_presion_bar().y)
		&"equipo_rapida":
			await _con_pieza()
			GestorSesion.practica_rapida_activa = true
			interfaz.menu.ir_a_paso(MenuSesion.PASO_ALUMNO)
			interfaz.menu.mostrar_equipo()
		&"practica_rapida":
			await _con_pieza()
			GestorSesion.practica_rapida_activa = true
			interfaz.menu.ir_a_paso(MenuSesion.PASO_ALUMNO)
		&"recuperar":
			await _al_menu()
			GestorSesion.intento_recuperable = {"alumno": "Lucía Pérez", "pieza_id": "panel_plano",
					"producto_id": "imprimacion_epoxi", "modo": "aprendizaje", "fase": "pintando",
					"tiempo_pintando_s": 74.0, "actualizado_iso": "2026-11-10T10:31:00"}
			interfaz.menu._mostrar_menu()
		&"repeticiones":
			await _al_menu()
			_historial_de_ejemplo()
			interfaz.menu.mostrar_repeticiones()
		&"tutorial_pasos":
			await _al_menu()
			interfaz.menu.abrir_tutorial("Alumno de ejemplo")
		&"tutorial_resultado":
			await _al_menu()
			interfaz.menu.abrir_tutorial("Alumno de ejemplo")
			var tutorial := ControladorTutorial.buscar(get_tree())
			interfaz.menu._poner(PantallaTutorialResultado.new(interfaz.menu, tutorial))
		&"resultados":
			await _resultados()
		&"editor_fichas", &"editor_pistolas", &"editor_sistemas", &"editor_secado":
			await _al_menu()
			GestorSesion.establecer_alumno("Alumno de ejemplo")
			interfaz.menu.mostrar_editor()
			await _frames(2)
			var editor := interfaz.menu.pantalla_actual as PantallaEditorFichas
			if id != &"editor_fichas":
				editor.elegir_carpeta({&"editor_pistolas": Fichas.CARPETA_PISTOLAS, &"editor_sistemas": Fichas.CARPETA_SISTEMAS,
						&"editor_secado": Fichas.CARPETA_SECADO}[id])
				# El sistema con más capas es el peor caso.
				if id == &"editor_sistemas" and editor.botones_ficha.has("aeronautico"):
					editor.elegir_ficha("aeronautico")
		&"pintando", &"pintando_examen":
			await _pintando(GestorSesion.MODO_EXAMEN if id == &"pintando_examen" else GestorSesion.MODO_APRENDIZAJE)
		&"pintando_oreo":
			await _pintando(GestorSesion.MODO_APRENDIZAJE)
			# Sale pintura y la mano se da por terminada (pasa el tiempo que separa una mano de otra): sigue húmeda.
			var muestra := TelemetriaPistola.new()
			muestra.gatillo_pulsado = true
			muestra.apunta_a_pieza = true
			muestra.caudal_ml_min = 100.0
			EventBus.telemetria_pistola_actualizada.emit(muestra)
			GestorSesion.avanzar(AjustesPintura.por_defecto().separacion_manos_s + 1.0)
			await _frames(2)
		&"pintando_capas":
			await _con_pieza()
			GestorSesion.seleccionar_sistema("tricapa")
			GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
			GestorSesion.iniciar_sesion()
			GestorSesion.empezar_capa(0)
			GestorSesion.avanzar(1.0)
			await _frames(2)
		&"entre_capas_primera":
			await _con_pieza()
			GestorSesion.seleccionar_sistema("aeronautico")
			GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
			GestorSesion.iniciar_sesion()
			await _frames(2)
		&"entre_capas", &"equipo_entre_capas":
			await _con_pieza()
			# El peor caso: el sistema que más capas tiene.
			GestorSesion.seleccionar_sistema("aeronautico")
			GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
			GestorSesion.iniciar_sesion()
			GestorSesion.empezar_capa(0)
			GestorSesion.avanzar(1.0)
			await _frames(2)
			GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)
			for k in 240:
				if GestorSesion.estado == GestorSesion.ESTADO_ENTRE_CAPAS:
					break
				GestorSesion.avanzar(0.05)
				await get_tree().process_frame
			if id == &"equipo_entre_capas":
				var entre := interfaz.menu.pantalla_actual as PantallaEntreCapas
				entre.elegir(1)
				entre.boton_equipo.pressed.emit()
		&"tutorial_pintando":
			await _al_menu()
			interfaz.menu.abrir_tutorial("Alumno de ejemplo")
			var controlador := ControladorTutorial.buscar(get_tree())
			controlador.empezar_paso(0)
			await _frames(3)
			GestorSesion.avanzar(1.0)
		&"pausa_inicio", &"pausa_ajustes", &"pausa_confirmar":
			await _pintando(GestorSesion.MODO_APRENDIZAJE)
			interfaz.abrir_pausa()
			if id == &"pausa_ajustes":
				interfaz.menu_pausa.elegir(MenuPausa.OPCION_AJUSTES)
			elif id == &"pausa_confirmar":
				interfaz.menu_pausa.elegir(MenuPausa.OPCION_TERMINAR)
			await _frames(3)
			return _en(interfaz.panel_pausa, interfaz.menu_pausa, interfaz.menu_pausa.marco_activo(), id)
		&"mano_aprendizaje", &"mano_examen":
			await _pintando(GestorSesion.MODO_EXAMEN if id == &"mano_examen" else GestorSesion.MODO_APRENDIZAJE)
			interfaz.abrir_menu_mano()
			await _frames(3)
			return _en(interfaz.panel_mano, interfaz.menu_mano, interfaz.menu_mano.marco, id)
		_:
			push_error("Recorrido: menú desconocido '%s'." % id)
			return {}
	await _frames(10)
	return _en(interfaz.panel, interfaz.menu, interfaz.menu.marco_activo(), id)


## Los ojos de un alumno con la estatura por defecto, de pie en su sitio de la cabina.
func ojos_de_pie() -> Vector3:
	return interfaz.contexto_anclaje().ojos()


func _en(panel_3d: PanelMenu3D, raiz: Control, marco: MarcoMenu, id: StringName) -> Dictionary:
	return {"panel": panel_3d, "raiz": raiz, "marco": marco, "nombre": MENUS.get(id, String(id)), "id": id}


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


## Vuelve al menú (sin intento en marcha, ni tutorial, ni repeticiones, ni recuperación).
func _al_menu() -> void:
	if GestorSesion.practica_en_marcha():
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	var tutorial := ControladorTutorial.buscar(get_tree())
	if tutorial != null and GestorSesion.modo == GestorSesion.MODO_TUTORIAL:
		tutorial.salir()
	GestorSesion.intento_recuperable = {}
	GestorSesion.practica_rapida_activa = false
	interfaz.menu.en_repeticiones = false
	interfaz.menu.en_equipo_rapido = false
	interfaz.menu.destino_tutorial = false
	GestorSesion.forzar_menu()
	await _frames(1)


## La pieza de data/piezas/ que más trabajos de ese grupo (FichaTrabajo.GRUPO_*) ofrece; a igualdad,
## la primera por nombre.
static func _pieza_con_mas_trabajos(grupo: String) -> FichaPieza:
	var mejor: FichaPieza = null
	var mas := 0
	for id in Fichas.listar(Fichas.CARPETA_PIEZAS):
		var ficha := Fichas.pieza(id)
		if ficha == null:
			continue
		var cuantos := Fichas.trabajos_de_pieza(ficha).filter(func(t: FichaTrabajo) -> bool: return t.grupo == grupo).size()
		if cuantos > mas:
			mejor = ficha
			mas = cuantos
	return mejor


func _con_pieza() -> void:
	await _al_menu()
	GestorSesion.establecer_alumno("Alumno de ejemplo")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.seleccionar_producto("imprimacion_epoxi")
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	await _frames(1)


func _pintando(modo: StringName) -> void:
	await _con_pieza()
	GestorSesion.establecer_modo(modo)
	GestorSesion.iniciar_sesion()
	GestorSesion.avanzar(1.0)
	await _frames(2)


func _resultados() -> void:
	await _pintando(GestorSesion.MODO_APRENDIZAJE)
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)
	for k in 240:
		if GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS:
			break
		GestorSesion.avanzar(0.05)
		await get_tree().process_frame
	var pantalla := interfaz.menu.pantalla_actual as PantallaResultados
	if pantalla != null:
		pantalla.completar_construccion()


## Intentos de ejemplo con grabación (vacía: solo para que la lista tenga muchas filas).
func _historial_de_ejemplo() -> void:
	DirAccess.make_dir_recursive_absolute(CARPETA_INFORMES)
	var historial := GestorSesion.historial
	if historial.size() >= 12:
		return
	_historial_original = historial.duplicate()
	var nombres := ["Lucía Pérez", "Marc Soler", "Aitana Gil", "Joan Ribes", "Sara Monfort", "Pau Esteller"]
	for k in 12:
		var informe := CARPETA_INFORMES.path_join("intento_%03d.json" % (k + 1))
		var f := FileAccess.open(GrabacionRepeticion.ruta_junto_a_informe(informe), FileAccess.WRITE)
		f.store_string("ejemplo")
		f.close()
		historial.append({"alumno": nombres[k % nombres.size()], "pieza_nombre": "Panel plano de calibración",
				"fecha_iso": "2026-11-%02dT10:%02d:00" % [1 + k % 9, 10 + k], "nota": 5.0 + (k % 5) * 0.9,
				"informe": informe})
