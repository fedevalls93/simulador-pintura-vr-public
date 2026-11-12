class_name ControladorTutorial
extends Node3D
## El tutorial para principiantes: lleva los pasos, comprueba en directo si el
## alumno alcanza el umbral de cada uno, guarda su progreso y enciende o apaga
## las guías visuales.
##
## Se pone en la escena principal (core/principal.tscn) y funciona solo. Está en
## el grupo "tutorial": ui/ lo encuentra con ControladorTutorial.buscar().
##
## Cómo encaja con el resto (sin tocar nodos internos de nadie):
##   - Cada intento de un paso es una práctica normal de GestorSesion en el modo
##     GestorSesion.MODO_TUTORIAL: cuenta atrás, pintar, evaluación y resultados,
##     y queda en el historial del profesor con modo "tutorial".
##   - Elige la pieza del paso como lo haría el menú (EventBus.pieza_seleccionada)
##     y su producto (GestorSesion.seleccionar_producto).
##   - Escucha EventBus.telemetria_pistola_actualizada para comprobar el paso y
##     mover las guías. Los pasos 1–3 se superan en directo: entonces termina la
##     práctica él solo (GestorSesion.terminar_sesion). El 4 y el 5 («Bordes primero»)
##     se deciden con la nota al pulsar TERMINAR.
##   - La pieza la busca por su interfaz pública (grupo "puesto_pieza" →
##     PuestoPieza.obtener_pieza()) solo para saber dónde dibujar la línea guía.
##
## Guías visuales (GuiasTutorial): en el tutorial, las que diga cada paso; en
## las prácticas normales en modo aprendizaje, las de FichaTutorial.guias_aprendizaje_*;
## en modo examen, NUNCA (ver guias_activas()).

## Ha cambiado el avance del paso en curso (pasada terminada, umbral alcanzado…).
signal paso_actualizado
## Ha terminado un intento de un paso (al llegar a resultados).
signal paso_terminado(indice: int, superado: bool)

const GRUPO := &"tutorial"
const RUTA_FICHA := "res://data/tutorial/por_defecto.tres"
## Pasos de física que se vuelve a intentar pegar la línea a la pieza si ningún
## rayo la encuentra: una pieza recién montada no está en las consultas de física
## hasta el paso siguiente.
const REINTENTOS_LINEA := 10

## Ficha del tutorial (data/tutorial/).
@export_file("*.tres") var ruta_ficha: String = RUTA_FICHA

var ficha: FichaTutorial = null
var progreso: ProgresoTutorial = null
var guias: GuiasTutorial = null
## Paso elegido, en curso o el último que se hizo (−1 = ninguno).
var indice_paso: int = -1
## Comprobador del intento en curso (null fuera de un paso del tutorial).
var comprobador: ComprobadorPasoTutorial = null
## Pasadas del intento en curso (tutorial o línea guía del modo aprendizaje).
var analizador: AnalizadorPasadasTutorial = null
## Último intento terminado: {"indice", "paso_id", "superado", "lineas", "resumen"} (vacío si no hay).
var resultado_paso: Dictionary = {}
## La línea de la siguiente pasada ha llegado al final de la pieza.
var pieza_cubierta: bool = false

var _inicializado: bool = false
var _modo_anterior: StringName = &"aprendizaje"
var _criterios: CriteriosEvaluacion = null
var _ficha_pieza: FichaPieza = null
var _pistola: FichaPistola = null
var _id_sesion: String = ""
var _config_guias: Dictionary = {}
var _linea_y: float = 0.0
var _linea_pendiente: bool = false
var _reintentos_linea: int = 0
var _anchura_franja_m: float = 0.0
var _fin_pedido: bool = false
## Paso «Bordes primero»: falta enseñar el contorno / poner la transformación de la pieza.
var _contorno_pendiente: bool = false


## Busca el tutorial de la escena (null si no lo hay).
static func buscar(arbol: SceneTree) -> ControladorTutorial:
	if arbol == null:
		return null
	for nodo in arbol.get_nodes_in_group(GRUPO):
		if nodo is ControladorTutorial and not nodo.is_queued_for_deletion():
			return nodo
	return null


