extends Node
## Gestor de sesión (autoload "GestorSesion"): el flujo de una práctica.
##
##   MENÚ ──iniciar_sesion()──> CUENTA ATRÁS ──> PINTANDO ──terminar_sesion()──>
##   EVALUANDO ──(EventBus.evaluacion_lista)──> RESULTADOS ──repetir()──> CUENTA ATRÁS
##                                                         ├─siguiente_alumno()──> MENÚ (solo el nombre)
##                                                         └─volver_al_menu()──> MENÚ
##   MENÚ ──recuperar_intento()──> RECUPERANDO ──(se repite lo guardado)──> PINTANDO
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

const ESTADO_MENU := &"menu"
const ESTADO_CUENTA_ATRAS := &"cuenta_atras"
const ESTADO_PINTANDO := &"pintando"
const ESTADO_EVALUANDO := &"evaluando"
const ESTADO_RESULTADOS := &"resultados"
const ESTADO_RECUPERANDO := &"recuperando"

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
## true: el menú solo pide el nombre (pieza, producto y modo ya elegidos).
var practica_rapida_activa: bool = false
## Intento interrumpido que se puede recuperar (vacío = ninguno). Ver GuardadoIntento.
var intento_recuperable: Dictionary = {}
## Colores que se pueden elegir (data/colores/) y el elegido (-1 = el del producto).
var paleta: PaletaColores = null
var color_indice: int = -1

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
	_cargar_historial()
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
	configuracion_cambiada.emit()
	return true


## Producto para la pieza elegida (debe estar en sus productos permitidos).
func seleccionar_producto(producto_id: String) -> bool:
	if pieza != null and not pieza.admite_producto(producto_id):
		return false
	var ficha := Fichas.producto(producto_id)
	if ficha == null:
		return false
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


## Tipo de mano con el que se juzga la práctica ahora: el elegido o, en el tutorial (o si el
## producto no admite capa fina), mano normal.
func tipo_mano_efectivo() -> String:
	if modo == MODO_TUTORIAL or producto == null or not producto.admite_capa_fina():
		return CriteriosEvaluacion.MANO_NORMAL
	return tipo_mano


## true si ahora se puede cambiar el color: entre piezas (menú, resultados o la cuenta
## atrás, antes de echar pintura), nunca a mitad de capa.
func puede_cambiar_color() -> bool:
	return estado == ESTADO_MENU or estado == ESTADO_RESULTADOS or estado == ESTADO_CUENTA_ATRAS


## Elige el color de la paleta (índice; -1 = el del producto). Devuelve false si no se
## puede ahora o si el color no vale para el producto (imprimación / acabado).
func establecer_color(indice: int) -> bool:
	if not puede_cambiar_color():
		return false
	if indice >= 0 and (paleta == null or not paleta.vale_para(indice, producto)):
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
	if producto == null:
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
	id_sesion = _nuevo_id_sesion()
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
	return true


## Termina el intento. Durante la cuenta atrás, la anula y vuelve al menú.
## Pintando (también en pausa): "completada" pasa a evaluar; "cancelada" vuelve
## al menú (queda en el historial).
func terminar_sesion(motivo: StringName = MOTIVO_COMPLETADA) -> bool:
	if estado == ESTADO_CUENTA_ATRAS:
		_cambiar_estado(ESTADO_MENU)
		return true
	if estado != ESTADO_PINTANDO:
		return false
	EventBus.sesion_terminada.emit(id_sesion, motivo)
	if motivo == MOTIVO_CANCELADA:
		_anadir_al_historial(_resumen_intento(null, "cancelado"))
		_cambiar_estado(ESTADO_MENU)
	else:
		_espera_evaluacion_s = 0.0
		_cambiar_estado(ESTADO_EVALUANDO)
	return true


## Desde el menú de pausa: anula el intento en curso (queda en el historial como
## cancelado) y empieza otro con la misma pieza, producto y modo, con la pieza limpia.
## Solo en la cuenta atrás o pintando.
func reiniciar_pieza() -> bool:
	if estado != ESTADO_PINTANDO and estado != ESTADO_CUENTA_ATRAS:
		return false
	terminar_sesion(MOTIVO_CANCELADA)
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


