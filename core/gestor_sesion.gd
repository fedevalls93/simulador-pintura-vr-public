extends Node
## Gestor de sesión (autoload "GestorSesion"): el flujo de una práctica.
##
##   MENÚ ──iniciar_sesion()──> CUENTA ATRÁS ──> PINTANDO ──terminar_sesion()──>
##   EVALUANDO ──(EventBus.evaluacion_lista)──> RESULTADOS ──repetir()──> CUENTA ATRÁS
##                                                         ├─siguiente_alumno()──> MENÚ (solo el nombre)
##                                                         └─volver_al_menu()──> MENÚ
##   MENÚ ──recuperar_intento()──> RECUPERANDO ──(se repite lo guardado)──> PINTANDO
##
## Sistemas de pintado (varias capas, data/sistemas/): con un sistema elegido
## (seleccionar_sistema()), iniciar_sesion() pasa a ENTRE CAPAS, donde el alumno elige la
## capa (empezar_capa()); cada capa es una práctica normal (cuenta atrás, pintando, evaluando)
## con el producto y el espesor de la capa, y al evaluarse vuelve a ENTRE CAPAS. Al terminar la
## última (o terminar_sistema()), EventBus.sistema_terminado: evaluation/ evalúa el conjunto y
## contesta con evaluacion_sistema_lista -> RESULTADOS. PracticaSistema lleva el orden, las
## manos, lo que se deja secar y los errores de orden y de secado.
##
## «Dejar secar» (dejar_secar()): no hay esperas reales. Al terminar una mano o una capa el
## alumno elige un tiempo de la lista de data/secado/ y el tiempo salta de golpe: paint/ seca la
## pintura lo que toca (EventBus.secado_adelantado). En un sistema, lo dejado secar se juzga
## contra la ventana de repintado de cada producto (VentanaRepintado). La ayuda que ve el alumno
## depende del nivel (ConfiguracionSecado: ventana recomendada, hoja técnica o nada).
##
##   MENÚ ──iniciar_sesion()──> ENTRE CAPAS ──empezar_capa(k)──> CUENTA ATRÁS ──> PINTANDO
##     ──terminar_sesion()──> EVALUANDO ──> ENTRE CAPAS … ──(última capa / terminar_sistema())──>
##     EVALUANDO (sistema) ──(EventBus.evaluacion_sistema_lista)──> RESULTADOS
##
## Antes de iniciar: establecer_alumno(), pieza (la elige ui/ emitiendo
## EventBus.pieza_seleccionada), seleccionar_producto() y establecer_modo().
## Con práctica rápida (configuración), «Siguiente alumno» conserva pieza,
## producto, modo y altura, y al arrancar se recuerdan los del último intento.
##
## Pausa: quien monta la escena (core/principal) avisa con pausar()/reanudar() de
## lo que impide pintar (menú de pausa abierto, gafas quitadas, mando sin señal).
## Mientras dure, en la cuenta atrás o pintando, el reloj se para y la pistola no
## pinta ni cuenta tiempo (tampoco en examen: el tiempo en pausa no cuenta).
## No se usa get_tree().paused: la imagen, los mandos y los menús siguen vivos.
##
## Recuperación: GuardadoIntento (core/robustez/) guarda el intento en curso; si el
## programa se cerró de golpe, al arrancar ofrece recuperarlo (intento_recuperable).
##
## Preparación de la pieza: paint/ hornea la pieza en otro hilo en cuanto se monta
## (EventBus.preparacion_pintura). Si la cuenta atrás llega a 0 y aún no ha acabado,
## espera en 0 (sin parar la imagen; esperando_preparacion() = true) hasta
## configuracion.segundos_max_espera_preparacion.
##
## Rutina de preparación (fase 3d, rutina/): con la mesa a la vista (la pantalla «Antes de pintar» la pide: pedir_mesa()),
## el alumno mezcla y mide la viscosidad con las manos. rutina/ cuenta lo que hace (registrar_mezcla(), registrar_medida()) y
## aquí se convierte en un EstadoRutina por intento: la temperatura del taller (al azar en cada intento), la mezcla, la
## viscosidad que sale de ella y los ml que pasan al depósito de la pistola. Al empezar a pintar se manda a gun/, paint/ y
## evaluation/ (EventBus.rutina_aplicada, antes de sesion_iniciada) y la viscosidad de la mezcla entra en el producto con el que
## se pinta (producto_de_sesion()). La mesa se oculta al empezar la cuenta atrás; «Rellenar» (abrir_relleno()) la vuelve a abrir
## pintando, con el reloj en marcha. El modo feria (en_feria) y el tutorial no la piden: el equipo sale como dice la ficha.
##
## La preparación es OPCIONAL (paso «Preparación» del asistente, establecer_preparacion()): «Mezclar en la mesa» (PREPARACION_MESA) abre la
## mesa; «Ya preparada» (PREPARACION_YA_PREPARADA) no pasa por ella y el intento empieza con una preparación perfecta
## (EstadoRutina.preparar_perfecta(): la mezcla de la ficha, la pistola llena, limpia y purgada, la boquilla limpia y la pieza limpia y
## antiestática). Las dos rellenan el MISMO EstadoRutina, y gun/, paint/ y evaluation/ lo leen sin distinguir de dónde viene.
##
## Al terminar un intento preparado en la mesa (un producto suelto) se puede «Repetir con la misma mezcla» (repetir_misma_mezcla(): la pieza limpia,
## la misma mezcla y la pistola llena, limpia y purgada; si no se purgó o no se limpió, se avisa y se da como ayuda) o «Rehacer la mezcla» (repetir():
## a la mesa desde el principio). La vida útil de la mezcla (ficha del producto) se cuenta con el reloj de la sesión (_reloj_mezcla_s), también entre
## intentos: pasada, solo queda rehacerla.
##
## En EventBus emite sesion_iniciada (al acabar la cuenta atrás) y
## sesion_terminada; escucha pieza_seleccionada, preparacion_pintura y evaluacion_lista.
## Sus señales propias (abajo) son para ui/ y pieces/.
## Guarda el historial de intentos en un JSON (ruta en data/sesion/), en segundo
## plano para no frenar las gafas.

## Cambio de fase: ESTADO_MENU, ESTADO_CUENTA_ATRAS, ESTADO_PINTANDO,
## ESTADO_EVALUANDO, ESTADO_RESULTADOS o ESTADO_RECUPERANDO.
signal estado_cambiado(estado: StringName)
## Cada segundo de la cuenta atrás (3, 2, 1…). 0: la pieza aún se está preparando.
signal cuenta_atras_actualizada(segundos_restantes: int)
## Ha cambiado el alumno, la pieza, el producto, el modo o la práctica rápida.
signal configuracion_cambiada
## Nueva altura del centro de la pieza sobre el suelo (m).
signal altura_soporte_cambiada(altura_m: float)
## Qué se ve sobre la pieza en resultados: VISTA_ACABADO o VISTA_ESPESOR.
signal vista_pieza_cambiada(vista: StringName)
## Ha llegado el resultado (null si evaluation/ no respondió a tiempo).
signal resultado_recibido(resultado: ResultadoEvaluacion)
## Se ha añadido un intento al historial.
signal historial_actualizado
## La velocidad de pasada correcta ha cambiado (otra boquilla, pomo, presión o producto).
signal velocidad_correcta_cambiada(velocidad_m_s: float)
## La práctica se para o sigue. motivo: texto para el alumno (vacío al seguir).
signal pausa_cambiada(en_pausa: bool, motivo: String)
## Hay (o ya no hay) un intento interrumpido que se puede recuperar.
signal recuperacion_disponible_cambiada(disponible: bool)
## Se ha pedido recuperar un intento: GuardadoIntento repite su telemetría.
signal recuperacion_solicitada(intento: Dictionary)
## Avance de la recuperación (muestras repetidas de las totales).
signal recuperacion_progreso(hechas: int, total: int)
## Se ha descartado el intento interrumpido (GuardadoIntento borra sus ficheros).
signal recuperacion_descartada
## Ha cambiado el color de la pintura (índice de la paleta; -1 = el del producto).
signal color_cambiado(indice: int)
## Sistema de pintado: ha cambiado la capa, la mano, la velocidad del reloj o hay un error nuevo.
signal sistema_cambiado
## Se marca o se desmarca un paso de «hecho» de la rutina previa (RutinaPrevia.HECHOS), o se vuelven a pedir.
signal rutina_cambiada
## La mesa de preparación se ha abierto (true) o cerrada (false): core/principal la enseña u oculta (rutina/).
signal mesa_cambiada(visible: bool)
## Ha llegado el resultado de un sistema completo (null si evaluation/ no respondió a tiempo).
signal resultado_sistema_recibido(resultado: ResultadoSistema)

## Preparación de la pintura (paso «Preparación» del asistente; data/asistente/): en la mesa con las manos, o ya preparada.
const PREPARACION_MESA := &"mesa"
const PREPARACION_YA_PREPARADA := &"preparada"

const ESTADO_MENU := &"menu"
const ESTADO_CUENTA_ATRAS := &"cuenta_atras"
const ESTADO_PINTANDO := &"pintando"
const ESTADO_EVALUANDO := &"evaluando"
const ESTADO_RESULTADOS := &"resultados"
const ESTADO_RECUPERANDO := &"recuperando"
## Sistema de pintado: entre una capa y la siguiente («Dejar secar» y elección de capa).
const ESTADO_ENTRE_CAPAS := &"entre_capas"

## Aprendizaje: con ayudas visuales. Examen: sin ayudas.
const MODO_APRENDIZAJE := &"aprendizaje"
const MODO_EXAMEN := &"examen"
## Tutorial para principiantes (tutorial/): con ayudas; cada intento es un paso del tutorial.
const MODO_TUTORIAL := &"tutorial"

const VISTA_ACABADO := &"acabado"
const VISTA_ESPESOR := &"espesor"

const MOTIVO_COMPLETADA := &"completada"
const MOTIVO_CANCELADA := &"cancelada"

const RUTA_CONFIGURACION := "res://data/sesion/por_defecto.tres"
## Criterios de los sistemas de pintado (data/evaluacion_sistemas/).
const CRITERIOS_SISTEMA_ID := "por_defecto"
const LONGITUD_MAXIMA_NOMBRE := 40
## Carril de TareaSegundoPlano de las escrituras del historial (una tras otra).
const CARRIL_HISTORIAL := "historial_intentos"

var configuracion: ConfiguracionSesion = null
var estado: StringName = ESTADO_MENU
var alumno: String = ""
var pieza: FichaPieza = null
var producto: FichaProducto = null
var pistola: FichaPistola = null
var modo: StringName = MODO_APRENDIZAJE
## Nivel de dificultad (id de data/dificultad/): decide las tolerancias de la nota.
var dificultad: String = "medio"
## Tipo de mano que se va a dar (CriteriosEvaluacion.MANO_NORMAL o MANO_CAPA_FINA): decide el
## espesor objetivo con el que se evalúa y la velocidad correcta. Se elige antes de pintar.
var tipo_mano: String = CriteriosEvaluacion.MANO_NORMAL
## Altura del centro de la pieza sobre el suelo (m).
var altura_soporte_m: float = 0.0
var vista_pieza: StringName = VISTA_ACABADO
## En resultados, si la vista de la pieza se alterna sola (se apaga al elegirla a mano).
var alternar_vista_automatico: bool = true
var id_sesion: String = ""
## Segundos pintando en el intento actual (sin contar las pausas).
var tiempo_pintando_s: float = 0.0
var ultimo_resultado: ResultadoEvaluacion = null
## Intentos guardados, del más antiguo al más reciente (ver _resumen_intento()).
## Cada intento es un diccionario que no se modifica después de añadirlo.
var historial: Array[Dictionary] = []
## false en el modo feria (feria/): los intentos no se anotan en el historial ni se guardan nada
## (no hay datos personales en el stand).
var historial_activo: bool = true
## true: el menú solo pide el nombre (pieza, producto y modo ya elegidos).
var practica_rapida_activa: bool = false
## Intento interrumpido que se puede recuperar (vacío = ninguno). Ver GuardadoIntento.
var intento_recuperable: Dictionary = {}
## Colores que se pueden elegir (data/colores/) y el elegido (-1 = el del producto).
var paleta: PaletaColores = null
var color_indice: int = -1
## Sistema de pintado elegido (null = un producto suelto). Se elige antes de pintar. Con productos elegidos por
## capa (asistente de la práctica), es una copia con ellos (SistemaPintado.con_productos).
var sistema: SistemaPintado = null
## Color de cada capa del sistema elegido en el asistente (índice de data/colores/; -1 = el de color_indice, como
## antes). Ver establecer_colores_capas().
var colores_capas: PackedInt32Array = PackedInt32Array()
## Nombres del asistente de la práctica y lo último que eligió cada uno (ConfiguracionSesion.ruta_jugadores).
var jugadores: ListaJugadores = null
## Práctica del sistema en marcha (null = no hay o es de un producto suelto).
var practica_sistema: PracticaSistema = null
## Criterios de los sistemas (pesos de la nota, errores, velocidades del reloj).
var criterios_sistema: CriteriosSistema = null
## Último resultado de un sistema completo (null si la última práctica no era de un sistema).
var ultimo_resultado_sistema: ResultadoSistema = null
## «Dejar secar»: tiempos que se pueden elegir y ayuda por nivel (data/secado/).
var configuracion_secado: ConfiguracionSecado = null
## Producto suelto: segundos dejados secar en el intento (salen en el historial).
var secado_total_s: float = 0.0

var _restante_s: float = 0.0
var _ultimo_segundo_anunciado: int = -1
var _espera_evaluacion_s: float = 0.0
var _tiempo_vista_s: float = 0.0
var _inicializado: bool = false
## Lo que impide pintar ahora (id -> texto). Solo para en cuenta atrás y pintando.
var _motivos_pausa: Dictionary = {}
var _pausa_avisada: bool = false
var _motivo_avisado: String = ""
var _terminar_tras_recuperar: bool = false
var _guardados: Array[TareaSegundoPlano] = []
## Piezas que paint/ está preparando (id de EventBus.preparacion_pintura -> true).
var _preparaciones: Dictionary = {}
## Segundos que la cuenta atrás lleva esperando en 0 a que acabe la preparación.
var _espera_preparacion_s: float = 0.0
## Criterios ajustados a la dificultad: "criterios_id|nivel" -> CriteriosEvaluacion.
var _criterios_ajustados: Dictionary = {}
## Equipo de la pistola tal como lo regula el alumno (lo dicen gun/ por EventBus) y la
## velocidad de pasada correcta con él (0 = aún no se puede calcular: falta producto o pistola).
var _equipo := EquipoPulverizacion.new()
var _velocidad_correcta_m_s: float = 0.0
var _clave_velocidad: String = ""
## Sistema: id común de la práctica (cada capa es id_sistema + "_capaN").
var _id_sistema: String = ""
## Se está evaluando el sistema completo (no una capa).
var _evaluando_sistema: bool = false
## Producto suelto: ya ha salido pintura en el intento y lo dejado secar desde la última.
var _hay_pintura: bool = false
var _secado_desde_pintura_s: float = 0.0
## Color con que se pintó cada capa (índice -> Color): el fondo que deja ver la de encima.
var _colores_capas: Dictionary = {}
## Pasos de «hecho» de la rutina previa marcados (id -> true). Ver marcar_hecho().
var _hechos_rutina: Dictionary = {}
## Ayuda de oreo del producto que se pinta (solo aprendizaje). Ver aviso_oreo().
var _ayuda_oreo := AyudaOreo.new()