func _enter_tree() -> void:
	# En el grupo y con la ficha cargada antes de que los menús de la escena estén
	# listos: la pantalla del alumno pregunta si hay tutorial en su _ready().
	add_to_group(GRUPO)
	if not _inicializado:
		inicializar(load(ruta_ficha) as FichaTutorial)


func _ready() -> void:
	guias = GuiasTutorial.new()
	guias.name = "Guias"
	add_child(guias)
	GestorSesion.estado_cambiado.connect(_al_cambiar_estado)
	GestorSesion.velocidad_correcta_cambiada.connect(_al_cambiar_velocidad_correcta)
	EventBus.sesion_iniciada.connect(_al_iniciar_sesion)
	EventBus.telemetria_pistola_actualizada.connect(_al_recibir_telemetria)


## Carga la ficha y el progreso. Los tests la llaman con una ficha propia antes
## de añadir el nodo al árbol.
func inicializar(ficha_tutorial: FichaTutorial) -> void:
	_inicializado = true
	ficha = ficha_tutorial
	if ficha == null:
		push_error("ControladorTutorial: no se pudo cargar la ficha '%s'." % ruta_ficha)
		ficha = FichaTutorial.new()
	for error in ficha.validar():
		push_error("ControladorTutorial: ficha del tutorial incorrecta: %s" % error)
	progreso = ProgresoTutorial.new(ficha.ruta_progreso)


# --- Pasos y progreso -----------------------------------------------------------------

## true mientras se está dentro del tutorial (GestorSesion en modo tutorial).
func activo() -> bool:
	return GestorSesion.modo == GestorSesion.MODO_TUTORIAL


func numero_pasos() -> int:
	return ficha.pasos.size()


func paso(indice: int) -> PasoTutorial:
	return ficha.pasos[indice] if indice >= 0 and indice < ficha.pasos.size() else null


func paso_actual() -> PasoTutorial:
	return paso(indice_paso)


func esta_superado(indice: int) -> bool:
	var p := paso(indice)
	return p != null and progreso.superado(GestorSesion.alumno, p.id)


## Se puede hacer: es el primero, el anterior está superado o no se exige orden.
func esta_desbloqueado(indice: int) -> bool:
	if paso(indice) == null:
		return false
	return not ficha.exigir_orden or indice == 0 or esta_superado(indice - 1)


func intentos(indice: int) -> int:
	var p := paso(indice)
	return progreso.intentos(GestorSesion.alumno, p.id) if p != null else 0


func todos_superados() -> bool:
	for k in numero_pasos():
		if not esta_superado(k):
			return false
	return numero_pasos() > 0


## El primer paso sin superar (o el primero si ya están todos).
func paso_recomendado() -> int:
	for k in numero_pasos():
		if not esta_superado(k):
			return k
	return 0


# --- Entrar, elegir, empezar y salir ----------------------------------------------------

## Entra en el tutorial con el alumno de GestorSesion (desde el menú o resultados).
func entrar() -> bool:
	if not _en_menu_o_resultados() or GestorSesion.alumno.is_empty() or numero_pasos() == 0:
		return false
	if GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS:
		GestorSesion.volver_al_menu()
	if not activo():
		_modo_anterior = GestorSesion.modo
	GestorSesion.establecer_modo(GestorSesion.MODO_TUTORIAL)
	resultado_paso = {}
	seleccionar_paso(paso_recomendado())
	return true


## Sale del tutorial y deja el modo que había antes.
func salir() -> bool:
	if not _en_menu_o_resultados():
		return false
	var modo := _modo_anterior if _modo_anterior != GestorSesion.MODO_TUTORIAL else GestorSesion.MODO_APRENDIZAJE
	GestorSesion.establecer_modo(modo)
	if GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS:
		GestorSesion.volver_al_menu()
	indice_paso = -1
	comprobador = null
	analizador = null
	resultado_paso = {}
	_apagar_guias()
	return true


