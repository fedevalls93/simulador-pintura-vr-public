extends GutTest
## La colocación de la cabina con todo montado (core/principal.tscn, sin gafas): los menús anclados a la pared derecha quedan más atrás, el
## cartel de titulaciones está en la pared izquierda y el puesto de preparación (mesa, gancho, cubo, probeta y el sitio del filtro) es un bloque
## pegado a esa pared bajo el cartel. Que nada se solapa (menús, cartel, puesto, puerta de personal, panel de mandos y la pieza con su
## caballete), que el puesto queda al alcance de la mano de la pistola y de la mano libre desde un punto de pie con la pistola en cualquiera
## de las dos manos (gestos sintéticos), que queda dentro de la zona de juego y a pocos pasos de la pieza, y que el cartel se ve en feria.
## La lógica pura (marco, alcance, huellas) está en tests/rutina/test_colocacion_puesto.gd.

const ESCENA := preload("res://core/principal.tscn")
const Geometria := preload("res://tests/ui/anclaje_cabina.gd")
const RUTA_HISTORIAL := "user://tests/historial_colocacion_cabina.json"
const RUTA_ESTADO_FERIA := "user://tests/estado_feria_colocacion_cabina.cfg"
const CARPETA_RECUPERACION := "user://tests/recuperacion_colocacion_cabina"
const DT := 1.0 / 72.0
## Lo que se coge con la mano libre: las latas, el vaso de mezcla y el trapo.
const IDS_MANO_LIBRE: Array[StringName] = [ControladorRutina.ID_LATA_BASE, ControladorRutina.ID_LATA_ENDURECEDOR, ControladorRutina.ID_LATA_DILUYENTE,
		ControladorRutina.ID_VASO, ControladorRutina.ID_TRAPO]
## «Unos pasos» entre el puesto y la pieza: lo más que se pide (m) desde donde se está de pie delante de la mesa hasta el caballete.
const MAX_DISTANCIA_A_LA_PIEZA_M := 2.0
## Aire que debe quedar entre el puesto y la puerta de personal (por donde pasa la hoja) y delante del panel de mandos (para manejarlo) (m).
const PASO_PUERTA_M := 0.9
const PASO_MANDOS_M := 0.5

var _vista: SubViewport
var _principal: Node3D
var _rig: RigAlumno
var _mesa: ControladorRutina
var _cabina: Cabina
var _pistola: Pistola
var _interfaz: InterfazSesion
var _resolucion_cpu := 0
var _ajustes_pintura: AjustesPintura


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 3.0
	config.segundos_max_espera_evaluacion = 1000.0
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	config.practica_rapida = false
	config.segundos_max_espera_preparacion = 0.0
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	_ajustes_pintura = AjustesPintura.por_defecto()
	_resolucion_cpu = _ajustes_pintura.resolucion_maxima_cpu
	_ajustes_pintura.resolucion_maxima_cpu = 32


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	_ajustes_pintura.resolucion_maxima_cpu = _resolucion_cpu
	EstadoFeria.establecer_compartido(null)
	DirAccess.remove_absolute(RUTA_ESTADO_FERIA)
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	GestorSesion.azar_rutina.seed = 7
	# El estado del modo feria (si está activo se guarda en disco) va a un fichero de prueba y empieza apagado.
	DirAccess.remove_absolute(RUTA_ESTADO_FERIA)
	EstadoFeria.establecer_compartido(EstadoFeria.cargar(RUTA_ESTADO_FERIA))
	AjustesJugador.establecer_compartidos(AjustesJugador.new(ConfiguracionJugador.por_defecto(), ""))
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	_interfaz = _principal.get_node("InterfazSesion") as InterfazSesion
	_interfaz.mostrar_panel_profesor = false
	_vista.add_child(_principal)
	await wait_physics_frames(3)
	_rig = _principal.get("rig")
	_mesa = _principal.get("rutina")
	_cabina = _principal.get("cabina")
	_pistola = _principal.get("pistola")
	GestorSesion.descartar_intento_recuperable()
	GestorSesion.establecer_alumno("María López")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	GestorSesion.seleccionar_producto("imprimacion_epoxi")
	GestorSesion.establecer_dificultad("medio")


func after_each() -> void:
	if GestorSesion.practica_en_marcha():
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	if is_instance_valid(_principal):
		_principal.queue_free()
		await wait_physics_frames(2)
	_principal = null
	AjustesJugador.establecer_compartidos(null)


