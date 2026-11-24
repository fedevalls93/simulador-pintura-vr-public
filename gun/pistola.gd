class_name Pistola
extends Node3D
## Pistola aerográfica: lee el gatillo de la fuente de entrada (el rig de xr/),
## calcula el caudal, mide distancia y ángulo a la pieza con un único rayo por
## el eje y publica la telemetría por EventBus en cada frame de física.
## También graba toda la telemetría de la sesión para la evaluación.
##
## La geometría (nodo "Modelo") va aparte: para cambiar el modelo basta con
## sustituir ese nodo y colocar el marcador "PuntaBoquilla" en la punta.
## Si el modelo tiene un nodo "Gatillo" se mueve con el gatillo; si no, no pasa nada.
## Convención del marcador: -Z = eje de pulverización, +X = eje mayor del abanico.
##
## Interfaz pública: ver gun/README.md.

## Los reguladores cambian (por botones del mando, teclas o el menú de mano).
signal reguladores_cambiados(regulacion_caudal: float, regulacion_abanico: float)
## Cambia la presión de aire de la pistola (bar). También sale por
## EventBus.presion_aire_cambiada para que paint/ la aplique.
signal presion_cambiada(presion_bar: float)
## Se muestra u oculta el cono de pulverización.
signal visualizacion_cono_cambiada(visible: bool)
## Se monta otra boquilla (mm). También sale por EventBus.boquilla_cambiada.
signal boquilla_cambiada(diametro_mm: float)
## El depósito se ha quedado sin pintura con el gatillo apretado (rutina de preparación): desde ahora sale solo aire.
signal deposito_vaciado

## Nombres de los reguladores que se pueden pedir con ajustar() o con la señal
## ajuste_pedido(parametro, pasos) de la fuente de entrada.
const AJUSTE_CAUDAL := &"caudal"
const AJUSTE_ABANICO := &"abanico"
const AJUSTE_PRESION := &"presion"
const AJUSTE_BOQUILLA := &"boquilla"

## Nombre del nodo opcional del modelo que se mueve con el gatillo.
const NODO_GATILLO := "Gatillo"

## Ficha técnica de la pistola. Al empezar una sesión se usa la que llega en
## EventBus.sesion_iniciada.
@export var ficha_pistola: FichaPistola
## Carrera del gatillo, rangos de los reguladores, vibración y alcance del rayo.
@export var ajustes: AjustesPistola
## Capas de física en las que están las piezas pintables: la capa 2, "piezas"
## (nombre en project.godot; pieces/ pone ahí la colisión de cada pieza).
@export_flags_3d_physics var capas_piezas: int = 2
## Mostrar el cono de pulverización (modo de aprendizaje).
@export var mostrar_cono: bool = true:
	set = establecer_cono_visible
## Ventana de tiempo para calcular la velocidad (s). Ver CalculadorVelocidad.
@export var ventana_velocidad_s: float = 0.05

@onready var _punta: Marker3D = $PuntaBoquilla
## null si el modelo no tiene gatillo animable (el actual es fijo).
@onready var _gatillo: Node3D = find_child(NODO_GATILLO, true, false) as Node3D
@onready var _cono: ConoPulverizacion = $PuntaBoquilla/Cono

