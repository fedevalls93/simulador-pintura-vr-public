class_name PuestoPieza
extends Node3D
## Puesto de trabajo: la pieza montada en su soporte.
##
## Se coloca en la cabina con el origen en el suelo; la pieza mira hacia +Z.
## El soporte depende de la pieza (PiezaMontada.soporte), como en el taller:
##   - caballete: brazo que la sujeta por detrás, por su cara trasera o por un útil
##     de montaje con la forma interior de la pieza (capó, borde de ataque,
##     compuerta). El caballete se coloca en el punto de sujeción de la pieza y su
##     brazo se alarga para que la columna quede detrás de ella;
##   - soporte giratorio (SoporteGiratorio): secciones de fuselaje;
##   - colgador (ColgadorPieza): superficies de mando colgadas de sus herrajes.
## La parte más adelantada del centro de la pieza queda siempre cerca del plano
## z = 0 del puesto, donde la esperan la cámara de escritorio y la pistola.
## Funciona solo: escucha el EventBus y, si existe, el autoload GestorSesion.
##
## Escucha:
##   EventBus.pieza_seleccionada  -> monta la pieza nueva y la pone a su altura de trabajo
##   EventBus.sesion_iniciada     -> asegura la pieza correcta y quita el mapa de calor
##   EventBus.evaluacion_lista    -> guarda el mapa de calor del resultado
##   EventBus.mapa_calor_elegido  -> cambia el mapa de calor (sistemas: el de una capa o el conjunto)
##   GestorSesion.altura_soporte_cambiada, vista_pieza_cambiada, estado_cambiado
##
## Interfaz pública (también en pieces/README.md):
##   montar_pieza(ficha), establecer_altura(m), establecer_vista(vista),
##   mostrar_mapa_calor(imagen), mostrar_zonas(modo), obtener_pieza(),
##   tipo_soporte(), obtener_soporte(), girar_pieza(grados), giro_grados()
##
## Soporte giratorio: girar_pieza() gira la sección sobre su eje (joystick de la mano
## de la pistola). paint/ corrige la pintura sola (SuperficiePintable pasa la pistola
## a la pieza sin girar), así que se puede girar también a mitad de práctica.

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
## Brazo del caballete: largo mínimo y holgura detrás de la pieza (m).
const BRAZO_MINIMO_M := 0.3
const HOLGURA_BRAZO_M := 0.12

## Límites mecánicos del caballete (m). El rango que se ofrece al alumno está
## en la configuración de sesión (data/sesion/), siempre dentro de este.
@export var altura_minima_m: float = 0.6
@export var altura_maxima_m: float = 1.9
## Altura inicial de la sujeción si no la fija nadie (m).
@export var altura_inicial_m: float = 1.2
## Al elegir una pieza en el menú (EventBus.pieza_seleccionada), generar su malla en otro
## hilo: generarla en el hilo principal eran 75–600 ms con la imagen parada (el tirón del
## menú). Mientras tanto se avisa con EventBus.preparacion_pintura (la cuenta atrás espera)
## y se sigue viendo la pieza anterior. montar_pieza() sigue siendo inmediato.
@export var generar_en_segundo_plano: bool = true

## Sin pantalla (tests) la pieza se monta al momento aunque generar_en_segundo_plano esté
## activo, salvo que un test lo pida con esto.
static var en_segundo_plano_sin_pantalla := false

var altura_m: float = 0.0
var vista: StringName = VISTA_ACABADO

var _pieza: PiezaMontada = null
var _caballete: Caballete = null
var _soporte: SoportePieza = null
var _mapa_calor: Texture2D = null
var _modo_zonas: StringName = ZONAS_NINGUNA
var _cache_zonas: Dictionary = {}
## Imágenes de zonas que se están dibujando en otro hilo (null si ninguna) y su serie.
var _zonas_en_curso: TareaSegundoPlano = null
var _serie_zonas: int = 0
## Pieza que se está generando en otro hilo (null si ninguna), su ficha y su serie.
var _generando: TareaSegundoPlano = null
var _ficha_generando: FichaPieza = null
var _serie_generacion: int = 0
## Giro de la pieza en el soporte giratorio (grados, −180…180).
var _giro_grados: float = 0.0


