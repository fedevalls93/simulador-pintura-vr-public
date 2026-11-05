class_name AjustesAudio
extends Resource
## Volúmenes y comportamiento del sonido del simulador (audio/).
##
## Valores en res://data/audio/por_defecto.tres. Los volúmenes son factores:
## 0 = apagado, 1 = normal, 2 = el doble de fuerte (+6 dB).
## Ninguno es un valor técnico de pintura: son de comodidad y realismo, para
## ajustarlos con las gafas puestas.

const RUTA_POR_DEFECTO := "res://data/audio/por_defecto.tres"
## Volumen máximo que se admite en cualquier campo de volumen (+12 dB).
const VOLUMEN_MAXIMO := 4.0

@export_group("Volúmenes generales")
## Todo el sonido del simulador.
@export_range(0.0, 4.0) var volumen_general: float = 1.0
## Grupo pistola: aire y pintura.
@export_range(0.0, 4.0) var volumen_pistola: float = 1.0
## Grupo ambiente: compresor y extracción de la cabina.
@export_range(0.0, 4.0) var volumen_ambiente: float = 1.0
## Grupo menús: clics de los botones.
@export_range(0.0, 4.0) var volumen_menus: float = 1.0

@export_group("Volumen de cada sonido")
## Siseo del aire con el gatillo a fondo.
@export_range(0.0, 4.0) var volumen_aire: float = 1.0
## Pulverización de la pintura con el caudal a tope.
@export_range(0.0, 4.0) var volumen_pintura: float = 1.0
@export_range(0.0, 4.0) var volumen_compresor: float = 1.0
@export_range(0.0, 4.0) var volumen_extraccion: float = 1.0
@export_range(0.0, 4.0) var volumen_clic: float = 1.0

@export_group("Pistola: gatillo y caudal")
## Recorrido del gatillo (0–1) con el que el aire ya sale a tope. Por debajo, el
## siseo del aire crece con el gatillo: es la primera parte del recorrido, solo
## aire. Conviene que no pase del umbral de pintura de data/ajustes_pistola/.
@export_range(0.0, 1.0) var apertura_aire_pleno: float = 0.1
## Caudal (ml/min) con el que la pintura suena a su volumen normal mientras no hay
## práctica. Al empezar una práctica se usa el caudal máximo de la ficha de la pistola.
@export var caudal_referencia_ml_min: float = 200.0
## Curva caudal → volumen de la pintura: 1 = proporcional; 0,5 = crece deprisa al
## principio (con poco caudal ya se oye bien que sale pintura).
@export var exponente_volumen_pintura: float = 0.5
## Cuánto baja el siseo del aire mientras sale pintura (dB): la pintura "llena" el
## chorro y el aire suena algo más apagado.
@export var atenuacion_aire_con_pintura_db: float = 2.0

@export_group("Pistola: tono")
## Tono del aire (1 = el original; 0,9 = un 10 % más grave) con el gatillo apenas
## abierto y con el aire a tope: el siseo sube al abrirse la válvula.
@export var tono_aire_poco_abierto: float = 0.85
@export var tono_aire_abierto: float = 1.0
## Tono de la pintura con muy poco caudal y con el caudal a tope: con más caudal
## suena más grave y más lleno.
@export var tono_pintura_poco_caudal: float = 1.1
@export var tono_pintura_caudal_maximo: float = 0.95

@export_group("Pistola: respuesta")
## Tiempo (s) en que el sonido sigue al gatillo al apretar (constante de tiempo).
@export var tiempo_subida_s: float = 0.03
## Tiempo (s) en que se apaga al soltar: el aire que queda en la pistola.
@export var tiempo_bajada_s: float = 0.08
## Al abrirse la aguja escupe la pintura acumulada en la punta: golpe breve con
## este volumen (fracción del de la pintura a tope; 0 = sin golpe)…
@export_range(0.0, 2.0) var volumen_golpe_aguja: float = 0.5
## …que se apaga en este tiempo (s).
@export var duracion_golpe_aguja_s: float = 0.12

@export_group("Pistola: sonido 3D en la boquilla")
## Distancia boquilla–oído a la que la pistola suena a su volumen normal (m). Más
## cerca suena más fuerte; más lejos, más flojo (como en la realidad).
@export var distancia_referencia_m: float = 0.5
## Lo más que sube el volumen al acercar mucho la pistola a la cabeza (dB).
@export var refuerzo_maximo_cerca_db: float = 6.0
## A partir de esta distancia (m) la pistola ya no se oye.
@export var distancia_maxima_m: float = 20.0
## Eco de la cabina sobre la pistola (0 = sin eco, 1 = muchísimo). Una cabina es
## una caja de chapa: algo de eco la hace creíble.
@export_range(0.0, 1.0) var eco_cabina: float = 0.12
## Tamaño aparente de la sala para el eco (0 = pequeña, 1 = nave grande).
@export_range(0.0, 1.0) var tamano_sala_eco: float = 0.35