var _fuente: Object = null
var _tiempo_s: float = 0.0
var _velocidad: CalculadorVelocidad
var _grabacion := GrabacionTelemetria.new()
var _grabando: bool = false
var _pulsado_anterior: bool = false
var _regulacion_caudal: float = 1.0
var _regulacion_abanico: float = 1.0
var _presion_bar: float = 0.0
## Boquilla montada (mm). 0 hasta que haya ficha (entonces, la de serie).
var _boquilla_mm: float = 0.0
## Rango de presión (bar): el de paint/ (data/ajustes_pintura/), que es quien la aplica.
var _ajustes_pintura: AjustesPintura = null
var _ultima: TelemetriaPistola = null
## false en examen: el cono no se puede encender (ni con la tecla C ni con el joystick).
var _ayudas_permitidas: bool = true
## Pausada (no sale pintura) por quien monta la escena: gafas quitadas, mando sin señal…
var _bloqueada: bool = false
## Tras una pausa o una recuperación no pinta hasta que se suelta el gatillo.
var _esperando_suelta: bool = false
var _nodo_rendimiento: Node = null
## Pintura que queda en el depósito (ml). Negativo = sin límite (la práctica rápida, el modo feria y el tutorial no piden
## la rutina: el equipo sale con pintura de sobra). Con la rutina de preparación, lo que el alumno ha mezclado.
var _deposito_ml: float = -1.0
## true si la pistola cuelga de su gancho en la mesa de preparación: no sale pintura aunque se apriete el gatillo.
var _colgada: bool = false
## Lo que cabe en el depósito (ml; de la preparación, EstadoRutina.capacidad_deposito_ml) y, con la mesa abierta, lo que se lleva vertido en él
## (ml; negativo = la barra enseña el depósito de la pistola): lo que enseña la barra de nivel.
var _capacidad_deposito_ml: float = 0.0
var _nivel_mesa_ml: float = -1.0
var _barra_nivel: BarraNivelDeposito = null


func _ready() -> void:
	if ajustes == null:
		ajustes = AjustesPistola.por_defecto()
	var errores := ajustes.validar()
	if not errores.is_empty():
		push_error("Pistola: ajustes incoherentes: " + " ".join(errores))
	_velocidad = CalculadorVelocidad.new(ventana_velocidad_s)
	_ajustes_pintura = AjustesPintura.por_defecto()
	reiniciar_reguladores()
	establecer_cono_visible(mostrar_cono)
	# La barra de nivel del depósito, pegada a la taza (en el sistema de la punta de la boquilla).
	_barra_nivel = BarraNivelDeposito.new(ajustes)
	_punta.add_child(_barra_nivel)
	EventBus.sesion_iniciada.connect(_al_iniciar_sesion)
	EventBus.sesion_terminada.connect(_al_terminar_sesion)
	EventBus.rutina_aplicada.connect(_al_aplicar_rutina)
	EventBus.deposito_rellenado.connect(func(ml: float, _viscosidad_s: float) -> void: rellenar_deposito(ml))


func _physics_process(delta: float) -> void:
	procesar_muestra(delta)


# --- Interfaz pública -------------------------------------------------------

## Cambia la ficha técnica (caudal máximo, abanico…).
func configurar(ficha: FichaPistola) -> void:
	ficha_pistola = ficha


## Objeto del que se lee el gatillo. Debe tener obtener_apertura_gatillo() -> float.
## Opcionalmente: vibrar(amplitud: float), señal ajuste_pedido(parametro, pasos)
## y señal visualizacion_cono_alternada(). Es el rig de xr/.
func establecer_fuente_entrada(fuente: Object) -> void:
	if _fuente != null and is_instance_valid(_fuente):
		if _fuente.has_signal(&"ajuste_pedido") and _fuente.is_connected(&"ajuste_pedido", ajustar):
			_fuente.disconnect(&"ajuste_pedido", ajustar)
		if _fuente.has_signal(&"visualizacion_cono_alternada") and _fuente.is_connected(&"visualizacion_cono_alternada", alternar_cono):
			_fuente.disconnect(&"visualizacion_cono_alternada", alternar_cono)
	_fuente = fuente
	if fuente == null:
		return
	if not fuente.has_method(&"obtener_apertura_gatillo"):
		push_error("Pistola: la fuente de entrada no tiene obtener_apertura_gatillo().")
	if fuente.has_signal(&"ajuste_pedido"):
		fuente.connect(&"ajuste_pedido", ajustar)
	if fuente.has_signal(&"visualizacion_cono_alternada"):
		fuente.connect(&"visualizacion_cono_alternada", alternar_cono)