func _ready() -> void:
	add_to_group(GRUPO)
	_caballete = get_node_or_null("Caballete") as Caballete
	establecer_altura(altura_inicial_m)
	EventBus.pieza_seleccionada.connect(_al_seleccionar_pieza)
	EventBus.sesion_iniciada.connect(_al_iniciar_sesion)
	EventBus.evaluacion_lista.connect(_al_recibir_evaluacion)
	EventBus.mapa_calor_elegido.connect(mostrar_mapa_calor)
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


## Soporte en el que está la pieza (PiezaGenerada.SOPORTE_*). Sin pieza, el caballete.
func tipo_soporte() -> StringName:
	return _pieza.soporte if _pieza != null else PiezaGenerada.SOPORTE_CABALLETE


## Nodo del soporte que se ve: el caballete o el soporte de la pieza.
func obtener_soporte() -> Node3D:
	if tipo_soporte() == PiezaGenerada.SOPORTE_CABALLETE:
		return _caballete
	return _soporte


## Largo del brazo del caballete para que la columna quede detrás de la pieza.
static func brazo_caballete_para(pieza: PiezaMontada) -> float:
	var fondo := pieza.sujecion_m.z - pieza.obtener_malla().mesh.get_aabb().position.z
	return maxf(BRAZO_MINIMO_M, fondo + HOLGURA_BRAZO_M)


## Construye y monta la pieza de la ficha (sustituye a la anterior), al momento.
func montar_pieza(ficha: FichaPieza) -> PiezaMontada:
	_cancelar_generacion()
	return _montar(ficha, null)


## Genera la pieza en otro hilo y la monta al acabar (la anterior se ve mientras tanto).
## Las piezas de modelo (.glb) se montan al momento.
func montar_pieza_en_segundo_plano(ficha: FichaPieza) -> void:
	if ficha == null or ficha.origen != "procedural":
		montar_pieza(ficha)
		return
	if _generando != null and _ficha_generando != null and _ficha_generando.id == ficha.id:
		return
	_cancelar_generacion()
	_serie_generacion += 1
	_ficha_generando = ficha
	_generando = TareaSegundoPlano.lanzar(_trabajo_generar(CatalogoPiezas.generador_de(ficha), ficha), "pieza: generar")
	_generando.terminada.connect(_al_generar.bind(ficha, _serie_generacion))
	EventBus.preparacion_pintura.emit(get_instance_id(), true)


## true mientras se genera una pieza en otro hilo.
func generando_pieza() -> bool:
	return _generando != null


static func _trabajo_generar(generador: RefCounted, ficha: FichaPieza) -> Callable:
	return func() -> PiezaGenerada:
		return CatalogoPiezas.generar_con(generador, ficha)


func _al_generar(generada: Variant, ficha: FichaPieza, serie: int) -> void:
	if serie != _serie_generacion:
		return
	_generando = null
	_ficha_generando = null
	EventBus.preparacion_pintura.emit(get_instance_id(), false)
	if generada == null:
		push_error("PuestoPieza: no se pudo generar la pieza '%s'." % ficha.id)
		return
	_montar(ficha, generada)


## Si se está generando esa ficha, espera a que acabe y la monta (al empezar a pintar
## nada más elegirla). Devuelve true si ha montado algo.
func _esperar_generacion(ficha: FichaPieza) -> bool:
	if _generando == null or _ficha_generando == null or ficha == null or _ficha_generando.id != ficha.id:
		return false
	_generando.esperar()
	return _pieza != null and _pieza.ficha != null and _pieza.ficha.id == ficha.id


func _cancelar_generacion() -> void:
	if _generando == null:
		return
	_serie_generacion += 1
	_generando = null
	_ficha_generando = null
	EventBus.preparacion_pintura.emit(get_instance_id(), false)


