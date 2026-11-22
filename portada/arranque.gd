class_name Arranque
extends Node
## Escena de arranque del simulador (run/main_scene): enseña la portada y lleva a donde
## se elija en el menú principal, con fundido a negro entre medias.
##
##   portada ──Práctica────────> core/principal.tscn (menú de la práctica: alumno, pieza…)
##           ──Práctica rápida─> core/principal.tscn, con alumno "Invitado", la pieza y el
##                               modo de data/portada/ y la cuenta atrás ya en marcha
##           ──Tutorial────────> core/principal.tscn: pide el nombre y entra en el tutorial
##           ──Repetir sesiones> core/principal.tscn: lista de prácticas grabadas
##           ──Profesor────────> abre la ventana del profesor (PC) sin salir de la portada
##           ──Salir───────────> cierra el programa
##           ──modo feria──────> core/principal.tscn en modo feria (feria/): se entra desde la opción
##                               «Modo feria» del menú (con confirmación), desde el panel del
##                               profesor o, con gafas, manteniendo la combinación de botones
##                               en la portada; el modo se recuerda y, al reiniciar, arranca directo
##                               en feria (la portada solo se ve un instante). Se sale desde el
##                               panel del profesor o con la combinación de botones.
##   cualquier escena ──EventBus.menu_principal_pedido──> portada
##
## Mientras se ve la portada, la escena de la práctica se va cargando en segundo plano.
## Ajustes del jugador: AjustesJugador.compartidos() (los mismos que el menú de pausa);
## la práctica (core/principal) aplica la mano dominante y la estatura.

## Ha cambiado lo que se ve: &"portada", &"practica", &"practica_rapida", &"tutorial"…
signal destino_cambiado(destino: StringName)

const ESCENA_PORTADA := "res://portada/portada.tscn"
const DESTINO_PORTADA := &"portada"
## Destino especial: la escena de la práctica en modo feria (feria/).
const DESTINO_FERIA := &"feria"

var configuracion: ConfiguracionPortada = null
var ajustes: AjustesJugador = null
## Lo que recuerda el modo feria (activo, visitantes de hoy, mejor nota). Los tests ponen uno propio.
var estado_feria: EstadoFeria = null
var configuracion_feria: ConfiguracionFeria = null
## Lo que se ve ahora (la portada u otra escena) y su nombre.
var escena_actual: Node = null
var destino: StringName = &""
## La ventana del profesor abierta desde la portada (null si no).
var panel_profesor: Window = null
## true mientras cambia de escena (no atiende otra petición).
var ocupado: bool = false
var fundido: Fundido = null

var _cargando: Dictionary = {}
## Combinación de botones mantenida, en la portada, para entrar en el modo feria (gafas y PC).
var _entrada_feria_vr: CombinacionSalida = null
var _entrada_feria_pc: CombinacionSalida = null


func _ready() -> void:
	if configuracion == null:
		configuracion = ConfiguracionPortada.por_defecto()
	if ajustes == null:
		ajustes = AjustesJugador.compartidos()
	ajustes.aplicar_volumen()
	if DisplayServer.get_name() != "headless" and not OS.has_feature("android"):
		DisplayServer.window_set_title(configuracion.nombre_completo())
	fundido = Fundido.new()
	fundido.name = "Fundido"
	add_child(fundido)
	EventBus.menu_principal_pedido.connect(_al_pedir_menu_principal)
	if estado_feria == null:
		estado_feria = EstadoFeria.compartido()
	if configuracion_feria == null:
		configuracion_feria = ConfiguracionFeria.por_defecto()
	_entrada_feria_vr = CombinacionSalida.para_gafas(configuracion_feria)
	_entrada_feria_pc = CombinacionSalida.para_escritorio(configuracion_feria)
	EventBus.feria_pedida.connect(_al_pedir_feria)
	_mostrar_portada()
	ajustes.publicar()
	# Si el modo feria estaba activo (la app se ha cerrado o colgado), arranca directo en feria.
	if estado_feria.activo:
		ir_a.call_deferred(DESTINO_FERIA)
	if configuracion.duracion_fundido_s > 0.0:
		fundido.opacidad = 1.0
		fundido.fundir(0.0, configuracion.duracion_fundido_s * 2.0)