## Rutina de preparación (fase 3d). true en el modo feria (lo pone feria/): no pide la rutina.
var en_feria: bool = false
## Valores de la rutina (data/rutina/). null si no existe: no hay rutina.
var configuracion_rutina: ConfiguracionRutina = null
## Intento que se prepara -> EstadoRutina. La clave es la capa del sistema (0, 1…) o −1 (un producto suelto, o lo que se prepara
## en «Antes de pintar» antes de elegir capa). Se gasta al empezar a pintar.
var _rutinas: Dictionary = {}
## Cómo se prepara la pintura de este alumno (paso «Preparación» del asistente): en la mesa o «ya preparada». Ver establecer_preparacion().
var preparacion: StringName = PREPARACION_MESA
## Lo que lleva ahora el depósito de la pistola (-> float, ml; negativo = sin límite): lo pone core/principal (gun/). Con él, «Rellenar» con
## la pintura ya preparada repone el depósito lleno (reponer_deposito()).
var consulta_deposito_ml: Callable = Callable()
## true si se está repitiendo desde resultados con la rutina pedida (la ui abre «Antes de pintar»).
var repitiendo_con_rutina: bool = false
var _mesa_visible: bool = false
var _mesa_capa: int = -1
var _mesa_rellenando: bool = false
## La mezcla nueva del relleno en curso (solo sus ml y su viscosidad).
var _relleno: EstadoRutina = null
## La rutina del intento en curso (la que se mandó con EventBus.rutina_aplicada).
var _rutina_aplicada: EstadoRutina = null
## La pistola entre CAPAS de un sistema (fase 3d-2): tras pintar una capa queda sucia (restos del producto y la boquilla sin limpiar) hasta que
## la limpia en la mesa. Entre intentos («Repetir») y con un alumno nuevo la pistola llega limpia (_limpiar_rutina lo olvida).
var _pistola_sucia: bool = false
## true si el alumno ha pulsado «Limpiar la pistola» en resultados tras pintar (si no, el aviso «sin limpiar» sigue).
var _pistola_limpiada_al_terminar: bool = false
var _pistola_restos_de: String = ""
var _pistola_asimetria: float = 0.0
## Aviso «¿Has purgado la pistola?» (Medio): ya se ha dado en esta capa y hasta qué segundo de la práctica se enseña.
var _aviso_purga_dado: bool = false
var _aviso_purga_hasta_s: float = -1.0
## Azar de la temperatura del taller (los tests le ponen semilla).
var azar_rutina := RandomNumberGenerator.new()
## Productos elegidos por capa para el sistema (vacío = los de data/). Se vuelven a poner al recargar las fichas.
var _productos_sistema: PackedStringArray = PackedStringArray()
## Pistola elegida en el asistente (id de data/pistolas/; vacío = la de data/sesion/).
var _pistola_id: String = ""
## Reloj de la sesión (s) con el que se mide la vida útil de la mezcla: cuenta siempre (también entre intentos y en resultados).
var _reloj_mezcla_s: float = 0.0
## Los vasos medidores de data/rutina/vasos/ (se cargan al iniciar) y su forma por id (para leer el nivel de la mezcla).
var _vasos_medidores: Array[FichaVasoMedidor] = []
var _formas_vaso: Dictionary = {}
## Contador de mezclas de esta sesión (para su identificador).
var _mezclas_hechas: int = 0


func _ready() -> void:
	if not _inicializado:
		inicializar(load(RUTA_CONFIGURACION) as ConfiguracionSesion)


## Carga la configuración, la pistola y el historial, y se conecta al EventBus.
## Con práctica rápida recupera la pieza, el producto y el modo del último intento.
## Los tests la llaman con una configuración propia sin añadir el nodo al árbol.
func inicializar(config: ConfiguracionSesion) -> void:
	_inicializado = true
	esperar_guardados()
	configuracion = config
	if configuracion == null:
		push_error("GestorSesion: no se pudo cargar la configuración '%s'." % RUTA_CONFIGURACION)
		configuracion = ConfiguracionSesion.new()
	for error in configuracion.validar():
		push_error("GestorSesion: configuración incorrecta: %s" % error)
	pistola = Fichas.pistola(configuracion.pistola_id) if not configuracion.pistola_id.is_empty() else null
	paleta = PaletaColores.por_defecto()
	for error in paleta.validar():
		push_error("GestorSesion: data/colores incorrecto: %s" % error)
	altura_soporte_m = configuracion.altura_soporte_defecto_m
	dificultad = configuracion.dificultad_por_defecto
	criterios_sistema = Fichas.criterios_sistema(CRITERIOS_SISTEMA_ID) \
			if ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_EVALUACION_SISTEMAS, CRITERIOS_SISTEMA_ID)) else null
	if criterios_sistema == null:
		criterios_sistema = CriteriosSistema.new()
	for error in criterios_sistema.validar():
		push_error("GestorSesion: data/evaluacion_sistemas incorrecto: %s" % error)
	recargar_secado()
	configuracion_rutina = ConfiguracionRutina.por_defecto()
	if configuracion_rutina != null:
		for error in configuracion_rutina.validar():
			push_error("GestorSesion: data/rutina incorrecto: %s" % error)
		_vasos_medidores = FichaVasoMedidor.todos()
		_formas_vaso.clear()
	azar_rutina.randomize()
	_cargar_historial()
	_pistola_id = ""
	jugadores = ListaJugadores.new(configuracion.ruta_jugadores, _nombres_del_historial())
	_recordar_ultima_practica()
	if not EventBus.pieza_seleccionada.is_connected(_al_seleccionar_pieza):
		EventBus.pieza_seleccionada.connect(_al_seleccionar_pieza)
	if not EventBus.evaluacion_lista.is_connected(_al_recibir_evaluacion):
		EventBus.evaluacion_lista.connect(_al_recibir_evaluacion)
	if not EventBus.preparacion_pintura.is_connected(_al_cambiar_preparacion):
		EventBus.preparacion_pintura.connect(_al_cambiar_preparacion)
	# El equipo de la pistola, para saber la velocidad correcta con él.
	if not EventBus.boquilla_cambiada.is_connected(_al_cambiar_boquilla):
		EventBus.boquilla_cambiada.connect(_al_cambiar_boquilla)
	if not EventBus.presion_aire_cambiada.is_connected(_al_cambiar_presion):
		EventBus.presion_aire_cambiada.connect(_al_cambiar_presion)
	if not EventBus.reguladores_cambiados.is_connected(_al_cambiar_reguladores):
		EventBus.reguladores_cambiados.connect(_al_cambiar_reguladores)
	# Cuándo sale pintura (manos y secado) y la evaluación del conjunto de un sistema.
	if not EventBus.telemetria_pistola_actualizada.is_connected(_al_recibir_telemetria):
		EventBus.telemetria_pistola_actualizada.connect(_al_recibir_telemetria)
	if not EventBus.evaluacion_sistema_lista.is_connected(_al_recibir_evaluacion_sistema):
		EventBus.evaluacion_sistema_lista.connect(_al_recibir_evaluacion_sistema)
	_actualizar_velocidad_correcta()


func _process(delta: float) -> void:
	avanzar(delta)


# --- Preparación ---------------------------------------------------------------

## Ayudas visuales en aprendizaje y tutorial; nunca en examen.
func ayudas_visuales_activas() -> bool:
	return modo != MODO_EXAMEN


## Nombre del alumno (sin espacios sobrantes). Devuelve false si está vacío.
func establecer_alumno(nombre: String) -> bool:
	var limpio := nombre.strip_edges().left(LONGITUD_MAXIMA_NOMBRE)
	if limpio.is_empty():
		return false
	alumno = limpio
	# Los nombres usados salen en la lista del asistente (no en el modo feria: allí no se guarda nada).
	if historial_activo and jugadores != null:
		jugadores.anadir(limpio)
	configuracion_cambiada.emit()
	return true


## Producto para la pieza elegida (debe estar en sus productos permitidos).
func seleccionar_producto(producto_id: String) -> bool:
	if pieza != null and not pieza.admite_producto(producto_id):
		return false
	var ficha := Fichas.producto(producto_id)
	if ficha == null:
		return false
	if practica_sistema != null:
		return false
	sistema = null
	_productos_sistema = PackedStringArray()
	colores_capas = PackedInt32Array()
	producto = ficha
	if not producto.admite_capa_fina():
		tipo_mano = CriteriosEvaluacion.MANO_NORMAL
	_comprobar_color()
	_actualizar_velocidad_correcta()
	configuracion_cambiada.emit()
	return true


## Tipo de mano (CriteriosEvaluacion.MANO_NORMAL o MANO_CAPA_FINA). Como el modo: solo en el
## menú o en resultados. La capa fina solo si el producto la admite (FichaProducto.admite_capa_fina).
func establecer_tipo_mano(tipo: String) -> bool:
	if estado != ESTADO_MENU and estado != ESTADO_RESULTADOS:
		return false
	if tipo != CriteriosEvaluacion.MANO_NORMAL and tipo != CriteriosEvaluacion.MANO_CAPA_FINA:
		return false
	if tipo == CriteriosEvaluacion.MANO_CAPA_FINA and (producto == null or not producto.admite_capa_fina()):
		return false
	tipo_mano = tipo
	_actualizar_velocidad_correcta()
	configuracion_cambiada.emit()
	return true


## Tipo de mano con el que se juzga la práctica ahora: el elegido o, en el tutorial, en un
## sistema de pintado (o si el producto no admite capa fina), mano normal.
func tipo_mano_efectivo() -> String:
	if modo == MODO_TUTORIAL or sistema_efectivo() != null or producto == null or not producto.admite_capa_fina():
		return CriteriosEvaluacion.MANO_NORMAL
	return tipo_mano


## true si ahora se puede cambiar el color: entre piezas (menú, resultados o la cuenta
## atrás, antes de echar pintura), nunca a mitad de capa.
func puede_cambiar_color() -> bool:
	return estado == ESTADO_MENU or estado == ESTADO_RESULTADOS or estado == ESTADO_CUENTA_ATRAS \
			or estado == ESTADO_ENTRE_CAPAS


## Elige el color de la paleta (índice; -1 = el del producto). Devuelve false si no se
## puede ahora o si el color no vale para el producto (imprimación / acabado).
func establecer_color(indice: int) -> bool:
	if not puede_cambiar_color():
		return false
	if indice >= 0 and (paleta == null or not _color_vale(indice)):
		return false
	if indice == color_indice:
		return true
	color_indice = indice
	color_cambiado.emit(color_indice)
	return true


## Color con el que se pintará (el elegido o el del producto).
func color_pintura() -> Color:
	if color_indice >= 0 and paleta != null and color_indice < paleta.cantidad():
		return paleta.colores[color_indice]
	return producto.color if producto != null else Color.WHITE


## Nombre del color ("" = el del producto).
func nombre_color() -> String:
	if color_indice >= 0 and paleta != null and color_indice < paleta.cantidad():
		return paleta.nombres[color_indice]
	return ""


## El color de cada capa del sistema elegido (asistente de la práctica): índices de data/colores/, uno por capa
## (-1 = la capa usa color_indice o el de su producto, como antes). Como el color: solo entre piezas. Devuelve false
## si no hay sistema, si no cuadra el número de capas o si un color no vale para el producto de su capa.
func establecer_colores_capas(indices: PackedInt32Array) -> bool:
	if not puede_cambiar_color() or sistema == null or practica_sistema != null or indices.size() != sistema.numero_capas():
		return false
	for k in indices.size():
		if indices[k] >= 0 and (paleta == null or not paleta.vale_para(indices[k], sistema.capa(k).producto_base())):
			return false
	colores_capas = indices.duplicate()
	color_cambiado.emit(color_indice)
	return true


## Id de la pistola con la que se pinta (la elegida en el asistente o la de data/sesion/).
func pistola_id() -> String:
	return _pistola_id if not _pistola_id.is_empty() else configuracion.pistola_id


## Elige la pistola (id de data/pistolas/). Como el modo: solo en el menú o en resultados.
func seleccionar_pistola(id: String) -> bool:
	if estado != ESTADO_MENU and estado != ESTADO_RESULTADOS:
		return false
	if id.is_empty() or not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PISTOLAS, id)):
		return false
	var ficha := Fichas.pistola(id)
	if ficha == null:
		return false
	_pistola_id = id
	pistola = ficha
	_actualizar_velocidad_correcta()
	configuracion_cambiada.emit()
	return true


## Solo en el menú o en resultados: con la práctica en marcha el modo no cambia (si
## no, un examen podría pasar a aprendizaje y recuperar las ayudas).
func establecer_modo(nuevo_modo: StringName) -> bool:
	if nuevo_modo != MODO_APRENDIZAJE and nuevo_modo != MODO_EXAMEN and nuevo_modo != MODO_TUTORIAL:
		return false
	if estado != ESTADO_MENU and estado != ESTADO_RESULTADOS:
		return false
	modo = nuevo_modo
	# En el tutorial la mano es siempre normal: la velocidad correcta puede cambiar.
	_actualizar_velocidad_correcta()
	configuracion_cambiada.emit()
	return true


## Nivel de dificultad (id de data/dificultad/). Como el modo: solo en el menú o en
## resultados. Devuelve false si no se puede o no existe.
func establecer_dificultad(id: String) -> bool:
	if estado != ESTADO_MENU and estado != ESTADO_RESULTADOS:
		return false
	if not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_DIFICULTAD, id)):
		return false
	dificultad = id
	configuracion_cambiada.emit()
	return true


## Perfil del nivel de dificultad elegido (null si no existe).
func perfil_dificultad() -> PerfilDificultad:
	if dificultad.is_empty() or not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_DIFICULTAD, dificultad)):
		return null
	return Fichas.dificultad(dificultad)


## Criterios con los que se juzga la práctica: los de la pieza con las tolerancias del
## nivel de dificultad elegido. Los usan evaluation/, el panel de cobertura y las ayudas.
func criterios_practica(ficha_pieza: FichaPieza = null) -> CriteriosEvaluacion:
	var ficha := ficha_pieza if ficha_pieza != null else pieza
	if ficha == null:
		return null
	var nivel := nivel_dificultad_efectivo()
	var base := Fichas.criterios(ficha.criterios_evaluacion_id)
	if base == null:
		return null
	# Se guarda la copia ajustada (se pide en cada lectura en vivo). Si los criterios base
	# han cambiado (otro objeto u otra carpeta de informes, en los tests), se rehace.
	var clave := "%s|%s|%s" % [ficha.criterios_evaluacion_id, nivel, tipo_mano_efectivo()]
	var guardados: CriteriosEvaluacion = _criterios_ajustados.get(clave)
	if guardados == null or guardados.get_meta(&"base", null) != base \
			or guardados.carpeta_informes != base.carpeta_informes:
		guardados = Fichas.criterios_con_dificultad(ficha.criterios_evaluacion_id, nivel)
		guardados.tipo_mano = tipo_mano_efectivo()
		# Con la referencia, los criterios base no se descargan mientras se usan.
		guardados.set_meta(&"base", base)
		_criterios_ajustados[clave] = guardados
		guardados.velocidad_correcta_m_s = _velocidad_correcta_m_s
	return guardados


