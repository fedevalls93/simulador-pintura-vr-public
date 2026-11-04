class_name AjustesPintura
extends Resource
## Parámetros del sistema de pintura que no están en las fichas de core/.
##
## Las fichas de core/ (pistola, producto, pieza, criterios) definen la técnica
## y el producto. Aquí van los ajustes propios de paint/: resolución por
## plataforma, detalles del modelo de depósito y aspecto del acabado.
## Valores reales en res://paint/datos/ajustes_por_defecto.tres.

@export_group("Resolución del mapa de espesor")
## Lado máximo del mapa en PC (texels). El lado pedido está en la ficha de la pieza.
@export var resolucion_maxima_pc: int = 0
## En Android (Pico standalone) el lado de la ficha se multiplica por este factor…
@export var factor_resolucion_movil: float = 0.0
## …y nunca pasa de este máximo (texels).
@export var resolucion_maxima_movil: int = 0
## Lado máximo si no hay GPU utilizable (cálculo en CPU, lento; tests y renderer Compatibility).
@export var resolucion_maxima_cpu: int = 0
## Texels de relleno alrededor de cada isla UV para que no se vean costuras.
@export var margen_texels: int = 0
## Canal UV de la malla que se usa para pintar: 0 = UV, 1 = UV2.
@export_enum("UV", "UV2") var canal_uv: int = 0

@export_group("Modelo de depósito")
## true: el eje mayor del abanico va "hacia arriba" de la pistola (abanico vertical,
## para pasadas horizontales). false: abanico horizontal.
@export var abanico_vertical: bool = true
## Fracción del semieje del abanico (0–1) en la que la pintura cae suavemente a cero
## en el borde. 0 = borde en escalón (poco realista y con dientes de sierra en el render).
@export var suavizado_borde_abanico: float = 0.0
## Pérdida de eficiencia de transferencia con la distancia (1/m):
## eficiencia = base × exp(-perdida × (distancia - distancia_referencia)).
@export var perdida_eficiencia_por_m: float = 0.0
## Más allá de esta distancia (m) la pintura no llega a la pieza.
@export var distancia_maxima_m: float = 0.0
## Tamaño máximo de cada subpaso, como fracción de la sigma menor del abanico.
## Evita que una pasada rápida deje "puntos" en vez de una banda continua.
@export var fraccion_paso_subpaso: float = 0.0
## Máximo de subpasos por muestra de telemetría.
@export var subpasos_maximos: int = 0
## Si entre dos muestras pasa más tiempo que esto (s), se recorta (p. ej. tirón de tracking).
@export var intervalo_maximo_s: float = 0.0
## Incremento mínimo de espesor (µm) para considerar que un texel acaba de recibir pintura húmeda.
@export var incremento_minimo_humedo_um: float = 0.0

@export_group("Descuelgues (solo visual)")
## Longitud del descuelgue por cada µm de espesor húmedo por encima del umbral (m/µm).
## El umbral es factor_descuelgue (criterios de evaluación) × espesor húmedo objetivo.
@export var metros_por_micra_exceso: float = 0.0
## Longitud máxima de un descuelgue (m).
@export var longitud_maxima_descuelgue_m: float = 0.0
## Muestras a lo largo de la vertical para dibujar el descuelgue (más = más suave, más caro).
@export var muestras_descuelgue: int = 0
## Por debajo de esta pendiente (0 = superficie horizontal, 1 = vertical) no hay descuelgue.
@export var pendiente_minima_descuelgue: float = 0.0
## Cuánto más grueso es el "labio" inferior del descuelgue (0 = nada).
@export var abultamiento_labio_descuelgue: float = 0.0

@export_group("Acabado: imprimación")
## Constante de tiempo del oreo (s): cuánto tarda en perder el aspecto húmedo.
@export var tiempo_oreo_imprimacion_s: float = 0.0
## Espesor seco (µm) que tapa el 63 % del metal (poder cubriente).
@export var espesor_cubricion_imprimacion_um: float = 0.0
## Rugosidad de la película seca con espesor correcto (0 = espejo, 1 = mate).
@export var rugosidad_seca_imprimacion: float = 0.0
## Cantidad de clearcoat de la película seca (solo PC).
@export var clearcoat_seco_imprimacion: float = 0.0

@export_group("Acabado: esmalte de acabado")
@export var tiempo_oreo_acabado_s: float = 0.0
@export var espesor_cubricion_acabado_um: float = 0.0
@export var rugosidad_seca_acabado: float = 0.0
@export var clearcoat_seco_acabado: float = 0.0