## En la portada, mantener la combinación de botones entra en el modo feria (el profesor, con las
## gafas, sin ir al PC). En el modo feria la combinación la vigila el propio modo.
func _process(delta: float) -> void:
	var portada := escena_actual as Portada
	if portada == null or ocupado or estado_feria.activo:
		_entrada_feria_vr.reiniciar()
		_entrada_feria_pc.reiniciar()
		return
	var izquierdo: XRController3D = null
	var derecho: XRController3D = null
	if portada.rig != null:
		izquierdo = portada.rig.obtener_mando(MapaControles.MANO_IZQUIERDA)
		derecho = portada.rig.obtener_mando(MapaControles.MANO_DERECHA)
	var completada := _entrada_feria_vr.actualizar(LectorBotones.leer(_entrada_feria_vr.botones, izquierdo, derecho), delta)
	completada = _entrada_feria_pc.actualizar(LectorBotones.leer(_entrada_feria_pc.botones, null, null), delta) or completada
	if completada:
		portada.avisar("Entrando en el modo feria…")
		alternar_feria(true)


## Una carga en segundo plano que se queda sin recoger sigue trabajando en otro hilo
## después de que el arranque se haya ido (y puede tocar el árbol desde allí): se recoge.
func _exit_tree() -> void:
	for ruta: String in _cargando.keys():
		ResourceLoader.load_threaded_get(ruta)
	_cargando.clear()


## Va a un destino del menú. Devuelve false si no se puede ahora (o no existe).
func ir_a(id: StringName) -> bool:
	if ocupado:
		return false
	match id:
		OpcionesMenuPrincipal.PROFESOR:
			return abrir_panel_profesor()
		OpcionesMenuPrincipal.SALIR:
			ocupado = true
			await fundido.fundir(1.0, configuracion.duracion_fundido_s)
			get_tree().quit()
			return true
		DESTINO_PORTADA:
			ocupado = true
			await fundido.fundir(1.0, configuracion.duracion_fundido_s)
			_mostrar_portada()
			await fundido.fundir(0.0, configuracion.duracion_fundido_s)
			ocupado = false
			return true
	var ruta := configuracion.escena_practica if id == DESTINO_FERIA else OpcionesMenuPrincipal.escena_de(configuracion, id)
	if not OpcionesMenuPrincipal.escena_existe(ruta):
		push_warning("Arranque: la opción '%s' no tiene escena todavía ('%s')." % [id, ruta])
		_devolver_a_la_portada()
		return false
	ocupado = true
	await fundido.fundir(1.0, configuracion.duracion_fundido_s)
	var paquete := _cargar(ruta)
	if paquete == null:
		push_error("Arranque: no se pudo cargar '%s'." % ruta)
		await fundido.fundir(0.0, configuracion.duracion_fundido_s)
		_devolver_a_la_portada()
		ocupado = false
		return false
	_cerrar_panel_profesor()
	_preparar_sesion(id)
	_poner_escena(paquete.instantiate(), id)
	if escena_actual.has_method(&"abrir_destino"):
		escena_actual.call(&"abrir_destino", id)
	if id == OpcionesMenuPrincipal.PRACTICA_RAPIDA:
		_empezar_practica_rapida()
	await fundido.fundir(0.0, configuracion.duracion_fundido_s)
	ocupado = false
	return true


## Activa o desactiva el modo feria: lo deja guardado (para el próximo arranque) y cambia a la
## práctica en modo feria o a la portada. Devuelve false si no se puede ahora (cambiando de escena).
func alternar_feria(activar: bool) -> bool:
	if ocupado:
		return false
	estado_feria.establecer_activo(activar)
	if activar:
		return await ir_a(DESTINO_FERIA)
	if destino == DESTINO_PORTADA:
		return true
	_preparar_sesion(DESTINO_PORTADA)
	return await ir_a(DESTINO_PORTADA)


func _al_pedir_feria(activar: bool) -> void:
	alternar_feria(activar)


## Abre (o trae delante) la ventana del profesor en el monitor del PC.
func abrir_panel_profesor() -> bool:
	if OS.has_feature("android") or DisplayServer.get_name() == "headless":
		return false
	if panel_profesor == null or not is_instance_valid(panel_profesor):
		panel_profesor = PanelProfesor.new()
		panel_profesor.name = "PanelProfesor"
		add_child(panel_profesor)
	else:
		panel_profesor.show()
		panel_profesor.grab_focus()
	var portada := escena_actual as Portada
	if portada != null:
		portada.avisar("Panel del profesor abierto en el monitor del PC.")
	return true


