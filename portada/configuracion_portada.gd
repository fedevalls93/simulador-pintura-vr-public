class_name ConfiguracionPortada
extends Resource
## Todo lo configurable de la portada y del menú principal.
##
## Valores reales en res://data/portada/por_defecto.tres (se edita con un editor de
## texto, como las demás fichas de data/). Lo usan Arranque, Portada, MenuPrincipal y
## SonidoPortada.

const RUTA_POR_DEFECTO := "res://data/portada/por_defecto.tres"

## Identificador; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""

@export_group("Nombre del simulador")
## Nombre grande de la portada (se escribe en mayúsculas).
@export var titulo: String = ""
## Distintivo en una caja amarilla detrás del título (p. ej. "VR"). Vacío = sin caja.
@export var distintivo: String = ""
## Centro, debajo del título en amarillo.
@export var centro: String = ""
## Frase pequeña debajo del centro.
@export var lema: String = ""

@export_group("Destinos del menú")
## Escena de la práctica (la escena principal del simulador).
@export_file("*.tscn") var escena_practica: String = ""
## Escenas que todavía no existen: mientras no exista el fichero, la opción sale
## deshabilitada con "Próximamente". Cuando exista, se habilita sola.
@export var escena_tutorial: String = ""
@export var escena_repeticion: String = ""

@export_group("Práctica rápida")
## Nombre con el que se guarda en el historial una práctica rápida.
@export var alumno_practica_rapida: String = ""
## Pieza (id de data/piezas/).
@export var pieza_practica_rapida: String = ""
## Producto (id de data/productos/). Vacío = el recomendado por la pieza.
@export var producto_practica_rapida: String = ""
## &"aprendizaje" (con ayudas) o &"examen".
@export var modo_practica_rapida: StringName = &"aprendizaje"

@export_group("Tiempos (s)")
## Desde que se ve la cabina hasta que empieza a aparecer el título.
@export var segundos_antes_del_titulo: float = 0.0
## Lo que tarda el título en aparecer entero.
@export var duracion_titulo_s: float = 0.0
## Con el título ya puesto, cuánto se espera para sacar el menú.
@export var segundos_titulo_antes_del_menu: float = 0.0
## Fundido a negro al salir de la portada y al entrar en el destino.
@export var duracion_fundido_s: float = 0.0
## Cambio de pantalla dentro del menú (inicio, ajustes, salir).
@export var duracion_transicion_menu_s: float = 0.0

@export_group("Escena")
## Color del acabado de la pieza de la portada y de su franja de la punta.
@export var color_pintura: Color = Color.WHITE
@export var color_franja: Color = Color.WHITE
## Altura del centro de la pieza colgada (m sobre el suelo).
@export var altura_pieza_m: float = 0.0
## La pieza gira despacio sobre su gancho, de un lado a otro: amplitud (grados a
## cada lado) y lo que tarda en ir y volver (s).
@export var giro_pieza_amplitud_grados: float = 0.0
@export var giro_pieza_periodo_s: float = 0.0
## Con gafas: distancia del alumno a la pieza (m). La cabeza no se mueve nunca sola:
## lo que se mueve es la pieza (mover la cámara en VR marea).
@export var distancia_vr_m: float = 0.0
## Dirección del aire en la cabina (en ejes de la cabina): de los filtros de admisión
## a los de extracción. La bruma de pulverizado deriva hacia allí.
@export var direccion_aire: Vector3 = Vector3.RIGHT
@export var velocidad_aire_m_s: float = 0.0
## Presets de data/calidad/ que usan la portada reducida (los demás, la alta).
@export var presets_calidad_reducida: PackedStringArray = PackedStringArray()
@export var calidad_alta: CalidadPortada = null
@export var calidad_reducida: CalidadPortada = null

@export_group("Sonido")
## Si la portada reproduce sus propios sonidos. Si el módulo de audio se encarga de
## ellos (escuchando las señales portada_* y menu_* del EventBus), poner false para
## que no suenen dos veces.
@export var sonido_propio: bool = true
## Buses de audio. Si no existen, se usa "Master".
@export var bus_musica: StringName = &"Master"
@export var bus_efectos: StringName = &"Master"
@export var volumen_musica_db: float = 0.0
@export var volumen_efectos_db: float = 0.0
@export var musica: AudioStream = null
@export var sonido_titulo: AudioStream = null
@export var sonido_menu: AudioStream = null
@export var sonido_foco: AudioStream = null
@export var sonido_seleccion: AudioStream = null
@export var sonido_atras: AudioStream = null
@export var sonido_no_disponible: AudioStream = null
@export var sonido_transicion: AudioStream = null

