class_name AjustesPintura
extends Resource
## Parámetros del sistema de pintura que no están en las fichas de core/.
##
## Las fichas de core/ (pistola, producto, pieza, criterios) definen la técnica
## y el producto. Aquí van los ajustes propios de paint/: detalles del modelo de
## depósito, la física de la película húmeda (oreo, manos, descuelgues), los
## efectos de distancia, presión de aire, bordes y overspray, y el aspecto del
## acabado. Lo que depende de la plataforma (qué efectos caros se activan) está en
## CalidadPintura (data/ajustes_pintura/calidad/).
## Valores reales en res://data/ajustes_pintura/por_defecto.tres.

@export_group("Resolución del mapa de espesor")
## El lado del mapa lo pide la ficha de la pieza y lo limita el preset de calidad
## de la plataforma (autoload Calidad, data/calidad/). Aquí solo el tope sin GPU:
## Lado máximo si no hay GPU utilizable (cálculo en CPU, lento; tests y renderer Compatibility).
@export var resolucion_maxima_cpu: int = 0
## Texels de relleno alrededor de cada isla UV para que no se vean costuras.
@export var margen_texels: int = 0
## Canal UV de la malla que se usa para pintar: 0 = UV, 1 = UV2.
@export_enum("UV", "UV2") var canal_uv: int = 0

@export_group("Modelo de depósito")
## (La orientación y las medidas del abanico no se ajustan aquí: vienen en la
## telemetría de la pistola, con su eje real y el regulador de abanico.)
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

@export_group("Distancia: pulverizado seco y exceso de humedad")
## Las gotas pierden disolvente en el aire. Lejos llegan secas (pulverizado seco:
## rugoso, mate, no nivela); muy cerca llegan muy húmedas (más riesgo de descuelgue).
## Distancias con la presión de aire recomendada (la presión las mueve, ver abajo).
## Desde esta distancia (m) parte de la pintura llega seca.
@export var distancia_inicio_seco_m: float = 0.0
## Desde esta distancia (m) toda la pintura llega seca.
@export var distancia_seco_total_m: float = 0.0
## Más cerca de esta distancia (m) la pintura llega más húmeda de lo normal.
@export var distancia_humeda_m: float = 0.0
## A esta distancia (m) o más cerca llega con la humedad máxima.
@export var distancia_muy_humeda_m: float = 0.0
## Humedad de llegada muy cerca de la pieza (1 = normal): cuánto más fluida (más
## propensa a descolgar) es la película aplicada desde muy cerca.
@export var humedad_maxima_cerca: float = 1.0

@export_group("Presión de aire")
## Presión de aire con la que se pinta (bar), mientras gun/ no tenga regulador de aire.
## SuperficiePintable.establecer_presion_aire() la cambia durante la práctica.
@export var presion_aire_bar: float = 0.0
## Presión recomendada para la pistola (bar). Con ella el modelo es el "normal".
@export var presion_recomendada_bar: float = 0.0
## Presiones mínima y máxima admitidas (bar): fuera de ellas se recorta.
@export var presion_minima_bar: float = 0.0
@export var presion_maxima_bar: float = 0.0
## Eficiencia de transferencia × (recomendada / presión) ^ este exponente: más aire, más rebote.
@export var exponente_presion_eficiencia: float = 0.0
## Distancias de pulverizado seco × (recomendada / presión) ^ este exponente: más aire,
## gotas más finas que se secan antes (pulverizado seco más cerca).
@export var exponente_presion_seco: float = 0.0
## Humedad de llegada × (recomendada / presión) ^ este exponente: poco aire, gotas
## gordas y más húmedas (más riesgo de descuelgue).
@export var exponente_presion_humedad: float = 0.0
## Anchura del abanico × (presión / recomendada) ^ este exponente: más aire abre el abanico.
@export var exponente_presion_abanico: float = 0.0
## Piel de naranja × (recomendada / presión) ^ este exponente: poco aire, mala atomización.
@export var exponente_presion_piel_naranja: float = 0.0