func _abrir_equipo() -> void:
	_interfaz.menu.ir_a_paso(MenuSesion.PASO_EQUIPO)
	await wait_physics_frames(2)


func _contexto() -> ContextoAnclaje:
	return _interfaz.contexto_anclaje()


# --- 1. Menús más atrás ---------------------------------------------------------------------------

func test_los_menus_quedan_en_la_pared_derecha_unos_0_8_m_mas_atras_que_antes() -> void:
	var config := _interfaz.configuracion_anclajes
	var contexto := _contexto()
	var acoplados := Geometria.acoplados(_interfaz)
	var hacia := CalculoAnclaje.direccion_pared(contexto.pie, config.pared_de(RegistroPaneles.MENU))
	assert_gt(hacia.z, 0.99, "los menús siguen en la pared derecha (la contraria a la del cartel)")
	for id: StringName in RegistroPaneles.IDS:
		var centro: Vector3 = (acoplados[id] as Transform3D).origin
		var adelante := centro.x - contexto.pie.origin.x
		var ficha := config.ficha(id)
		assert_almost_eq(adelante, ficha.adelante_m - 0.8, 0.001, "%s: 0,8 m más cerca de donde empieza el alumno (en x)" % id)
		assert_lt(adelante, ficha.adelante_m, "%s: más atrás que con la ficha sin retroceso" % id)


# --- 2 y 3. Cartel y puesto en la pared izquierda -------------------------------------------------------

func test_el_puesto_esta_bajo_el_cartel_y_todo_lo_del_puesto_cae_dentro_de_su_ancho() -> void:
	await _abrir_equipo()
	var cartel := _cabina.obtener_punto_cartel()
	var ancho := _cabina.obtener_tamano_cartel_m()
	var cfg := _mesa.configuracion
	for derecha in [true, false]:
		_principal.call("establecer_mano_pistola", "derecha" if derecha else "izquierda")
		var huella := ColocacionPuesto.huella_total(cfg, 1.0 if derecha else -1.0)
		var marco := _mesa.marco_puesto()
		var x0 := (marco * Vector3(huella.position.x, 0.0, 0.0)).x
		var x1 := (marco * Vector3(huella.end.x, 0.0, 0.0)).x
		assert_gte(x0, cartel.origin.x - ancho.x * 0.5, "con la pistola a la %s, el puesto no se sale del cartel por la izquierda" % ("derecha" if derecha else "izquierda"))
		assert_lte(x1, cartel.origin.x + ancho.x * 0.5, "ni por la derecha")


func test_la_colocacion_no_depende_del_caballete() -> void:
	await _abrir_equipo()
	var antes := _mesa.centro_mesa()
	var puesto := _principal.get("puesto") as Node3D
	puesto.global_position += Vector3(0.7, 0.0, 0.4)
	_principal.call("establecer_mano_pistola", "izquierda")
	assert_eq(_mesa.centro_mesa(), antes, "mover el caballete no mueve el puesto: sale de la pared y del cartel")


# --- Nada se solapa ----------------------------------------------------------------------------------------

## Caja (global) de un rectángulo de la pared izquierda (x a lo largo de la cabina, y = altura) con `fondo` m hacia dentro y `margen_*` de paso.
func _caja_de_pared(rect: Rect2, fondo: float, margen_x: float = 0.0, margen_z: float = 0.0) -> AABB:
	var z0 := _cabina.obtener_aabb_interior().position.z
	return AABB(Vector3(rect.position.x - margen_x, rect.position.y, z0 - 0.05), Vector3(rect.size.x + 2.0 * margen_x, rect.size.y, 0.05 + fondo + margen_z))


func _caja_de_puntos(puntos: Array[Vector3]) -> AABB:
	var caja := AABB(puntos[0], Vector3.ZERO)
	for p in puntos:
		caja = caja.expand(p)
	return caja


## Cajas de todo lo que dibuja la mesa abierta (mallas y textos 3D) más el sitio reservado del filtro.
func _cajas_del_puesto(derecha: bool) -> Array[AABB]:
	var cajas: Array[AABB] = []
	for nodo in _mesa.find_children("*", "MeshInstance3D", true, false):
		var malla := nodo as MeshInstance3D
		if malla.mesh != null and malla.is_visible_in_tree():
			cajas.append(malla.global_transform * malla.get_aabb())
	for nodo in _mesa.find_children("*", "Label3D", true, false):
		var etiqueta := nodo as Label3D
		if not etiqueta.text.is_empty() and etiqueta.is_visible_in_tree():
			cajas.append(etiqueta.global_transform * etiqueta.get_aabb())
	var cfg := _mesa.configuracion
	var marco := _mesa.marco_puesto()
	var filtro: Rect2 = ColocacionPuesto.huellas_suelo(cfg, 1.0 if derecha else -1.0)["filtro"]
	cajas.append(_caja_de_puntos([marco * Vector3(filtro.position.x, 0.0, filtro.position.y), marco * Vector3(filtro.end.x, 1.5, filtro.end.y)]))
	return cajas