# --- Interno -----------------------------------------------------------------------------------

func _mostrar_portada() -> void:
	var portada := (load(ESCENA_PORTADA) as PackedScene).instantiate() as Portada
	portada.configurar(configuracion, ajustes)
	portada.opcion_elegida.connect(_al_elegir_opcion_de_portada)
	_poner_escena(portada, DESTINO_PORTADA)
	# Mientras se ve la portada, se va cargando la práctica (el cambio será inmediato).
	var ruta := configuracion.escena_practica
	if OpcionesMenuPrincipal.escena_existe(ruta) and not _cargando.has(ruta):
		if ResourceLoader.load_threaded_request(ruta) == OK:
			_cargando[ruta] = true


## La opción «Modo feria» del menú (ya confirmada) se activa igual que desde el panel del profesor:
## queda guardada y, si la app se cierra, arranca directa en feria. Las demás, a su destino.
func _al_elegir_opcion_de_portada(id: StringName) -> void:
	if id == OpcionesMenuPrincipal.FERIA:
		alternar_feria(true)
	else:
		ir_a(id)


func _poner_escena(nueva: Node, nombre: StringName) -> void:
	if escena_actual != null and is_instance_valid(escena_actual):
		# Primero fuera la anterior: dos escenas con gafas (dos XROrigin3D) no pueden convivir.
		remove_child(escena_actual)
		escena_actual.queue_free()
	escena_actual = nueva
	destino = nombre
	add_child(nueva)
	move_child(fundido, -1)
	destino_cambiado.emit(destino)


func _cargar(ruta: String) -> PackedScene:
	if _cargando.has(ruta):
		_cargando.erase(ruta)
		var cargada := ResourceLoader.load_threaded_get(ruta) as PackedScene
		if cargada != null:
			return cargada
	return load(ruta) as PackedScene


## Deja GestorSesion listo para el destino.
func _preparar_sesion(id: StringName) -> void:
	match GestorSesion.estado:
		GestorSesion.ESTADO_CUENTA_ATRAS, GestorSesion.ESTADO_PINTANDO:
			GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
		GestorSesion.ESTADO_RESULTADOS, GestorSesion.ESTADO_ENTRE_CAPAS:
			GestorSesion.volver_al_menu()
	# El tutorial vive en la escena de la práctica: al salir de ella se deja en aprendizaje
	# (si se vuelve a elegir Tutorial, él mismo se pone).
	if GestorSesion.modo == GestorSesion.MODO_TUTORIAL:
		GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	# Tras una práctica rápida, la práctica normal y el tutorial piden el nombre de verdad.
	if (id == OpcionesMenuPrincipal.PRACTICA or id == OpcionesMenuPrincipal.TUTORIAL) \
			and GestorSesion.alumno == configuracion.alumno_practica_rapida:
		GestorSesion.cambiar_alumno()


## Con la escena de la práctica ya montada: alumno, pieza, trabajo y modo, y a pintar.
func _empezar_practica_rapida() -> void:
	GestorSesion.establecer_alumno(configuracion.alumno_practica_rapida)
	var ficha := Fichas.pieza(configuracion.pieza_practica_rapida)
	if ficha != null:
		EventBus.pieza_seleccionada.emit(ficha)
	if not configuracion.producto_practica_rapida.is_empty():
		GestorSesion.seleccionar_producto(configuracion.producto_practica_rapida)
	GestorSesion.establecer_modo(configuracion.modo_practica_rapida)
	if not GestorSesion.iniciar_sesion():
		push_warning("Arranque: la práctica rápida no ha podido empezar: %s" % ", ".join(GestorSesion.requisitos_pendientes()))


func _al_pedir_menu_principal() -> void:
	if destino == DESTINO_PORTADA or ocupado:
		return
	if GestorSesion.estado == GestorSesion.ESTADO_EVALUANDO:
		return
	_preparar_sesion(DESTINO_PORTADA)
	ir_a(DESTINO_PORTADA)


func _cerrar_panel_profesor() -> void:
	if panel_profesor != null and is_instance_valid(panel_profesor):
		panel_profesor.queue_free()
	panel_profesor = null


func _devolver_a_la_portada() -> void:
	var portada := escena_actual as Portada
	if portada != null:
		portada.volver_al_menu()