@export_group("Ajustes del jugador")
## Fichero donde se guardan volumen, mano dominante y estatura (user:// = datos del usuario).
@export var ruta_ajustes: String = ""
@export_range(0.0, 1.0) var volumen_defecto: float = 1.0
@export var estatura_defecto_m: float = 0.0
@export var estatura_min_m: float = 0.0
@export var estatura_max_m: float = 0.0
@export var paso_estatura_m: float = 0.0
## Estatura para la que está pensada la altura de trabajo de las fichas de piezas.
@export var estatura_referencia_m: float = 0.0
## Cuánto sube la pieza por cada metro de estatura por encima de la referencia.
@export var factor_altura_pieza: float = 0.0
## Altura de los ojos / estatura (para medir la estatura con las gafas puestas).
@export var proporcion_ojos_estatura: float = 0.0


## Carga la ficha por defecto (null si falta o no es una ConfiguracionPortada).
static func por_defecto() -> ConfiguracionPortada:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		push_error("ConfiguracionPortada: falta '%s'." % RUTA_POR_DEFECTO)
		return null
	return load(RUTA_POR_DEFECTO) as ConfiguracionPortada


## "Cabina de Pintura VR — IES Vall d'Alba".
func nombre_completo() -> String:
	var nombre := titulo
	if not distintivo.is_empty():
		nombre += " " + distintivo
	if not centro.is_empty():
		nombre += " — " + centro
	return nombre


## Calidad de la portada para un preset de data/calidad/.
func calidad_para(id_preset: String) -> CalidadPortada:
	if presets_calidad_reducida.has(id_preset) and calidad_reducida != null:
		return calidad_reducida
	return calidad_alta if calidad_alta != null else calidad_reducida


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if titulo.strip_edges().is_empty():
		errores.append("Falta el título.")
	if escena_practica.is_empty() or not ResourceLoader.exists(escena_practica):
		errores.append("La escena de la práctica no existe: '%s'." % escena_practica)
	if alumno_practica_rapida.strip_edges().is_empty():
		errores.append("Falta el nombre de la práctica rápida.")
	if pieza_practica_rapida.is_empty():
		errores.append("Falta la pieza de la práctica rápida.")
	if modo_practica_rapida != &"aprendizaje" and modo_practica_rapida != &"examen":
		errores.append("El modo de la práctica rápida debe ser aprendizaje o examen.")
	for tiempo: float in [segundos_antes_del_titulo, duracion_titulo_s, segundos_titulo_antes_del_menu,
			duracion_fundido_s, duracion_transicion_menu_s]:
		if tiempo < 0.0:
			errores.append("Los tiempos no pueden ser negativos.")
			break
	if giro_pieza_periodo_s <= 0.0:
		errores.append("El periodo de giro de la pieza debe ser mayor que 0.")
	if altura_pieza_m <= 0.0 or distancia_vr_m <= 0.0:
		errores.append("La altura de la pieza y la distancia con gafas deben ser mayores que 0.")
	if direccion_aire.is_zero_approx():
		errores.append("La dirección del aire no puede ser cero.")
	if calidad_alta == null or calidad_reducida == null:
		errores.append("Faltan las calidades alta y reducida.")
	else:
		for calidad: CalidadPortada in [calidad_alta, calidad_reducida]:
			errores.append_array(calidad.validar())
	if ruta_ajustes.is_empty():
		errores.append("Falta ruta_ajustes.")
	if not (0.0 < estatura_min_m and estatura_min_m <= estatura_defecto_m and estatura_defecto_m <= estatura_max_m):
		errores.append("Estatura: debe cumplirse 0 < mínima ≤ por defecto ≤ máxima.")
	if paso_estatura_m <= 0.0:
		errores.append("El paso de estatura debe ser mayor que 0.")
	if estatura_referencia_m <= 0.0 or proporcion_ojos_estatura <= 0.0 or proporcion_ojos_estatura > 1.0:
		errores.append("Faltan la estatura de referencia o la proporción ojos/estatura (0–1).")
	return errores