func test_ni_los_menus_ni_el_cartel_ni_el_puesto_ni_la_puerta_ni_los_mandos_ni_la_pieza_se_solapan() -> void:
	await _abrir_equipo()
	var ficha_cabina := FichaCabina.por_defecto()
	var cartel_ficha := FichaCartel.por_defecto()
	# Los grupos de cosas que no se pueden pisar. (Los menús son pantallas que se turnan en el mismo sitio de la pared: no se comparan entre sí.)
	var cartel := _caja_de_pared(cartel_ficha.huella(), cartel_ficha.separacion_pared_m + cartel_ficha.grosor_m)
	var puerta := _caja_de_pared(ficha_cabina.huella_puerta_personal(), 0.0, 0.0, PASO_PUERTA_M)
	var mandos := _caja_de_pared(ficha_cabina.huella_panel_mandos(), 0.2, 0.0, PASO_MANDOS_M)
	var acoplados := Geometria.acoplados(_interfaz)
	var menus := {}
	for id: StringName in RegistroPaneles.IDS:
		var puntos: Array[Vector3] = CalculoAnclaje.puntos_del_panel(acoplados[id], Geometria.tamano_m(id, _interfaz))
		var caja := _caja_de_puntos(puntos)
		menus[id] = caja.grow(0.05)
	assert_almost_eq(_cabina.obtener_punto_cartel().origin.x, cartel_ficha.posicion_x_m, 0.001)
	var puesto := _principal.get("puesto") as PuestoPieza
	for derecha in [true, false]:
		_principal.call("establecer_mano_pistola", "derecha" if derecha else "izquierda")
		var mano := "pistola a la %s" % ("derecha" if derecha else "izquierda")
		var cajas_puesto := _cajas_del_puesto(derecha)
		var interior := _cabina.obtener_aabb_interior().grow(0.001)
		for caja in cajas_puesto:
			assert_true(interior.encloses(caja), "%s: todo el puesto está dentro de la cabina (%s)" % [mano, caja])
			assert_false(caja.intersects(cartel), "%s: el puesto no pisa el cartel (%s)" % [mano, caja])
			assert_false(caja.intersects(puerta), "%s: ni la puerta de personal con su paso" % mano)
			assert_false(caja.intersects(mandos), "%s: ni el panel de mandos con el sitio para manejarlo" % mano)
			for id: StringName in menus:
				assert_false(caja.intersects(menus[id]), "%s: ni el menú «%s»" % [mano, id])
		for pieza_id in Fichas.listar(Fichas.CARPETA_PIEZAS):
			puesto.montar_pieza(Fichas.pieza(pieza_id))
			await wait_physics_frames(1)
			for caja in Geometria.cajas_que_tapan(puesto, null):
				for otra in cajas_puesto:
					assert_false(caja.intersects(otra), "%s, pieza «%s»: el puesto no pisa la pieza ni el caballete" % [mano, pieza_id])
				assert_false(caja.intersects(cartel) or caja.intersects(puerta) or caja.intersects(mandos), "la pieza «%s» no toca la pared del cartel" % pieza_id)
				for id: StringName in menus:
					assert_false(caja.intersects(menus[id]), "la pieza «%s» no pisa el menú «%s»" % [pieza_id, id])
	for id: StringName in menus:
		var caja: AABB = menus[id]
		assert_false(caja.intersects(cartel), "el menú «%s» no pisa el cartel" % id)
		assert_false(caja.intersects(puerta), "ni la puerta")
		assert_false(caja.intersects(mandos), "ni los mandos")
	assert_false(cartel.intersects(puerta), "el cartel no tapa la puerta de personal")
	assert_false(cartel.intersects(mandos), "ni el panel de mandos ni el manómetro")


# --- Al alcance de cada mano --------------------------------------------------------------------------------

