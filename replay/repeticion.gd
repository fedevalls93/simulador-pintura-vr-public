class_name Repeticion
extends Node3D
## Repetición de prácticas: graba cada práctica, guarda la grabación junto al
## informe del alumno y la reproduce en la cabina (pistola y pintura) con pausa,
## velocidad y saltos. Interfaz pública de replay/ (ver replay/README.md).
##
## Va en la escena principal (core/principal.tscn), está en el grupo "repeticion"
## (Repeticion.buscar(arbol)) y funciona sola:
##   - Escucha en EventBus: sesion_iniciada, telemetria_pistola_actualizada y
##     sesion_terminada (graba lo mismo que pinta paint/), evaluacion_lista (añade los
##     defectos y guarda la grabación junto al informe), pieza_seleccionada (cierra).
##   - Escucha GestorSesion.estado_cambiado: cualquier cambio de fase cierra la
##     repetición. Solo se abre en el menú o en resultados (nunca pintando).
##
## Al reproducir pone en el sitio de la pieza una copia con su propia
## SuperficiePintable de paint/ (sin bus) y la pinta con la telemetría grabada, y
## oculta la pieza del caballete (se vuelve a ver al cerrar, con su pintura y su
## mapa de espesor intactos). La pistola de la repetición es una FantasmaPistola.
## Los controles (VR y panel del profesor) son PanelRepeticion (replay/ui/).

## Se ha abierto una repetición.
signal abierta(grabacion: GrabacionRepeticion)
## Se ha cerrado la repetición (la pieza del caballete vuelve a verse).
signal cerrada
## La reproducción se ha parado sola en el momento del defecto k (orden del informe).
signal marca_alcanzada(indice: int)
## Se ha guardado la grabación de una práctica junto a su informe.
signal grabacion_guardada(ruta: String)

const GRUPO := &"repeticion"
## Muestras que se pintan seguidas antes de mirar el reloj al repintar.
const BLOQUE_PINTURA := 8
## Fases de GestorSesion en las que se puede abrir una repetición.
const ESTADOS_PERMITIDOS: Array[StringName] = [&"menu", &"resultados"]
## Carril de TareaSegundoPlano de las grabaciones que se guardan (una tras otra).
const CARRIL_GUARDADO := "repeticion_guardar"

## Ajustes de la repetición. Si se deja vacío, los de data/repeticion/por_defecto.tres.
@export var ajustes: AjustesRepeticion
## Guardar la grabación junto al informe del alumno al terminar cada práctica.
@export var guardar_grabaciones: bool = true

## El reloj de la repetición (pausa, velocidad, saltos). La interfaz lo lee.
var reproductor: ReproductorRepeticion = ReproductorRepeticion.new()
## Graba la práctica en curso.
var grabador: GrabadorRepeticion = GrabadorRepeticion.new()
## Grabación que se está viendo (null si no hay repetición abierta).
var grabacion: GrabacionRepeticion = null
## Ruta de la última grabación guardada ("" si ninguna).
var ultima_ruta_guardada: String = ""
## Explicación si la repetición no puede enseñar algo (p. ej. falta la ficha de la pieza).
var aviso: String = ""

var _bus: Node = null
var _gestor: Node = null
var _abierta: bool = false
var _pieza: MeshInstance3D = null
var _superficie: SuperficiePintable = null
var _pistola: FantasmaPistola = null
var _marca: MeshInstance3D = null
var _piezas_ocultas: Array[Node3D] = []


## La Repeticion de la escena (null si no hay ninguna).
static func buscar(arbol: SceneTree) -> Repeticion:
	if arbol == null:
		return null
	return arbol.get_first_node_in_group(GRUPO) as Repeticion


func _enter_tree() -> void:
	add_to_group(GRUPO)
	# Antes de _ready: la interfaz puede crear sus controles antes de que este nodo esté listo.
	if ajustes == null:
		ajustes = AjustesRepeticion.por_defecto()


