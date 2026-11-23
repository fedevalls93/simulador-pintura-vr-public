class_name ConfiguracionMotor
extends RefCounted
## Todo lo que un motor de pintura necesita, ya calculado para la pieza, el
## producto y la plataforma de la práctica. La crea SuperficiePintable a partir de
## AjustesPintura, CalidadPintura y las fichas; los motores solo la leen.

# --- Aspecto húmedo ---
## Incremento mínimo (µm) para considerar que un texel acaba de recibir pintura.
var incremento_minimo_humedo_um: float = 0.0

# --- Película fluida, manos y descuelgues (ver PeliculaHumeda) ---
## Película fluida (µm) a partir de la cual descuelga en una superficie vertical (con la
## viscosidad del producto ya tenida en cuenta). 0 = sin descuelgues.
var umbral_descuelgue_um: float = 0.0
## En una superficie de pendiente p (0–1) el umbral es umbral / p^exponente.
var exponente_pendiente_descuelgue: float = 0.0
## Constante de tiempo (s) del oreo del producto: la película deja de estar fluida y
## pierde el aspecto húmedo con ella (FichaProducto.tiempo_oreo_s).
var constante_fluidez_s: float = 1.0
## Velocidad de caída = coeficiente × pendiente × exceso² (m/s con exceso en µm).
var coeficiente_descuelgue: float = 0.0
var metros_por_micra_exceso: float = 0.0
var longitud_maxima_descuelgue_m: float = 0.0
var pendiente_minima_descuelgue: float = 0.0
var abultamiento_labio_descuelgue: float = 0.0
## Muestras a lo largo de la vertical para dibujar cada descuelgue.
var muestras_descuelgue: int = 1
## Tiempo sin recibir pintura (s) a partir del cual lo siguiente es otra mano.
var separacion_manos_s: float = 1.0
## Dirección de la gravedad en coordenadas globales.
var gravedad := Vector3.DOWN

# --- Oclusión (ver OclusionBoquilla) ---
## Lado del mapa de profundidad desde la boquilla. 0 = sin oclusión.
var resolucion_oclusion: int = 0
var sesgo_oclusion_m: float = 0.0
var sesgo_oclusion_pendiente: float = 0.0
var huella_oclusion: float = 0.0
var margen_oclusion: float = 0.0

# --- Bordes y cantos (ver FactorGeometria) ---
var efectos_bordes: bool = false
var espesor_arista_viva: float = 1.0
var radio_referencia_arista_m: float = 0.001
## La curvatura medida no pasa de 1 / radio_minimo_arista_m (ver AjustesPintura).
var radio_minimo_arista_m: float = 0.001
var acumulacion_rincon_maxima: float = 1.0
var acumulacion_borde_libre: float = 0.0
var anchura_labio_borde_m: float = 0.001
var adelgazamiento_canto: float = 0.0
var anchura_adelgazamiento_canto_m: float = 0.001


## criterios puede ser null: entonces no hay descuelgues (falta el umbral).
static func crear(ajustes: AjustesPintura, calidad: CalidadPintura, producto: FichaProducto,
		pieza: FichaPieza, criterios: CriteriosEvaluacion) -> ConfiguracionMotor:
	var c := ConfiguracionMotor.new()
	c.incremento_minimo_humedo_um = ajustes.incremento_minimo_humedo_um
	c.umbral_descuelgue_um = ajustes.umbral_fluido_descuelgue_um(producto, pieza, criterios)
	c.exponente_pendiente_descuelgue = ajustes.exponente_pendiente_descuelgue
	c.constante_fluidez_s = ajustes.constante_fluidez_s(producto)
	c.coeficiente_descuelgue = ajustes.coeficiente_descuelgue()
	c.metros_por_micra_exceso = ajustes.metros_por_micra_exceso
	c.longitud_maxima_descuelgue_m = ajustes.longitud_maxima_descuelgue_m
	c.pendiente_minima_descuelgue = ajustes.pendiente_minima_descuelgue
	c.abultamiento_labio_descuelgue = ajustes.abultamiento_labio_descuelgue
	c.muestras_descuelgue = calidad.muestras_descuelgue
	c.separacion_manos_s = ajustes.separacion_manos_s
	if calidad.oclusion_activada:
		c.resolucion_oclusion = calidad.resolucion_oclusion
	c.sesgo_oclusion_m = ajustes.sesgo_oclusion_m
	c.sesgo_oclusion_pendiente = ajustes.sesgo_oclusion_pendiente
	c.huella_oclusion = ajustes.huella_oclusion
	c.margen_oclusion = ajustes.margen_oclusion
	c.efectos_bordes = calidad.efectos_bordes_activados
	c.espesor_arista_viva = ajustes.espesor_arista_viva
	c.radio_referencia_arista_m = ajustes.radio_referencia_arista_m
	c.radio_minimo_arista_m = ajustes.radio_minimo_arista_m
	c.acumulacion_rincon_maxima = ajustes.acumulacion_rincon_maxima
	c.acumulacion_borde_libre = ajustes.acumulacion_borde_libre
	c.anchura_labio_borde_m = ajustes.anchura_labio_borde_m
	c.adelgazamiento_canto = ajustes.adelgazamiento_canto
	c.anchura_adelgazamiento_canto_m = ajustes.anchura_adelgazamiento_canto_m
	return c