@export_group("Manos y oreo")
## (Las manos y el oreo de cada producto están en su ficha: FichaProducto.manos_recomendadas
## y tiempo_oreo_s.)
## Fracción de la película que sigue fluida (sin evaporar) al acabar el oreo del producto
## (0–1). Fija lo rápido que orea: constante de tiempo = oreo / ln(1 / fracción).
@export var fraccion_fluida_tras_espera: float = 0.0
## Si un texel vuelve a recibir pintura tras más de este tiempo (s) sin recibirla,
## empieza una mano nueva (si no, son pasadas de la misma mano).
@export var separacion_manos_s: float = 0.0

@export_group("Descuelgues")
## La pintura descuelga donde la película FLUIDA pasa del umbral: factor_descuelgue
## (criterios de evaluación) × espesor húmedo objetivo / manos recomendadas. La
## película fluida suma lo recién aplicado y lo que aún no ha oreado de manos anteriores.
## Velocidad de caída (m/s) con exceso_referencia_um de película fluida sobre el umbral.
## La velocidad crece con el cuadrado del exceso y se para cuando la película orea.
@export var velocidad_descuelgue_m_s: float = 0.0
@export var exceso_referencia_um: float = 0.0
## Longitud máxima del descuelgue por cada µm de exceso (m/µm): el volumen de pintura
## sobrante limita lo largo que puede llegar a ser.
@export var metros_por_micra_exceso: float = 0.0
## Longitud máxima de un descuelgue (m).
@export var longitud_maxima_descuelgue_m: float = 0.0
## Por debajo de esta pendiente (0 = superficie horizontal, 1 = vertical) no hay descuelgue.
@export var pendiente_minima_descuelgue: float = 0.0
## Cuánto más grueso es el "labio" inferior del descuelgue (0 = nada).
@export var abultamiento_labio_descuelgue: float = 0.0
## Con una boquilla que no es de las del producto (FichaProducto.boquillas_adecuadas_mm),
## la película fluida descuelga con este factor × el umbral normal (< 1: antes).
@export var factor_descuelgue_boquilla_inadecuada: float = 1.0
## Viscosidad: el umbral se multiplica por (viscosidad del producto / esta) ^ exponente.
## Un producto menos viscoso que la referencia descuelga con menos película.
@export var viscosidad_referencia_ford4_s: float = 0.0
@export var exponente_viscosidad_descuelgue: float = 0.0
## Piel de naranja por viscosidad alta (una mezcla más espesa que el máximo de la ficha del producto, FichaProducto.
## viscosidad_max_ford4_s, atomiza mal): la piel de naranja de la película se multiplica por
## (viscosidad ÷ máximo) ^ este exponente cuando la viscosidad pasa del máximo (con una viscosidad dentro del rango no
## cambia nada). Igual que el exponente de la presión (exponente_presion_piel_naranja).
@export var exponente_viscosidad_piel_naranja: float = 0.0
## Para la evaluación: con la viscosidad por encima del máximo en esta fracción de él (0,3 = un 30 % más), TODA la
## pintura cuenta como salida en malas condiciones (piel de naranja); con menos, en proporción.
@export var exceso_viscosidad_piel_naranja_completo: float = 0.0
## Inclinación: el umbral es el de una superficie vertical dividido entre
## pendiente ^ exponente (en una superficie tumbada hace falta más película para descolgar).
@export var exponente_pendiente_descuelgue: float = 0.0

