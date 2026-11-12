extends GutTest
## Las pantallas del modo feria usan el panel grande y sin desplazamiento de siempre y cumplen los
## mínimos de legibilidad de data/legibilidad/ (texto ≥ 1°, títulos ≥ 1,5°, botones ≥ 2,5°, 5 % de
## aire hasta el borde, nada cortado) con la distancia real del panel a los ojos del visitante, y
## todo cabe a la vez: nada que desplazar. Mismas comprobaciones que tools/comprobar_menus.sh.

const ESCENA := preload("res://core/principal.tscn")
const Legibilidad := preload("res://tests/ui/legibilidad_menus.gd")
const Encaje := preload("res://tests/ui/encaje_menus.gd")
const RUTA_HISTORIAL := "user://tests/historial_feria_legibilidad.json"
const RUTA_ESTADO := "user://tests/estado_feria_legibilidad.cfg"

var _vista: SubViewport
var _principal: Node3D
var _feria: ControladorFeria
var _interfaz: InterfazSesion
var _criterios: ConfiguracionLegibilidad
var _estado: EstadoFeria


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	config.segundos_max_espera_evaluacion = 1000.0
	GestorSesion.inicializar(config)
	GestorSesion.restablecer()
	_criterios = ConfiguracionLegibilidad.por_defecto()
	AjustesJugador.establecer_compartidos(AjustesJugador.new(ConfiguracionJugador.por_defecto(), ""))
	DirAccess.remove_absolute(RUTA_ESTADO)
	_estado = EstadoFeria.cargar(RUTA_ESTADO)
	# Una persona ya ha pintado hoy: la espera enseña el contador y la mejor nota.
	_estado.registrar_visitante()
	_estado.registrar_nota(72)
	_estado.establecer_activo(true)
	EstadoFeria.establecer_compartido(_estado)
	_vista = SubViewport.new()
	_vista.size = Vector2i(1280, 720)
	_vista.own_world_3d = true
	add_child(_vista)
	_principal = ESCENA.instantiate()
	_vista.add_child(_principal)
	_interfaz = _principal.get("interfaz") as InterfazSesion
	_interfaz.duracion_movimiento_s = 0.0
	_feria = _principal.get("feria") as ControladorFeria
	await wait_physics_frames(4)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	_vista.queue_free()
	await wait_physics_frames(2)
	EstadoFeria.establecer_compartido(null)
	AjustesJugador.establecer_compartidos(null)
	DirAccess.remove_absolute(RUTA_ESTADO)
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


## Los ojos de un visitante de pie en su sitio de la cabina.
func _ojos() -> Vector3:
	var jugador := ConfiguracionJugador.por_defecto()
	return _principal.get("cabina").obtener_punto_alumno().origin \
			+ Vector3.UP * jugador.estatura_defecto_m * jugador.proporcion_ojos_estatura


## Pone la pantalla de una fase del flujo en el panel, donde la pone la partida con gafas.
func _mostrar(fase: StringName) -> Dictionary:
	_feria.flujo.reiniciar()
	match fase:
		FlujoFeria.ESPERA:
			pass
		FlujoFeria.MANO:
			_feria.flujo.disparar()
		FlujoFeria.TUTORIAL:
			_feria.flujo.disparar()
			_feria.flujo.elegir_mano(&"derecha")
		FlujoFeria.RETO:
			_feria.flujo.disparar()
			_feria.flujo.elegir_mano(&"derecha")
			_feria.flujo.saltar_tutorial()
		FlujoFeria.EVALUANDO:
			_feria.flujo.disparar()
			_feria.flujo.elegir_mano(&"derecha")
			_feria.flujo.saltar_tutorial()
			_feria.flujo.terminar_reto()
		_:
			_feria.flujo.disparar()
			_feria.flujo.elegir_mano(&"derecha")
			_feria.flujo.saltar_tutorial()
			_feria.flujo.terminar_reto()
			# La mejor nota del día: con el banner de celebración (la pantalla más cargada).
			_feria.flujo.resultado_listo(9.9, 10.0, PackedStringArray([
					_feria.config.consejos["distancia_cerca"], _feria.config.consejos["velocidad_rapida"],
					_feria.config.consejos["sin_cubrir"]]))
	await wait_physics_frames(6)
	var panel := _interfaz.panel
	var id := &"pintando" if fase == FlujoFeria.TUTORIAL or fase == FlujoFeria.RETO else &"alumno"
	if id == &"pintando":
		panel.global_transform = _interfaz.transformacion_panel_practica(_ojos(), true)
	return {"panel": panel, "raiz": _feria.pantallas, "id": id}


func test_todas_las_pantallas_de_feria_cumplen_los_minimos_de_legibilidad() -> void:
	for fase: StringName in [FlujoFeria.ESPERA, FlujoFeria.MANO, FlujoFeria.TUTORIAL, FlujoFeria.RETO,
			FlujoFeria.EVALUANDO, FlujoFeria.RESULTADO]:
		var m := await _mostrar(fase)
		var panel: PanelMenu3D = m["panel"]
		var distancia := Legibilidad.distancia_ojos_m(m["id"], panel, _principal, _criterios)
		var problemas := Legibilidad.problemas(m["raiz"], panel, distancia, _criterios)
		assert_eq(problemas, PackedStringArray(), "%s (a %.2f m)" % [fase, distancia])
		var filas := Legibilidad.medir(m["raiz"], panel, distancia, _criterios)
		assert_gt(filas.size(), 0, "%s: se han medido sus textos" % fase)


func test_todo_cabe_a_la_vez_sin_desplazar() -> void:
	for fase: StringName in [FlujoFeria.ESPERA, FlujoFeria.MANO, FlujoFeria.TUTORIAL, FlujoFeria.RETO,
			FlujoFeria.EVALUANDO, FlujoFeria.RESULTADO]:
		var m := await _mostrar(fase)
		var panel: PanelMenu3D = m["panel"]
		assert_eq(Encaje.problemas(m["raiz"], Vector2(panel.tamano_maqueta())), PackedStringArray(), "%s: nada se sale del panel" % fase)
		assert_eq(Encaje.desplazables(m["raiz"]).size(), 0, "%s: ni una lista que desplazar" % fase)


func test_los_botones_de_feria_son_grandes() -> void:
	var m := await _mostrar(FlujoFeria.MANO)
	var panel: PanelMenu3D = m["panel"]
	var distancia := Legibilidad.distancia_ojos_m(m["id"], panel, _principal, _criterios)
	var minimo := INF
	for fila in Legibilidad.medir(m["raiz"], panel, distancia, _criterios):
		if fila["tipo"] == &"boton":
			minimo = minf(minimo, float(fila["grados"]))
	assert_gt(minimo, 2.5 * 3.0, "los dos botones de la mano son enormes (más de tres veces el mínimo)")