## Mueve un regulador "pasos" posiciones (+ abre, − cierra).
## parametro: AJUSTE_CAUDAL, AJUSTE_ABANICO o AJUSTE_PRESION (más presión).
func ajustar(parametro: StringName, pasos: int) -> void:
	match parametro:
		AJUSTE_PRESION:
			establecer_presion(_presion_bar + pasos * ajustes.paso_presion_bar)
			return
		AJUSTE_BOQUILLA:
			var lista := boquillas_disponibles()
			if lista.is_empty():
				return
			var k := 0
			for j in lista.size():
				if absf(lista[j] - obtener_boquilla_mm()) < 0.05:
					k = j
			establecer_boquilla(lista[clampi(k + pasos, 0, lista.size() - 1)])
			return
		AJUSTE_CAUDAL:
			_regulacion_caudal = CalculosPistola.regular(_regulacion_caudal, pasos,
					ajustes.paso_regulacion_caudal, ajustes.regulacion_caudal_minima,
					ajustes.regulacion_caudal_maxima)
		AJUSTE_ABANICO:
			_regulacion_abanico = CalculosPistola.regular(_regulacion_abanico, pasos,
					ajustes.paso_regulacion_abanico, ajustes.regulacion_abanico_minima,
					ajustes.regulacion_abanico_maxima)
		_:
			push_warning("Pistola: regulador desconocido '%s'." % parametro)
			return
	_publicar_reguladores()


## Regulador de caudal: fracción del caudal máximo de la ficha (0–1).
func obtener_regulacion_caudal() -> float:
	return _regulacion_caudal


## Regulador de abanico: fracción de la anchura de abanico de la ficha (0–1).
func obtener_regulacion_abanico() -> float:
	return _regulacion_abanico


## Presión de aire (bar), recortada al rango de data/ajustes_pintura/. La aplica paint/
## (eficiencia, abanico, pulverizado seco, humedad y piel de naranja).
func establecer_presion(presion_bar: float) -> void:
	var nueva := snappedf(_ajustes_pintura.presion_admitida(presion_bar), 0.01) if _ajustes_pintura != null else presion_bar
	if is_equal_approx(nueva, _presion_bar):
		return
	_presion_bar = nueva
	_publicar_presion()


func obtener_presion_bar() -> float:
	return _presion_bar


## Boquillas que se pueden montar en esta pistola (mm; ficha de data/pistolas/).
func boquillas_disponibles() -> PackedFloat32Array:
	return ficha_pistola.boquillas() if ficha_pistola != null else PackedFloat32Array()


## Boquilla montada (mm): la elegida o, si no se ha elegido, la de serie de la ficha.
func obtener_boquilla_mm() -> float:
	if _boquilla_mm > 0.0:
		return _boquilla_mm
	return ficha_pistola.diametro_boquilla_mm if ficha_pistola != null else 0.0


## Monta otra boquilla (mm): cambia el caudal (más sección, más caudal). paint/ la
## recibe por EventBus.boquilla_cambiada (si no es adecuada para el producto, descuelga
## antes) y evaluation/ la apunta en el informe.
func establecer_boquilla(diametro_mm: float) -> void:
	if diametro_mm <= 0.0 or is_equal_approx(diametro_mm, obtener_boquilla_mm()) and _boquilla_mm > 0.0:
		return
	_boquilla_mm = diametro_mm
	_publicar_boquilla()


## Rango de la presión (bar): Vector2(mínima, máxima).
func rango_presion_bar() -> Vector2:
	if _ajustes_pintura == null:
		return Vector2(_presion_bar, _presion_bar)
	return Vector2(_ajustes_pintura.presion_minima_bar, _ajustes_pintura.presion_maxima_bar)