@export_group("Bordes y cantos")
## La tensión superficial de la película húmeda la aparta de las aristas vivas
## (convexas) y la acumula en los rincones (cóncavos) y junto al borde libre de la chapa.
## Fracción del espesor que queda en una arista viva perfecta (radio 0).
@export var espesor_arista_viva: float = 1.0
## Radio de curvatura (m) que marca la escala del efecto: con este radio, la mitad
## aproximada del efecto máximo.
@export var radio_referencia_arista_m: float = 0.0
## Radio (m) del canto o arista más viva que puede tener una pieza real (cantos
## desbarbados, pliegues): la curvatura que se mide en el mapa no pasa de 1 / este
## radio. Sin él, una arista dibujada sin radio daría una curvatura que crece con la
## resolución del mapa (se mide sobre un texel) y el canto recibiría menos pintura
## cuanto más fino fuese el mapa (PC frente a Pico).
@export var radio_minimo_arista_m: float = 0.0
## Comprobación (tests/paint/test_cantos.gd): una pasada con la pistola a 45° de un
## canto (en la bisectriz) debe dejar en el canto, en su arista y en la cara de al lado
## al menos esta fracción del espesor que deja la misma pasada de frente sobre una cara
## plana. No cambia el depósito: es lo que Fede espera ver al pintar un canto.
@export var fraccion_minima_canto_45: float = 0.0
## Factor de espesor máximo en un rincón cóncavo cerrado (1 = sin acumulación).
@export var acumulacion_rincon_maxima: float = 1.0
## Acumulación junto al borde libre: +fracción en el máximo del "labio".
@export var acumulacion_borde_libre: float = 0.0
## Anchura (m) de la franja del borde libre donde se acumula (el máximo, a la mitad).
@export var anchura_labio_borde_m: float = 0.0
## Fracción de espesor que se pierde justo en el canto del borde libre.
@export var adelgazamiento_canto: float = 0.0
## Distancia (m) desde el canto en la que se pierde ese espesor.
@export var anchura_adelgazamiento_canto_m: float = 0.0

@export_group("Oclusión (ajuste del algoritmo, no de pintura)")
## Mapa de profundidad desde la boquilla: la pintura solo llega a lo que la boquilla ve.
## Margen constante (m) antes de considerar que algo tapa a un texel.
@export var sesgo_oclusion_m: float = 0.0
## Margen extra proporcional a la inclinación de la superficie (evita autosombras).
@export var sesgo_oclusion_pendiente: float = 0.0
## Tamaño de la huella de cada texel en el mapa de profundidad (fracción de su lado).
@export var huella_oclusion: float = 0.0
## Margen angular del mapa de profundidad sobre el abanico (fracción).
@export var margen_oclusion: float = 0.0

@export_group("Overspray (niebla)")
## La pintura que no llega a la pieza (overspray) se posa como una niebla sobre el
## caballete y lo que hay alrededor. Es solo visual.
## Fracción del overspray que se posa en la zona de la pieza (el resto se lo lleva
## la extracción de la cabina).
@export var niebla_fraccion_que_se_posa: float = 0.0
## Dispersión (m) de la niebla de rebote alrededor del punto donde se pinta.
@export var niebla_sigma_rebote_m: float = 0.0
## Zona donde se dibuja la niebla: ancho y alto (m) alrededor de la pieza y fondo
## (m) hacia detrás de la pieza.
@export var niebla_tamano_m: Vector2 = Vector2.ZERO
@export var niebla_fondo_m: float = 0.0
## Distancia (m) detrás de la cara de la pieza del plano donde se calcula la niebla
## (aprox. donde está el caballete).
@export var niebla_distancia_plano_m: float = 0.0
## Espesor seco de niebla (µm) que tapa el 63 % de lo que hay debajo.
@export var niebla_espesor_cubricion_um: float = 0.0
## Opacidad máxima de la niebla (0–1).
@export var niebla_opacidad_maxima: float = 0.0

@export_group("Acabado: aspecto mate (imprimaciones, aparejo, base sin barnizar)")
## (El aspecto húmedo dura lo que el oreo de cada producto: FichaProducto.tiempo_oreo_s.)
## Rugosidad de la película seca con espesor correcto (0 = espejo, 1 = mate).
@export var rugosidad_seca_imprimacion: float = 0.0
## Cantidad de clearcoat de la película seca (solo PC).
@export var clearcoat_seco_imprimacion: float = 0.0

@export_group("Acabado: aspecto brillante (esmalte, barniz)")
@export var rugosidad_seca_acabado: float = 0.0
@export var clearcoat_seco_acabado: float = 0.0

@export_group("Acabado: poder cubriente")
## (El espesor con el que cubre del todo y la opacidad son de cada producto:
## FichaProducto.espesor_cubricion_total_um y opacidad_maxima.)
## Forma de la curva de opacidad: opacidad = 1 − (1 − espesor / espesor total) ^ forma.
## 1 = recta; 2 = tapa deprisa al principio y lo último cuesta más.
@export var forma_curva_cubricion: float = 1.0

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