## Elige un paso en la lista y monta su pieza en el caballete para verla.
func seleccionar_paso(indice: int) -> void:
	if paso(indice) == null:
		return
	indice_paso = indice
	_montar_pieza_del_paso(paso(indice))


## Empieza un intento del paso (cuenta atrás y a pintar).
func empezar_paso(indice: int) -> bool:
	if not activo() or not esta_desbloqueado(indice) or not _en_menu_o_resultados():
		return false
	var p := paso(indice)
	if not _montar_pieza_del_paso(p):
		return false
	indice_paso = indice
	resultado_paso = {}
	return GestorSesion.iniciar_sesion()


## Resultado del último intento (lo calcula si la pantalla de resultados lo pide
## antes de que este nodo haya recibido el cambio de fase).
func resultado_del_intento() -> Dictionary:
	if resultado_paso.is_empty() and GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS:
		_cerrar_intento()
	return resultado_paso


## Qué guías se ven ahora: {"distancia": bool, "ritmo": bool, "linea": String,
## "reiniciar": bool}. Vacío = ninguna (siempre en modo examen).
func guias_activas() -> Dictionary:
	if GestorSesion.modo == GestorSesion.MODO_EXAMEN or not GestorSesion.ayudas_visuales_activas():
		return {}
	if activo():
		var p := paso_actual()
		if p == null:
			return {}
		return {"distancia": p.guia_distancia, "ritmo": p.guia_ritmo, "linea": p.linea_guia,
			"reiniciar": p.reiniciar_linea_al_final}
	if GestorSesion.modo == GestorSesion.MODO_APRENDIZAJE:
		var linea := PasoTutorial.LINEA_SIGUIENTE if ficha.guias_aprendizaje_linea else PasoTutorial.LINEA_NINGUNA
		return {"distancia": ficha.guias_aprendizaje_distancia,
			"ritmo": ficha.guias_aprendizaje_ritmo and linea != PasoTutorial.LINEA_NINGUNA,
			"linea": linea, "reiniciar": false}
	return {}


## Velocidad de la bola de ritmo (m/s): la velocidad correcta con el equipo de ahora
## (producto, boquilla, caudal, abanico y presión; GestorSesion la recalcula al momento).
func velocidad_ritmo_m_s() -> float:
	return GestorSesion.velocidad_correcta_m_s()


## Altura de la línea guía (coordenadas de la pieza) y si se está viendo.
func linea_guia() -> Dictionary:
	return {"visible": guias.linea.visible or _linea_pendiente, "y_m": _linea_y}


# --- Señales -------------------------------------------------------------------------------

func _al_cambiar_estado(estado: StringName) -> void:
	match estado:
		GestorSesion.ESTADO_CUENTA_ATRAS:
			# Las guías se ven ya durante la cuenta atrás (para saber dónde empezar).
			_preparar_intento(GestorSesion.pieza, GestorSesion.pistola)
		GestorSesion.ESTADO_EVALUANDO:
			_cerrar_pasadas_pendientes()
			_apagar_guias()
		GestorSesion.ESTADO_RESULTADOS:
			_apagar_guias()
			_cerrar_intento()
		GestorSesion.ESTADO_MENU:
			_apagar_guias()
			comprobador = null
			analizador = null


## El alumno ha cambiado el equipo: la bola va ya a la nueva velocidad correcta.
func _al_cambiar_velocidad_correcta(velocidad_m_s: float) -> void:
	if guias != null:
		guias.ritmo.velocidad_m_s = velocidad_m_s


func _al_iniciar_sesion(id_sesion: String, ficha_pieza: FichaPieza, _producto: FichaProducto, ficha_pistola: FichaPistola) -> void:
	_id_sesion = id_sesion
	_preparar_intento(ficha_pieza, ficha_pistola)