## Presión recomendada para esta pistola (bar; la de data/ajustes_pintura/).
func presion_recomendada_bar() -> float:
	return _ajustes_pintura.presion_recomendada_bar if _ajustes_pintura != null else _presion_bar


## Pomos de caudal y abanico y presión como al empezar (data/ajustes_pistola/ y
## data/ajustes_pintura/). Se mantienen de un intento al siguiente (el alumno los
## ajusta antes de pintar); quien monta la escena los reinicia al cambiar de alumno.
func reiniciar_reguladores() -> void:
	_regulacion_caudal = ajustes.regulacion_caudal_inicial
	_regulacion_abanico = ajustes.regulacion_abanico_inicial
	_publicar_reguladores()
	if _ajustes_pintura != null:
		_presion_bar = _ajustes_pintura.presion_admitida(_ajustes_pintura.presion_aire_bar)
		_publicar_presion()
	if ficha_pistola != null:
		_boquilla_mm = ficha_pistola.diametro_boquilla_mm
		_publicar_boquilla()


func establecer_cono_visible(visible_: bool) -> void:
	mostrar_cono = visible_ and _ayudas_permitidas
	if _cono != null:
		_cono.visible = mostrar_cono and not _colgada
	visualizacion_cono_cambiada.emit(mostrar_cono)


## Si se permiten las ayudas visuales (el cono). Con false (modo examen) el cono se
## apaga y no se puede volver a encender hasta que se permitan otra vez.
func establecer_ayudas_permitidas(permitidas: bool) -> void:
	_ayudas_permitidas = permitidas
	if not permitidas and mostrar_cono:
		establecer_cono_visible(false)


func ayudas_permitidas() -> bool:
	return _ayudas_permitidas


func alternar_cono() -> void:
	if not _ayudas_permitidas:
		return
	establecer_cono_visible(not mostrar_cono)


## Posición de la punta de la boquilla en coordenadas de la pistola (m): cuánto
## sobresale del punto por donde se sujeta.
func posicion_boquilla_local() -> Vector3:
	return _punta.position


## Olvida las posiciones anteriores para el cálculo de velocidad. Llamarlo
## cuando la pistola salta de sitio (cambio de mano, de modo…).
func reiniciar_seguimiento() -> void:
	if _velocidad != null:
		_velocidad.reiniciar()


## Depósito de la pistola (ml). Con un número negativo, sin límite. Con la rutina de preparación, la mezcla que ha hecho el
## alumno: con el gatillo apretado se gasta lo que sale y, al vaciarse, sale solo aire (la telemetría lleva sin_pintura).
func establecer_deposito_ml(ml: float) -> void:
	_deposito_ml = ml
	_actualizar_barra_nivel()


## Pintura que queda en el depósito (ml; negativo = sin límite).
func deposito_ml() -> float:
	return _deposito_ml


## Añade pintura al depósito (ml). Con un depósito sin límite no hace nada. Con capacidad conocida, no pasa de lleno.
func rellenar_deposito(ml: float) -> void:
	if _deposito_ml >= 0.0 and ml > 0.0:
		_deposito_ml += ml
		if _capacidad_deposito_ml > 0.0:
			_deposito_ml = minf(_deposito_ml, _capacidad_deposito_ml)
	_actualizar_barra_nivel()


## Con la mesa de preparación abierta, la barra de nivel enseña lo que se lleva vertido en el depósito (ml) con esa capacidad; con ml negativo
## vuelve a enseñar lo que lleva la pistola (al cerrar la mesa). No cambia la pintura que hay de verdad: esa llega al empezar a pintar.
func mostrar_nivel_mesa(ml: float, capacidad_ml: float) -> void:
	_nivel_mesa_ml = ml
	if ml >= 0.0 and capacidad_ml > 0.0:
		_capacidad_deposito_ml = capacidad_ml
	_actualizar_barra_nivel()


## La barra de nivel (para los tests).
func barra_nivel() -> BarraNivelDeposito:
	return _barra_nivel


