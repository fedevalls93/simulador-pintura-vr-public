class_name MotorPintura
extends RefCounted
## Interfaz común de los motores de pintura (GPU y CPU).
##
## Un motor guarda el mapa de espesor de una pieza (y el estado de la película
## húmeda de cada texel), le suma la pintura de cada grupo de subpasos y genera
## las texturas de acabado que lee el material. SuperficiePintable elige el motor:
## MotorPinturaGPU si hay RenderingDevice (Forward+ en PC, Mobile en las Pico) y
## MotorPinturaCPU si no (tests en headless, renderer Compatibility).
##
## Ambos motores implementan las mismas fórmulas (ModeloPulverizacion,
## PeliculaHumeda, OclusionBoquilla, FactorGeometria y los shaders de shaders/);
## los tests comparan sus resultados.

## Tamaño del buffer de subpasos en GPU (AjustesPintura.subpasos_maximos no puede pasar de aquí).
const SUBPASOS_MAXIMOS_GPU := 32
## Claves de las capas por texel que devuelve leer_capas() (además del espesor):
##   pulverizado_seco_um   espesor húmedo (µm) que llegó en seco (pintado de lejos)
##   fluido_previo_um      mayor película fluida de manos anteriores al empezar otra mano
##   manos                 número de manos recibidas
##   exceso_fluido_max_um  mayor exceso de película fluida sobre el umbral de descuelgue
##   descuelgue_m          lo que habrá caído el descuelgue cuando la película oree
##   motas                 motas que han salido en el texel (0 o 1; rutina de preparación, fase 3d-2)
const CAPAS := ["pulverizado_seco_um", "fluido_previo_um", "manos", "exceso_fluido_max_um", "descuelgue_m", "motas"]
## "Nunca": instante inicial del último depósito y de la película fluida.
const NUNCA_S := -1e30

var geometria: MapaGeometria
var modelo: ModeloPulverizacion
var configuracion: ConfiguracionMotor


## Prepara el motor para una pieza. Devuelve false si no puede funcionar.
func preparar(_geometria: MapaGeometria, _modelo: ModeloPulverizacion, _configuracion: ConfiguracionMotor) -> bool:
	return false


## Suma la pintura de los subpasos (formato de ModeloPulverizacion) al mapa.
## tiempo_s: instante de la muestra (aspecto húmedo, manos, película fluida).
## condiciones: las de la presión de aire de la muestra.
## al_terminar(volumen_depositado_ml: float) se llama al saber cuánta pintura
## llegó a la pieza: enseguida en CPU, unos frames después en GPU.
func depositar(_subpasos: PackedFloat32Array, _tiempo_s: float, _condiciones: CondicionesPulverizacion,
		_al_terminar: Callable) -> void:
	pass


## Sitios de motas (defectos que salen con el chorro, ver SitiosDefectos): `u` de cada texel del mapa (SIN_SITIO donde no hay) y el
## espesor húmedo (µm) que añade cada mota. Un sitio se convierte en mota si le llega pintura mientras la carga de suciedad es
## mayor que su `u` (establecer_carga_motas). Sin sitios (por defecto) no hay motas.
func establecer_sitios_motas(_u_por_texel: PackedFloat32Array, _espesor_mota_um: float) -> void:
	pass


## Carga de suciedad `s` (0–1) para los depósitos que vengan: 0 = ninguna, y el depósito se salta todo lo de las motas (el shader lo
## hace con una condición uniforme: coste 0 si no hay fallo activo).
func establecer_carga_motas(_s: float) -> void:
	pass


## Lleva la película al instante tiempo_s (oreo y caída de los descuelgues) y
## recalcula las texturas de acabado.
func actualizar_acabado(_tiempo_s: float) -> void:
	pass


## Espesor húmedo (µm) de cada texel, fila a fila. Lectura síncrona (en GPU espera a la tarjeta).
func leer_espesor() -> PackedFloat32Array:
	return PackedFloat32Array()


## Capas por texel (ver CAPAS), fila a fila. descuelgue_m es lo que habrá caído
## cuando la película oree (sin más pintura). Lectura síncrona.
func leer_capas() -> Dictionary:
	return {}


## Pide el espesor y las capas sin parar la imagen. Cuando los datos están en
## memoria (unos frames después en GPU, enseguida en CPU) llama, en el hilo principal,
## a al_terminar(leer: Callable). `leer` no toca el motor ni la GPU, así que se puede
## llamar desde otro hilo (TareaSegundoPlano); devuelve {"espesor", "capas"}, lo mismo
## que leer_espesor() y leer_capas() en el momento de la petición. Lo que se pinte
## después no sale. Esta versión lee de forma síncrona (la de los motores es mejor).
## Con ligera = true basta con el espesor y lo que ha caído cada chorrera (lectura en
## vivo mientras se pinta): los motores que pueden leen menos (en GPU, 2 texturas de 4).
func pedir_datos_mapa(al_terminar: Callable, _ligera: bool = false) -> void:
	var espesor := leer_espesor()
	var capas := leer_capas()
	al_terminar.call(func() -> Dictionary: return {"espesor": espesor, "capas": capas})


## Factor de bordes y cantos de cada texel (ver FactorGeometria). Lectura síncrona.
func leer_factor_geometria() -> PackedFloat32Array:
	return PackedFloat32Array()


## Sustituye el mapa de espesor y las capas (p. ej. al cargar un estado guardado).
## La pintura cargada se considera seca (sin película fluida). capas puede venir
## vacío o sin alguna clave (se pone a 0).
func escribir_espesor(_datos: PackedFloat32Array, _capas: Dictionary = {}) -> void:
	pass


## Deja la pieza sin pintura.
func reiniciar() -> void:
	pass


## Textura RGBA para el material de la pieza:
## R = espesor húmedo visual (µm, con descuelgues), G = humedad (0–1),
## B, A = gradiente del espesor visual (µm por texel en U y en V).
func textura_acabado() -> Texture2D:
	return null


## Textura para el material con la aplicación: R = fracción de la película que
## llegó en seco (0–1). Los demás canales no se usan.
func textura_aplicacion() -> Texture2D:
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


## Capas vacías (todo a 0) de n texels.
static func capas_vacias(n: int) -> Dictionary:
	var capas := {}
	for clave: String in CAPAS:
		var valores := PackedFloat32Array()
		valores.resize(n)
		valores.fill(0.0)
		capas[clave] = valores
	return capas