@export_group("Acabado: pulverizado seco")
## Rugosidad de una película que llegó toda seca (arenosa, sin brillo).
@export var rugosidad_pulverizado_seco: float = 0.0
## Cuánto se aclara el color de una película que llegó toda seca (0–1): aspecto "harinoso".
@export var aclarado_pulverizado_seco: float = 0.0
## Relieve arenoso (µm) de una película que llegó toda seca y tamaño de su grano (m).
@export var arena_amplitud_um: float = 0.0
@export var arena_longitud_onda_m: float = 0.0

const RUTA_POR_DEFECTO := "res://data/ajustes_pintura/por_defecto.tres"
## Metadato de un producto (Color): el color con que se pintó la capa de debajo en un sistema
## de pintado (lo pone GestorSesion). Sin él, el fondo tiene el color de la ficha de capa_anterior_id.
const META_COLOR_FONDO := &"color_fondo_sistema"


static func por_defecto() -> AjustesPintura:
	return load(RUTA_POR_DEFECTO) as AjustesPintura


## Lado del mapa de espesor (texels) para esta pieza. maximo_plataforma: tope del
## preset de calidad de la plataforma (Calidad.resolucion_mapa_pintura); sin GPU
## manda resolucion_maxima_cpu.
func resolucion_mapa(ficha_pieza: FichaPieza, usa_gpu: bool, maximo_plataforma: int) -> int:
	var lado := ficha_pieza.resolucion_mapa_espesor
	if not usa_gpu:
		return clampi(lado, 1, resolucion_maxima_cpu)
	return clampi(lado, 1, maxi(maximo_plataforma, 1))


## true si la película seca del producto es brillante (su aspecto o, si no lo dice, el
## de su tipo: el acabado brilla y la imprimación es mate).
static func es_brillante(producto: FichaProducto) -> bool:
	if producto.aspecto_seco == "brillante":
		return true
	if producto.aspecto_seco == "mate":
		return false
	return producto.tipo == "acabado"


func rugosidad_seca(producto: FichaProducto) -> float:
	return rugosidad_seca_acabado if es_brillante(producto) else rugosidad_seca_imprimacion


func clearcoat_seco(producto: FichaProducto) -> float:
	return clearcoat_seco_acabado if es_brillante(producto) else clearcoat_seco_imprimacion


## Constante de tiempo (s) del oreo del producto: la película fluida (la que puede
## descolgar) y el aspecto húmedo bajan con ella; al acabar el oreo de la ficha queda
## fraccion_fluida_tras_espera.
func constante_fluidez_s(producto: FichaProducto) -> float:
	return producto.tiempo_oreo_s / log(1.0 / fraccion_fluida_tras_espera)


## Cuánto multiplica la piel de naranja una viscosidad alta (1 con una viscosidad dentro del rango de la ficha o sin rango).
func factor_viscosidad_piel_naranja(producto: FichaProducto) -> float:
	if producto == null or producto.viscosidad_max_ford4_s <= 0.0 or producto.viscosidad_ford4_s <= producto.viscosidad_max_ford4_s:
		return 1.0
	return pow(producto.viscosidad_ford4_s / producto.viscosidad_max_ford4_s, exponente_viscosidad_piel_naranja)


## Fracción (0–1) de la pintura que cuenta como salida en malas condiciones por la viscosidad alta: 0 dentro del rango
## de la ficha y 1 cuando se pasa del máximo en exceso_viscosidad_piel_naranja_completo (en proporción entre medias).
func fraccion_mala_por_viscosidad(producto: FichaProducto) -> float:
	if producto == null or producto.viscosidad_max_ford4_s <= 0.0 or exceso_viscosidad_piel_naranja_completo <= 0.0 \
			or producto.viscosidad_ford4_s <= producto.viscosidad_max_ford4_s:
		return 0.0
	return clampf((producto.viscosidad_ford4_s / producto.viscosidad_max_ford4_s - 1.0) / exceso_viscosidad_piel_naranja_completo, 0.0, 1.0)