func _actualizar_barra_nivel() -> void:
	if _barra_nivel == null:
		return
	if _nivel_mesa_ml >= 0.0:
		_barra_nivel.poner(_nivel_mesa_ml, _capacidad_deposito_ml)
	else:
		_barra_nivel.poner(_deposito_ml, _capacidad_deposito_ml)


## true si el depósito tiene límite y está vacío.
func deposito_vacio() -> bool:
	return _deposito_ml >= 0.0 and _deposito_ml <= 0.0


## Cuelga la pistola (true) o la devuelve a la mano (false): colgada no sale pintura. La mesa de preparación la cuelga de su
## gancho; el depósito y el reloj de la telemetría no se tocan.
func establecer_colgada(colgada: bool) -> void:
	_colgada = colgada
	if colgada:
		exigir_soltar_gatillo()
	# Colgada no se apunta a nada: el cono guía (con transparencia) no se dibuja. Vuelve a verse al cogerla, si estaba puesto.
	if _cono != null:
		_cono.visible = mostrar_cono and not colgada


func esta_colgada() -> bool:
	return _colgada


## Pausa (gafas quitadas, menú de pausa…): no sale pintura, el reloj de la sesión se
## para y no se publica ni se graba telemetría (el tiempo en pausa no cuenta, tampoco
## en examen). Al desbloquear, no pinta hasta que se suelte el gatillo: así no se
## dispara de golpe al volver de una pausa.
func establecer_bloqueada(bloqueada: bool) -> void:
	if _bloqueada and not bloqueada:
		exigir_soltar_gatillo()
		if _velocidad != null:
			# La mano se ha movido durante la pausa: sin esto saldría un pico de velocidad.
			_velocidad.reiniciar()
	_bloqueada = bloqueada


func esta_bloqueada() -> bool:
	return _bloqueada


## No sale pintura hasta que el gatillo se suelte del todo una vez.
func exigir_soltar_gatillo() -> void:
	_esperando_suelta = true


## Deja de medir y de publicar telemetría (mientras se recupera un intento guardado,
## la telemetría la repite core/robustez). true = suspendida.
func suspender(si: bool) -> void:
	set_physics_process(not si)


func esta_suspendida() -> bool:
	return not is_physics_processing()


## Sigue el reloj de la sesión desde tiempo_s (tras recuperar un intento, para que
## la telemetría nueva vaya detrás de la recuperada) y vuelve a publicar.
## No pinta hasta que se suelte el gatillo.
func continuar_desde(tiempo_s: float) -> void:
	_tiempo_s = tiempo_s
	if _velocidad != null:
		_velocidad.reiniciar()
	exigir_soltar_gatillo()
	suspender(false)


## Telemetría grabada desde que empezó la sesión actual (o la última).
func obtener_grabacion() -> GrabacionTelemetria:
	return _grabacion


## true entre sesion_iniciada y sesion_terminada.
func esta_grabando() -> bool:
	return _grabando


## Última muestra publicada (null si aún no hay ninguna).
func obtener_ultima_telemetria() -> TelemetriaPistola:
	return _ultima