func _al_recibir_telemetria(muestra: TelemetriaPistola) -> void:
	var estado := GestorSesion.estado
	if muestra == null or (estado != GestorSesion.ESTADO_PINTANDO and estado != GestorSesion.ESTADO_CUENTA_ATRAS):
		return
	if _config_guias.is_empty() and comprobador == null:
		return
	if estado == GestorSesion.ESTADO_PINTANDO:
		var nuevas: Array[Dictionary] = []
		if analizador != null:
			nuevas = analizador.anadir_muestra(muestra)
		if comprobador != null:
			var antes := comprobador.superado()
			var bordes := comprobador as ComprobadorTutorialBordes
			var fase_antes := bordes.fase() if bordes != null else &""
			var hechos_antes := bordes.contorno_repasado() if bordes != null else 0.0
			comprobador.registrar_telemetria(muestra)
			if comprobador.superado() != antes:
				paso_actualizado.emit()
			if bordes != null:
				_al_avanzar_bordes(bordes, fase_antes, hechos_antes)
		_registrar_pasadas(nuevas)
	if not _config_guias.is_empty():
		guias.actualizar(muestra)


## Pasadas que el analizador ha terminado de calcular (en otro hilo).
func _al_terminar_pasadas(nuevas: Array[Dictionary], de: AnalizadorPasadasTutorial) -> void:
	# También al cerrar (evaluando): cerrar() espera al análisis en marcha.
	if de != analizador:
		return
	_registrar_pasadas(nuevas)


func _registrar_pasadas(nuevas: Array[Dictionary]) -> void:
	if nuevas.is_empty() and not (comprobador != null and comprobador.superado()):
		return
	if comprobador != null:
		for pasada in nuevas:
			comprobador.registrar_pasada(pasada)
		if not nuevas.is_empty():
			paso_actualizado.emit()
	for pasada in nuevas:
		_colocar_linea_tras_pasada(pasada)
	if comprobador != null and comprobador.superado() and comprobador.se_supera_en_directo() and not _fin_pedido:
		_fin_pedido = true
		_terminar_paso_superado.call_deferred(_id_sesion)


func _physics_process(_delta: float) -> void:
	if _contorno_pendiente:
		_mostrar_contorno()
	# La línea se pega a la pieza con rayos: se hace aquí, en el paso de física.
	if _linea_pendiente:
		_linea_pendiente = false
		_dibujar_linea()


# --- Interno -------------------------------------------------------------------------------

func _en_menu_o_resultados() -> bool:
	return GestorSesion.estado == GestorSesion.ESTADO_MENU or GestorSesion.estado == GestorSesion.ESTADO_RESULTADOS


func _montar_pieza_del_paso(p: PasoTutorial) -> bool:
	if p == null or not _en_menu_o_resultados():
		return false
	var ficha_pieza := Fichas.pieza(p.pieza_id)
	if ficha_pieza == null:
		return false
	if GestorSesion.pieza == null or GestorSesion.pieza.id != ficha_pieza.id:
		EventBus.pieza_seleccionada.emit(ficha_pieza)
	var producto_id := p.producto_id if not p.producto_id.is_empty() else ficha_pieza.producto_id
	if GestorSesion.producto == null or GestorSesion.producto.id != producto_id:
		GestorSesion.seleccionar_producto(producto_id)
	return GestorSesion.pieza != null and GestorSesion.pieza.id == ficha_pieza.id