## Los puntos del puesto que se tocan con la mano, con su nombre: las latas, el vaso y el trapo se cogen con la mano libre; el gancho (la
## pistola), con la de la pistola; el vaso de recogida (el de la copa), la copa y el pulsador, con cualquiera de las dos; el cubo y la probeta,
## con la boquilla de la pistola, a la distancia de uso de data/rutina/ (la mano queda a lo que mide la pistola por detrás de la boquilla).
func _puntos_de_la_mesa(derecha: bool) -> Dictionary:
	var cfg := _mesa.configuracion
	var espejo := 1.0 if derecha else -1.0
	var puntos := {}
	for id: StringName in IDS_MANO_LIBRE + [ControladorRutina.ID_RECOGIDA]:
		puntos[id] = _mesa.pose_objeto(id) * _mesa.objeto(id).punto_agarre
	puntos[&"copa"] = _mesa.orificio_copa()
	puntos[&"pulsador"] = _mesa.punto_pulsador()
	puntos[&"gancho"] = _mesa.punto_gancho().global_position
	# Boquilla a la distancia de uso (hacia el alumno) delante del cubo y de la probeta.
	var hacia_alumno := _mesa.marco_puesto().basis.z
	puntos[&"cubo"] = _mesa.centro_boca() + hacia_alumno * cfg.distancia_maxima_cubo_m * 0.5
	puntos[&"probeta"] = _mesa.marco_puesto() * Vector3(cfg.sitio_probeta_m.x * espejo,
			cfg.altura_mesa_m + cfg.altura_probeta_m + cfg.tamano_probeta_m.y * 0.5, cfg.sitio_probeta_m.y) \
			+ hacia_alumno * (cfg.distancia_minima_probeta_m + cfg.distancia_maxima_probeta_m) * 0.5
	return puntos


func test_el_puesto_queda_al_alcance_de_cada_mano_con_la_pistola_en_cualquiera_de_las_dos() -> void:
	await _abrir_equipo()
	var cfg := _mesa.configuracion
	var ojos := _contexto().altura_ojos_m
	var largo_pistola := -_pistola.posicion_boquilla_local().z
	for derecha in [true, false]:
		var nombre := "derecha" if derecha else "izquierda"
		_principal.call("establecer_mano_pistola", nombre)
		var marco := _mesa.marco_puesto()
		var hombro_pistola := marco * ColocacionPuesto.hombro(cfg, ojos, derecha)
		var hombro_libre := marco * ColocacionPuesto.hombro(cfg, ojos, not derecha)
		var puntos := _puntos_de_la_mesa(derecha)
		for id: StringName in IDS_MANO_LIBRE:
			assert_lte(hombro_libre.distance_to(puntos[id]), cfg.alcance_brazo_m, "pistola a la %s: la mano libre llega a «%s»" % [nombre, id])
		assert_lte(hombro_pistola.distance_to(puntos[&"gancho"]), cfg.alcance_brazo_m, "pistola a la %s: la mano de la pistola llega al gancho" % nombre)
		for id: StringName in [&"copa", &"pulsador", ControladorRutina.ID_RECOGIDA]:
			var cerca := minf(hombro_pistola.distance_to(puntos[id]), hombro_libre.distance_to(puntos[id]))
			assert_lte(cerca, cfg.alcance_brazo_m, "pistola a la %s: alguna mano llega a «%s»" % [nombre, id])
		for id: StringName in [&"cubo", &"probeta"]:
			assert_lte(hombro_pistola.distance_to(puntos[id]), cfg.alcance_brazo_m + largo_pistola,
					"pistola a la %s: la boquilla llega a «%s» con la mano de la pistola" % [nombre, id])