## Calcula, publica y graba la muestra de este frame. Se llama sola en cada
## frame de física; es pública para poder probarla en los tests.
func procesar_muestra(delta: float) -> TelemetriaPistola:
	var inicio := Time.get_ticks_usec()
	if not _bloqueada:
		_tiempo_s += delta
	var apertura := _leer_apertura()
	_mover_gatillo(apertura)
	var base := _punta.global_transform.basis.orthonormalized()

	var m := TelemetriaPistola.new()
	m.tiempo_s = _tiempo_s
	m.posicion_boquilla_m = _punta.global_position
	m.direccion = -base.z
	m.eje_abanico = base.x
	m.velocidad_m_s = _velocidad.anadir(_tiempo_s, m.posicion_boquilla_m)
	m.apertura_gatillo = apertura
	m.gatillo_pulsado = CalculosPistola.sale_pintura(ajustes, apertura)
	m.caudal_ml_min = CalculosPistola.caudal_ml_min(ficha_pistola, ajustes, apertura, _regulacion_caudal,
			obtener_boquilla_mm())
	if _deposito_ml >= 0.0 and m.gatillo_pulsado and m.caudal_ml_min > 0.0 and not _bloqueada:
		_gastar_deposito(m, delta)
	m.regulacion_caudal = _regulacion_caudal
	m.regulacion_abanico = _regulacion_abanico
	m.anchura_abanico_m = CalculosPistola.anchura_abanico_m(ficha_pistola, _regulacion_abanico)
	m.alto_abanico_m = CalculosPistola.alto_abanico_m(ficha_pistola, _regulacion_abanico)
	_medir_superficie(m)

	if _bloqueada:
		# En pausa solo se mueve el cono; nada sale hacia paint/ ni evaluation/.
		_vibrar(0.0)
		_actualizar_cono(m)
		_ultima = m
		return m
	var inicio_bus := Time.get_ticks_usec()
	if m.gatillo_pulsado != _pulsado_anterior:
		_pulsado_anterior = m.gatillo_pulsado
		EventBus.gatillo_cambiado.emit(m.gatillo_pulsado, m)
	# Cada receptor (paint/, evaluation/, ui/…) se mide por separado: si uno se pasa de
	# tiempo, la línea del tirón dice cuál (docs/rendimiento.md). La muestra es nueva en
	# cada frame y gun/ no la vuelve a tocar: los receptores pueden quedársela sin copiarla.
	var rendimiento := _rendimiento()
	if rendimiento != null:
		rendimiento.emitir_midiendo(EventBus.telemetria_pistola_actualizada, m, "telemetría")
	else:
		EventBus.telemetria_pistola_actualizada.emit(m)
	var fin_bus := Time.get_ticks_usec()
	if _grabando:
		_grabacion.anadir(m)

	_vibrar(apertura)
	_actualizar_cono(m)
	_ultima = m
	if rendimiento != null:
		rendimiento.anotar_ms("pistola", (Time.get_ticks_usec() - inicio - (fin_bus - inicio_bus)) / 1000.0)
	return m


# --- Interno ----------------------------------------------------------------

## Con depósito limitado: lo que sale este fotograma se resta; si no queda, sale solo aire.
func _gastar_deposito(m: TelemetriaPistola, delta: float) -> void:
	var sale_ml := m.caudal_ml_min / 60.0 * delta
	if _deposito_ml <= 0.0:
		m.caudal_ml_min = 0.0
		m.sin_pintura = true
		return
	if sale_ml >= _deposito_ml:
		# Lo último que queda: el fotograma sale con la fracción que cabe y el depósito se vacía.
		m.caudal_ml_min *= _deposito_ml / sale_ml
		_deposito_ml = 0.0
		deposito_vaciado.emit()
	else:
		_deposito_ml -= sale_ml
	_actualizar_barra_nivel()


func _al_aplicar_rutina(estado: EstadoRutina) -> void:
	if estado == null or not estado.pedida:
		_deposito_ml = -1.0
		_capacidad_deposito_ml = 0.0
	else:
		_deposito_ml = estado.deposito_ml
		_capacidad_deposito_ml = estado.capacidad_deposito_ml
	_nivel_mesa_ml = -1.0
	_actualizar_barra_nivel()


func _al_iniciar_sesion(_id_sesion: String, _ficha_pieza: FichaPieza, _ficha_producto: FichaProducto, ficha: FichaPistola) -> void:
	if ficha != null:
		configurar(ficha)
	_tiempo_s = 0.0
	_velocidad.reiniciar()
	_pulsado_anterior = false
	# Los pomos no se tocan (el alumno los ajusta antes de pintar), pero paint/ empieza
	# cada práctica con su presión por defecto: se le recuerda la de la pistola cuando
	# todos han recibido sesion_iniciada.
	_publicar_presion.call_deferred()
	_publicar_boquilla.call_deferred()
	_publicar_reguladores.call_deferred()
	# Grabación nueva: quien tenga la anterior la conserva intacta.
	_grabacion = GrabacionTelemetria.new()
	_grabando = true