func _ready() -> void:
	if ajustes == null:
		ajustes = AjustesRepeticion.por_defecto()
	for error in ajustes.validar():
		push_error("Repeticion: ajustes incorrectos: %s" % error)
	reproductor.pintura_reiniciada.connect(_al_reiniciar_pintura)
	reproductor.marca_alcanzada.connect(_al_alcanzar_marca)
	_bus = get_node_or_null(^"/root/EventBus")
	if _bus != null:
		_bus.connect(&"sesion_iniciada", _al_iniciar_sesion)
		_bus.connect(&"telemetria_pistola_actualizada", _al_recibir_telemetria)
		_bus.connect(&"secado_adelantado", grabador.anadir_secado)
		_bus.connect(&"sesion_terminada", _al_terminar_sesion)
		_bus.connect(&"evaluacion_lista", _al_recibir_evaluacion)
		_bus.connect(&"pieza_seleccionada", _al_seleccionar_pieza)
	else:
		push_warning("Repeticion: no está el autoload EventBus; no se grabará nada.")
	_gestor = get_node_or_null(^"/root/GestorSesion")
	if _gestor != null:
		_gestor.connect(&"estado_cambiado", _al_cambiar_estado)


func _exit_tree() -> void:
	cerrar()


func _process(delta: float) -> void:
	avanzar(delta)


# --- Abrir y cerrar ---------------------------------------------------------------

## true si ahora se puede abrir una repetición (en el menú o en resultados).
func puede_abrir() -> bool:
	return _gestor == null or ESTADOS_PERMITIDOS.has(StringName(_gestor.get(&"estado")))


func esta_abierta() -> bool:
	return _abierta


## Abre una grabación desde el principio, en pausa. false si no se puede.
func abrir(nueva: GrabacionRepeticion) -> bool:
	if nueva == null or nueva.esta_vacia() or not puede_abrir() or not is_inside_tree():
		return false
	cerrar()
	grabacion = nueva
	aviso = ""
	_preparar_pieza(nueva)
	_preparar_pistola(nueva)
	_preparar_marca()
	_abierta = true
	reproductor.cargar(nueva)
	reproductor.establecer_velocidad(ajustes.velocidad_inicial)
	_actualizar_escena()
	abierta.emit(nueva)
	return true


## Abre una grabación guardada (fichero .repeticion). false si no se puede.
func abrir_fichero(ruta: String) -> bool:
	return abrir(GrabacionRepeticion.cargar(ruta))


## Abre la repetición de un resultado (la práctica que se acaba de evaluar o una
## guardada junto a su informe). Sin indice_marca empieza a reproducir desde el
## principio; con él, va a ese defecto (ver ir_a_marca). false si no hay grabación.
func abrir_resultado(resultado: ResultadoEvaluacion, indice_marca: int = -1) -> bool:
	if resultado == null:
		return false
	var g := grabacion if _abierta and grabacion != null and grabacion.id_sesion == resultado.id_sesion \
			else grabacion_de_resultado(resultado)
	if g == null:
		return false
	if not _abierta or g != grabacion:
		if not abrir(g):
			return false
	if indice_marca >= 0:
		return ir_a_marca(indice_marca)
	reproductor.reproducir()
	return true


## true si hay grabación para ese resultado (en memoria o junto a su informe).
func hay_grabacion_de(resultado: ResultadoEvaluacion) -> bool:
	if resultado == null:
		return false
	if grabador.ultima != null and grabador.ultima.id_sesion == resultado.id_sesion:
		return not grabador.ultima.esta_vacia()
	return FileAccess.file_exists(_ruta_de_resultado(resultado))


## La grabación de un resultado: la de la última práctica si es esa (con sus
## defectos) o la guardada junto a su informe. null si no hay.
func grabacion_de_resultado(resultado: ResultadoEvaluacion) -> GrabacionRepeticion:
	if resultado == null:
		return null
	var ultima := grabador.ultima
	if ultima != null and ultima.id_sesion == resultado.id_sesion:
		if ultima.nota < 0.0:
			ultima.anadir_resultado(resultado)
		return ultima
	var ruta := _ruta_de_resultado(resultado)
	if ruta.is_empty() or not FileAccess.file_exists(ruta):
		return null
	return GrabacionRepeticion.cargar(ruta)


## Cierra la repetición: quita la pieza y la pistola de la repetición y vuelve a
## enseñar la pieza del caballete.
func cerrar() -> void:
	if not _abierta:
		return
	_abierta = false
	_mostrar_piezas_reales()
	if _pieza != null and is_instance_valid(_pieza):
		# Se sueltan antes los materiales: si el material de acabado de paint/ se
		# libera con la malla aún apuntándolo, el render avisa de un material nulo.
		for superficie in _pieza.get_surface_override_material_count():
			_pieza.set_surface_override_material(superficie, null)
	for nodo: Node in [_pieza, _pistola, _marca]:
		if nodo != null and is_instance_valid(nodo):
			nodo.queue_free()
	_pieza = null
	_superficie = null
	_pistola = null
	_marca = null
	grabacion = null
	aviso = ""
	reproductor.cargar(null)
	cerrada.emit()