func _exit_tree() -> void:
	_cancelar_generacion()


func _montar(ficha: FichaPieza, generada: PiezaGenerada) -> PiezaMontada:
	if _pieza != null:
		remove_child(_pieza)
		_pieza.queue_free()
		_pieza = null
	_mapa_calor = null
	_cache_zonas.clear()
	_giro_grados = 0.0
	if ficha == null:
		_actualizar_soporte()
		return null
	_pieza = CatalogoPiezas.crear(ficha) if generada == null else CatalogoPiezas.montar(ficha, generada)
	if _pieza == null:
		push_error("PuestoPieza: no se pudo construir la pieza '%s'." % ficha.id)
		_actualizar_soporte()
		return null
	add_child(_pieza)
	_colocar_pieza()
	_preparar_zonas(ficha)
	_actualizar_superposicion()
	pieza_cambiada.emit(_pieza)
	return _pieza


## Dibuja en otro hilo las imágenes de zonas críticas (relleno y contorno) en cuanto
## se monta la pieza: al empezar la cuenta atrás y al pintar ya están. Antes se dibujaban
## al cambiar de fase, en el hilo principal (20–35 ms en el PC: un tirón al empezar).
func _preparar_zonas(ficha: FichaPieza) -> void:
	_serie_zonas += 1
	_zonas_en_curso = null
	if ficha == null or ficha.zonas_criticas().is_empty():
		return
	var tarea := TareaSegundoPlano.lanzar(_trabajo_zonas(ficha), "pieza: zonas críticas")
	_zonas_en_curso = tarea
	tarea.terminada.connect(_al_preparar_zonas.bind(_serie_zonas))


static func _trabajo_zonas(ficha: FichaPieza) -> Callable:
	return func() -> Dictionary:
		return {
			VisualizacionZonas.MODO_RELLENO: VisualizacionZonas.crear_imagen(ficha, LADO_IMAGEN_ZONAS, VisualizacionZonas.MODO_RELLENO),
			VisualizacionZonas.MODO_CONTORNO: VisualizacionZonas.crear_imagen(ficha, LADO_IMAGEN_ZONAS, VisualizacionZonas.MODO_CONTORNO),
		}


func _al_preparar_zonas(imagenes: Variant, serie: int) -> void:
	if serie != _serie_zonas:
		return
	_zonas_en_curso = null
	if not imagenes is Dictionary:
		return
	for modo: StringName in imagenes:
		if not _cache_zonas.has(modo):
			_cache_zonas[modo] = ImageTexture.create_from_image(imagenes[modo])
	_actualizar_superposicion()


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


## Con soporte giratorio: gira la pieza "grados" más sobre el eje del soporte.
## Devuelve false si la pieza no está en un soporte giratorio.
func girar_pieza(grados: float) -> bool:
	if _pieza == null or tipo_soporte() != PiezaGenerada.SOPORTE_GIRATORIO or _pieza.puntos_sujecion_m.size() < 2:
		return false
	_giro_grados = wrapf(_giro_grados + grados, -180.0, 180.0)
	# El soporte no cambia (el eje no se mueve): solo se recoloca la pieza.
	_pieza.transform = _colocacion_pieza()
	return true


func giro_grados() -> float:
	return _giro_grados


func _colocar_pieza() -> void:
	if _pieza != null:
		_pieza.transform = _colocacion_pieza()
	_actualizar_soporte()


## Dónde va la pieza: su anclaje a la altura de trabajo y, en el soporte giratorio,
## girada sobre el eje que pasa por los dos extremos de la sujeción.
func _colocacion_pieza() -> Transform3D:
	var lateral := _pieza.ficha.desplazamiento_lateral_m if _pieza.ficha != null else 0.0
	var colocacion := Transform3D(Basis.IDENTITY, Vector3(lateral, altura_m, 0.0) - _pieza.anclaje_m)
	if not is_zero_approx(_giro_grados) and _pieza.puntos_sujecion_m.size() >= 2:
		var a := colocacion * _pieza.puntos_sujecion_m[0]
		var b := colocacion * _pieza.puntos_sujecion_m[1]
		var centro := (a + b) * 0.5
		var giro := Transform3D(Basis((b - a).normalized(), deg_to_rad(_giro_grados)), Vector3.ZERO)
		colocacion = Transform3D(Basis.IDENTITY, centro) * giro * Transform3D(Basis.IDENTITY, -centro) * colocacion
	return colocacion