## Prepara comprobador, detector de pasadas y guías para un intento.
func _preparar_intento(ficha_pieza: FichaPieza, ficha_pistola: FichaPistola) -> void:
	_ficha_pieza = ficha_pieza
	_pistola = ficha_pistola
	# Los criterios de la práctica: en el tutorial, con el nivel Fácil (GestorSesion), y con la
	# velocidad correcta del equipo de ahora (se actualiza sola en este mismo objeto).
	_criterios = GestorSesion.criterios_practica(ficha_pieza) if ficha_pieza != null else null
	comprobador = null
	analizador = null
	_fin_pedido = false
	pieza_cubierta = false
	resultado_paso = {}
	_config_guias = guias_activas() if _criterios != null else {}
	_anchura_franja_m = PlanificadorPasadasTutorial.anchura_franja_inicial(_pistola, _criterios)
	if activo() and _criterios != null and paso_actual() != null:
		comprobador = ComprobadorPasoTutorial.crear(paso_actual(), _criterios, _pistola, _ficha_pieza)
	var linea: String = _config_guias.get("linea", PasoTutorial.LINEA_NINGUNA)
	if comprobador != null or linea == PasoTutorial.LINEA_SIGUIENTE:
		analizador = AnalizadorPasadasTutorial.new(_criterios, _pistola)
		# El análisis de las pasadas (varios ms cada 0,2 s con el gatillo apretado) va en
		# otro hilo: antes era un tirón periódico también en aprendizaje (línea guía).
		analizador.en_segundo_plano = true
		analizador.pasadas_terminadas.connect(_al_terminar_pasadas.bind(analizador))
	if _config_guias.is_empty():
		_apagar_guias()
	else:
		guias.configurar(_criterios, _config_guias["distancia"], _config_guias["ritmo"], velocidad_ritmo_m_s())
		_colocar_linea_inicial(linea)
	_contorno_pendiente = comprobador is ComprobadorTutorialBordes
	if _contorno_pendiente:
		_mostrar_contorno()
	if comprobador is ComprobadorTutorialPieza:
		(comprobador as ComprobadorTutorialPieza).pasadas_previstas = PlanificadorPasadasTutorial.alturas_previstas(
			_ficha_pieza.dimensiones_m.y, _anchura_franja_m, _criterios.solape_objetivo_pct,
			ficha.fraccion_abanico_primera_pasada).size()
	paso_actualizado.emit()


func _colocar_linea_inicial(linea: String) -> void:
	var bordes := comprobador as ComprobadorTutorialBordes
	if bordes != null and not bordes.toca_plano():
		# Primero los bordes: la línea (con la bola) por el borde de arriba.
		_pedir_linea(bordes.altura_borde(1))
		return
	match linea:
		PasoTutorial.LINEA_CENTRO:
			_pedir_linea(0.0)
		PasoTutorial.LINEA_SIGUIENTE:
			_pedir_linea(PlanificadorPasadasTutorial.primera_altura(_ficha_pieza.dimensiones_m.y, _anchura_franja_m,
				ficha.fraccion_abanico_primera_pasada))
		_:
			_linea_pendiente = false
			guias.ocultar_linea()


## Después de cada pasada, la línea pasa a donde debe ir la siguiente.
func _colocar_linea_tras_pasada(pasada: Dictionary) -> void:
	if _config_guias.get("linea", "") != PasoTutorial.LINEA_SIGUIENTE or _ficha_pieza == null:
		return
	var bordes := comprobador as ComprobadorTutorialBordes
	if bordes != null and not bordes.toca_plano():
		# Bordes: de arriba pasa a abajo; después, los laterales con el contorno (sin línea).
		if (guias.linea.visible or _linea_pendiente) and is_equal_approx(_linea_y, bordes.altura_borde(1)):
			_pedir_linea(bordes.altura_borde(-1))
		else:
			_linea_pendiente = false
			guias.ocultar_linea()
		return
	if not PlanificadorPasadasTutorial.pasada_sirve(pasada, _criterios):
		return
	var pieza := _pieza_montada()
	if pieza == null:
		return
	var centro_local := pieza.global_transform.affine_inverse() * (pasada["centro_m"] as Vector3)
	_anchura_franja_m = float(pasada["anchura_abanico_m"])
	var siguiente := PlanificadorPasadasTutorial.siguiente_altura(_ficha_pieza.dimensiones_m.y, _anchura_franja_m,
		_criterios.solape_objetivo_pct, ficha.fraccion_abanico_primera_pasada, centro_local.y,
		bool(_config_guias.get("reiniciar", false)))
	if siguiente["hay"]:
		_pedir_linea(float(siguiente["y"]))
	else:
		pieza_cubierta = true
		_linea_pendiente = false
		guias.ocultar_linea()


## Paso «Bordes primero»: pone la transformación de la pieza en el comprobador y enseña el
## contorno (si las guías están encendidas). Espera a que la pieza esté montada.
func _mostrar_contorno() -> void:
	var bordes := comprobador as ComprobadorTutorialBordes
	var pieza := _pieza_montada()
	if bordes == null or pieza == null:
		_contorno_pendiente = bordes != null
		return
	_contorno_pendiente = false
	bordes.transformacion_inversa = pieza.global_transform.affine_inverse()
	if not _config_guias.is_empty():
		guias.contorno.mostrar(pieza, _ficha_pieza, bordes)