## Nivel de dificultad con el que se juzga la práctica ahora: el elegido en el menú o, en
## el tutorial, siempre el de configuracion.dificultad_tutorial (Fácil).
func nivel_dificultad_efectivo() -> String:
	return configuracion.dificultad_tutorial if modo == MODO_TUTORIAL else dificultad


## Velocidad de pasada (m/s) que deposita el espesor objetivo del producto elegido, por mano,
## con el equipo que hay ahora en la pistola (boquilla, caudal, abanico y presión) a la
## distancia óptima y con el solape objetivo (core/velocidad_correcta.gd). Se recalcula sola
## cuando el alumno cambia el equipo o el producto. 0 = no se puede calcular todavía.
func velocidad_correcta_m_s() -> float:
	return _velocidad_correcta_m_s


## Altura del centro de la pieza (m), limitada al rango de la configuración.
## No se puede cambiar mientras se pinta. Devuelve la altura aplicada.
func establecer_altura_soporte(altura_m: float) -> float:
	if estado == ESTADO_PINTANDO or estado == ESTADO_CUENTA_ATRAS or estado == ESTADO_RECUPERANDO:
		return altura_soporte_m
	altura_soporte_m = clampf(altura_m, configuracion.altura_soporte_min_m, configuracion.altura_soporte_max_m)
	altura_soporte_cambiada.emit(altura_soporte_m)
	return altura_soporte_m


## Sube (pasos > 0) o baja (pasos < 0) la pieza un número de pasos.
func ajustar_altura_soporte(pasos: int) -> float:
	return establecer_altura_soporte(altura_soporte_m + pasos * configuracion.paso_altura_m)


## Lo que falta para poder empezar (vacío = se puede empezar).
func requisitos_pendientes() -> PackedStringArray:
	var pendientes := PackedStringArray()
	if alumno.is_empty():
		pendientes.append("Falta el nombre del alumno.")
	if pieza == null:
		pendientes.append("Falta elegir la pieza.")
	if sistema_efectivo() != null:
		# Un sistema trae sus productos: no dependen de los permitidos de la pieza.
		for error in sistema.validar():
			pendientes.append("El sistema «%s» es incorrecto: %s" % [sistema.nombre, error])
			break
	elif producto == null:
		pendientes.append("Falta elegir el producto.")
	elif pieza != null and not pieza.admite_producto(producto.id):
		pendientes.append("El producto no es válido para esta pieza.")
	if pistola == null:
		pendientes.append("No se encuentra la ficha de la pistola.")
	return pendientes


# --- Cambio de alumno ----------------------------------------------------------------

## Deja el puesto listo para el siguiente alumno sin recargar nada: menú sin
## nombre y, con práctica rápida, la misma pieza, producto, modo y altura (el
## menú solo pide el nombre). No se puede mientras se pinta, evalúa o recupera.
func siguiente_alumno() -> bool:
	if estado == ESTADO_PINTANDO or estado == ESTADO_EVALUANDO or estado == ESTADO_RECUPERANDO:
		return false
	# Entre capas (o en la cuenta atrás de una capa) el sistema del alumno anterior se abandona.
	_cancelar_sistema()
	_limpiar_rutina()
	alumno = ""
	# El tutorial es de cada alumno: el siguiente empieza en aprendizaje (desde el
	# menú puede entrar en su propio tutorial).
	if modo == MODO_TUTORIAL:
		modo = MODO_APRENDIZAJE
	practica_rapida_activa = configuracion.practica_rapida and pieza != null and producto != null
	configuracion_cambiada.emit()
	establecer_vista_pieza(VISTA_ACABADO)
	_cambiar_estado(ESTADO_MENU)
	return true


## Igual que siguiente_alumno() (nombre anterior, se mantiene por compatibilidad).
func cambiar_alumno() -> bool:
	return siguiente_alumno()


## true si el menú puede pedir solo el nombre (pieza y producto ya elegidos).
func practica_rapida_lista() -> bool:
	return practica_rapida_activa and pieza != null and producto != null


## Pasa del menú rápido a los pasos completos (para cambiar pieza, producto o modo).
func salir_de_practica_rapida() -> void:
	if not practica_rapida_activa:
		return
	practica_rapida_activa = false
	_limpiar_rutina()
	configuracion_cambiada.emit()


# --- Flujo de la práctica ----------------------------------------------------------

## Empieza un intento: cuenta atrás y después EventBus.sesion_iniciada.
## Si se pasa pieza_id y es otra pieza, se selecciona antes (emite pieza_seleccionada).
## Si había un intento interrumpido sin recuperar, se descarta (queda en el historial).
func iniciar_sesion(pieza_id: String = "") -> bool:
	if estado != ESTADO_MENU and estado != ESTADO_RESULTADOS:
		return false
	if not pieza_id.is_empty() and (pieza == null or pieza.id != pieza_id):
		var ficha := Fichas.pieza(pieza_id)
		if ficha == null:
			return false
		EventBus.pieza_seleccionada.emit(ficha)
	if not requisitos_pendientes().is_empty():
		return false
	if not intento_recuperable.is_empty():
		descartar_intento_recuperable()
	ultimo_resultado_sistema = null
	recargar_fichas()
	if sistema_efectivo() != null:
		return _iniciar_sistema()
	practica_sistema = null
	id_sesion = _nuevo_id_sesion()
	_arrancar_intento()
	return true


## true si ahora se puede abrir el editor de fichas (productos, pistolas y sistemas): solo en
## el menú o en resultados, nunca con una práctica o un sistema en marcha. Desde las gafas
## (profesor = false), además, nunca en modo examen: el alumno no puede cambiar los valores
## con los que se le evalúa. Desde la ventana del profesor (monitor del PC) sí.
func puede_editar_fichas(profesor: bool = false) -> bool:
	if estado != ESTADO_MENU and estado != ESTADO_RESULTADOS:
		return false
	if practica_sistema != null:
		return false
	return profesor or modo != MODO_EXAMEN


## Vuelve a leer la pistola, el producto y el sistema elegidos (con los cambios del editor de
## fichas, Sobrescrituras). Se hace al empezar cada práctica y al guardar en el editor.
func recargar_fichas() -> void:
	recargar_secado()
	var id_pistola := pistola_id()
	if not id_pistola.is_empty():
		pistola = Fichas.pistola(id_pistola)
	if practica_sistema != null:
		return
	if sistema != null and ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_SISTEMAS, sistema.id)):
		var recargado := Fichas.sistema(sistema.id)
		var con_productos := recargado.con_productos(_productos_sistema) if recargado != null else null
		sistema = con_productos if con_productos != null else recargado
		producto = sistema.capa(0).producto_efectivo()
	elif producto != null and ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, producto.id)):
		producto = Fichas.producto(producto.id)
	_actualizar_velocidad_correcta()
	configuracion_cambiada.emit()


## Cuenta atrás (o a pintar ya) con el id_sesion, la pieza y el producto puestos.
func _arrancar_intento() -> void:
	# Pintando no se dibuja nada nuevo: la mesa se oculta al empezar (cuenta atrás, o pintar ya si no la hay).
	_cerrar_mesa()
	_reiniciar_secado()
	# Cada capa (o intento) empieza con la pistola por limpiar y sin mano anterior que orear.
	_hechos_rutina.erase(RutinaPrevia.HECHO_LIMPIAR_PISTOLA)
	_ayuda_oreo = AyudaOreo.new(producto.tiempo_oreo_s if producto != null else 0.0,
			AjustesPintura.por_defecto().separacion_manos_s)
	ultimo_resultado = null
	tiempo_pintando_s = 0.0
	_espera_preparacion_s = 0.0
	establecer_vista_pieza(VISTA_ACABADO)
	if configuracion.segundos_cuenta_atras <= 0.0:
		_comenzar_pintura()
	else:
		_restante_s = configuracion.segundos_cuenta_atras
		_ultimo_segundo_anunciado = -1
		_cambiar_estado(ESTADO_CUENTA_ATRAS)
		_anunciar_cuenta_atras()


## Termina el intento. Durante la cuenta atrás, la anula y vuelve al menú.
## Pintando (también en pausa): "completada" pasa a evaluar; "cancelada" vuelve
## al menú (queda en el historial).
func terminar_sesion(motivo: StringName = MOTIVO_COMPLETADA) -> bool:
	if estado == ESTADO_CUENTA_ATRAS:
		# En un sistema, anular la cuenta atrás de una capa abandona todo el sistema.
		_cancelar_sistema()
		_cambiar_estado(ESTADO_MENU)
		return true
	if estado != ESTADO_PINTANDO:
		return false
	EventBus.sesion_terminada.emit(id_sesion, motivo)
	_ensuciar_pistola()
	if motivo == MOTIVO_CANCELADA:
		# En un sistema, cancelar una capa cancela todo el sistema.
		_anadir_al_historial(_resumen_intento(null, "cancelado"))
		practica_sistema = null
		_cambiar_estado(ESTADO_MENU)
	else:
		if practica_sistema != null:
			practica_sistema.terminar_capa()
			sistema_cambiado.emit()
		_espera_evaluacion_s = 0.0
		_evaluando_sistema = false
		_cambiar_estado(ESTADO_EVALUANDO)
	return true


## Desde el menú de pausa: anula el intento en curso (queda en el historial como
## cancelado) y empieza otro con la misma pieza, producto y modo, con la pieza limpia.
## Solo en la cuenta atrás o pintando.
func reiniciar_pieza() -> bool:
	if estado != ESTADO_PINTANDO and estado != ESTADO_CUENTA_ATRAS:
		return false
	# Con la rutina pedida, el intento nuevo conserva la mezcla (la misma pintura y la misma temperatura) con el depósito lleno.
	var mezcla := _rutina_aplicada.duplicate(true) as EstadoRutina if _rutina_aplicada != null and _rutina_aplicada.pedida else null
	var clave := practica_sistema.indice_actual if practica_sistema != null else -1
	terminar_sesion(MOTIVO_CANCELADA)
	if mezcla != null and rutina_pedida():
		mezcla.rellenos = []
		mezcla.segundos_sin_pintura = 0.0
		_rutinas[clave] = mezcla
	return iniciar_sesion()


## Desde el menú de pausa: anula el intento en curso (cancelado) y vuelve al menú
## para elegir otra pieza. También desde resultados. Devuelve false si no se puede.
func cambiar_de_pieza() -> bool:
	if estado == ESTADO_PINTANDO or estado == ESTADO_CUENTA_ATRAS:
		terminar_sesion(MOTIVO_CANCELADA)
	return volver_al_menu()


## true si hay un intento en marcha (cuenta atrás o pintando).
func practica_en_marcha() -> bool:
	return estado == ESTADO_PINTANDO or estado == ESTADO_CUENTA_ATRAS


## Otro intento con la misma pieza, producto y modo. Con la mesa es «Rehacer la mezcla» (vuelve a la mesa desde el principio); con la pintura «Ya
## preparada», empieza otra vez con todo perfecto. Repetir con la mezcla ya hecha: repetir_misma_mezcla().
func repetir() -> bool:
	if estado != ESTADO_RESULTADOS:
		return false
	# Con la mesa, otro intento necesita pintura nueva: se vuelve a «Antes de pintar» (mesa con otra temperatura). Con la pintura ya preparada,
	# el intento nuevo sale otra vez con la preparación perfecta (sin pasar por la mesa).
	if mesa_pedida() and sistema_efectivo() == null:
		_rutinas.clear()
		repitiendo_con_rutina = true
		establecer_vista_pieza(VISTA_ACABADO)
		_cambiar_estado(ESTADO_MENU)
		return true
	return iniciar_sesion()


## true si en resultados se ofrecen las dos formas de repetir («Repetir con la misma mezcla» y «Rehacer la mezcla»): solo con la preparación en la
## mesa y un producto suelto (en «Ya preparada», en el modo feria y en los sistemas, «Repetir» como siempre).
func ofrece_misma_mezcla() -> bool:
	return estado == ESTADO_RESULTADOS and mesa_pedida() and sistema_efectivo() == null and _rutina_aplicada != null and _rutina_aplicada.pedida \
			and _rutina_aplicada.preparacion == EstadoRutina.PREPARACION_MESA


## true si ahora se puede repetir con la misma mezcla: hay mezcla del intento anterior y no ha pasado su vida útil. Que no se purgara o no se limpiara la
## pistola NO lo impide (se avisa y se da limpia: aviso_misma_mezcla()).
func puede_repetir_misma_mezcla() -> bool:
	return ofrece_misma_mezcla() and _rutina_aplicada.total_ml() > 0.0 and not mezcla_caducada()


## true si la mezcla del intento anterior ha pasado su vida útil (la de la ficha; sin dato, nunca).
func mezcla_caducada() -> bool:
	return _rutina_aplicada != null and _rutina_aplicada.mezcla_caducada(_reloj_mezcla_s)


## Lo que se dice junto a «Repetir con la misma mezcla» (textos de data/rutina/): por qué no se puede (sin mezcla o caducada) o, si no se purgó o no
## se limpió la pistola, que esta vez se da limpia; si no, que vuelve llena, limpia y purgada. Vacío si no se ofrece.
func aviso_misma_mezcla() -> String:
	if not ofrece_misma_mezcla() or configuracion_rutina == null:
		return ""
	var r := _rutina_aplicada
	if r.total_ml() <= 0.0:
		return configuracion_rutina.texto("sin_mezcla_para_repetir")
	if mezcla_caducada():
		return configuracion_rutina.texto("mezcla_caducada").replace("{min}", FormatoEs.num(r.vida_util_s / 60.0, 0))
	var falta := r.falta_en_pistola()
	if not falta.is_empty():
		return configuracion_rutina.texto("aviso_ayuda_pistola").replace("{falta}", falta)
	return configuracion_rutina.texto("misma_mezcla_lista")


## «Repetir con la misma mezcla» (desde resultados): otro intento con la pieza limpia y la mezcla ya hecha (mismas proporciones, viscosidad, temperatura y
## errores de mezcla), sin pasar por la mesa: la pistola vuelve llena, limpia y purgada (EstadoRutina.preparar_misma_mezcla; si no se purgó o no se limpió,
## queda anotado como ayuda en el nuevo intento). Devuelve false si no se puede (puede_repetir_misma_mezcla()).
func repetir_misma_mezcla() -> bool:
	if not puede_repetir_misma_mezcla():
		return false
	var mezcla := _rutina_aplicada.duplicate(true) as EstadoRutina
	mezcla.preparar_misma_mezcla(id_sesion)
	_rutinas.clear()
	_rutinas[-1] = mezcla
	repitiendo_con_rutina = false
	return iniciar_sesion()