# --- Controles (los usa la interfaz) ----------------------------------------------------

func reproducir() -> void:
	reproductor.reproducir()


func pausar() -> void:
	reproductor.pausar()


func alternar() -> void:
	reproductor.alternar()


func saltar_a(t: float) -> void:
	reproductor.saltar_a(t)
	_actualizar_escena()


func saltar(desplazamiento_s: float) -> void:
	reproductor.saltar(desplazamiento_s)
	_actualizar_escena()


func establecer_velocidad(velocidad: float) -> void:
	reproductor.establecer_velocidad(velocidad)


## Va al defecto k (orden del informe): empieza unos segundos antes y se para en el
## momento en que se produjo (ajustes), y lo señala sobre la pieza. false si no se
## sabe cuándo se produjo.
func ir_a_marca(k: int) -> bool:
	if not _abierta:
		return false
	var ok := reproductor.ir_a_marca(k, ajustes.antelacion_defecto_s, ajustes.pausar_en_defecto)
	if ok:
		_mostrar_marca(k)
		_actualizar_escena()
	return ok


## Un frame de la repetición: avanza el reloj, pinta lo que falte (con el tope de
## tiempo de los ajustes) y recoloca la pistola. Lo llama _process; los tests, a mano.
func avanzar(delta: float) -> void:
	if not _abierta:
		return
	reproductor.avanzar(delta)
	_pintar_pendientes(ajustes.presupuesto_reconstruccion_ms)
	_actualizar_escena()


## Pinta ya todo lo que falte, sin tope de tiempo (tests y capturas).
func completar_pintura() -> void:
	if _abierta:
		_pintar_pendientes(INF)
		_actualizar_escena()


# --- Acceso para tests y para quien monte la escena ------------------------------------

func pieza_repeticion() -> MeshInstance3D:
	return _pieza


func superficie_repeticion() -> SuperficiePintable:
	return _superficie


func pistola_repeticion() -> FantasmaPistola:
	return _pistola


func marca_defecto() -> MeshInstance3D:
	return _marca


# --- Interno: escena de la repetición -----------------------------------------------------

func _preparar_pieza(g: GrabacionRepeticion) -> void:
	var ficha := cargar_ficha(Fichas.CARPETA_PIEZAS, g.pieza_id) as FichaPieza
	var producto := cargar_ficha(Fichas.CARPETA_PRODUCTOS, g.producto_id) as FichaProducto
	var pistola := cargar_ficha(Fichas.CARPETA_PISTOLAS, g.pistola_id) as FichaPistola
	if ficha == null or producto == null or pistola == null:
		aviso = "No se encuentran las fichas de esta práctica: se ve la pistola, pero no la pintura."
		return
	var real := _pieza_real(ficha.id)
	var malla: Mesh = null
	if real != null and real.obtener_malla() != null:
		malla = real.obtener_malla().mesh
	else:
		malla = _generar_malla(ficha)
	var transformacion := Transform3D.IDENTITY
	if g.tiene_transformacion_pieza:
		transformacion = g.transformacion_pieza
	elif real != null and real.obtener_malla() != null:
		transformacion = real.obtener_malla().global_transform
	else:
		malla = null
	if malla == null:
		aviso = "No se puede colocar la pieza de esta práctica: se ve la pistola, pero no la pintura."
		return
	_pieza = MeshInstance3D.new()
	_pieza.name = "PiezaRepeticion"
	_pieza.mesh = malla
	for superficie in malla.get_surface_count():
		_pieza.set_surface_override_material(superficie, PiezaMontada.MATERIAL_CHAPA)
	add_child(_pieza)
	_pieza.global_transform = transformacion
	_superficie = SuperficiePintable.new()
	_superficie.name = "SuperficiePintable"
	_superficie.escuchar_bus = false
	_pieza.add_child(_superficie)
	# Copia de la ficha con un mapa más pequeño si hace falta (ajustes de la repetición).
	var ficha_repeticion := ficha.duplicate() as FichaPieza
	ficha_repeticion.resolucion_mapa_espesor = mini(ficha.resolucion_mapa_espesor, ajustes.resolucion_maxima_mapa)
	if not _superficie.inicializar(ficha_repeticion, producto, pistola, _pieza):
		aviso = "No se ha podido preparar la pintura de la repetición."
		_superficie.queue_free()
		_superficie = null
	_ocultar_piezas_reales()


