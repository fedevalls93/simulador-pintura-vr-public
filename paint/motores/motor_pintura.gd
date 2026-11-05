class_name MotorPintura
extends RefCounted
## Interfaz común de los motores de pintura (GPU y CPU).
##
## Un motor guarda el mapa de espesor de una pieza, le suma la pintura de cada
## grupo de subpasos y genera la textura de acabado que lee el material.
## SuperficiePintable elige el motor: MotorPinturaGPU si hay RenderingDevice
## (Forward+ en PC, Mobile en las Pico) y MotorPinturaCPU si no (tests en
## headless, renderer Compatibility).
##
## Ambos motores implementan las mismas fórmulas (ModeloPulverizacion y los
## shaders de shaders/); los tests comparan sus resultados.

## Tamaño del buffer de subpasos en GPU (AjustesPintura.subpasos_maximos no puede pasar de aquí).
const SUBPASOS_MAXIMOS_GPU := 32

## Espesor húmedo (µm) a partir del cual se dibujan descuelgues. 0 = sin descuelgues.
var umbral_descuelgue_um: float = 0.0
var metros_por_micra_exceso: float = 0.0
var longitud_maxima_descuelgue_m: float = 0.0
var muestras_descuelgue: int = 1
var pendiente_minima_descuelgue: float = 0.0
var abultamiento_labio_descuelgue: float = 0.0
## Constante de tiempo (s) con la que la pintura pierde el aspecto húmedo.
var tiempo_oreo_s: float = 1.0
## Incremento mínimo (µm) para considerar que un texel acaba de recibir pintura.
var incremento_minimo_humedo_um: float = 0.0
## Dirección de la gravedad en coordenadas globales.
var gravedad := Vector3.DOWN

var geometria: MapaGeometria
var modelo: ModeloPulverizacion


## Prepara el motor para una pieza. Devuelve false si no puede funcionar.
func preparar(_geometria: MapaGeometria, _modelo: ModeloPulverizacion) -> bool:
	return false


## Suma la pintura de los subpasos (formato de ModeloPulverizacion) al mapa.
## tiempo_s: instante de la muestra (para el aspecto húmedo).
## al_terminar(volumen_depositado_ml: float) se llama al saber cuánta pintura
## llegó a la pieza: enseguida en CPU, unos frames después en GPU.
func depositar(_subpasos: PackedFloat32Array, _tiempo_s: float, _al_terminar: Callable) -> void:
	pass


## Recalcula la textura de acabado (oreo, descuelgues y relieve) para el instante tiempo_s.
func actualizar_acabado(_tiempo_s: float) -> void:
	pass


## Espesor húmedo (µm) de cada texel, fila a fila. Lectura síncrona (en GPU espera a la tarjeta).
func leer_espesor() -> PackedFloat32Array:
	return PackedFloat32Array()


## Sustituye el mapa de espesor (p. ej. al cargar un estado guardado).
## La pintura cargada se considera seca.
func escribir_espesor(_datos: PackedFloat32Array) -> void:
	pass


## Deja la pieza sin pintura.
func reiniciar() -> void:
	pass


## Textura RGBA para el material de la pieza:
## R = espesor húmedo visual (µm, con descuelgues), G = humedad (0–1),
## B, A = gradiente del espesor visual (µm por texel en U y en V).
func textura_acabado() -> Texture2D:
	return null


## Espesor húmedo (µm) en una textura de un canal de coma flotante.
func textura_espesor() -> Texture2D:
	return null


## Número de depósitos cuyo volumen aún no se conoce (solo GPU).
func depositos_pendientes() -> int:
	return 0


func es_gpu() -> bool:
	return false


## Libera los recursos (texturas de GPU…). El motor no se puede usar después.
func liberar() -> void:
	pass
