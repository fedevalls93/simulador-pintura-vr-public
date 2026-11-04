class_name PuestoPieza
extends Node3D
## Puesto de trabajo: el caballete y la pieza que hay montada en él.
##
## Se coloca en la cabina con el origen en el suelo; la pieza mira hacia +Z.
## Funciona solo: escucha el EventBus y, si existe, el autoload GestorSesion.
##
## Escucha:
##   EventBus.pieza_seleccionada  -> monta la pieza nueva y la pone a su altura de trabajo
##   EventBus.sesion_iniciada     -> asegura la pieza correcta y quita el mapa de calor
##   EventBus.evaluacion_lista    -> guarda el mapa de calor del resultado
##   GestorSesion.altura_soporte_cambiada, vista_pieza_cambiada, estado_cambiado
##
## Interfaz pública (también en pieces/README.md):
##   montar_pieza(ficha), establecer_altura(m), establecer_vista(vista),
##   mostrar_mapa_calor(imagen), mostrar_zonas(modo), obtener_pieza()

## Se ha montado una pieza nueva en el caballete.
signal pieza_cambiada(pieza: PiezaMontada)
## La sujeción ha cambiado de altura (m sobre el suelo).
signal altura_cambiada(altura_m: float)

const GRUPO := &"puesto_pieza"
const VISTA_ACABADO := &"acabado"
const VISTA_ESPESOR := &"espesor"
const ZONAS_NINGUNA := &"ninguna"
## Resolución de la imagen de zonas críticas (texels por lado).
const LADO_IMAGEN_ZONAS := 512

## Límites mecánicos del caballete (m). El rango que se ofrece al alumno está
## en la configuración de sesión (data/sesion/), siempre dentro de este.
@export var altura_minima_m: float = 0.6
@export var altura_maxima_m: float = 1.9
## Altura inicial de la sujeción si no la fija nadie (m).
@export var altura_inicial_m: float = 1.2

var altura_m: float = 0.0
var vista: StringName = VISTA_ACABADO

var _pieza: PiezaMontada = null
var _caballete: Caballete = null
var _mapa_calor: Texture2D = null
var _modo_zonas: StringName = ZONAS_NINGUNA
var _cache_zonas: Dictionary = {}


func _ready() -> void:
	add_to_group(GRUPO)
	_caballete = get_node_or_null("Caballete") as Caballete
	establecer_altura(altura_inicial_m)
	EventBus.pieza_seleccionada.connect(_al_seleccionar_pieza)
	EventBus.sesion_iniciada.connect(_al_iniciar_sesion)
	EventBus.evaluacion_lista.connect(_al_recibir_evaluacion)
	var gestor := get_node_or_null(^"/root/GestorSesion")
	if gestor != null:
		gestor.altura_soporte_cambiada.connect(establecer_altura)
		gestor.vista_pieza_cambiada.connect(establecer_vista)
		gestor.estado_cambiado.connect(_al_cambiar_estado.bind(gestor))
		if gestor.pieza != null:
			montar_pieza(gestor.pieza)
			establecer_altura(gestor.altura_soporte_m)


func obtener_pieza() -> PiezaMontada:
	return _pieza


## Construye y monta la pieza de la ficha (sustituye a la anterior).
func montar_pieza(ficha: FichaPieza) -> PiezaMontada:
	if _pieza != null:
		remove_child(_pieza)
		_pieza.queue_free()
		_pieza = null
	_mapa_calor = null
	_cache_zonas.clear()
	if ficha == null:
		return null
	_pieza = CatalogoPiezas.crear(ficha)
	if _pieza == null:
		push_error("PuestoPieza: no se pudo construir la pieza '%s'." % ficha.id)
		return null
	add_child(_pieza)
	_colocar_pieza()
	_actualizar_superposicion()
	pieza_cambiada.emit(_pieza)
	return _pieza


## Altura del centro de la pieza sobre el suelo (m), dentro de los límites mecánicos.
func establecer_altura(altura: float) -> void:
	altura_m = clampf(altura, altura_minima_m, altura_maxima_m)
	if _caballete != null:
		_caballete.establecer_altura(altura_m)
	_colocar_pieza()
	altura_cambiada.emit(altura_m)


## Alterna lo que se ve sobre la pieza: VISTA_ACABADO o VISTA_ESPESOR (mapa de calor).
func establecer_vista(nueva_vista: StringName) -> void:
	vista = nueva_vista
	_actualizar_superposicion()


## Guarda el mapa de calor (imagen en espacio UV) que se enseña en VISTA_ESPESOR.
func mostrar_mapa_calor(imagen: Image) -> void:
	_mapa_calor = ImageTexture.create_from_image(imagen) if imagen != null and not imagen.is_empty() else null
	_actualizar_superposicion()


func tiene_mapa_calor() -> bool:
	return _mapa_calor != null


## Ayuda visual: zonas críticas sobre la pieza.
## modo: ZONAS_NINGUNA, VisualizacionZonas.MODO_RELLENO o VisualizacionZonas.MODO_CONTORNO.
func mostrar_zonas(modo: StringName) -> void:
	_modo_zonas = modo
	_actualizar_superposicion()


func _colocar_pieza() -> void:
	if _pieza != null:
		_pieza.position = Vector3(0.0, altura_m, 0.0) - _pieza.anclaje_m


func _actualizar_superposicion() -> void:
	if _pieza == null:
		return
	if vista == VISTA_ESPESOR and _mapa_calor != null:
		_pieza.mostrar_superposicion(_mapa_calor, 1.0)
	elif _modo_zonas != ZONAS_NINGUNA and _pieza.ficha != null:
		if not _cache_zonas.has(_modo_zonas):
			var imagen := VisualizacionZonas.crear_imagen(_pieza.ficha, LADO_IMAGEN_ZONAS, _modo_zonas)
			_cache_zonas[_modo_zonas] = ImageTexture.create_from_image(imagen)
		_pieza.mostrar_superposicion(_cache_zonas[_modo_zonas], 1.0)
	else:
		_pieza.ocultar_superposicion()


func _al_seleccionar_pieza(ficha: FichaPieza) -> void:
	if ficha == null:
		return
	if _pieza == null or _pieza.ficha == null or _pieza.ficha.id != ficha.id:
		montar_pieza(ficha)


func _al_iniciar_sesion(_id_sesion: String, ficha_pieza: FichaPieza, _producto: FichaProducto, _pistola: FichaPistola) -> void:
	_al_seleccionar_pieza(ficha_pieza)
	_mapa_calor = null
	vista = VISTA_ACABADO
	_actualizar_superposicion()


func _al_recibir_evaluacion(resultado: ResultadoEvaluacion) -> void:
	if resultado != null:
		mostrar_mapa_calor(resultado.mapa_calor)


## Ayudas visuales según la fase de la práctica y el modo (solo en aprendizaje).
func _al_cambiar_estado(estado: StringName, gestor: Node) -> void:
	var ayudas: bool = gestor.ayudas_visuales_activas()
	match estado:
		&"cuenta_atras":
			mostrar_zonas(VisualizacionZonas.MODO_RELLENO if ayudas else ZONAS_NINGUNA)
		&"pintando":
			mostrar_zonas(VisualizacionZonas.MODO_CONTORNO if ayudas else ZONAS_NINGUNA)
		&"resultados":
			mostrar_zonas(ZONAS_NINGUNA)
		_:
			mostrar_zonas(ZONAS_NINGUNA)
			if estado == &"menu":
				establecer_vista(VISTA_ACABADO)