func _preparar_pistola(g: GrabacionRepeticion) -> void:
	_pistola = FantasmaPistola.new()
	_pistola.configurar(cargar_ficha(Fichas.CARPETA_PISTOLAS, g.pistola_id) as FichaPistola,
			ajustes.color_pistola, ajustes.mostrar_cono)
	add_child(_pistola)


func _preparar_marca() -> void:
	_marca = MeshInstance3D.new()
	_marca.name = "MarcaDefecto"
	var toro := TorusMesh.new()
	toro.outer_radius = ajustes.radio_marca_defecto_m
	toro.inner_radius = ajustes.radio_marca_defecto_m * 0.75
	toro.rings = 48
	toro.ring_segments = 8
	_marca.mesh = toro
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = ajustes.color_marca_defecto
	# Se ve aunque la pintura o la pistola estén delante.
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = 1
	_marca.material_override = material
	_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marca.visible = false
	add_child(_marca)


## Pone el anillo en el sitio del defecto k: su punto de la pieza (del mapa de la
## evaluación) o, si no se conoce, donde apuntaba la pistola en ese momento.
func _mostrar_marca(k: int) -> void:
	if _marca == null or grabacion == null or k < 0 or k >= grabacion.marcas.size():
		return
	var marca: Dictionary = grabacion.marcas[k]
	var m := grabacion.muestra_en(grabacion.momento_marca(k))
	var punto := Vector3.ZERO
	if marca.get("posicion_m") is Vector3:
		punto = marca["posicion_m"]
	elif m != null and m.apunta_a_pieza:
		punto = m.punto_impacto_m
	else:
		_marca.visible = false
		return
	var normal := Vector3.ZERO
	if m != null and m.apunta_a_pieza:
		normal = m.normal_superficie
	if normal.length_squared() < 0.5:
		normal = _pieza.global_basis.z if _pieza != null else Vector3.BACK
	var y := normal.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.99 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	_marca.global_transform = Transform3D(Basis(x, y, z), punto + y * 0.003)
	_marca.visible = true


func _actualizar_escena() -> void:
	if _abierta and _pistola != null:
		_pistola.colocar(reproductor.muestra_actual())


## Pinta en la pieza de la repetición las muestras que faltan, hasta el tope de tiempo
## (siempre al menos un bloque, para que avance aunque el frame vaya justo).
func _pintar_pendientes(presupuesto_ms: float) -> void:
	if reproductor.pendientes() == 0:
		return
	if _superficie == null or not _superficie.esta_lista():
		# Sin pintura (faltan fichas): solo se mueve la pistola.
		reproductor.tomar_pendientes(reproductor.pendientes())
		return
	var sin_tope := is_inf(presupuesto_ms)
	var limite_us := Time.get_ticks_usec() + (0 if sin_tope else int(presupuesto_ms * 1000.0))
	while reproductor.pendientes() > 0:
		var rango := reproductor.tomar_pendientes(BLOQUE_PINTURA)
		for i in range(rango.x, rango.y):
			_superficie.depositar(grabacion.telemetria.muestra(i))
			var secado := grabacion.secado_tras(i + 1)
			if secado > 0.0:
				_superficie.adelantar_secado(secado)
		if not sin_tope and Time.get_ticks_usec() >= limite_us:
			break


func _al_alcanzar_marca(k: int) -> void:
	marca_alcanzada.emit(k)


## Cualquier cambio de fase (empezar a pintar, volver al menú…) cierra la repetición.
func _al_cambiar_estado(_estado: StringName) -> void:
	cerrar()


## Elegir otra pieza en el menú también: el alumno tiene que verla en el caballete.
func _al_seleccionar_pieza(_ficha: FichaPieza) -> void:
	cerrar()


func _al_reiniciar_pintura() -> void:
	if _superficie != null and _superficie.esta_lista():
		_superficie.reiniciar()


## Oculta las piezas del caballete mientras se ve la repetición (la de la repetición
## está en el mismo sitio).
func _ocultar_piezas_reales() -> void:
	if _pieza == null:
		return
	for nodo in get_tree().get_nodes_in_group(PiezaMontada.GRUPO):
		var pieza := nodo as Node3D
		if pieza != null and pieza.visible:
			pieza.visible = false
			_piezas_ocultas.append(pieza)


func _mostrar_piezas_reales() -> void:
	for pieza in _piezas_ocultas:
		if is_instance_valid(pieza):
			pieza.visible = true
	_piezas_ocultas.clear()