## Cuánto cambia el umbral de descuelgue por la viscosidad del producto (1 = la de referencia).
func factor_viscosidad_descuelgue(producto: FichaProducto) -> float:
	if producto.viscosidad_ford4_s <= 0.0 or viscosidad_referencia_ford4_s <= 0.0:
		return 1.0
	return pow(producto.viscosidad_ford4_s / viscosidad_referencia_ford4_s, exponente_viscosidad_descuelgue)


## Película fluida (µm húmedas) con la que descuelga una mano del producto en una superficie
## vertical: factor_descuelgue (criterios) × húmedo objetivo de una mano NORMAL × efecto de la
## viscosidad. Es física: no cambia con la dificultad ni con el tipo de mano que se evalúa.
func umbral_fluido_descuelgue_um(producto: FichaProducto, pieza: FichaPieza, criterios: CriteriosEvaluacion) -> float:
	if criterios == null or producto == null or pieza == null:
		return 0.0
	var humedo_objetivo := producto.seco_a_humedo_um(pieza.objetivo_seco_um(producto))
	return criterios.factor_descuelgue * humedo_objetivo / maxi(producto.manos_recomendadas, 1) \
			* factor_viscosidad_descuelgue(producto)


## Lo que se ve donde la película no cubre: el producto de debajo (FichaProducto.capa_anterior_id,
## seco y con su aspecto) o el sustrato (aluminio). {"color", "rugosidad", "metalico", "producto_id"}.
func fondo(producto: FichaProducto) -> Dictionary:
	var anterior: FichaProducto = null
	# Sistema de pintado: la capa de debajo se pintó con el color elegido (GestorSesion).
	if producto != null and producto.has_meta(META_COLOR_FONDO) and not producto.capa_anterior_id.is_empty() \
			and ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, producto.capa_anterior_id)):
		anterior = Fichas.producto(producto.capa_anterior_id)
		return {"color": producto.get_meta(META_COLOR_FONDO), "rugosidad": rugosidad_seca(anterior), "metalico": 0.0,
			"producto_id": anterior.id}
	if producto != null and not producto.capa_anterior_id.is_empty() \
			and ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, producto.capa_anterior_id)):
		anterior = Fichas.producto(producto.capa_anterior_id)
	if anterior == null:
		return {"color": color_metal, "rugosidad": rugosidad_metal, "metalico": 1.0, "producto_id": ""}
	return {"color": anterior.color, "rugosidad": rugosidad_seca(anterior), "metalico": 0.0, "producto_id": anterior.id}


## Coeficiente de la velocidad de caída del descuelgue: v = coeficiente × exceso² (m/s, µm).
func coeficiente_descuelgue() -> float:
	return velocidad_descuelgue_m_s / (exceso_referencia_um * exceso_referencia_um)


## Presión dentro del rango admitido (bar).
func presion_admitida(presion_bar: float) -> float:
	return clampf(presion_bar, presion_minima_bar, presion_maxima_bar)