## Otro intento con la misma pieza, producto y modo.
func repetir() -> bool:
	if estado != ESTADO_RESULTADOS:
		return false
	return iniciar_sesion()


## Vuelve al menú con los pasos completos (para cambiar de pieza, producto o modo).
func volver_al_menu() -> bool:
	if estado == ESTADO_PINTANDO or estado == ESTADO_EVALUANDO or estado == ESTADO_RECUPERANDO:
		return false
	practica_rapida_activa = false
	establecer_vista_pieza(VISTA_ACABADO)
	_cambiar_estado(ESTADO_MENU)
	return true


## Emergencia (panel del profesor, tecla F10): vuelve al menú desde cualquier
## fase sin esperar a nada. Lo que se estaba pintando queda como cancelado y una
## evaluación pendiente, como sin nota (su informe se guarda igual si llega).
func forzar_menu() -> void:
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
			if configuracion.duracion_maxima_s > 0.0 and tiempo_pintando_s >= configuracion.duracion_maxima_s:
				terminar_sesion(MOTIVO_COMPLETADA)
		ESTADO_EVALUANDO:
			_espera_evaluacion_s += delta
			if _espera_evaluacion_s >= configuracion.segundos_max_espera_evaluacion:
				push_warning("GestorSesion: evaluation/ no ha respondido; se muestran resultados sin nota.")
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
	_terminar_tras_recuperar = false
	_motivos_pausa.clear()
	altura_soporte_m = configuracion.altura_soporte_defecto_m
	_actualizar_velocidad_correcta()
	estado_cambiado.emit(estado)
	_actualizar_pausa()
	configuracion_cambiada.emit()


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
	establecer_vista_pieza(VISTA_ACABADO)
	_cambiar_estado(ESTADO_RECUPERANDO)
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


## Espera (bloqueando) a que se terminen de escribir los guardados del historial.
## Para los tests y antes de leer el fichero desde fuera.
func esperar_guardados() -> void:
	for tarea in _guardados.duplicate():
		tarea.esperar()
	_guardados.clear()


# --- Interno ------------------------------------------------------------------------

func _cambiar_estado(nuevo: StringName) -> void:
	estado = nuevo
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
	_cambiar_estado(ESTADO_PINTANDO)
	EventBus.sesion_iniciada.emit(id_sesion, pieza, producto_de_sesion(), pistola)


## El producto tal como se pinta: el elegido, con el color del menú de mano si se ha
## cambiado (una copia: la ficha de data/ no se toca).
func producto_de_sesion() -> FichaProducto:
	if producto == null or color_indice < 0:
		return producto
	var copia := producto.duplicate() as FichaProducto
	copia.color = color_pintura()
	return copia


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
	var clave := "%s|%s|%s|%s|%s" % [producto.id if producto != null else "", pistola.id if pistola != null else "",
			_equipo.clave(), pieza.criterios_evaluacion_id if pieza != null else "", tipo]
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
	if producto == null or not pieza.admite_producto(producto.id):
		producto = Fichas.producto(pieza.producto_id)
		_comprobar_color()
	var altura := pieza.altura_trabajo_m if pieza.altura_trabajo_m > 0.0 else configuracion.altura_soporte_defecto_m
	establecer_altura_soporte(altura)
	_actualizar_velocidad_correcta()
	configuracion_cambiada.emit()


func _al_recibir_evaluacion(resultado: ResultadoEvaluacion) -> void:
	if estado != ESTADO_EVALUANDO or resultado == null:
		return
	if not resultado.id_sesion.is_empty() and resultado.id_sesion != id_sesion:
		return
	_registrar_resultado(resultado)


func _registrar_resultado(resultado: ResultadoEvaluacion) -> void:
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
	var ficha_producto := Fichas.producto(str(ultimo.get("producto_id", "")))
	if ficha_producto == null or not ficha_pieza.admite_producto(ficha_producto.id):
		ficha_producto = Fichas.producto(ficha_pieza.producto_id)
	if ficha_producto == null:
		return
	pieza = ficha_pieza
	producto = ficha_producto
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