## Vuelve al menú con los pasos completos (para cambiar de pieza, producto o modo).
func volver_al_menu() -> bool:
	if estado == ESTADO_PINTANDO or estado == ESTADO_EVALUANDO or estado == ESTADO_RECUPERANDO:
		return false
	if estado == ESTADO_ENTRE_CAPAS:
		_cancelar_sistema()
	_limpiar_rutina()
	practica_rapida_activa = false
	establecer_vista_pieza(VISTA_ACABADO)
	_cambiar_estado(ESTADO_MENU)
	return true


## Emergencia (panel del profesor, tecla F10): vuelve al menú desde cualquier
## fase sin esperar a nada. Lo que se estaba pintando queda como cancelado y una
## evaluación pendiente, como sin nota (su informe se guarda igual si llega).
func forzar_menu() -> void:
	_limpiar_rutina()
	match estado:
		ESTADO_PINTANDO:
			terminar_sesion(MOTIVO_CANCELADA)
		ESTADO_RECUPERANDO:
			EventBus.sesion_terminada.emit(id_sesion, MOTIVO_CANCELADA)
			_anadir_al_historial(_resumen_intento(null, "cancelado"))
			_cambiar_estado(ESTADO_MENU)
		ESTADO_EVALUANDO:
			push_warning("GestorSesion: se vuelve al menú sin esperar a la evaluación.")
			_anadir_al_historial(_resumen_intento(null, "sin_evaluacion"))
			practica_sistema = null
			_evaluando_sistema = false
			_cambiar_estado(ESTADO_MENU)
		ESTADO_ENTRE_CAPAS:
			_cancelar_sistema()
			establecer_vista_pieza(VISTA_ACABADO)
			_cambiar_estado(ESTADO_MENU)
		_:
			establecer_vista_pieza(VISTA_ACABADO)
			_cambiar_estado(ESTADO_MENU)


## Segundos que faltan de cuenta atrás.
func segundos_restantes_cuenta_atras() -> float:
	return maxf(0.0, _restante_s) if estado == ESTADO_CUENTA_ATRAS else 0.0


## true si paint/ está preparando alguna pieza (ver EventBus.preparacion_pintura).
func preparando_pieza() -> bool:
	return not _preparaciones.is_empty()


## true si la cuenta atrás ha llegado a 0 y espera a que paint/ acabe de preparar la pieza.
func esperando_preparacion() -> bool:
	return estado == ESTADO_CUENTA_ATRAS and _restante_s <= 0.0


## Avanza el reloj de la sesión. Lo llama _process(); los tests lo llaman a mano.
## En pausa no avanzan ni la cuenta atrás ni el tiempo pintando.
func avanzar(delta: float) -> void:
	_reloj_mezcla_s += maxf(delta, 0.0)
	match estado:
		ESTADO_CUENTA_ATRAS:
			if en_pausa():
				return
			_restante_s -= delta
			if _restante_s > 0.0:
				_anunciar_cuenta_atras()
			else:
				if preparando_pieza():
					# Lo que ha pasado de 0 es espera a que paint/ acabe de preparar la pieza.
					_espera_preparacion_s -= _restante_s
				if preparando_pieza() and _espera_preparacion_s < configuracion.segundos_max_espera_preparacion:
					# La pieza aún se está horneando en otro hilo: se espera en 0 sin parar la imagen.
					_restante_s = 0.0
					_anunciar_cuenta_atras()
					return
				if preparando_pieza():
					push_warning("GestorSesion: la pieza no ha terminado de prepararse en %.0f s; se empieza igual." \
							% configuracion.segundos_max_espera_preparacion)
				_comenzar_pintura()
		ESTADO_PINTANDO:
			if en_pausa():
				return
			tiempo_pintando_s += delta
			_ayuda_oreo.avanzar(delta)
			if configuracion.duracion_maxima_s > 0.0 and tiempo_pintando_s >= configuracion.duracion_maxima_s:
				terminar_sesion(MOTIVO_COMPLETADA)
		ESTADO_EVALUANDO:
			_espera_evaluacion_s += delta
			if _espera_evaluacion_s >= configuracion.segundos_max_espera_evaluacion:
				push_warning("GestorSesion: evaluation/ no ha respondido; se muestran resultados sin nota.")
				if _evaluando_sistema:
					_registrar_resultado_sistema(null)
				else:
					_registrar_resultado(null)
		ESTADO_RESULTADOS:
			if alternar_vista_automatico and configuracion.segundos_alternar_vista > 0.0 \
					and ultimo_resultado != null and ultimo_resultado.mapa_calor != null:
				_tiempo_vista_s += delta
				if _tiempo_vista_s >= configuracion.segundos_alternar_vista:
					alternar_vista_pieza()


## Deja el gestor como recién arrancado: menú, sin alumno, sin pieza, modo
## aprendizaje, sin pausas ni intento por recuperar (el historial se conserva).
## Lo usan los tests.
func restablecer() -> void:
	esperar_guardados()
	estado = ESTADO_MENU
	alumno = ""
	pieza = null
	producto = null
	modo = MODO_APRENDIZAJE
	dificultad = configuracion.dificultad_por_defecto
	tipo_mano = CriteriosEvaluacion.MANO_NORMAL
	id_sesion = ""
	tiempo_pintando_s = 0.0
	ultimo_resultado = null
	vista_pieza = VISTA_ACABADO
	alternar_vista_automatico = true
	practica_rapida_activa = false
	intento_recuperable = {}
	color_indice = -1
	sistema = null
	colores_capas = PackedInt32Array()
	_productos_sistema = PackedStringArray()
	_pistola_id = ""
	practica_sistema = null
	ultimo_resultado_sistema = null
	_evaluando_sistema = false
	_reiniciar_secado()
	_colores_capas.clear()
	_hechos_rutina.clear()
	_limpiar_rutina()
	_rutina_aplicada = null
	en_feria = false
	_ayuda_oreo = AyudaOreo.new()
	_terminar_tras_recuperar = false
	_motivos_pausa.clear()
	altura_soporte_m = configuracion.altura_soporte_defecto_m
	_actualizar_velocidad_correcta()
	estado_cambiado.emit(estado)
	_actualizar_pausa()
	configuracion_cambiada.emit()


# --- Rutina previa (ui/menu/pantalla_equipo.gd) -------------------------------------------------

## Marca (o desmarca) un paso de «hecho» de la rutina previa (RutinaPrevia.HECHOS): lo que el
## simulador no puede comprobar. Solo en el menú o entre capas. No cuenta para la nota. Devuelve
## false si no es un paso de «hecho» o ahora no se puede.
func marcar_hecho(id: StringName, hecho: bool = true) -> bool:
	if not RutinaPrevia.HECHOS.has(id) or (estado != ESTADO_MENU and estado != ESTADO_ENTRE_CAPAS):
		return false
	# Con la rutina física, «limpiar la pistola» y «trapo antiestático» no se marcan a mano: el simulador ve si se ha purgado y limpiado, y si se
	# ha pasado el trapo por la pieza.
	if RutinaPrevia.HECHOS_DE_LA_MESA.has(id) and rutina_pedida():
		return false
	if hecho == esta_hecho(id):
		return true
	if hecho:
		_hechos_rutina[id] = true
	else:
		_hechos_rutina.erase(id)
	rutina_cambiada.emit()
	return true


## true si ese paso de «hecho» está marcado. «Limpiar la pistola» se vuelve a pedir con cada capa
## (al empezarla); «Drenar el filtro de aire», con cada sesión (al acabarla o abandonarla).
func esta_hecho(id: StringName) -> bool:
	if id == RutinaPrevia.HECHO_LIMPIAR_PISTOLA and rutina_pedida():
		var est := estado_preparando(_mesa_capa)
		return est != null and (est.purga_ml > 0.0 or est.residuo_pistola() <= 0.0) and not est.restos_pendientes()
	if id == RutinaPrevia.HECHO_ANTIESTATICO and rutina_pedida():
		var est := estado_preparando(_mesa_capa)
		return est != null and est.antiestatico_hecho
	return _hechos_rutina.has(id)


## Los pasos de «hecho» que faltan (RutinaPrevia.HECHOS, en orden).
func hechos_pendientes() -> Array[StringName]:
	var lista: Array[StringName] = []
	for id in RutinaPrevia.HECHOS:
		if not esta_hecho(id):
			lista.append(id)
	return lista


## Ayuda de oreo (solo en aprendizaje, pintando): «Mano húmeda: espera 10 min antes de
## repasar.» con el oreo de la ficha del producto. Vacío si no hay nada que esperar. Ver AyudaOreo.
func aviso_oreo() -> String:
	if modo != MODO_APRENDIZAJE or estado != ESTADO_PINTANDO:
		return ""
	if tiempo_pintando_s < _aviso_purga_hasta_s:
		return "¿Has purgado la pistola? Quedan restos en ella: puede salir con motas."
	return _ayuda_oreo.texto()


# --- Rutina de preparación: la mesa (fase 3d, rutina/) ----------------------------------------------

## true si la rutina física existe en esta instalación (data/sesion/ la activa y hay data/rutina/).
func rutina_activa() -> bool:
	return configuracion != null and configuracion.rutina_fisica_activa and configuracion_rutina != null


## true si este intento lleva la preparación (la de la mesa o la «ya preparada»): la práctica y la práctica rápida, sí; el modo feria y el
## tutorial, no (el equipo sale como dice la ficha, el depósito sin límite y no hay defectos de preparación).
func rutina_pedida() -> bool:
	return rutina_activa() and not en_feria and modo != MODO_TUTORIAL


## true si este intento se prepara en la MESA (con las manos): lleva la preparación y el alumno eligió «Mezclar en la mesa».
func mesa_pedida() -> bool:
	return rutina_pedida() and preparacion == PREPARACION_MESA


## true si el alumno eligió «Ya preparada»: no pasa por la mesa y empieza con una preparación perfecta.
func preparacion_ya_hecha() -> bool:
	return rutina_pedida() and preparacion == PREPARACION_YA_PREPARADA


## Cómo se prepara la pintura (paso «Preparación» del asistente): PREPARACION_MESA o PREPARACION_YA_PREPARADA. Solo en el menú. Al cambiar, se
## olvida lo preparado (otra forma de preparar, otro estado). Devuelve false si no es un modo conocido o ahora no se puede.
func establecer_preparacion(nueva: StringName) -> bool:
	if nueva != PREPARACION_MESA and nueva != PREPARACION_YA_PREPARADA:
		return false
	if nueva == preparacion:
		return true
	if estado != ESTADO_MENU:
		return false
	preparacion = nueva
	_rutinas.clear()
	_cerrar_mesa()
	rutina_cambiada.emit()
	configuracion_cambiada.emit()
	return true


## Cuánta guía lleva el cuadro de la mesa en el nivel de este intento (ConfiguracionRutina.GUIA_*): completa en Fácil, solo el título en Medio, ninguna en
## Difícil y en examen (data/rutina/).
func modo_guia_mesa() -> int:
	if configuracion_rutina == null:
		return ConfiguracionRutina.GUIA_NINGUNA
	return configuracion_rutina.modo_guia(nivel_dificultad_efectivo(), modo == MODO_EXAMEN)


## true si la mesa está a la vista.
func mesa_visible() -> bool:
	return _mesa_visible


## true si la mesa está abierta para rellenar el depósito pintando.
func mesa_rellenando() -> bool:
	return _mesa_rellenando


## La mesa se ve (true) o se oculta (false). «Antes de pintar» la pide al abrirse y la quita al cerrarse. Solo se ve si este
## intento pide la rutina y se está en el menú o entre capas. capa: la capa del sistema que se prepara (−1 = el producto del menú).
func pedir_mesa(visible_: bool, capa: int = -1) -> void:
	if not visible_:
		if _mesa_visible and not _mesa_rellenando:
			_cerrar_mesa()
		return
	if not rutina_pedida() or _mesa_rellenando or (estado != ESTADO_MENU and estado != ESTADO_ENTRE_CAPAS):
		return
	var prod := _producto_de_mesa(capa)
	if prod == null:
		return
	var est: EstadoRutina = _rutinas.get(capa)
	if est == null or est.producto_id != prod.id:
		est = _estado_nuevo(prod, capa)
		_rutinas[capa] = est
	_preparar_estado(est)
	if not mesa_pedida():
		# «Ya preparada»: no hay mesa que ver; «Antes de pintar» lee el estado (todo hecho).
		_mesa_capa = capa
		rutina_cambiada.emit()
		return
	if _mesa_visible and _mesa_capa == capa:
		return
	_mesa_capa = capa
	_mesa_visible = true
	mesa_cambiada.emit(true)
	rutina_cambiada.emit()


## El producto que se mezcla en la mesa: el de esa capa o el elegido.
func producto_mesa() -> FichaProducto:
	return _producto_de_mesa(_mesa_capa)


## Lo que la mesa tiene anotado ahora (la mezcla del intento o, rellenando, la del relleno). null si está cerrada.
func estado_mesa() -> EstadoRutina:
	if not _mesa_visible:
		return null
	return _relleno if _mesa_rellenando else _rutinas.get(_mesa_capa)


## La rutina del intento en curso (la que se mandó con EventBus.rutina_aplicada). null antes de empezar a pintar.
func estado_rutina_actual() -> EstadoRutina:
	return _rutina_aplicada


## Lo que ha hecho el alumno en la mesa de ese intento (sin gastarlo): sirve a la guía de «Antes de pintar». capa: como pedir_mesa().
func estado_preparando(capa: int = -1) -> EstadoRutina:
	var est: EstadoRutina = _rutinas.get(capa)
	if est == null and capa == 0:
		est = _rutinas.get(-1)
	return est


## Lo que cuenta rutina/ cada vez que cambia el vaso: ml de cada componente que han llegado y ml derramados. Calcula la
## viscosidad de la mezcla con la temperatura del taller.
func registrar_mezcla(base_ml: float, endurecedor_ml: float, diluyente_ml: float, derramado_ml: float) -> void:
	var est := estado_mesa()
	var prod := producto_mesa() if not _mesa_rellenando else producto
	if est == null or prod == null:
		return
	est.base_ml = base_ml
	est.endurecedor_ml = endurecedor_ml
	est.diluyente_ml = diluyente_ml
	est.derramado_ml = derramado_ml
	est.viscosidad_s = ModeloMezcla.viscosidad_s(prod, configuracion_rutina, base_ml, endurecedor_ml, diluyente_ml, est.temperatura_c)
	# La mezcla empieza (para su vida útil) con lo primero que cae en el vaso.
	if est.mezcla_hecha_en_s < 0.0 and base_ml + endurecedor_ml + diluyente_ml > 0.0:
		_mezclas_hechas += 1
		est.mezcla_hecha_en_s = _reloj_mezcla_s
		est.mezcla_id = "%s-%d" % [alumno, _mezclas_hechas]
		est.vida_util_s = prod.vida_util_mezcla_s
	# Lo que se lee en el vaso medidor de la ficha (el nivel de cada paso frente a la línea de su tanda).
	var eleccion := FichaVasoMedidor.para_producto(prod, _vasos_medidores)
	var vaso := eleccion["vaso"] as FichaVasoMedidor
	est.vaso_id = vaso.id if vaso != null else ""
	est.lectura_vaso = ModeloMezcla.lectura_vaso(vaso, _forma_vaso(vaso), prod, base_ml, endurecedor_ml, diluyente_ml) if vaso != null else {}
	rutina_cambiada.emit()