## Lista de problemas de coherencia (vacía si los ajustes son correctos).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if resolucion_maxima_cpu <= 0:
		errores.append("La resolución máxima sin GPU debe ser mayor que 0.")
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
	if not (0.0 < distancia_muy_humeda_m and distancia_muy_humeda_m < distancia_humeda_m
			and distancia_humeda_m < distancia_inicio_seco_m and distancia_inicio_seco_m < distancia_seco_total_m):
		errores.append("Distancias: debe cumplirse 0 < muy húmeda < húmeda < inicio seco < seco total.")
	if humedad_maxima_cerca < 1.0:
		errores.append("La humedad máxima cerca debe ser 1 o más.")
	if not (0.0 < presion_minima_bar and presion_minima_bar <= presion_recomendada_bar
			and presion_recomendada_bar <= presion_maxima_bar):
		errores.append("Presión: debe cumplirse 0 < mínima ≤ recomendada ≤ máxima.")
	if presion_aire_bar < presion_minima_bar or presion_aire_bar > presion_maxima_bar:
		errores.append("La presión de aire debe estar entre la mínima y la máxima.")
	for exponente: float in [exponente_presion_eficiencia, exponente_presion_seco, exponente_presion_humedad,
			exponente_presion_abanico, exponente_presion_piel_naranja]:
		if exponente < 0.0:
			errores.append("Los exponentes de presión no pueden ser negativos.")
			break
	if fraccion_fluida_tras_espera <= 0.0 or fraccion_fluida_tras_espera >= 1.0:
		errores.append("La fracción fluida tras la espera debe estar entre 0 y 1.")
	if separacion_manos_s <= 0.0:
		errores.append("La separación entre manos debe ser mayor que 0.")
	if velocidad_descuelgue_m_s < 0.0 or exceso_referencia_um <= 0.0:
		errores.append("Velocidad de descuelgue: no negativa y con exceso de referencia mayor que 0.")
	if factor_descuelgue_boquilla_inadecuada <= 0.0:
		errores.append("factor_descuelgue_boquilla_inadecuada debe ser mayor que 0.")
	if viscosidad_referencia_ford4_s <= 0.0 or exponente_viscosidad_descuelgue < 0.0 or exponente_pendiente_descuelgue < 0.0:
		errores.append("Descuelgue: viscosidad de referencia mayor que 0 y exponentes no negativos.")
	if exponente_viscosidad_piel_naranja < 0.0 or exceso_viscosidad_piel_naranja_completo <= 0.0:
		errores.append("Piel de naranja por viscosidad: exponente no negativo y exceso completo mayor que 0.")
	if metros_por_micra_exceso < 0.0 or longitud_maxima_descuelgue_m < 0.0:
		errores.append("Los parámetros de descuelgue no pueden ser negativos.")
	if espesor_arista_viva <= 0.0 or espesor_arista_viva > 1.0:
		errores.append("El espesor en arista viva debe estar en (0, 1].")
	if radio_referencia_arista_m <= 0.0:
		errores.append("El radio de referencia de arista debe ser mayor que 0.")
	if radio_minimo_arista_m <= 0.0:
		errores.append("El radio mínimo de arista debe ser mayor que 0.")
	if fraccion_minima_canto_45 < 0.0 or fraccion_minima_canto_45 > 1.0:
		errores.append("La fracción mínima en un canto pintado a 45° debe estar entre 0 y 1.")
	if acumulacion_rincon_maxima < 1.0:
		errores.append("La acumulación en rincones debe ser 1 o más.")
	if acumulacion_borde_libre < 0.0 or anchura_labio_borde_m <= 0.0:
		errores.append("Borde libre: acumulación no negativa y anchura del labio mayor que 0.")
	if adelgazamiento_canto < 0.0 or adelgazamiento_canto >= 1.0 or anchura_adelgazamiento_canto_m <= 0.0:
		errores.append("Canto: adelgazamiento entre 0 y 1 y anchura mayor que 0.")
	if sesgo_oclusion_m <= 0.0 or sesgo_oclusion_pendiente < 0.0 or huella_oclusion <= 0.0 or margen_oclusion < 0.0:
		errores.append("Los ajustes de oclusión deben ser positivos.")
	if niebla_fraccion_que_se_posa < 0.0 or niebla_fraccion_que_se_posa > 1.0:
		errores.append("La fracción de niebla que se posa debe estar entre 0 y 1.")
	if niebla_sigma_rebote_m <= 0.0 or niebla_tamano_m.x <= 0.0 or niebla_tamano_m.y <= 0.0 \
			or niebla_fondo_m <= 0.0 or niebla_distancia_plano_m <= 0.0 or niebla_distancia_plano_m >= niebla_fondo_m:
		errores.append("Niebla: medidas mayores que 0 y el plano dentro del fondo.")
	if niebla_espesor_cubricion_um <= 0.0 or niebla_opacidad_maxima < 0.0 or niebla_opacidad_maxima > 1.0:
		errores.append("Niebla: espesor de cubrición mayor que 0 y opacidad entre 0 y 1.")
	if forma_curva_cubricion <= 0.0:
		errores.append("La forma de la curva de cubrición debe ser mayor que 0.")
	if not (0.0 <= ratio_mate and ratio_mate < ratio_brillo):
		errores.append("Debe cumplirse 0 ≤ ratio_mate < ratio_brillo.")
	if arena_longitud_onda_m <= 0.0 or arena_amplitud_um < 0.0:
		errores.append("Pulverizado seco: grano mayor que 0 y amplitud no negativa.")
	return errores