@export_group("Ambiente: compresor")
## true: el compresor arranca y para según el aire que se gasta, como uno de
## calderín real. false: suena siempre.
@export var compresor_ciclico: bool = true
## Llenado del calderín al abrir el simulador (0 = vacío: el compresor arranca
## nada más empezar; 1 = lleno: no arranca hasta que se gaste aire).
@export_range(0.0, 1.0) var calderin_inicial: float = 0.0
## Segundos de aire a tope sin parar que vacían el calderín hasta que arranca el compresor.
@export var segundos_aire_hasta_arranque: float = 45.0
## Segundos que tarda el compresor en llenar el calderín (sin gastar aire).
@export var segundos_llenado: float = 25.0
## Segundos que tarda el motor en coger velocidad al arrancar…
@export var segundos_arranque_motor: float = 1.2
## …y en pararse.
@export var segundos_parada_motor: float = 2.0
## Tono del motor parado (fracción del normal): al arrancar sube hasta 1.
@export var tono_motor_parado: float = 0.45

@export_group("Ambiente: extracción")
## Segundos que tarda la extracción en coger velocidad al abrir el simulador.
@export var segundos_arranque_extraccion: float = 4.0
## Tono de la extracción parada (fracción del normal): al arrancar sube hasta 1.
@export var tono_extraccion_parada: float = 0.5

@export_group("Sonidos grabados (opcional)")
## Si se pone aquí un sonido (por ejemplo un .ogg o .wav CC0 guardado en assets/
## y anotado en docs/dependencias.md), se usa en lugar del generado por código.
## Los de pistola y ambiente deben ser bucles; los de pistola, mono.
@export var sonido_aire: AudioStream
@export var sonido_pintura: AudioStream
@export var sonido_compresor: AudioStream
@export var sonido_extraccion: AudioStream
@export var sonido_clic: AudioStream


static func por_defecto() -> AjustesAudio:
	return load(RUTA_POR_DEFECTO) as AjustesAudio


## Lista de problemas de coherencia (vacía si los ajustes son correctos).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	var volumenes := {
		"volumen_general": volumen_general, "volumen_pistola": volumen_pistola,
		"volumen_ambiente": volumen_ambiente, "volumen_menus": volumen_menus,
		"volumen_aire": volumen_aire, "volumen_pintura": volumen_pintura,
		"volumen_compresor": volumen_compresor, "volumen_extraccion": volumen_extraccion,
		"volumen_clic": volumen_clic, "volumen_golpe_aguja": volumen_golpe_aguja,
	}
	for campo: String in volumenes:
		var v: float = volumenes[campo]
		if v < 0.0 or v > VOLUMEN_MAXIMO:
			errores.append("%s debe estar entre 0 y %s." % [campo, VOLUMEN_MAXIMO])
	if apertura_aire_pleno <= 0.0 or apertura_aire_pleno > 1.0:
		errores.append("apertura_aire_pleno debe estar en (0, 1].")
	if caudal_referencia_ml_min <= 0.0:
		errores.append("caudal_referencia_ml_min debe ser mayor que 0.")
	if exponente_volumen_pintura <= 0.0:
		errores.append("exponente_volumen_pintura debe ser mayor que 0.")
	if atenuacion_aire_con_pintura_db < 0.0:
		errores.append("atenuacion_aire_con_pintura_db no puede ser negativa.")
	for tono: float in [tono_aire_poco_abierto, tono_aire_abierto, tono_pintura_poco_caudal,
			tono_pintura_caudal_maximo, tono_motor_parado, tono_extraccion_parada]:
		if tono < 0.1 or tono > 4.0:
			errores.append("Los tonos deben estar entre 0,1 y 4.")
			break
	if tiempo_subida_s < 0.0 or tiempo_bajada_s < 0.0 or duracion_golpe_aguja_s < 0.0:
		errores.append("Los tiempos de respuesta de la pistola no pueden ser negativos.")
	if distancia_referencia_m <= 0.0:
		errores.append("distancia_referencia_m debe ser mayor que 0.")
	if distancia_maxima_m <= distancia_referencia_m:
		errores.append("distancia_maxima_m debe ser mayor que distancia_referencia_m.")
	if refuerzo_maximo_cerca_db < 0.0 or refuerzo_maximo_cerca_db > 24.0:
		errores.append("refuerzo_maximo_cerca_db debe estar entre 0 y 24 dB.")
	if segundos_aire_hasta_arranque <= 0.0 or segundos_llenado <= 0.0:
		errores.append("Los segundos de gasto y de llenado del calderín deben ser mayores que 0.")
	if segundos_arranque_motor < 0.0 or segundos_parada_motor < 0.0 or segundos_arranque_extraccion < 0.0:
		errores.append("Los tiempos de arranque y parada no pueden ser negativos.")
	return errores