## La forma de un vaso medidor (se hace una vez por vaso).
func _forma_vaso(vaso: FichaVasoMedidor) -> VasoMezcla:
	if vaso == null:
		return null
	if not _formas_vaso.has(vaso.id):
		_formas_vaso[vaso.id] = VasoMezcla.medidor(configuracion_rutina, vaso)
	return _formas_vaso[vaso.id]


## Lo que cuenta rutina/ del resto de la mesa (ControladorRutina.estado_mesa(): botes, copa, vaso de recogida, rebosado y devuelto). No avisa a
## nadie (no cambia la guía de «Antes de pintar»): se guarda para el informe y para volver a abrir la mesa igual.
func registrar_recipientes(estado_mesa_: Dictionary) -> void:
	var est := estado_mesa()
	if est == null:
		return
	est.mesa_previa = estado_mesa_.duplicate(true)
	var recogida: Dictionary = estado_mesa_.get("recogida", {})
	var total := 0.0
	for c: Variant in recogida:
		total += float(recogida[c])
	est.recogida_ml = total
	est.rebosado_copa_ml = float(estado_mesa_.get("rebosado_ml", 0.0))
	est.devuelto_copa_ml = float(estado_mesa_.get("devuelto_ml", 0.0))
	# El depósito de la pistola (lo que el alumno ha vertido a mano) y lo que queda en el vaso.
	var deposito: Dictionary = estado_mesa_.get("deposito", {})
	est.deposito_base_ml = float(deposito.get(ModeloMezcla.BASE, 0.0))
	est.deposito_endurecedor_ml = float(deposito.get(ModeloMezcla.ENDURECEDOR, 0.0))
	est.deposito_diluyente_ml = float(deposito.get(ModeloMezcla.DILUYENTE, 0.0))
	est.deposito_previo_ml = float(estado_mesa_.get("deposito_previo_ml", 0.0))
	var vaso_: Dictionary = estado_mesa_.get("vaso", {})
	est.vaso_ml = float(vaso_.get(ModeloMezcla.BASE, 0.0)) + float(vaso_.get(ModeloMezcla.ENDURECEDOR, 0.0)) + float(vaso_.get(ModeloMezcla.DILUYENTE, 0.0))


## Lo que cuenta rutina/ al pulsar «Empezar la mezcla de nuevo»: lo tirado (ml) se suma a lo desperdiciado del intento (resumen de ahorro) y
## lo medido con la copa se olvida (también en examen: cuenta igual).
func registrar_reinicio(tirado_ml: float) -> void:
	var est := estado_mesa()
	if est == null:
		return
	est.reinicios += 1
	est.tirado_reinicio_ml += maxf(tirado_ml, 0.0)
	est.medida_hecha = false
	est.medido_s = 0.0
	est.medida_real_s = 0.0
	est.medida_valida = false
	est.medida_motivo = ""
	rutina_cambiada.emit()


## Lo que cuenta rutina/ cuando se completa una medida con la copa.
func registrar_medida(medido_s: float, real_s: float, valida: bool, motivo: String) -> void:
	var est := estado_mesa()
	if est == null:
		return
	est.medida_hecha = true
	est.medido_s = medido_s
	est.medida_real_s = real_s
	est.medida_valida = valida
	est.medida_motivo = motivo
	est.medidas += 1
	rutina_cambiada.emit()


## Lo que cuenta rutina/ de la purga (ml y segundos al cubo, ml fuera del cubo) y de la pistola.
func registrar_purga(ml: float, segundos: float, fuera_ml: float) -> void:
	var est := estado_mesa()
	if est == null or _mesa_rellenando:
		return
	est.purga_ml = ml
	est.purga_s = segundos
	est.purga_fuera_ml = fuera_ml
	rutina_cambiada.emit()


## Lo que cuenta rutina/ de la limpieza: metros frotados con el trapo con disolvente y grados girados con la boquilla en el cubo.
func registrar_limpieza(frotado_m: float, giro_grados: float) -> void:
	var est := estado_mesa()
	if est == null or _mesa_rellenando or configuracion_rutina == null:
		return
	est.frotado_m = frotado_m
	est.giro_boquilla_grados = giro_grados
	est.limpieza_trapo_hecha = frotado_m >= configuracion_rutina.frotado_minimo_m
	var limpia := giro_grados >= configuracion_rutina.giro_limpiar_boquilla_grados
	if limpia and not est.boquilla_limpiada and est.probeta_torcida:
		est.limpiada_tras_probeta = true
	est.boquilla_limpiada = limpia
	rutina_cambiada.emit()


## Lo que cuenta rutina/ de la prueba de abanico en la probeta.
func registrar_probeta(veces: int, distancia_m: float, desviacion: float, torcida: bool) -> void:
	var est := estado_mesa()
	if est == null or _mesa_rellenando:
		return
	est.probeta_veces = veces
	est.probeta_distancia_m = distancia_m
	est.probeta_desviacion = desviacion
	est.probeta_torcida = torcida
	rutina_cambiada.emit()


## ¿Se ha hecho ya este paso de la rutina de preparación (RutinaPrevia.PASO_MEZCLA o PASO_VISCOSIDAD) en el intento que se prepara?
## Lo que ve el simulador, no si está bien hecho. false si no hay rutina.
func paso_de_rutina_hecho(paso: StringName, capa: int = -1) -> bool:
	if not rutina_pedida():
		return false
	var est := estado_preparando(capa)
	if est == null:
		return false
	match paso:
		RutinaPrevia.PASO_MEZCLA:
			return est.hay_mezcla(configuracion_rutina.base_minima_ml) and (est.ficha_endurecedor <= 0.0 or est.endurecedor_ml > 0.0)
		RutinaPrevia.PASO_VISCOSIDAD:
			return est.medida_hecha and est.medida_valida
		RutinaPrevia.PASO_ABANICO:
			return est.probeta_veces > 0
	return false


## true si pintando se puede abrir la mesa para rellenar el depósito (la rutina de este intento está pedida).
func puede_rellenar() -> bool:
	return estado == ESTADO_PINTANDO and _rutina_aplicada != null and _rutina_aplicada.pedida and not en_pausa()


## «Rellenar»: abre la mesa pintando, con el reloj en marcha (la mano sigue oreando mientras se mezcla más). La pistola cuelga de
## su gancho. Devuelve false si ahora no se puede.
func abrir_relleno() -> bool:
	if not puede_rellenar() or not mesa_pedida() or _mesa_visible or producto == null:
		return false
	_relleno = _estado_nuevo(producto, -1)
	_relleno.temperatura_c = _rutina_aplicada.temperatura_c
	_relleno.viscosidad_s = ModeloMezcla.viscosidad_s(producto, configuracion_rutina, 0.0, 0.0, 0.0, _relleno.temperatura_c)
	_preparar_estado(_relleno)
	_mesa_capa = -1
	_mesa_rellenando = true
	_mesa_visible = true
	mesa_cambiada.emit(true)
	rutina_cambiada.emit()
	return true


## Cierra el relleno: lo que el alumno ha vertido en el depósito de la pistola cuenta como pintura nueva (EventBus.deposito_rellenado). Devuelve los ml
## que se han añadido.
## La viscosidad de la pintura del intento sigue siendo la de la primera mezcla (paint/ fija la suya al empezar); lo mezclado de
## nuevo queda anotado en el informe.
func cerrar_relleno() -> float:
	if not _mesa_rellenando:
		return 0.0
	# Solo lo que el alumno ha vertido en el depósito de la pistola (a mano) pasa a la pistola; lo que sobre en el vaso se anota.
	var ml := _relleno.deposito_mesa_ml() if _relleno != null else 0.0
	var viscosidad := _relleno.viscosidad_deposito_s(producto, configuracion_rutina) if _relleno != null else 0.0
	var sobrante := _relleno.vaso_ml if _relleno != null else 0.0
	_cerrar_mesa()
	_relleno = null
	if ml > 0.0 and _rutina_aplicada != null:
		_rutina_aplicada.rellenos.append({"ml": ml, "viscosidad_s": viscosidad, "sobrante_ml": sobrante})
		EventBus.deposito_rellenado.emit(ml, viscosidad)
	rutina_cambiada.emit()
	return ml


## true si «Rellenar» abre la mesa (se prepara en la mesa); false si repone el depósito lleno con la pintura ya preparada (reponer_deposito()).
func relleno_con_mesa() -> bool:
	return mesa_pedida()


## «Rellenar» con la pintura ya preparada: el depósito de la pistola vuelve a estar lleno con la misma mezcla (EstadoRutina.reponer_deposito; lo
## añadido va a gun/ por EventBus.deposito_rellenado y queda en el informe). Devuelve los ml añadidos (0 si no se puede o ya estaba lleno).
func reponer_deposito() -> float:
	if not puede_rellenar() or mesa_pedida() or not consulta_deposito_ml.is_valid():
		return 0.0
	var ml := _rutina_aplicada.reponer_deposito(float(consulta_deposito_ml.call()))
	if ml > 0.0:
		EventBus.deposito_rellenado.emit(ml, _rutina_aplicada.viscosidad_s)
		rutina_cambiada.emit()
	return ml


## Lo que cuenta rutina/ del trapo antiestático: la fracción de la pieza por la que se ha pasado (0–1). Hecho si llega a la de data/rutina/.
func registrar_antiestatico(cobertura: float) -> void:
	var est := estado_mesa()
	if est == null or _mesa_rellenando or configuracion_rutina == null:
		return
	est.antiestatico_cobertura = clampf(cobertura, 0.0, 1.0)
	est.antiestatico_hecho = est.antiestatico_cobertura >= configuracion_rutina.cobertura_antiestatico - 1.0e-6
	rutina_cambiada.emit()


## Texto para el pie de «Antes de pintar» (solo con ayudas: en examen, nada). Vacío si no hay nada que decir.
func aviso_rutina(capa: int = -1) -> String:
	if not rutina_pedida() or not ayudas_visuales_activas():
		return ""
	var est := estado_preparando(capa)
	if est == null or est.total_ml() <= 0.0:
		return "Aún no has mezclado nada: sin pintura en el depósito no saldrá nada (con «Rellenar» puedes mezclar más pintando)."
	if est.deposito_mesa_ml() <= 0.0:
		return "Aún no has llenado el depósito de la pistola: vierte el vaso en su boca (sin pintura en el depósito no saldrá nada)."
	var prod := _producto_de_mesa(capa)
	if prod != null and est.pintura_necesaria_ml <= 0.0:
		est.pintura_necesaria_ml = configuracion_rutina.pintura_necesaria_ml(pieza, prod, pistola)
	if est.pintura_necesaria_ml > 0.0 and est.deposito_mesa_ml() < est.pintura_necesaria_ml:
		return "Llevas %s ml en el depósito: la pieza pide unos %s ml." % [FormatoEs.num(est.deposito_mesa_ml(), 0), FormatoEs.num(est.pintura_necesaria_ml, 0)]
	return ""


func _producto_de_mesa(capa: int) -> FichaProducto:
	if capa >= 0 and sistema != null and sistema.capa(capa) != null:
		return sistema.capa(capa).producto_efectivo()
	return producto


func _cerrar_mesa() -> void:
	if not _mesa_visible:
		return
	_mesa_visible = false
	_mesa_rellenando = false
	mesa_cambiada.emit(false)


## Un estado nuevo para ese producto: la temperatura del taller de este intento (al azar entre las de data/rutina/), sin mezcla; con la pintura
## «ya preparada», la preparación perfecta (EstadoRutina.preparar_perfecta).
func _estado_nuevo(prod: FichaProducto, capa: int) -> EstadoRutina:
	var est := EstadoRutina.new()
	est.aplicar_ficha(prod)
	est.aplicar_configuracion(configuracion_rutina, pistola)
	est.capa = capa
	_sembrar_pistola(est, capa)
	est.temperatura_c = float(azar_rutina.randi_range(roundi(configuracion_rutina.temperatura_min_c), roundi(configuracion_rutina.temperatura_max_c)))
	est.viscosidad_s = ModeloMezcla.viscosidad_s(prod, configuracion_rutina, 0.0, 0.0, 0.0, est.temperatura_c)
	if preparacion_ya_hecha() and not _mesa_rellenando:
		# «Ya preparada»: el mismo estado, relleno como una preparación perfecta (un único sitio: EstadoRutina).
		est.preparar_perfecta(prod, configuracion_rutina)
	return est


## La pistola de un intento nuevo: sin limpiar si viene de la capa anterior de un sistema, y si la boquilla está sucia: por venir sin limpiar
## de esa capa o «sembrada» al azar (solo en los niveles de data/rutina/: Medio y Difícil).
func _sembrar_pistola(est: EstadoRutina, capa: int) -> void:
	est.entre_capas = capa > 0
	# Solo entre capas de un sistema se hereda la pistola sucia; la primera capa, un producto suelto y «Repetir» la reciben limpia.
	var hereda := _pistola_sucia and capa > 0
	est.pistola_sin_limpiar = hereda
	est.restos_de = _pistola_restos_de if hereda else ""
	if hereda:
		est.boquilla_sucia = true
		est.boquilla_asimetria = _pistola_asimetria
		return
	var nivel := nivel_dificultad_efectivo()
	if azar_rutina.randf() < configuracion_rutina.probabilidad_sucia(nivel):
		est.boquilla_sucia = true
		est.boquilla_sembrada = true
		est.boquilla_asimetria = azar_rutina.randf_range(configuracion_rutina.asimetria_boquilla_min,
				configuracion_rutina.asimetria_boquilla_max)


## Lo que depende del modo y del nivel (ayuda visual y si los defectos de la rutina restan).
func _preparar_estado(est: EstadoRutina) -> void:
	var nivel := nivel_dificultad_efectivo()
	var examen := modo == MODO_EXAMEN
	est.pedida = true
	est.nivel = nivel
	est.examen = examen
	est.sin_descuento = configuracion_rutina.sin_descuento(nivel, examen)
	est.ayuda_visual = configuracion_rutina.tiene_ayuda(nivel, examen)
	est.segundos_minimos_sin_pintura = configuracion_rutina.segundos_minimos_sin_pintura