## Enseña el soporte que corresponde a la pieza y lo ajusta a su posición.
func _actualizar_soporte() -> void:
	var tipo := tipo_soporte()
	if _caballete != null:
		_caballete.visible = tipo == PiezaGenerada.SOPORTE_CABALLETE
		if _caballete.visible and _pieza != null:
			# El caballete se pone bajo el punto de sujeción, a su altura.
			var sujecion := _pieza.transform * _pieza.sujecion_m
			_caballete.position = Vector3(sujecion.x, 0.0, sujecion.z)
			_caballete.establecer_altura(sujecion.y)
			var brazo := brazo_caballete_para(_pieza)
			if not is_equal_approx(_caballete.distancia_brazo_m, brazo):
				_caballete.distancia_brazo_m = brazo
	if _soporte != null and (_pieza == null or _soporte.tipo() != tipo):
		remove_child(_soporte)
		_soporte.queue_free()
		_soporte = null
	if _pieza == null or tipo == PiezaGenerada.SOPORTE_CABALLETE:
		return
	if _soporte == null:
		match tipo:
			PiezaGenerada.SOPORTE_GIRATORIO:
				_soporte = SoporteGiratorio.new()
			PiezaGenerada.SOPORTE_COLGADOR:
				_soporte = ColgadorPieza.new()
			_:
				push_error("PuestoPieza: soporte desconocido '%s'; se usa el caballete." % tipo)
				if _caballete != null:
					_caballete.visible = true
				return
		_soporte.name = "Soporte"
		add_child(_soporte)
	_soporte.ajustar(_pieza)


func _actualizar_superposicion() -> void:
	if _pieza == null:
		return
	if vista == VISTA_ESPESOR and _mapa_calor != null:
		_pieza.mostrar_superposicion(_mapa_calor, 1.0)
	elif _modo_zonas != ZONAS_NINGUNA and _pieza.ficha != null:
		if not _cache_zonas.has(_modo_zonas) and _zonas_en_curso != null:
			# Aún se está dibujando en otro hilo (pieza recién montada): se espera. Solo
			# pasa si se empieza nada más elegir la pieza.
			_zonas_en_curso.esperar()
		if not _cache_zonas.has(_modo_zonas):
			var imagen := VisualizacionZonas.crear_imagen(_pieza.ficha, LADO_IMAGEN_ZONAS, _modo_zonas)
			_cache_zonas[_modo_zonas] = ImageTexture.create_from_image(imagen)
		_pieza.mostrar_superposicion(_cache_zonas[_modo_zonas], 1.0)
	else:
		_pieza.ocultar_superposicion()


func _al_seleccionar_pieza(ficha: FichaPieza) -> void:
	if ficha == null:
		return
	if _pieza != null and _pieza.ficha != null and _pieza.ficha.id == ficha.id:
		_cancelar_generacion()
		return
	if _usar_segundo_plano():
		montar_pieza_en_segundo_plano(ficha)
	else:
		montar_pieza(ficha)


func _usar_segundo_plano() -> bool:
	return generar_en_segundo_plano and (en_segundo_plano_sin_pantalla or DisplayServer.get_name() != "headless")


func _al_iniciar_sesion(_id_sesion: String, ficha_pieza: FichaPieza, _producto: FichaProducto, _pistola: FichaPistola) -> void:
	# Se empieza a pintar: la pieza tiene que estar ya (si aún se genera, se espera).
	if not _esperar_generacion(ficha_pieza) and (_pieza == null or _pieza.ficha == null or _pieza.ficha.id != ficha_pieza.id):
		montar_pieza(ficha_pieza)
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
