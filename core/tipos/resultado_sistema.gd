class_name ResultadoSistema
extends RefCounted
## Resultado de una práctica de un sistema de pintado (todas las capas): nota global, nota de
## cada capa contra su espesor, el conjunto (espesor total frente al del sistema) y los errores
## de orden y de secado con su causa.
##
## Lo rellena evaluation/ (EvaluadorSistema) y lo publica con EventBus.evaluacion_sistema_lista.
## ui/ lo muestra y evaluation/ lo exporta (JSON + CSV + PNG del conjunto; cada capa tiene
## además su propio informe normal, cuyas rutas van en capas[k]["informe"]).
## Espesores siempre en película seca (µm).

const VERSION_FORMATO := 1

var id_sesion: String = ""
var fecha_iso: String = ""
var alumno: String = ""
var modo: String = ""
var pieza_id: String = ""
var pieza_nombre: String = ""
var sistema_id: String = ""
var sistema_nombre: String = ""
var dificultad_id: String = ""
var dificultad_nombre: String = ""
## Factor del nivel con que restan los errores de orden y de secado (0 = solo avisos).
var factor_orden_tiempos: float = 1.0

var nota: float = 0.0
var nota_maxima: float = 10.0
var nivel: String = ""
## Nota de las capas (media ponderada) y del conjunto, sobre nota_maxima, antes de los errores.
var nota_capas: float = 0.0
var nota_conjunto: float = 0.0
## Puntos que han restado los errores de orden y de secado (ya con el factor del nivel).
var puntos_errores: float = 0.0

## Una entrada por capa del sistema, en el orden del sistema:
##   "indice", "nombre", "producto_id", "producto_nombre", "aplicada" (bool),
##   "orden_aplicacion" (1, 2… en que se aplicó; 0 = no aplicada), "manos", "manos_dadas",
##   "objetivo_um", "minimo_um", "maximo_um", "espesor_medio_um", "en_tolerancia_pct",
##   "sin_cubrir_pct", "nota", "nivel", "peso", "informe" (ruta del JSON de la capa)
var capas: Array[Dictionary] = []
## El conjunto (espesor total de todas las capas): "objetivo_um", "minimo_um", "maximo_um",
## "medio_um", "desviacion_um", "minimo_medido_um", "maximo_medido_um", "en_tolerancia_pct",
## "sin_cubrir_pct", "bajo_pct", "sobrecargado_pct", "uniformidad" (0–1), "zonas" (por zona de la pieza)
var conjunto: Dictionary = {}
## Errores de orden y de secado (PracticaSistema.errores) con "puntos" (lo que han restado).
var errores: Array[Dictionary] = []
## Cada «Dejar secar» del sistema (PracticaSistema.secados) y el total dejado secar (s).
var secados: Array[Dictionary] = []
var secado_total_s: float = 0.0
## Cada punto perdido con su motivo: {"apartado", "puntos", "motivo"}. Suman nota_maxima − nota
## (salvo si la nota se queda en 0).
var descuentos: Array[Dictionary] = []

## Resultados normales de cada capa (null = no aplicada). No van al JSON (cada uno tiene su informe).
var resultados_capa: Array[ResultadoEvaluacion] = []
## El conjunto con la forma de un resultado normal (nota global, espesor total y mapa de calor
## del conjunto sobre la pieza): lo usan la pantalla de resultados, el historial y la pieza.
var resultado_conjunto: ResultadoEvaluacion = null
## Espesor seco total por texel y su mapa (para el mapa de calor). No van al JSON.
var espesor_total_um: PackedFloat32Array = PackedFloat32Array()
var mapa: MapaEspesor = null
## Mapa de calor del conjunto: en UV (sobre la pieza) y con leyenda (PNG del informe).
var mapa_calor: Image = null
var imagen_informe: Image = null
## Rutas del informe exportado: "json", "csv", "png". Vacío si no se ha exportado.
var rutas_informe: Dictionary = {}


## Mapa de calor en UV de la capa "indice" (-1 = el conjunto); null si no hay.
func mapa_calor_de(indice: int) -> Image:
	if indice < 0:
		return mapa_calor
	if indice < resultados_capa.size() and resultados_capa[indice] != null:
		return resultados_capa[indice].mapa_calor
	return null


## Versión serializable a JSON (sin imágenes ni mapas).
func a_diccionario() -> Dictionary:
	var lista_errores: Array = []
	for e: Dictionary in errores:
		lista_errores.append(e.duplicate())
	var lista_capas: Array = []
	for c: Dictionary in capas:
		lista_capas.append(c.duplicate(true))
	return {
		"version_formato": VERSION_FORMATO,
		"tipo": "sistema",
		"id_sesion": id_sesion,
		"fecha_iso": fecha_iso,
		"alumno": alumno,
		"modo": modo,
		"pieza_id": pieza_id,
		"pieza_nombre": pieza_nombre,
		"sistema_id": sistema_id,
		"sistema_nombre": sistema_nombre,
		"dificultad_id": dificultad_id,
		"dificultad_nombre": dificultad_nombre,
		"factor_orden_tiempos": factor_orden_tiempos,
		"nota": nota,
		"nota_maxima": nota_maxima,
		"nivel": nivel,
		"nota_capas": nota_capas,
		"nota_conjunto": nota_conjunto,
		"puntos_errores": puntos_errores,
		"capas": lista_capas,
		"conjunto": conjunto.duplicate(true),
		"errores": lista_errores,
		"secados": secados.duplicate(true),
		"secado_total_s": secado_total_s,
		"descuentos": descuentos.duplicate(true),
	}