## La rutina de este intento al empezar a pintar: la que se ha preparado en la mesa (se gasta) o, si no se pide, una vacía (el
## depósito sin límite y la viscosidad de la ficha). Con la rutina pedida y sin haber mezclado nada, el depósito sale vacío.
func _estado_para_pintar() -> EstadoRutina:
	var clave := practica_sistema.indice_actual if practica_sistema != null else -1
	var est: EstadoRutina = _rutinas.get(clave)
	if est == null and clave == 0:
		est = _rutinas.get(-1)
	_rutinas.erase(clave)
	if clave == 0:
		_rutinas.erase(-1)
	if not rutina_pedida() or producto == null:
		var libre := EstadoRutina.new()
		libre.nivel = nivel_dificultad_efectivo()
		libre.examen = modo == MODO_EXAMEN
		return libre
	if est == null or est.producto_id != producto.id:
		est = _estado_nuevo(producto, clave)
	_preparar_estado(est)
	# Solo lo que el alumno ha vertido en el depósito de la pistola es pintura disponible (el vaso ya no pasa solo al depósito): con la pintura que
	# sale, la viscosidad es la de lo que hay en el depósito.
	est.deposito_ml = est.deposito_mesa_ml()
	est.viscosidad_s = est.viscosidad_deposito_s(producto, configuracion_rutina)
	est.pintura_necesaria_ml = configuracion_rutina.pintura_necesaria_ml(pieza, producto, pistola)
	est.rellenos = []
	est.segundos_sin_pintura = 0.0
	# La edad de la mezcla al empezar (para el informe; su vida útil se copió de la ficha al empezar a mezclar).
	est.edad_mezcla_s = _reloj_mezcla_s - est.mezcla_hecha_en_s if est.mezcla_hecha_en_s >= 0.0 else 0.0
	# Los sitios de motas de este intento: una semilla por intento (repetible: con la misma, los mismos sitios).
	est.motas_semilla = azar_rutina.randi()
	est.aplicar_configuracion(configuracion_rutina, pistola)
	return est


## Olvida lo preparado (la mezcla) y cierra la mesa: otro alumno o volver al menú.
func _limpiar_rutina() -> void:
	_pistola_sucia = false
	_pistola_limpiada_al_terminar = false
	_pistola_restos_de = ""
	_pistola_asimetria = 0.0
	_rutinas.clear()
	repitiendo_con_rutina = false
	_relleno = null
	_cerrar_mesa()


# --- Sistemas de pintado (varias capas) ------------------------------------------------------

## Elige un sistema de pintado (id de data/sistemas/) en lugar de un producto suelto. Como el
## modo: solo en el menú o en resultados. Devuelve false si no se puede o no existe.
## productos: el producto elegido para cada capa (asistente de la práctica, paso «Producto»; vacío = los de data/).
func seleccionar_sistema(id: String, productos: PackedStringArray = PackedStringArray()) -> bool:
	if estado != ESTADO_MENU and estado != ESTADO_RESULTADOS:
		return false
	if not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_SISTEMAS, id)):
		return false
	var base := Fichas.sistema(id)
	var ficha := base.con_productos(productos) if base != null else null
	if ficha == null or not ficha.validar().is_empty():
		return false
	sistema = ficha
	_productos_sistema = productos.duplicate()
	colores_capas = PackedInt32Array()
	# Mientras no se pinte, el producto es el de la primera capa (equipo y velocidad correcta).
	producto = ficha.capa(0).producto_efectivo()
	tipo_mano = CriteriosEvaluacion.MANO_NORMAL
	_actualizar_velocidad_correcta()
	configuracion_cambiada.emit()
	return true


## Vuelve a un producto suelto (el recomendado de la pieza).
func quitar_sistema() -> void:
	if sistema == null or practica_sistema != null:
		return
	sistema = null
	_productos_sistema = PackedStringArray()
	colores_capas = PackedInt32Array()
	if pieza != null:
		producto = Fichas.producto(pieza.producto_id)
	_comprobar_color()
	_actualizar_velocidad_correcta()
	configuracion_cambiada.emit()


## El sistema con el que se pinta ahora (null = producto suelto; el tutorial nunca usa sistema).
func sistema_efectivo() -> SistemaPintado:
	return null if modo == MODO_TUTORIAL else sistema


## true si hay un sistema en marcha (entre capas o pintando una capa).
func sistema_en_marcha() -> bool:
	return practica_sistema != null


## Capa que se está pintando o la última pintada (-1 = ninguna).
func indice_capa_actual() -> int:
	return practica_sistema.indice_actual if practica_sistema != null else -1


## «Capa 2 de 3 · Base bicapa (color) · mano 1 de 2» (vacío si no hay sistema en marcha).
func texto_capa_y_mano() -> String:
	if practica_sistema == null or sistema == null:
		return ""
	var k := practica_sistema.indice_actual
	var capa := sistema.capa(k)
	if capa == null:
		return "%s · elige la primera capa" % sistema.nombre
	var texto := "Capa %d de %d · %s" % [k + 1, sistema.numero_capas(), capa.nombre_mostrado()]
	if practica_sistema.estado_capa(k) == PracticaSistema.CAPA_EN_CURSO:
		texto += " · mano %d de %d" % [practica_sistema.mano_actual(), capa.manos]
	return texto


## Desde ENTRE CAPAS: empieza a pintar la capa "indice" (cuenta atrás y a pintar). Si quedan
## capas de debajo sin aplicar, queda anotado como error de orden. Devuelve false si no se puede.
func empezar_capa(indice: int) -> bool:
	if estado != ESTADO_ENTRE_CAPAS or practica_sistema == null:
		return false
	if not practica_sistema.empezar_capa(indice):
		return false
	producto = sistema.capa(indice).producto_efectivo()
	tipo_mano = CriteriosEvaluacion.MANO_NORMAL
	_actualizar_velocidad_correcta()
	id_sesion = "%s_capa%d" % [_id_sistema, indice + 1]
	configuracion_cambiada.emit()
	sistema_cambiado.emit()
	_arrancar_intento()
	return true


## «Dejar secar»: el tiempo salta "segundos" de golpe y la pintura seca lo que toca (paint/,
## EventBus.secado_adelantado). Pintando, da la mano por terminada (la siguiente pintura que
## llegue a la pieza es la mano siguiente); entre capas, seca la última capa. En un sistema queda
## anotado y se juzga contra la ventana de repintado al volver a pintar. Devuelve false si ahora
## no hay nada que secar.
func dejar_secar(segundos: float) -> bool:
	if not puede_dejar_secar() or segundos <= 0.0:
		return false
	if practica_sistema != null:
		if not practica_sistema.dejar_secar(segundos):
			return false
	else:
		_secado_desde_pintura_s += segundos
		secado_total_s += segundos
	_ayuda_oreo.avanzar(segundos)
	EventBus.secado_adelantado.emit(segundos)
	sistema_cambiado.emit()
	return true


## true si ahora se puede dejar secar: pintando (sin pausa) con pintura en la pieza, o entre capas
## con alguna capa pintada.
func puede_dejar_secar() -> bool:
	if estado == ESTADO_ENTRE_CAPAS:
		return practica_sistema != null and str(practica_sistema.secado_actual()["entre"]) != ""
	if estado != ESTADO_PINTANDO or en_pausa():
		return false
	if practica_sistema != null:
		return str(practica_sistema.secado_actual()["entre"]) != ""
	return _hay_pintura


## Tiempos que se pueden elegir en «Dejar secar» (s), de menor a mayor.
func tiempos_secado() -> PackedFloat32Array:
	return configuracion_secado.tiempos_s if configuracion_secado != null else PackedFloat32Array()


## Qué se seca ahora: {"entre": "manos" / "capas" / "", "producto", "secado_s", "ventana"} (ver
## PracticaSistema.secado_actual()). Con un producto suelto, entre manos de ese producto.
func secado_actual() -> Dictionary:
	if practica_sistema != null:
		return practica_sistema.secado_actual()
	if not _hay_pintura or producto == null:
		return {"entre": "", "capa": -1, "producto": null, "secado_s": 0.0, "ventana": Vector2.ZERO}
	return {"entre": VentanaRepintado.ENTRE_MANOS, "capa": -1, "producto": producto, "secado_s": _secado_desde_pintura_s,
		"ventana": VentanaRepintado.de(producto, VentanaRepintado.ENTRE_MANOS)}


## Ayuda que ve el alumno al dejar secar (ConfiguracionSecado.AYUDA_*): en examen, la de examen;
## si no, la del nivel con que se juzga la práctica (el tutorial, el de Fácil).
func ayuda_secado() -> String:
	if configuracion_secado == null:
		return ConfiguracionSecado.AYUDA_NINGUNA
	return configuracion_secado.ayuda(nivel_dificultad_efectivo(), modo == MODO_EXAMEN)


## Texto de la ayuda de «Dejar secar» según el nivel: la ventana recomendada (Fácil), un aviso de
## que puede abrir la hoja técnica (Medio) o nada (Difícil y examen).
func texto_ayuda_secado() -> String:
	var info := secado_actual()
	var producto_: FichaProducto = info["producto"]
	if producto_ == null:
		return ""
	match ayuda_secado():
		ConfiguracionSecado.AYUDA_VENTANA:
			return "Recomendado: deja secar %s (%s de «%s»)." % [VentanaRepintado.texto(info["ventana"]),
				"entre manos" if info["entre"] == VentanaRepintado.ENTRE_MANOS else "antes de pintar encima", producto_.nombre]
		ConfiguracionSecado.AYUDA_HOJA_TECNICA:
			return "Consulta la hoja técnica de «%s»." % producto_.nombre
	return ""


## Hoja técnica del producto que se seca (ayuda del nivel Medio y del Fácil); vacío si el nivel
## no la da o no hay nada que secar.
func hoja_tecnica_secado() -> String:
	var ayuda := ayuda_secado()
	if ayuda == ConfiguracionSecado.AYUDA_NINGUNA:
		return ""
	return VentanaRepintado.hoja_tecnica(secado_actual()["producto"])


## Vuelve a leer la configuración de «Dejar secar» (con los cambios del editor de fichas).
func recargar_secado() -> void:
	configuracion_secado = ConfiguracionSecado.por_defecto()
	if configuracion_secado == null:
		configuracion_secado = ConfiguracionSecado.new()
	for error in configuracion_secado.validar():
		push_error("GestorSesion: data/secado incorrecto: %s" % error)


func _reiniciar_secado() -> void:
	_hay_pintura = false
	_secado_desde_pintura_s = 0.0
	secado_total_s = 0.0


## Desde ENTRE CAPAS: termina el sistema sin aplicar las capas que falten (cuentan como no
## aplicadas) y lo manda evaluar.
func terminar_sistema() -> bool:
	if estado != ESTADO_ENTRE_CAPAS or practica_sistema == null:
		return false
	_cerrar_sistema()
	return true


func _iniciar_sistema() -> bool:
	practica_sistema = PracticaSistema.new(sistema, criterios_sistema)
	_id_sistema = _nuevo_id_sesion()
	id_sesion = _id_sistema
	ultimo_resultado = null
	tiempo_pintando_s = 0.0
	_colores_capas.clear()
	_evaluando_sistema = false
	establecer_vista_pieza(VISTA_ACABADO)
	_cambiar_estado(ESTADO_ENTRE_CAPAS)
	sistema_cambiado.emit()
	return true


## Ha llegado la evaluación de una capa: se guarda y se vuelve a ENTRE CAPAS (o, si era la
## última, se evalúa el sistema).
func _registrar_resultado_capa(resultado: ResultadoEvaluacion) -> void:
	practica_sistema.guardar_resultado(practica_sistema.indice_actual, resultado)
	ultimo_resultado = resultado
	if practica_sistema.capas_pendientes().is_empty():
		_cerrar_sistema()
		return
	establecer_vista_pieza(VISTA_ACABADO)
	_cambiar_estado(ESTADO_ENTRE_CAPAS)
	sistema_cambiado.emit()


## Cierra el sistema (capas sin aplicar = error) y pide su evaluación a evaluation/.
func _cerrar_sistema() -> void:
	practica_sistema.cerrar()
	_evaluando_sistema = true
	_espera_evaluacion_s = 0.0
	id_sesion = _id_sistema
	_cambiar_estado(ESTADO_EVALUANDO)
	sistema_cambiado.emit()
	EventBus.sistema_terminado.emit(_id_sistema, practica_sistema, _contexto_sistema())


## Lo que evaluation/ necesita para evaluar el sistema además de la práctica.
func _contexto_sistema() -> Dictionary:
	var perfil := perfil_dificultad()
	return {
		"id_sesion": _id_sistema,
		"alumno": alumno,
		"modo": String(modo),
		"pieza": pieza,
		"sistema": sistema,
		"criterios": criterios_practica(pieza),
		"criterios_sistema": criterios_sistema,
		"perfil_dificultad": perfil,
		"fecha_iso": Time.get_datetime_string_from_system(),
	}


func _al_recibir_evaluacion_sistema(resultado: ResultadoSistema) -> void:
	if estado != ESTADO_EVALUANDO or not _evaluando_sistema or resultado == null:
		return
	if resultado.id_sesion != _id_sistema:
		return
	_registrar_resultado_sistema(resultado)


func _registrar_resultado_sistema(resultado: ResultadoSistema) -> void:
	_evaluando_sistema = false
	ultimo_resultado_sistema = resultado
	ultimo_resultado = resultado.resultado_conjunto if resultado != null else null
	alternar_vista_automatico = true
	_anadir_al_historial(_resumen_intento(ultimo_resultado, "evaluado" if resultado != null else "sin_evaluacion"))
	practica_sistema = null
	_tiempo_vista_s = 0.0
	_cambiar_estado(ESTADO_RESULTADOS)
	if resultado != null:
		EventBus.mapa_calor_elegido.emit(resultado.mapa_calor)
	resultado_sistema_recibido.emit(resultado)
	resultado_recibido.emit(ultimo_resultado)


## En resultados de un sistema: qué mapa de calor se ve sobre la pieza (índice de capa; -1 =
## el conjunto). Pasa a la vista de espesor. Devuelve false si no hay ese mapa.
func elegir_mapa_calor_sistema(indice: int) -> bool:
	if ultimo_resultado_sistema == null:
		return false
	var imagen := ultimo_resultado_sistema.mapa_calor_de(indice)
	if imagen == null:
		return false
	EventBus.mapa_calor_elegido.emit(imagen)
	establecer_vista_pieza(VISTA_ESPESOR, true)
	return true


## Se abandona el sistema en marcha (queda en el historial como cancelado).
func _cancelar_sistema() -> void:
	if practica_sistema == null:
		return
	id_sesion = _id_sistema
	_anadir_al_historial(_resumen_intento(null, "cancelado"))
	practica_sistema = null
	_evaluando_sistema = false


## Cada muestra de la pistola: si sale pintura hacia la pieza mientras se pinta, en un sistema
## PracticaSistema cuenta la mano y juzga lo dejado secar; con un producto suelto se apunta que ya
## hay pintura (se puede dejar secar) y se vuelve a contar el secado desde aquí.
func _al_recibir_telemetria(telemetria: TelemetriaPistola) -> void:
	if estado != ESTADO_PINTANDO or telemetria == null:
		return
	if not telemetria.gatillo_pulsado or not telemetria.apunta_a_pieza or telemetria.caudal_ml_min <= 0.0 or en_pausa():
		return
	_avisar_purga()
	_ayuda_oreo.registrar_pintura()
	if practica_sistema == null:
		var primera := not _hay_pintura
		_hay_pintura = true
		_secado_desde_pintura_s = 0.0
		if primera:
			sistema_cambiado.emit()
		return
	var manos := practica_sistema.manos_dadas(practica_sistema.indice_actual)
	var errores := practica_sistema.errores.size()
	var mano_terminada := practica_sistema.mano_terminada()
	practica_sistema.registrar_pulverizado()
	if practica_sistema.manos_dadas(practica_sistema.indice_actual) != manos or practica_sistema.errores.size() != errores \
			or mano_terminada:
		sistema_cambiado.emit()