func _al_terminar_sesion(_id_sesion: String, _motivo: StringName) -> void:
	_grabando = false


func _publicar_reguladores() -> void:
	reguladores_cambiados.emit(_regulacion_caudal, _regulacion_abanico)
	if is_inside_tree():
		EventBus.reguladores_cambiados.emit(_regulacion_caudal, _regulacion_abanico)


func _publicar_boquilla() -> void:
	var diametro := obtener_boquilla_mm()
	boquilla_cambiada.emit(diametro)
	if is_inside_tree() and diametro > 0.0:
		EventBus.boquilla_cambiada.emit(diametro)


func _publicar_presion() -> void:
	presion_cambiada.emit(_presion_bar)
	if is_inside_tree():
		EventBus.presion_aire_cambiada.emit(_presion_bar)


func _leer_apertura() -> float:
	if _fuente == null or not is_instance_valid(_fuente):
		return 0.0
	var apertura := clampf(float(_fuente.call(&"obtener_apertura_gatillo")), 0.0, 1.0)
	if _esperando_suelta:
		if apertura <= 0.0:
			_esperando_suelta = false
		return 0.0
	return 0.0 if _bloqueada or _colgada else apertura


## Autoload Rendimiento (null en los tests sin árbol).
func _rendimiento() -> Node:
	if _nodo_rendimiento == null and is_inside_tree():
		_nodo_rendimiento = get_node_or_null(^"/root/Rendimiento")
	return _nodo_rendimiento


## Un único rayo por el eje de la boquilla contra las capas de piezas.
func _medir_superficie(m: TelemetriaPistola) -> void:
	if not is_inside_tree():
		return
	var espacio := get_world_3d().direct_space_state
	if espacio == null:
		return
	var destino := m.posicion_boquilla_m + m.direccion * ajustes.alcance_rayo_m
	var consulta := PhysicsRayQueryParameters3D.create(m.posicion_boquilla_m, destino, capas_piezas)
	var impacto := espacio.intersect_ray(consulta)
	if impacto.is_empty():
		return
	m.apunta_a_pieza = true
	m.punto_impacto_m = impacto["position"]
	m.normal_superficie = impacto["normal"]
	m.distancia_superficie_m = m.posicion_boquilla_m.distance_to(m.punto_impacto_m)
	m.angulo_normal_grados = CalculosPistola.angulo_con_normal_grados(m.direccion, m.normal_superficie)


## Gira el nodo "Gatillo" del modelo, si lo hay, según la apertura (0–1).
func _mover_gatillo(apertura: float) -> void:
	if _gatillo != null:
		_gatillo.rotation.x = deg_to_rad(ajustes.giro_gatillo_grados) * apertura


func _vibrar(apertura: float) -> void:
	if _fuente != null and is_instance_valid(_fuente) and _fuente.has_method(&"vibrar"):
		_fuente.call(&"vibrar", CalculosPistola.amplitud_vibracion(ajustes, apertura))


func _actualizar_cono(m: TelemetriaPistola) -> void:
	if not mostrar_cono or ficha_pistola == null or ficha_pistola.distancia_referencia_m <= 0.0:
		return
	# Semiejes por metro de distancia (el abanico crece en línea recta).
	var por_metro := 0.5 / ficha_pistola.distancia_referencia_m
	var longitud := m.distancia_superficie_m if m.apunta_a_pieza else -1.0
	_cono.actualizar(m.anchura_abanico_m * por_metro, m.alto_abanico_m * por_metro, longitud, m.apertura_gatillo)