func test_con_gestos_sinteticos_cada_mano_coge_lo_suyo_desde_donde_esta_de_pie() -> void:
	await _abrir_equipo()
	watch_signals(_mesa)
	for derecha in [true, false]:
		_principal.call("establecer_mano_pistola", "derecha" if derecha else "izquierda")
		var mano_pistola: StringName = &"derecha" if derecha else &"izquierda"
		var mano_libre: StringName = &"izquierda" if derecha else &"derecha"
		var puntos := _puntos_de_la_mesa(derecha)
		# La mano libre coge la lata de pintura.
		var p_lata: Vector3 = puntos[ControladorRutina.ID_LATA_BASE]
		_mesa.procesar(DT, [EntradaMano.crear(mano_libre, Transform3D(Basis.IDENTITY, p_lata), 0.0)])
		assert_true(_mesa.hay_objeto_al_alcance(mano_libre), "la mano libre ve la lata al alcance")
		_mesa.procesar(DT, [EntradaMano.crear(mano_libre, Transform3D(Basis.IDENTITY, p_lata), 1.0)])
		assert_true(_mesa.objeto_llevado_por(mano_libre), "y la coge")
		_mesa.procesar(DT, [EntradaMano.crear(mano_libre, Transform3D(Basis.IDENTITY, p_lata), 0.0)])
		_mesa.procesar(1.0, [])
		# La mano de la pistola coge la pistola del gancho.
		var p_gancho: Vector3 = puntos[&"gancho"]
		_mesa.procesar(DT, [EntradaMano.crear(mano_pistola, Transform3D(Basis.IDENTITY, p_gancho), 0.0)])
		_mesa.procesar(DT, [EntradaMano.crear(mano_pistola, Transform3D(Basis.IDENTITY, p_gancho), 1.0)])
		assert_true(_mesa.pistola_en_mano(), "la mano de la pistola coge la pistola del gancho (pistola a la %s)" % mano_pistola)
		_mesa.procesar(DT, [EntradaMano.crear(mano_pistola, Transform3D(Basis.IDENTITY, p_gancho), 0.0)])
		_mesa.colgar_pistola()
	assert_signal_emit_count(_mesa, "pistola_cogida", 2)


func test_la_mano_libre_no_puede_coger_la_pistola_del_gancho() -> void:
	await _abrir_equipo()
	var libre: StringName = &"izquierda"
	var p_gancho := _mesa.punto_gancho().global_position
	_mesa.procesar(DT, [EntradaMano.crear(libre, Transform3D(Basis.IDENTITY, p_gancho), 0.0)])
	_mesa.procesar(DT, [EntradaMano.crear(libre, Transform3D(Basis.IDENTITY, p_gancho), 1.0)])
	assert_false(_mesa.pistola_en_mano(), "solo la mano de la pistola la coge")


# --- Zona de juego y distancia a la pieza -------------------------------------------------------------------------------

func test_el_puesto_queda_en_la_zona_de_juego_y_a_pocos_pasos_de_la_pieza() -> void:
	await _abrir_equipo()
	var cfg := _mesa.configuracion
	var marco := _mesa.marco_puesto()
	var de_pie := marco * ColocacionPuesto.punto_de_pie(cfg)
	var inicio := _cabina.obtener_punto_alumno().origin
	var pieza := (_principal.get("puesto") as Node3D).global_position
	var al_puesto := Vector2(de_pie.x - inicio.x, de_pie.z - inicio.z).length()
	var a_la_pieza := Vector2(de_pie.x - pieza.x, de_pie.z - pieza.z).length()
	var a_la_pared := de_pie.z - _cabina.obtener_aabb_interior().position.z
	gut.p("Puesto: de pie a %.2f m de donde empieza el alumno, a %.2f m del caballete y a %.2f m de la pared del cartel." % [al_puesto, a_la_pieza, a_la_pared])
	assert_lte(al_puesto, cfg.radio_zona_juego_m, "de pie delante de la mesa, dentro de la zona de juego de las gafas (desde donde empieza)")
	assert_lte(a_la_pieza, MAX_DISTANCIA_A_LA_PIEZA_M, "a unos pasos de la pieza")
	assert_gte(a_la_pared, 0.75, "y con sitio de sobra para no chocar con la pared")
	# Todo el puesto, también el del lado del gancho, está a menos del radio desde donde empieza el alumno.
	for derecha in [true, false]:
		_principal.call("establecer_mano_pistola", "derecha" if derecha else "izquierda")
		for caja in _cajas_del_puesto(derecha):
			var mas_lejos := Vector2(caja.get_center().x - inicio.x, caja.get_center().z - inicio.z).length()
			assert_lte(mas_lejos, cfg.radio_zona_juego_m + 0.5, "ningún objeto del puesto queda muy lejos de la zona de juego")


# --- Modo feria ---------------------------------------------------------------------------------------------------------

func test_el_cartel_se_ve_siempre_tambien_en_el_modo_feria() -> void:
	var cartel := _cabina.get_node("Cartel") as Node3D
	assert_true(cartel.is_visible_in_tree(), "en el menú")
	(_principal.get("feria") as ControladorFeria).activar()
	await wait_physics_frames(3)
	assert_true((_principal.get("feria") as ControladorFeria).activo, "la feria está activa")
	assert_true(cartel.is_visible_in_tree(), "en feria")
	assert_eq(CosteEscena.contar(cartel).mallas, 1, "con su malla")