## Tras pintar, la pistola queda sucia (restos de este producto, boquilla sin limpiar). La capa siguiente de un sistema empieza así si no la
## limpia en la mesa; un intento nuevo («Repetir») o un alumno nuevo la reciben limpia (_sembrar_pistola).
func _ensuciar_pistola() -> void:
	var r := _rutina_aplicada
	if r == null or not r.pedida or configuracion_rutina == null:
		return
	_pistola_sucia = true
	_pistola_limpiada_al_terminar = false
	_pistola_restos_de = producto.nombre if producto != null else ""
	_pistola_asimetria = r.boquilla_asimetria if r.boquilla_sucia and r.boquilla_asimetria > 0.0 \
			else azar_rutina.randf_range(configuracion_rutina.asimetria_boquilla_min, configuracion_rutina.asimetria_boquilla_max)


## true si en resultados se puede pulsar «Limpiar la pistola» (se pidió la rutina y aún no se ha limpiado).
func puede_limpiar_pistola() -> bool:
	return estado == ESTADO_RESULTADOS and _rutina_aplicada != null and _rutina_aplicada.pedida and not _pistola_limpiada_al_terminar


## true si se ha limpiado la pistola al terminar (la rutina se pidió).
func pistola_limpiada_al_terminar() -> bool:
	return _pistola_limpiada_al_terminar and _rutina_aplicada != null and _rutina_aplicada.pedida


## «Limpiar la pistola» en resultados: lo que se hace en el taller al terminar. Quita el aviso «sin limpiar» y deja la pistola limpia para la
## capa siguiente. No cambia la nota ni el informe ya hecho.
func limpiar_pistola_al_terminar() -> bool:
	if not puede_limpiar_pistola():
		return false
	_pistola_limpiada_al_terminar = true
	_pistola_sucia = false
	rutina_cambiada.emit()
	return true


## Medio (data/rutina/ dice qué niveles): la primera vez que se aprieta el gatillo sobre la pieza con la pistola sin purgar bien, un aviso
## («¿Has purgado la pistola?», una vez por capa). No en examen (sin ayudas) ni sin rutina.
func _avisar_purga() -> void:
	var r := _rutina_aplicada
	if _aviso_purga_dado or r == null or not r.pedida or configuracion_rutina == null or modo != MODO_APRENDIZAJE:
		return
	if not configuracion_rutina.niveles_con_aviso_purga.has(nivel_dificultad_efectivo()) or r.purga_buena():
		return
	_aviso_purga_dado = true
	_aviso_purga_hasta_s = tiempo_pintando_s + configuracion_rutina.segundos_aviso_purga


# --- Pausa (menú de pausa, gafas quitadas, mando sin señal) ------------------------------

## Avisa de algo que impide pintar (id: p. ej. &"gafas", &"mando"; texto para el
## alumno). Solo para la práctica en la cuenta atrás y pintando; si ocurre en otra
## fase, se recuerda y para al empezar el intento si sigue pasando.
func pausar(id: StringName, texto: String) -> void:
	_motivos_pausa[id] = texto
	_actualizar_pausa()


## Ya no pasa lo que impedía pintar.
func reanudar(id: StringName) -> void:
	if _motivos_pausa.erase(id):
		_actualizar_pausa()


## true si la práctica está parada (cuenta atrás o pintando con algún motivo de pausa).
func en_pausa() -> bool:
	if not configuracion.pausa_automatica or _motivos_pausa.is_empty():
		return false
	return estado == ESTADO_CUENTA_ATRAS or estado == ESTADO_PINTANDO


## Por qué está parada (textos de los motivos, separados por " · ").
func motivo_pausa() -> String:
	if not en_pausa():
		return ""
	return " · ".join(PackedStringArray(_motivos_pausa.values()))


# --- Recuperación de un intento interrumpido -----------------------------------------

## Lo llama GuardadoIntento al arrancar si encuentra un intento a medias.
## intento: ver GuardadoIntento.comprobar_pendiente().
func ofrecer_recuperacion(intento: Dictionary) -> void:
	intento_recuperable = intento.duplicate()
	recuperacion_disponible_cambiada.emit(not intento_recuperable.is_empty())


## Recupera el intento interrumpido: mismo alumno, pieza, producto, modo y altura,
## repite lo pintado y sigue pintando (continuar = true) o lo evalúa ya (false).
func recuperar_intento(continuar: bool = true) -> bool:
	if intento_recuperable.is_empty() or estado != ESTADO_MENU:
		return false
	var datos := intento_recuperable
	var ficha_pieza := Fichas.pieza(str(datos.get("pieza_id", "")))
	var ficha_producto := Fichas.producto(str(datos.get("producto_id", "")))
	if ficha_pieza == null or ficha_producto == null or str(datos.get("alumno", "")).is_empty():
		push_error("GestorSesion: el intento guardado no se puede recuperar (faltan fichas o alumno).")
		descartar_intento_recuperable()
		return false
	alumno = str(datos["alumno"]).left(LONGITUD_MAXIMA_NOMBRE)
	if pieza == null or pieza.id != ficha_pieza.id:
		EventBus.pieza_seleccionada.emit(ficha_pieza)
	pieza = ficha_pieza
	producto = ficha_producto
	# Un intento guardado es siempre de un producto (de un sistema se recupera la capa suelta).
	sistema = null
	var modo_guardado := StringName(str(datos.get("modo", MODO_APRENDIZAJE)))
	modo = modo_guardado if modo_guardado == MODO_EXAMEN else MODO_APRENDIZAJE
	tipo_mano = CriteriosEvaluacion.MANO_CAPA_FINA if str(datos.get("tipo_mano", "")) == CriteriosEvaluacion.MANO_CAPA_FINA \
			and producto.admite_capa_fina() else CriteriosEvaluacion.MANO_NORMAL
	establecer_altura_soporte(float(datos.get("altura_soporte_m", altura_soporte_m)))
	practica_rapida_activa = configuracion.practica_rapida
	_actualizar_velocidad_correcta()
	configuracion_cambiada.emit()
	if not requisitos_pendientes().is_empty():
		descartar_intento_recuperable()
		return false
	intento_recuperable = {}
	recuperacion_disponible_cambiada.emit(false)
	id_sesion = str(datos.get("id_sesion", ""))
	if id_sesion.is_empty():
		id_sesion = _nuevo_id_sesion()
	ultimo_resultado = null
	tiempo_pintando_s = maxf(float(datos.get("tiempo_pintando_s", 0.0)), 0.0)
	_terminar_tras_recuperar = not continuar or str(datos.get("fase", "")) == "evaluando"
	# Lo dejado secar antes del cierre (GuardadoIntento lo repite con la telemetría).
	_reiniciar_secado()
	for secado: Variant in datos.get("secados", []):
		if secado is Array and secado.size() == 2:
			secado_total_s += float(secado[1])
	_hay_pintura = int(datos.get("muestras", 0)) > 0
	establecer_vista_pieza(VISTA_ACABADO)
	_cambiar_estado(ESTADO_RECUPERANDO)
	# Un intento recuperado no lleva la rutina (no se guarda): el depósito de la pistola vuelve a no tener límite.
	_rutina_aplicada = EstadoRutina.new()
	EventBus.rutina_aplicada.emit(_rutina_aplicada)
	EventBus.sesion_iniciada.emit(id_sesion, pieza, producto_de_sesion(), pistola)
	recuperacion_solicitada.emit(datos)
	return true


## GuardadoIntento informa del avance de la repetición.
func informar_progreso_recuperacion(hechas: int, total: int) -> void:
	recuperacion_progreso.emit(hechas, total)


## GuardadoIntento ha terminado de repetir lo guardado: se sigue pintando (o se
## evalúa, si así se pidió o si el intento ya estaba terminado).
func recuperacion_completada() -> void:
	if estado != ESTADO_RECUPERANDO:
		return
	_cambiar_estado(ESTADO_PINTANDO)
	if _terminar_tras_recuperar:
		_terminar_tras_recuperar = false
		terminar_sesion(MOTIVO_COMPLETADA)


## No se recupera: queda en el historial como "interrumpido" y se borran sus ficheros.
func descartar_intento_recuperable() -> void:
	if intento_recuperable.is_empty():
		return
	var datos := intento_recuperable
	intento_recuperable = {}
	_anadir_al_historial({
		"id_sesion": str(datos.get("id_sesion", "")),
		"fecha_iso": str(datos.get("actualizado_iso", Time.get_datetime_string_from_system())),
		"alumno": str(datos.get("alumno", "")),
		"pieza_id": str(datos.get("pieza_id", "")),
		"pieza_nombre": str(datos.get("pieza_nombre", "")),
		"producto_id": str(datos.get("producto_id", "")),
		"producto_nombre": str(datos.get("producto_nombre", "")),
		"modo": str(datos.get("modo", "")),
		"estado": "interrumpido",
		"duracion_s": snappedf(float(datos.get("tiempo_pintando_s", 0.0)), 0.1),
	})
	recuperacion_disponible_cambiada.emit(false)
	recuperacion_descartada.emit()


# --- Vista de la pieza en resultados --------------------------------------------------

## Cambia la vista. Si la elige el alumno (manual = true) deja de alternarse sola.
func establecer_vista_pieza(vista: StringName, manual: bool = false) -> void:
	_tiempo_vista_s = 0.0
	if manual:
		alternar_vista_automatico = false
	if vista == vista_pieza:
		return
	vista_pieza = vista
	vista_pieza_cambiada.emit(vista_pieza)


func alternar_vista_pieza() -> void:
	establecer_vista_pieza(VISTA_ESPESOR if vista_pieza == VISTA_ACABADO else VISTA_ACABADO)


# --- Historial ----------------------------------------------------------------------