## El alumno avanza en «Bordes primero»: el contorno se pone verde por tramos y, al empezar la
## superficie plana, la línea pasa a la primera pasada de la superficie.
func _al_avanzar_bordes(bordes: ComprobadorTutorialBordes, fase_antes: StringName, hechos_antes: float) -> void:
	if _contorno_pendiente:
		_mostrar_contorno()
	if bordes.contorno_repasado() != hechos_antes:
		guias.contorno.actualizar()
		paso_actualizado.emit()
	var minimo := (bordes.paso as PasoTutorialBordes).fraccion_contorno_minima
	var contorno_hecho := hechos_antes < minimo and bordes.contorno_repasado() >= minimo
	if fase_antes != bordes.fase():
		paso_actualizado.emit()
	if (contorno_hecho or (fase_antes != bordes.fase() and hechos_antes < minimo)) and not _config_guias.is_empty():
		# Toca la superficie plana: la línea va a la primera pasada, como en «Pintar una pieza».
		_colocar_linea_inicial(_config_guias.get("linea", PasoTutorial.LINEA_NINGUNA))


## Apaga todas las guías y olvida la línea pendiente de dibujar.
func _apagar_guias() -> void:
	_contorno_pendiente = false
	_config_guias = {}
	_linea_pendiente = false
	guias.ocultar_todo()


func _pedir_linea(y_local: float) -> void:
	_linea_y = y_local
	_linea_pendiente = true
	_reintentos_linea = REINTENTOS_LINEA


func _dibujar_linea() -> void:
	var pieza := _pieza_montada()
	if pieza == null or _ficha_pieza == null or _config_guias.is_empty():
		guias.ocultar_linea()
		return
	var media := _ficha_pieza.dimensiones_m.x / 2.0 + ficha.prolongacion_linea_m
	guias.mostrar_linea(pieza, _ficha_pieza, _linea_y, -media, media)
	if guias.linea.sobre_pieza.find(1) < 0 and _reintentos_linea > 0:
		# Ningún rayo ha tocado la pieza (recién montada): otra vez en el próximo paso.
		_reintentos_linea -= 1
		_linea_pendiente = true


## La pieza montada en el caballete de este mundo (interfaz pública de pieces/).
func _pieza_montada() -> Node3D:
	for nodo in get_tree().get_nodes_in_group(PuestoPieza.GRUPO):
		var puesto := nodo as PuestoPieza
		if puesto != null and not puesto.is_queued_for_deletion() and puesto.get_world_3d() == get_world_3d():
			return puesto.obtener_pieza()
	return null


## Al terminar con el gatillo apretado, la última pasada también cuenta.
func _cerrar_pasadas_pendientes() -> void:
	if analizador == null:
		return
	for pasada in analizador.cerrar():
		if comprobador != null:
			comprobador.registrar_pasada(pasada)
	analizador = null


func _terminar_paso_superado(id_sesion: String) -> void:
	if GestorSesion.estado == GestorSesion.ESTADO_PINTANDO and GestorSesion.id_sesion == id_sesion:
		GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA)


## Decide el intento al llegar a resultados y lo guarda en el progreso del alumno.
func _cerrar_intento() -> void:
	if comprobador == null or not activo() or not resultado_paso.is_empty() or paso_actual() == null:
		return
	comprobador.registrar_resultado(GestorSesion.ultimo_resultado)
	var p := paso_actual()
	var superado := comprobador.superado()
	var resumen := comprobador.resumen()
	progreso.registrar_intento(GestorSesion.alumno, p.id, superado, resumen)
	resultado_paso = {
		"indice": indice_paso,
		"paso_id": p.id,
		"superado": superado,
		"lineas": comprobador.lineas_resultado(),
		"resumen": resumen,
	}
	paso_terminado.emit(indice_paso, superado)