## Pieza del caballete con esa ficha (null si no hay).
func _pieza_real(pieza_id: String) -> PiezaMontada:
	if not is_inside_tree():
		return null
	for nodo in get_tree().get_nodes_in_group(PiezaMontada.GRUPO):
		var pieza := nodo as PiezaMontada
		if pieza != null and pieza.is_inside_tree() and pieza.ficha != null and pieza.ficha.id == pieza_id:
			return pieza
	return null


## Malla de la pieza construida por pieces/ (sin añadirla a la escena).
static func _generar_malla(ficha: FichaPieza) -> Mesh:
	if ficha.origen == "procedural":
		var generada := CatalogoPiezas.generar(ficha)
		return generada.malla if generada != null else null
	var pieza := CatalogoPiezas.crear(ficha)
	if pieza == null:
		return null
	var malla: Mesh = pieza.obtener_malla().mesh if pieza.obtener_malla() != null else null
	pieza.free()
	return malla


## Ficha de data/ por su id, o null sin avisar si no existe (grabaciones antiguas).
static func cargar_ficha(carpeta: String, id: String) -> Resource:
	if id.is_empty() or not ResourceLoader.exists(Fichas.ruta(carpeta, id)):
		return null
	return load(Fichas.ruta(carpeta, id))


static func _ruta_de_resultado(resultado: ResultadoEvaluacion) -> String:
	if resultado.rutas_informe.has("repeticion"):
		return str(resultado.rutas_informe["repeticion"])
	return GrabacionRepeticion.ruta_junto_a_informe(str(resultado.rutas_informe.get("json", "")))


# --- Interno: grabación (EventBus) ---------------------------------------------------------

func _al_iniciar_sesion(id_sesion: String, ficha_pieza: FichaPieza, ficha_producto: FichaProducto,
		ficha_pistola: FichaPistola) -> void:
	cerrar()
	var alumno := str(_gestor.get(&"alumno")) if _gestor != null else ""
	var modo := str(_gestor.get(&"modo")) if _gestor != null else ""
	grabador.iniciar(id_sesion, ficha_pieza, ficha_producto, ficha_pistola, alumno, modo)


func _al_recibir_telemetria(telemetria: TelemetriaPistola) -> void:
	grabador.anadir(telemetria)


func _al_terminar_sesion(id_sesion: String, motivo: StringName) -> void:
	if grabador.esta_grabando() and grabador.actual.id_sesion == id_sesion:
		# La pieza no se mueve mientras se pinta: su sitio al acabar es el de toda la práctica.
		var real := _pieza_real(grabador.actual.pieza_id)
		if real != null and real.obtener_malla() != null:
			grabador.fijar_transformacion_pieza(real.obtener_malla().global_transform)
	grabador.terminar(id_sesion, motivo)


func _al_recibir_evaluacion(resultado: ResultadoEvaluacion) -> void:
	var g := grabador.al_evaluar(resultado)
	if g == null or not guardar_grabaciones:
		return
	var ruta_informe := str(resultado.rutas_informe.get("json", ""))
	if ruta_informe.is_empty():
		# Sin informe guardado (p. ej. exportar desactivado): la grabación queda en memoria.
		return
	var ruta := GrabacionRepeticion.ruta_junto_a_informe(ruta_informe)
	# Juntar, comprimir y escribir la grabación de una práctica larga son decenas de ms:
	# en otro hilo (antes era un tirón al salir la nota). La ruta se apunta ya; si falla,
	# se quita.
	ultima_ruta_guardada = ruta
	resultado.rutas_informe["repeticion"] = ruta
	var tarea := TareaSegundoPlano.lanzar(g.trabajo_guardar(ruta), "repetición: guardar", CARRIL_GUARDADO)
	tarea.terminada.connect(_al_guardar.bind(ruta, resultado))


## Espera (bloqueando) a que se escriban las grabaciones pendientes. Tests y cierre.
static func esperar_guardados() -> void:
	TareaSegundoPlano.esperar_todas()


func _al_guardar(error: Variant, ruta: String, resultado: ResultadoEvaluacion) -> void:
	if error == null or int(error) != OK:
		push_error("Repeticion: no se pudo guardar la grabación en '%s' (%s)." % [ruta,
				error_string(int(error)) if error != null else "error en el hilo"])
		if ultima_ruta_guardada == ruta:
			ultima_ruta_guardada = ""
		if str(resultado.rutas_informe.get("repeticion", "")) == ruta:
			resultado.rutas_informe.erase("repeticion")
		return
	grabacion_guardada.emit(ruta)