## Intentos de un alumno (del más antiguo al más reciente).
func intentos_de(nombre_alumno: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for intento: Dictionary in historial:
		if str(intento.get("alumno", "")).to_lower() == nombre_alumno.strip_edges().to_lower():
			lista.append(intento)
	return lista


## Nombres de los últimos alumnos, sin repetir, del más reciente al más antiguo.
func alumnos_recientes(maximo: int) -> PackedStringArray:
	var nombres := PackedStringArray()
	for k in range(historial.size() - 1, -1, -1):
		var nombre := str(historial[k].get("alumno", ""))
		if not nombre.is_empty() and not nombres.has(nombre):
			nombres.append(nombre)
			if nombres.size() >= maximo:
				break
	return nombres


## Borra un nombre de la lista del asistente. todos_los_datos = false: solo de la lista (sus intentos, informes,
## repeticiones y progreso del tutorial se quedan). true: además, todo lo que se ha guardado con ese nombre: sus
## intentos del historial, sus informes y repeticiones, su progreso del tutorial (BorradoJugador) y su intento a
## medias, si lo hay. Solo en el menú. Devuelve false si no se puede.
func borrar_jugador(nombre: String, todos_los_datos: bool) -> bool:
	if estado != ESTADO_MENU or nombre.strip_edges().is_empty():
		return false
	if jugadores != null:
		jugadores.borrar(nombre)
	if not todos_los_datos:
		return true
	var clave := ListaJugadores.clave(nombre)
	var informes := PackedStringArray()
	var quedan: Array[Dictionary] = []
	for intento: Dictionary in historial:
		if ListaJugadores.clave(str(intento.get("alumno", ""))) == clave:
			informes.append(str(intento.get("informe", "")))
		else:
			quedan.append(intento)
	esperar_guardados()
	BorradoJugador.borrar_ficheros(nombre, BorradoJugador.carpetas_informes(), informes, BorradoJugador.ruta_progreso_tutorial())
	if quedan.size() != historial.size():
		historial = quedan
		_guardar_historial()
		historial_actualizado.emit()
	if not intento_recuperable.is_empty() and ListaJugadores.clave(str(intento_recuperable.get("alumno", ""))) == clave:
		intento_recuperable = {}
		recuperacion_disponible_cambiada.emit(false)
		recuperacion_descartada.emit()
	if ListaJugadores.clave(alumno) == clave:
		alumno = ""
		configuracion_cambiada.emit()
	return true


## Nombres del historial (para la primera lista de nombres del asistente).
func _nombres_del_historial() -> PackedStringArray:
	return alumnos_recientes(maxi(historial.size(), 1))


## Espera (bloqueando) a que se terminen de escribir los guardados del historial.
## Para los tests y antes de leer el fichero desde fuera.
func esperar_guardados() -> void:
	for tarea in _guardados.duplicate():
		tarea.esperar()
	_guardados.clear()


# --- Interno ------------------------------------------------------------------------

func _cambiar_estado(nuevo: StringName) -> void:
	estado = nuevo
	# La mesa solo se ve preparando (menú o entre capas) o rellenando mientras se pinta; en cualquier otra fase se oculta.
	if _mesa_visible and not (nuevo == ESTADO_MENU or nuevo == ESTADO_ENTRE_CAPAS or (_mesa_rellenando and nuevo == ESTADO_PINTANDO)):
		_cerrar_mesa()
	if nuevo != ESTADO_MENU and nuevo != ESTADO_RESULTADOS:
		repitiendo_con_rutina = false
	# El filtro se drena una vez por sesión: al acabarla (resultados) o abandonarla (menú) se vuelve a pedir.
	if nuevo == ESTADO_MENU or nuevo == ESTADO_RESULTADOS:
		_hechos_rutina.erase(RutinaPrevia.HECHO_DRENAR_FILTRO)
	estado_cambiado.emit(estado)
	_actualizar_pausa()


## Avisa si la pausa efectiva (o su motivo) ha cambiado.
func _actualizar_pausa() -> void:
	var ahora := en_pausa()
	var motivo := motivo_pausa()
	if ahora == _pausa_avisada and motivo == _motivo_avisado:
		return
	_pausa_avisada = ahora
	_motivo_avisado = motivo
	pausa_cambiada.emit(ahora, motivo)


func _anunciar_cuenta_atras() -> void:
	var segundo := ceili(_restante_s)
	if segundo != _ultimo_segundo_anunciado:
		_ultimo_segundo_anunciado = segundo
		cuenta_atras_actualizada.emit(segundo)


func _comenzar_pintura() -> void:
	_restante_s = 0.0
	tiempo_pintando_s = 0.0
	# La rutina del intento se decide antes de cambiar de fase (la pantalla de pintando ya sabe si hay «Rellenar») y va antes que la
	# sesión: gun/ pone el depósito y RegistroSesion la guarda para el informe.
	_aviso_purga_dado = false
	_aviso_purga_hasta_s = -1.0
	_rutina_aplicada = _estado_para_pintar()
	_cambiar_estado(ESTADO_PINTANDO)
	EventBus.rutina_aplicada.emit(_rutina_aplicada)
	EventBus.sesion_iniciada.emit(id_sesion, pieza, producto_de_sesion(), pistola)


## El producto tal como se pinta: el elegido, con el color del menú de mano si se ha
## cambiado (una copia: la ficha de data/ no se toca).
func producto_de_sesion() -> FichaProducto:
	if producto == null:
		return producto
	if practica_sistema != null:
		return _producto_de_capa()
	if color_indice < 0 and not _con_mezcla_del_alumno():
		return producto
	var copia := producto.duplicate() as FichaProducto
	if color_indice >= 0:
		copia.color = color_pintura()
	_poner_viscosidad_de_la_mezcla(copia)
	return copia


## En un sistema: el producto de la capa en curso con el color elegido (si vale para él) y,
## de fondo, la capa que queda debajo (la última aplicada, con su color) o el aluminio.
func _producto_de_capa() -> FichaProducto:
	var copia := producto.duplicate() as FichaProducto
	var indice := color_indice
	var k := practica_sistema.indice_actual
	if k >= 0 and k < colores_capas.size() and colores_capas[k] >= 0:
		indice = colores_capas[k]
	if indice >= 0 and paleta != null and indice < paleta.cantidad() and paleta.vale_para(indice, producto):
		copia.color = paleta.colores[indice]
	var debajo := practica_sistema.capa_debajo(practica_sistema.indice_actual)
	var capa_debajo := sistema.capa(debajo) if sistema != null else null
	if capa_debajo == null:
		copia.capa_anterior_id = ""
	else:
		copia.capa_anterior_id = capa_debajo.producto_id
		copia.set_meta(AjustesPintura.META_COLOR_FONDO, _colores_capas.get(debajo, capa_debajo.producto_base().color))
	_colores_capas[practica_sistema.indice_actual] = copia.color
	_poner_viscosidad_de_la_mezcla(copia)
	return copia


## true si se pinta con la mezcla que ha hecho el alumno (rutina pedida en este intento).
func _con_mezcla_del_alumno() -> bool:
	return _rutina_aplicada != null and _rutina_aplicada.pedida and estado != ESTADO_MENU


## Pone en la copia del producto la viscosidad de la mezcla del alumno, que es la que entra en el modelo de viscosidad de
## paint/ (descuelgue y piel de naranja) y en la evaluación. La de la ficha se guarda aparte (FichaProducto.viscosidad_ficha_s()).
func _poner_viscosidad_de_la_mezcla(copia: FichaProducto) -> void:
	if not _con_mezcla_del_alumno() or _rutina_aplicada.viscosidad_s <= 0.0:
		return
	copia.set_meta(FichaProducto.META_VISCOSIDAD_FICHA, copia.viscosidad_ford4_s)
	copia.viscosidad_ford4_s = _rutina_aplicada.viscosidad_s


## true si el color de la paleta vale para el producto actual o, con un sistema, para alguna de
## sus capas (cada capa lo usa solo si vale para su producto: p. ej. el esmalte, no la epoxi).
func _color_vale(indice: int) -> bool:
	if paleta == null:
		return false
	var actual := sistema_efectivo()
	if actual == null:
		return paleta.vale_para(indice, producto)
	for capa: CapaSistema in actual.capas:
		if capa != null and paleta.vale_para(indice, capa.producto_base()):
			return true
	return false


func _al_cambiar_boquilla(diametro_mm: float) -> void:
	_equipo.boquilla_mm = diametro_mm
	_actualizar_velocidad_correcta()


func _al_cambiar_presion(presion_bar: float) -> void:
	_equipo.presion_bar = presion_bar
	_actualizar_velocidad_correcta()


func _al_cambiar_reguladores(regulacion_caudal: float, regulacion_abanico: float) -> void:
	_equipo.regulacion_caudal = regulacion_caudal
	_equipo.regulacion_abanico = regulacion_abanico
	_actualizar_velocidad_correcta()


## Recalcula la velocidad correcta si ha cambiado algo de lo que depende y la pone en los
## criterios de la práctica (los mismos objetos que tienen los monitores y los comprobadores
## del tutorial, así que se enteran al momento).
func _actualizar_velocidad_correcta() -> void:
	var tipo := tipo_mano_efectivo()
	var clave := "%s|%s|%s|%s|%s|%d" % [_clave_producto(), pistola.id if pistola != null else "",
			_equipo.clave(), pieza.criterios_evaluacion_id if pieza != null else "", tipo, Sobrescrituras.version]
	if clave == _clave_velocidad:
		return
	_clave_velocidad = clave
	var base := Fichas.criterios(pieza.criterios_evaluacion_id) if pieza != null else null
	var nueva := 0.0
	if base != null:
		nueva = VelocidadCorrecta.calcular(producto, pistola, _equipo, VelocidadCorrecta.distancia_optima_m(producto, base),
				base.solape_objetivo_pct, null, null, tipo)
	# Cada copia de criterios es de un tipo de mano: la velocidad solo vale para las del actual.
	for criterios: CriteriosEvaluacion in _criterios_ajustados.values():
		if criterios.tipo_mano == tipo:
			criterios.velocidad_correcta_m_s = nueva
	if not is_equal_approx(nueva, _velocidad_correcta_m_s):
		_velocidad_correcta_m_s = nueva
		velocidad_correcta_cambiada.emit(nueva)


## El producto con lo que decide su velocidad correcta (en un sistema, la capa cambia el espesor
## y las manos aunque el producto sea el mismo).
func _clave_producto() -> String:
	if producto == null:
		return ""
	return "%s:%s:%d" % [producto.id, producto.espesor_seco_objetivo_um, producto.manos_recomendadas]


func _comprobar_color() -> void:
	if color_indice >= 0 and (paleta == null or not paleta.vale_para(color_indice, producto)):
		color_indice = -1
		color_cambiado.emit(color_indice)


func _al_cambiar_preparacion(id: int, preparando: bool) -> void:
	if preparando:
		_preparaciones[id] = true
	else:
		_preparaciones.erase(id)


func _al_seleccionar_pieza(ficha: FichaPieza) -> void:
	if ficha == null or (estado != ESTADO_MENU and estado != ESTADO_RESULTADOS):
		return
	pieza = ficha
	if sistema == null and (producto == null or not pieza.admite_producto(producto.id)):
		producto = Fichas.producto(pieza.producto_id)
		_comprobar_color()
	var altura := pieza.altura_trabajo_m if pieza.altura_trabajo_m > 0.0 else configuracion.altura_soporte_defecto_m
	establecer_altura_soporte(altura)
	_actualizar_velocidad_correcta()
	configuracion_cambiada.emit()


func _al_recibir_evaluacion(resultado: ResultadoEvaluacion) -> void:
	if estado != ESTADO_EVALUANDO or resultado == null or _evaluando_sistema:
		return
	if not resultado.id_sesion.is_empty() and resultado.id_sesion != id_sesion:
		return
	_registrar_resultado(resultado)


func _registrar_resultado(resultado: ResultadoEvaluacion) -> void:
	if practica_sistema != null:
		_registrar_resultado_capa(resultado)
		return
	ultimo_resultado = resultado
	alternar_vista_automatico = true
	_anadir_al_historial(_resumen_intento(resultado, "evaluado" if resultado != null else "sin_evaluacion"))
	_tiempo_vista_s = 0.0
	_cambiar_estado(ESTADO_RESULTADOS)
	resultado_recibido.emit(resultado)


## Lo que se guarda de cada intento en el historial (JSON).
func _resumen_intento(resultado: ResultadoEvaluacion, estado_intento: String) -> Dictionary:
	var resumen := {
		"id_sesion": id_sesion,
		"fecha_iso": Time.get_datetime_string_from_system(),
		"alumno": alumno,
		"pieza_id": pieza.id if pieza != null else "",
		"pieza_nombre": pieza.nombre if pieza != null else "",
		"producto_id": producto.id if producto != null else "",
		"producto_nombre": producto.nombre if producto != null else "",
		"modo": String(modo),
		"dificultad": nivel_dificultad_efectivo(),
		"tipo_mano": tipo_mano_efectivo(),
		"color": nombre_color(),
		"altura_soporte_m": altura_soporte_m,
		"estado": estado_intento,
		"duracion_s": snappedf(tiempo_pintando_s, 0.1),
	}
	# Lo dejado secar («Dejar secar»): en un sistema, todo lo del sistema.
	resumen["secado_s"] = practica_sistema.reloj_s if practica_sistema != null else secado_total_s
	if practica_sistema != null or ultimo_resultado_sistema != null:
		resumen["sistema_id"] = sistema.id if sistema != null else ""
		resumen["sistema_nombre"] = sistema.nombre if sistema != null else ""
		resumen["producto_id"] = ""
		resumen["producto_nombre"] = sistema.nombre if sistema != null else ""
		resumen["id_sesion"] = _id_sistema
		if practica_sistema != null:
			resumen["errores_orden_tiempos"] = practica_sistema.errores.size()
	if resultado != null:
		resumen["nota"] = resultado.nota
		resumen["nota_maxima"] = resultado.nota_maxima
		resumen["porcentaje_en_tolerancia"] = resultado.porcentaje_en_tolerancia
		resumen["espesor_medio_um"] = resultado.espesor_medio_um
		resumen["eficiencia_transferencia"] = resultado.eficiencia_transferencia
		resumen["defectos"] = resultado.defectos.size()
		if resultado.rutas_informe.has("json"):
			resumen["informe"] = resultado.rutas_informe["json"]
	return resumen


func _anadir_al_historial(intento: Dictionary) -> void:
	if not historial_activo:
		return
	historial.append(intento)
	var maximo := maxi(1, configuracion.max_intentos_historial)
	while historial.size() > maximo:
		historial.pop_front()
	_guardar_historial()
	historial_actualizado.emit()


## Con práctica rápida, la pieza, el producto, el modo y la altura del último intento.
func _recordar_ultima_practica() -> void:
	practica_rapida_activa = false
	if not configuracion.practica_rapida or historial.is_empty():
		return
	var ultimo: Dictionary = historial[historial.size() - 1]
	var ficha_pieza := Fichas.pieza(str(ultimo.get("pieza_id", "")))
	if ficha_pieza == null:
		return
	# El último intento puede ser de un sistema de pintado (sin producto suelto).
	var id_sistema := str(ultimo.get("sistema_id", ""))
	var ficha_sistema: SistemaPintado = null
	if not id_sistema.is_empty() and ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_SISTEMAS, id_sistema)):
		ficha_sistema = Fichas.sistema(id_sistema)
	var id_producto := str(ultimo.get("producto_id", ""))
	var ficha_producto: FichaProducto = null
	if not id_producto.is_empty() and ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, id_producto)):
		ficha_producto = Fichas.producto(id_producto)
	if ficha_producto == null or not ficha_pieza.admite_producto(ficha_producto.id):
		ficha_producto = Fichas.producto(ficha_pieza.producto_id)
	if ficha_producto == null:
		return
	pieza = ficha_pieza
	producto = ficha_producto
	if ficha_sistema != null and ficha_sistema.validar().is_empty():
		sistema = ficha_sistema
		producto = ficha_sistema.capa(0).producto_efectivo()
	modo = MODO_EXAMEN if str(ultimo.get("modo", "")) == String(MODO_EXAMEN) else MODO_APRENDIZAJE
	var nivel := str(ultimo.get("dificultad", ""))
	if not nivel.is_empty() and ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_DIFICULTAD, nivel)):
		dificultad = nivel
	tipo_mano = CriteriosEvaluacion.MANO_CAPA_FINA if str(ultimo.get("tipo_mano", "")) == CriteriosEvaluacion.MANO_CAPA_FINA \
			and producto.admite_capa_fina() else CriteriosEvaluacion.MANO_NORMAL
	var altura := float(ultimo.get("altura_soporte_m", 0.0))
	if altura <= 0.0:
		altura = pieza.altura_trabajo_m if pieza.altura_trabajo_m > 0.0 else configuracion.altura_soporte_defecto_m
	altura_soporte_m = clampf(altura, configuracion.altura_soporte_min_m, configuracion.altura_soporte_max_m)
	practica_rapida_activa = true


func _cargar_historial() -> void:
	historial.clear()
	var ruta := configuracion.ruta_historial
	if ruta.is_empty() or not EscrituraSegura.existe(ruta):
		return
	var datos: Variant = JSON.parse_string(EscrituraSegura.leer_texto(ruta))
	if not datos is Array:
		var apartado := EscrituraSegura.apartar_corrupto(ruta)
		push_warning("GestorSesion: el historial '%s' no se puede leer; se aparta como '%s' y se empieza uno nuevo." % [ruta, apartado])
		return
	for intento: Variant in datos:
		if intento is Dictionary:
			historial.append(intento)


## Guarda el historial en segundo plano (escribir 1000 intentos cuesta ~15 ms en
## un PC: sería un tirón en las gafas). Los intentos no cambian después de
## añadirlos, así que basta una copia de la lista.
func _guardar_historial() -> void:
	if configuracion.ruta_historial.is_empty():
		return
	var tarea := TareaSegundoPlano.lanzar(_trabajo_guardar(configuracion.ruta_historial, historial.duplicate()),
			"historial", CARRIL_HISTORIAL)
	_guardados.append(tarea)
	tarea.terminada.connect(_al_guardar_historial.bind(tarea))


static func _trabajo_guardar(ruta: String, intentos: Array) -> Callable:
	return func() -> Error:
		return EscrituraSegura.escribir_json(ruta, intentos)


func _al_guardar_historial(error: Variant, tarea: TareaSegundoPlano) -> void:
	_guardados.erase(tarea)
	if error == null or int(error) != OK:
		push_error("GestorSesion: no se pudo guardar el historial en '%s' (%s)." % [
			configuracion.ruta_historial, error_string(int(error)) if error != null else "error en el guardado"])


## Identificador legible y único: fecha-hora + alumno, p. ej. "20261104-101530_maria-lopez".
func _nuevo_id_sesion() -> String:
	var fecha := Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "-")
	var base := "%s_%s" % [fecha, _slug(alumno)]
	var candidato := base
	var contador := 2
	while candidato == id_sesion or _existe_en_historial(candidato):
		candidato = "%s_%d" % [base, contador]
		contador += 1
	return candidato


func _existe_en_historial(id: String) -> bool:
	for intento: Dictionary in historial:
		if intento.get("id_sesion", "") == id:
			return true
	return false


static func _slug(texto: String) -> String:
	const ACENTOS := {"á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u", "ü": "u", "ñ": "n", "ç": "c", "à": "a", "è": "e", "ò": "o", "ï": "i"}
	var minusculas := texto.to_lower()
	var salida := ""
	for original in minusculas:
		var letra: String = ACENTOS.get(original, original)
		if (letra >= "a" and letra <= "z") or (letra >= "0" and letra <= "9"):
			salida += letra
		elif not salida.ends_with("-"):
			salida += "-"
	salida = salida.trim_prefix("-").trim_suffix("-")
	return salida if not salida.is_empty() else "alumno"