@export_group("Acabado: común")
## Rugosidad de la pintura recién aplicada (húmeda).
@export var rugosidad_humeda: float = 0.0
## Rugosidad de una película demasiado fina (seca, porosa).
@export var rugosidad_poco_espesor: float = 0.0
## Espesor seco / objetivo por debajo del cual la película es totalmente mate.
@export var ratio_mate: float = 0.0
## Espesor seco / objetivo a partir del cual la película tiene su brillo pleno.
@export var ratio_brillo: float = 0.0
## Porosidad máxima (0–1) de una película demasiado fina: deja ver el metal en puntos.
@export var porosidad_maxima: float = 0.0
## Cuánto se oscurece el color mientras la pintura está húmeda (0–1).
@export var oscurecimiento_humedo: float = 0.0
## Color y rugosidad del metal desnudo (aluminio).
@export var color_metal: Color = Color.WHITE
@export var rugosidad_metal: float = 0.0
## Exageración visual del relieve (los relieves reales de µm serían invisibles).
@export var exageracion_relieve: float = 0.0
## Amplitud de la piel de naranja (µm) en una película correcta.
@export var piel_naranja_amplitud_um: float = 0.0
## Tamaño de los "granos" de la piel de naranja (m).
@export var piel_naranja_longitud_onda_m: float = 0.0
## Aumento de la piel de naranja por cada µm/mm de gradiente de espesor.
@export var piel_naranja_ganancia_gradiente: float = 0.0
## La pintura húmeda nivela: la piel de naranja se multiplica por esto mientras está húmeda.
@export var piel_naranja_factor_humedo: float = 0.0
## Rugosidad de la capa de clearcoat (solo PC).
@export var clearcoat_rugosidad: float = 0.0
## Veces por segundo que se recalcula la textura de acabado (oreo, descuelgues, relieve).
@export var frecuencia_acabado_hz: float = 0.0

const RUTA_POR_DEFECTO := "res://paint/datos/ajustes_por_defecto.tres"


static func por_defecto() -> AjustesPintura:
	return load(RUTA_POR_DEFECTO) as AjustesPintura


## Lado del mapa de espesor (texels) para esta pieza en la plataforma actual.
func resolucion_mapa(ficha_pieza: FichaPieza, usa_gpu: bool) -> int:
	var lado := ficha_pieza.resolucion_mapa_espesor
	if not usa_gpu:
		return clampi(lado, 1, resolucion_maxima_cpu)
	if OS.has_feature("mobile"):
		return clampi(roundi(lado * factor_resolucion_movil), 1, resolucion_maxima_movil)
	return clampi(lado, 1, resolucion_maxima_pc)


func tiempo_oreo_s(producto: FichaProducto) -> float:
	return tiempo_oreo_acabado_s if producto.tipo == "acabado" else tiempo_oreo_imprimacion_s


func espesor_cubricion_um(producto: FichaProducto) -> float:
	return espesor_cubricion_acabado_um if producto.tipo == "acabado" else espesor_cubricion_imprimacion_um


func rugosidad_seca(producto: FichaProducto) -> float:
	return rugosidad_seca_acabado if producto.tipo == "acabado" else rugosidad_seca_imprimacion


func clearcoat_seco(producto: FichaProducto) -> float:
	return clearcoat_seco_acabado if producto.tipo == "acabado" else clearcoat_seco_imprimacion


## Lista de problemas de coherencia (vacía si los ajustes son correctos).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if resolucion_maxima_pc <= 0 or resolucion_maxima_movil <= 0 or resolucion_maxima_cpu <= 0:
		errores.append("Las resoluciones máximas deben ser mayores que 0.")
	if factor_resolucion_movil <= 0.0 or factor_resolucion_movil > 1.0:
		errores.append("El factor de resolución en Android debe estar en (0, 1].")
	if margen_texels < 0:
		errores.append("El margen de texels no puede ser negativo.")
	if suavizado_borde_abanico < 0.0 or suavizado_borde_abanico > 1.0:
		errores.append("El suavizado del borde del abanico debe estar entre 0 y 1.")
	if perdida_eficiencia_por_m < 0.0:
		errores.append("La pérdida de eficiencia por metro no puede ser negativa.")
	if distancia_maxima_m <= 0.0:
		errores.append("La distancia máxima debe ser mayor que 0.")
	if fraccion_paso_subpaso <= 0.0:
		errores.append("La fracción de paso de subpaso debe ser mayor que 0.")
	if subpasos_maximos < 1 or subpasos_maximos > MotorPintura.SUBPASOS_MAXIMOS_GPU:
		errores.append("Los subpasos máximos deben estar entre 1 y %d." % MotorPintura.SUBPASOS_MAXIMOS_GPU)
	if intervalo_maximo_s <= 0.0:
		errores.append("El intervalo máximo debe ser mayor que 0.")
	if metros_por_micra_exceso < 0.0 or longitud_maxima_descuelgue_m < 0.0:
		errores.append("Los parámetros de descuelgue no pueden ser negativos.")
	if muestras_descuelgue < 1:
		errores.append("Hace falta al menos una muestra de descuelgue.")
	if tiempo_oreo_imprimacion_s <= 0.0 or tiempo_oreo_acabado_s <= 0.0:
		errores.append("Los tiempos de oreo deben ser mayores que 0.")
	if espesor_cubricion_imprimacion_um <= 0.0 or espesor_cubricion_acabado_um <= 0.0:
		errores.append("Los espesores de cubrición deben ser mayores que 0.")
	if not (0.0 <= ratio_mate and ratio_mate < ratio_brillo):
		errores.append("Debe cumplirse 0 ≤ ratio_mate < ratio_brillo.")
	if frecuencia_acabado_hz <= 0.0:
		errores.append("La frecuencia de acabado debe ser mayor que 0.")
	return errores
