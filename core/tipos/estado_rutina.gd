class_name EstadoRutina
extends Resource
## Lo que ha pasado en la rutina de preparación de un intento (mesa de la fase 3d): la temperatura del taller,
## la mezcla que ha hecho el alumno, la viscosidad que sale de ella, lo que ha medido con la copa y lo que pasa
## al depósito de la pistola. Lo rellena GestorSesion con lo que le cuenta rutina/, y gun/, paint/ y
## evaluation/ lo reciben por EventBus.rutina_aplicada al empezar a pintar (cada uno lee solo lo suyo; ningún
## módulo toca los nodos de otro). Se copia al empezar (duplicate) para que el intento siguiente no cambie el
## que se está evaluando en otro hilo.
##
## Es solo datos y cuentas sobre ellos: los valores técnicos salen de data/rutina/ (ConfiguracionRutina) y de
## la ficha del producto (FichaProducto), que se copian aquí con aplicar_ficha().

## Qué es la mezcla frente a la ficha, de menos a más viscosa.
const VISCOSIDAD_BAJA := -1
const VISCOSIDAD_BIEN := 0
const VISCOSIDAD_ALTA := 1

## Cómo se ha preparado la pintura (paso «Preparación» del asistente): en la mesa, con las manos, o «ya preparada» (preparar_perfecta()).
## Solo cambia los TEXTOS del informe: todo lo demás (pintura, defectos, nota) sale de los mismos campos venga de donde venga.
const PREPARACION_MESA := "mesa"
const PREPARACION_YA_PREPARADA := "preparada"

## true si este intento pide la rutina (si no, el equipo sale preparado como dice la ficha y no hay defectos de rutina).
@export var pedida: bool = false
## PREPARACION_MESA o PREPARACION_YA_PREPARADA (ver arriba: solo para los textos).
@export var preparacion: String = PREPARACION_MESA
## Nivel de dificultad con que se juzga (id de data/dificultad/) y si es examen.
@export var nivel: String = ""
@export var examen: bool = false
## true si en este nivel los defectos de la rutina se enseñan pero no restan nota (nunca en examen).
@export var sin_descuento: bool = false
## true si la mesa lleva ayuda visual (marca de la relación, cifras, zona verde del cronómetro).
@export var ayuda_visual: bool = false
## Temperatura del taller en este intento (°C), la que enseña el termómetro.
@export var temperatura_c: float = 20.0
## Producto y capa del sistema (−1 = un producto suelto) a los que se refiere.
@export var producto_id: String = ""
@export var capa: int = -1

@export_group("Ficha del producto")
## Lo que pide la ficha: relación base : endurecedor, diluyente recomendado y su rango (% sobre base + endurecedor),
## tolerancia del endurecedor (%) y viscosidad (centro y rango, s en copa Ford 4).
@export var ficha_base: float = 0.0
@export var ficha_endurecedor: float = 0.0
@export var ficha_diluyente_pct: float = 0.0
@export var ficha_diluyente_min_pct: float = 0.0
@export var ficha_diluyente_max_pct: float = 0.0
@export var ficha_tolerancia_endurecedor_pct: float = 0.0
@export var viscosidad_ficha_s: float = 0.0
@export var viscosidad_min_s: float = 0.0
@export var viscosidad_max_s: float = 0.0

@export_group("Mezcla")
## Lo mezclado: ml de cada componente que hay en el vaso más lo que ya se ha vertido en el depósito de la pistola, y ml que se han derramado fuera.
@export var base_ml: float = 0.0
@export var endurecedor_ml: float = 0.0
@export var diluyente_ml: float = 0.0
@export var derramado_ml: float = 0.0
## Viscosidad de la mezcla con la temperatura del taller (s en copa Ford 4). Es la que usa la pintura.
@export var viscosidad_s: float = 0.0
## Veces que se ha pulsado «Empezar la mezcla de nuevo» y ml tirados al hacerlo (todo lo que se había sacado de los botes). Cuentan como
## pintura desperdiciada en el resumen de ahorro del informe.
@export var reinicios: int = 0
@export var tirado_reinicio_ml: float = 0.0
## La copa y el vaso de recogida: ml que se quedaron en el vaso de recogida sin volver a la mezcla (se descuentan de ella), ml devueltos a
## la mezcla, ml que rebosaron de la copa a la bandeja (se tiran) y si lo de la copa vuelve solo (data/rutina/, devolver_copa_sola).
@export var recogida_ml: float = 0.0
@export var devuelto_copa_ml: float = 0.0
@export var rebosado_copa_ml: float = 0.0
@export var devolver_copa_sola: bool = false
## Cómo estaba la mesa (botes, copa, vaso de recogida: ControladorRutina.estado_mesa()) para volver a abrirla igual en este intento.
@export var mesa_previa: Dictionary = {}

@export_group("Medida con la copa")
## Última medida hecha: segundos medidos, los que tenía de verdad la mezcla, si vale y por qué no.
@export var medida_hecha: bool = false
@export var medido_s: float = 0.0
@export var medida_real_s: float = 0.0
@export var medida_valida: bool = false
@export var medida_motivo: String = ""
## Cuántas veces se ha medido (se mide otra vez tras corregir la mezcla).
@export var medidas: int = 0

@export_group("Depósito de la pistola")
## El depósito de la pistola lo llena el alumno a mano, vertiendo el vaso (rutina/): solo lo que llega ahí es pintura disponible. ml de cada componente
## que se han vertido en él, lo que ya llevaba al abrir la mesa (al rellenar pintando) y lo que queda en el vaso de mezcla («te sobraron X ml»).
@export var deposito_base_ml: float = 0.0
@export var deposito_endurecedor_ml: float = 0.0
@export var deposito_diluyente_ml: float = 0.0
@export var deposito_previo_ml: float = 0.0
@export var vaso_ml: float = 0.0
## ml de mezcla que han pasado al depósito al empezar, lo que pedía la pieza (estimado) y lo que se ha rellenado después.
@export var deposito_ml: float = 0.0
## Lo que cabe en el depósito de la pistola (ml, data/rutina/): con él, gun/ dibuja la barra de nivel y se repone el depósito lleno.
@export var capacidad_deposito_ml: float = 0.0
@export var pintura_necesaria_ml: float = 0.0
@export var rellenos: Array[Dictionary] = []
## Segundos con el gatillo apretado y el depósito vacío (los cuenta RegistroSesion con la telemetría).
@export var segundos_sin_pintura: float = 0.0
## A partir de cuántos segundos sin pintura se avisa (data/rutina/).
@export var segundos_minimos_sin_pintura: float = 0.0

@export_group("Purga y limpieza de la pistola")
## Lo que se copia de data/rutina/ al crear el estado (así la pintura y la evaluación no tienen que cargar la ficha): ml de pintura
## para que el residuo baje a 1/e, residuo con el que la purga es buena, cuántas veces más hay que purgar si la pistola viene sin
## limpiar y la pintura que da la pistola a caudal máximo (ml/min; para decir cuántos segundos hacen falta).
@export var ml_purga: float = 0.0
@export var residuo_bueno: float = 0.0
@export var factor_purga_sin_limpiar: float = 1.0
@export var caudal_purga_ml_min: float = 0.0
## Restos que hay en la pistola ANTES de purgar (1 = recién llena, con todos los restos; 0 = ya purgada: «ya preparada»).
@export var residuo_inicial: float = 1.0
## Pintura (ml) y tiempo (s) que ha salido al cubo de purga con el gatillo apretado, y cuántos ml han salido fuera del cubo.
@export var purga_ml: float = 0.0
@export var purga_s: float = 0.0
@export var purga_fuera_ml: float = 0.0
## La pistola viene sin limpiar (restos del intento o de la capa anterior): hace falta purgar más. restos_de: producto de esos restos.
@export var pistola_sin_limpiar: bool = false
@export var restos_de: String = ""
## true si en un sistema de capas la pistola viene de pintar otra capa (la causa dice «entre capas»).
@export var entre_capas: bool = false
## Se ha limpiado la pistola con el trapo con disolvente (frotado en m) y la boquilla (giro en grados) en este intento.
@export var limpieza_trapo_hecha: bool = false
@export var frotado_m: float = 0.0
@export var giro_boquilla_grados: float = 0.0
@export var boquilla_limpiada: bool = false

@export_group("Boquilla y prueba de abanico")
## La boquilla está sucia (sembrada al azar o por no limpiar la pistola en el intento anterior) y cuánto tuerce el abanico (0–1).
@export var boquilla_sucia: bool = false
@export var boquilla_sembrada: bool = false
@export var boquilla_asimetria: float = 0.0
## Prueba en la probeta: cuántas veces se ha hecho, la última distancia (m) y cuánto se desvió el centro de masas de la mancha
## (fracción del ancho; + hacia el lado cargado) y si salió torcida.
@export var probeta_veces: int = 0
@export var probeta_distancia_m: float = 0.0
@export var probeta_desviacion: float = 0.0
@export var probeta_torcida: bool = false
## true si la boquilla se limpió DESPUÉS de ver la mancha torcida en la probeta.
@export var limpiada_tras_probeta: bool = false

@export_group("Trapo antiestático")
## Fracción (0–1) de la pieza por la que se ha pasado el trapo antiestático, si llega a la que pide data/rutina/ (se copia aquí) y la
## carga de polvo que deja la pieza sin pasarlo (0–1, se suma a la de la pistola para las motas; data/rutina/).
@export var antiestatico_cobertura: float = 0.0
@export var antiestatico_hecho: bool = false
@export var antiestatico_cobertura_minima: float = 0.0
@export var polvo_sin_antiestatico: float = 0.0

@export_group("Vaso medidor")
## El vaso medidor de la mesa (id de data/rutina/vasos/: el de la proporción de la ficha) y lo que se leyó en él (ModeloMezcla.lectura_vaso: la
## tanda y el nivel de cada paso frente a su línea).
@export var vaso_id: String = ""
@export var lectura_vaso: Dictionary = {}

@export_group("La mezcla entre intentos («Repetir con la misma mezcla»)")
## Identificador de la mezcla (el mismo en los intentos que la repiten), segundo del reloj de la sesión (GestorSesion) en que se empezó (−1 = aún sin
## mezcla), segundos que tenía al empezar a pintar este intento y su vida útil (s, de la ficha del producto al empezar a mezclar; 0 = sin dato:
## no caduca).
@export var mezcla_id: String = ""
@export var mezcla_hecha_en_s: float = -1.0
@export var edad_mezcla_s: float = 0.0
@export var vida_util_s: float = 0.0
## Este intento repite la mezcla de otro (intento_origen: su id de sesión). La pistola se entrega entonces llena, limpia y purgada; si en la preparación no
## se purgó o no se limpió, es una AYUDA (no se arrastra el fallo, que queda en el informe del intento original) y se anota aquí.
@export var misma_mezcla: bool = false
@export var intento_origen: String = ""
@export var ayuda_sin_purgar: bool = false
@export var ayuda_sin_limpiar: bool = false
## Textos del informe (data/rutina/, «textos»): se copian con aplicar_configuracion() (la evaluación, en otro hilo, no carga fichas).
@export var textos: Dictionary = {}

@export_group("Motas")
## Sitios posibles de motas de este intento: semilla (repetible), densidad máxima por dm², espesor de cada mota (µm) y rejilla de
## referencia. Lo lee paint/ (SitiosDefectos).
@export var motas_semilla: int = 0
@export var motas_densidad_dm2: float = 0.0
@export var motas_espesor_um: float = 0.0
@export var motas_rejilla: int = 0


## Copia de la ficha del producto lo que hace falta para juzgar la mezcla sin volver a la ficha (que no se puede
## cargar desde el hilo de la evaluación).
func aplicar_ficha(producto: FichaProducto) -> void:
	if producto == null:
		return
	producto_id = producto.id
	ficha_base = producto.mezcla_base
	ficha_endurecedor = producto.mezcla_endurecedor
	ficha_diluyente_pct = producto.diluyente_recomendado_pct
	ficha_diluyente_min_pct = producto.diluyente_min_pct
	ficha_diluyente_max_pct = producto.diluyente_max_pct
	ficha_tolerancia_endurecedor_pct = producto.tolerancia_endurecedor_pct
	viscosidad_ficha_s = producto.viscosidad_ficha_s()
	viscosidad_min_s = producto.viscosidad_min_ford4_s
	viscosidad_max_s = producto.viscosidad_max_ford4_s


## Copia de data/rutina/ lo que hace falta para juzgar la purga y la probeta y repartir las motas (la pistola da el caudal máximo).
func aplicar_configuracion(cfg: ConfiguracionRutina, pistola: FichaPistola) -> void:
	if cfg == null:
		return
	ml_purga = cfg.ml_purga
	residuo_bueno = cfg.residuo_bueno
	factor_purga_sin_limpiar = cfg.factor_purga_sin_limpiar
	caudal_purga_ml_min = pistola.caudal_maximo_ml_min if pistola != null else 0.0
	motas_densidad_dm2 = cfg.densidad_maxima_motas_dm2
	motas_espesor_um = cfg.espesor_mota_um
	motas_rejilla = cfg.rejilla_sitios
	devolver_copa_sola = cfg.devolver_copa_sola
	capacidad_deposito_ml = cfg.capacidad_deposito_ml
	antiestatico_cobertura_minima = cfg.cobertura_antiestatico
	polvo_sin_antiestatico = cfg.polvo_sin_antiestatico
	textos = cfg.textos.duplicate()


# --- «Ya preparada» y reponer el depósito ------------------------------------------------------

## «Ya preparada» (paso «Preparación» del asistente): deja el estado como el de una preparación PERFECTA en la mesa, sin pasar por ella.
## La mezcla de la ficha (relación y diluyente recomendado) a la temperatura de referencia (sale exactamente la viscosidad de la ficha),
## medida con la copa, el depósito de la pistola lleno con ella, la pistola limpia y purgada (sin restos), la boquilla limpia, la prueba
## de abanico hecha y la pieza limpia y antiestática. Lo demás del simulador lo lee igual que si viniera de la mesa: no sale ningún
## defecto de preparación. Hay que llamar antes a aplicar_ficha() y aplicar_configuracion() (los valores salen de ahí).
func preparar_perfecta(producto: FichaProducto, cfg: ConfiguracionRutina) -> void:
	if producto == null or cfg == null:
		return
	preparacion = PREPARACION_YA_PREPARADA
	temperatura_c = cfg.temperatura_referencia_c
	# Las proporciones de la ficha para llenar el depósito: base + endurecedor + diluyente = capacidad.
	var por_base := ModeloMezcla.objetivos_para_base(producto, 1.0)
	var total_por_base := 1.0 + float(por_base["endurecedor"]) + float(por_base["diluyente"])
	var base := capacidad_deposito_ml / total_por_base
	deposito_base_ml = base
	deposito_endurecedor_ml = base * float(por_base["endurecedor"])
	deposito_diluyente_ml = base * float(por_base["diluyente"])
	deposito_previo_ml = 0.0
	base_ml = deposito_base_ml
	endurecedor_ml = deposito_endurecedor_ml
	diluyente_ml = deposito_diluyente_ml
	derramado_ml = 0.0
	vaso_ml = 0.0
	recogida_ml = 0.0
	rebosado_copa_ml = 0.0
	devuelto_copa_ml = 0.0
	reinicios = 0
	tirado_reinicio_ml = 0.0
	mesa_previa = {}
	viscosidad_s = ModeloMezcla.viscosidad_s(producto, cfg, base_ml, endurecedor_ml, diluyente_ml, temperatura_c)
	medida_hecha = true
	medido_s = viscosidad_s
	medida_real_s = viscosidad_s
	medida_valida = true
	medida_motivo = ""
	medidas = 1
	# Pistola limpia y purgada: sin restos de antes (residuo_inicial 0), la boquilla limpia y la prueba de abanico hecha a la distancia media.
	residuo_inicial = 0.0
	purga_ml = 0.0
	purga_s = 0.0
	purga_fuera_ml = 0.0
	pistola_sin_limpiar = false
	restos_de = ""
	limpieza_trapo_hecha = false
	frotado_m = 0.0
	giro_boquilla_grados = 0.0
	boquilla_limpiada = false
	boquilla_sucia = false
	boquilla_sembrada = false
	boquilla_asimetria = 0.0
	probeta_veces = 1
	probeta_distancia_m = (cfg.distancia_minima_probeta_m + cfg.distancia_maxima_probeta_m) * 0.5
	probeta_desviacion = 0.0
	probeta_torcida = false
	limpiada_tras_probeta = false
	antiestatico_cobertura = 1.0
	antiestatico_hecho = true


## Repone el depósito de la pistola LLENO con la misma mezcla (sus proporciones y su viscosidad): «Rellenar» con la pintura «ya preparada» y,
## en el PR B, «Repetir con la misma mezcla». restante_ml: lo que aún lleva la pistola. Devuelve los ml que hay que añadir (los anota en
## rellenos, como un relleno en la mesa); 0 si ya está lleno o no hay capacidad.
func reponer_deposito(restante_ml: float) -> float:
	var faltan := capacidad_deposito_ml - maxf(restante_ml, 0.0)
	if faltan <= 0.0 or capacidad_deposito_ml <= 0.0:
		return 0.0
	rellenos.append({"ml": faltan, "viscosidad_s": viscosidad_s, "sobrante_ml": 0.0})
	return faltan


# --- «Repetir con la misma mezcla» -------------------------------------------------------------

## Lo que faltó hacer con la pistola en la preparación (texto de data/rutina/ para «No … la pistola»): "" si se purgó bien y se limpió lo que había que
## limpiar (los restos de antes y la boquilla sucia).
func falta_en_pistola() -> String:
	var sin_purgar := not purga_buena()
	var sin_limpiar := restos_pendientes() or (boquilla_sucia and not boquilla_limpiada)
	if sin_purgar and sin_limpiar:
		return texto("falta_limpiar_y_purgar")
	if sin_purgar:
		return texto("falta_purgar")
	if sin_limpiar:
		return texto("falta_limpiar")
	return ""


## true si la mezcla ha pasado su vida útil con el reloj de la sesión en `reloj_s` (sin vida útil en la ficha, nunca).
func mezcla_caducada(reloj_s: float) -> bool:
	return vida_util_s > 0.0 and mezcla_hecha_en_s >= 0.0 and reloj_s - mezcla_hecha_en_s >= vida_util_s


## Deja este estado (una copia del del intento que se repite) listo para pintar otra vez con la MISMA mezcla: las mismas proporciones, viscosidad,
## temperatura y errores de mezcla (todo lo de la mezcla y la copa se queda), el depósito LLENO con ella y la pistola limpia y purgada (con la boquilla
## limpia). Si en la preparación no se purgó o no se limpió, se anota como ayuda (ayuda_sin_purgar / ayuda_sin_limpiar): no impide repetir ni empeora
## este intento. origen: id de sesión del intento que se repite.
func preparar_misma_mezcla(origen: String) -> void:
	ayuda_sin_purgar = not purga_buena()
	ayuda_sin_limpiar = restos_pendientes() or (boquilla_sucia and not boquilla_limpiada)
	misma_mezcla = true
	intento_origen = origen
	# El depósito lleno con la misma mezcla (las proporciones de lo que se vertió; si no se vertió nada, las de lo mezclado).
	var dep := deposito_mesa_ml()
	var b := deposito_base_ml if dep > 0.0 else base_ml
	var e := deposito_endurecedor_ml if dep > 0.0 else endurecedor_ml
	var d := deposito_diluyente_ml if dep > 0.0 else diluyente_ml
	var total := b + e + d
	var f := capacidad_deposito_ml / total if total > 0.0 else 0.0
	deposito_base_ml = b * f
	deposito_endurecedor_ml = e * f
	deposito_diluyente_ml = d * f
	deposito_previo_ml = 0.0
	vaso_ml = 0.0
	rellenos = []
	segundos_sin_pintura = 0.0
	# La pistola, limpia y purgada.
	residuo_inicial = 0.0
	purga_ml = 0.0
	purga_s = 0.0
	purga_fuera_ml = 0.0
	pistola_sin_limpiar = false
	restos_de = ""
	limpieza_trapo_hecha = false
	frotado_m = 0.0
	giro_boquilla_grados = 0.0
	boquilla_limpiada = false
	boquilla_sucia = false
	boquilla_sembrada = false
	boquilla_asimetria = 0.0


## Un texto del informe (data/rutina/, «textos»).
func texto(clave: String) -> String:
	return String(textos.get(clave, ""))


# --- Purgar y limpiar la pistola ---------------------------------------------------------------

## ml de pintura para que el residuo baje a 1/e con la pistola que hay: más si viene sin limpiar.
func ml_purga_efectivos() -> float:
	return ml_purga * (factor_purga_sin_limpiar if restos_pendientes() else 1.0)


## true si la pistola venía sin limpiar y aún no se ha limpiado con el trapo.
func restos_pendientes() -> bool:
	return pistola_sin_limpiar and not limpieza_trapo_hecha


## Residuo (0 = pistola purgada; 1 = sin purgar) con la pintura que ha salido al cubo: residuo_inicial × exp(−ml ÷ ml_purga). 0 si no se
## pidió la rutina.
func residuo_pistola() -> float:
	if not pedida or ml_purga <= 0.0:
		return 0.0
	return residuo_inicial * exp(-purga_ml / ml_purga_efectivos())


## Carga de polvo (0–1) que deja la pieza: la de data/rutina/ si no se ha pasado el trapo antiestático; 0 si sí. No baja al pintar.
func carga_polvo() -> float:
	if not pedida or antiestatico_hecho:
		return 0.0
	return clampf(polvo_sin_antiestatico, 0.0, 1.0)


## Carga de suciedad `s` (0–1) cuando ya han salido ml_pintados de la pistola pintando: la de la pistola (el residuo sigue bajando con la
## pintura que se gasta) junto con el polvo de la pieza sin trapo antiestático (no baja): s = 1 − (1 − pistola) × (1 − polvo). 0 = nada
## que sacar (el shader del depósito no hace nada). Con ella, los sitios de motas con u < s se activan.
func carga_suciedad(ml_pintados: float) -> float:
	if not pedida or ml_purga <= 0.0:
		return 0.0
	var pistola := residuo_pistola() * exp(-maxf(ml_pintados, 0.0) / ml_purga_efectivos())
	return 1.0 - (1.0 - pistola) * (1.0 - carga_polvo())


## true si la purga es buena (el residuo está por debajo del bueno).
func purga_buena() -> bool:
	return residuo_pistola() <= residuo_bueno + 1.0e-6


## ml de pintura que hacen falta para dejar el residuo en el bueno, y los segundos con el gatillo a fondo (la pistola de serie).
func ml_purga_necesarios() -> float:
	if ml_purga <= 0.0 or residuo_bueno <= 0.0:
		return 0.0
	return ml_purga_efectivos() * log(1.0 / residuo_bueno)


func segundos_purga_necesarios() -> float:
	return ml_purga_necesarios() / (caudal_purga_ml_min / 60.0) if caudal_purga_ml_min > 0.0 else 0.0


## Cuánto tuerce el abanico la boquilla (0 si está limpia, o la limpiaste).
func asimetria_abanico() -> float:
	return boquilla_asimetria if boquilla_sucia and not boquilla_limpiada else 0.0


## true si en este intento se puede aplicar un defecto de la rutina sobre la pieza (hay motas que repartir).
func hay_motas_posibles() -> bool:
	return pedida and motas_densidad_dm2 > 0.0 and ml_purga > 0.0


## Texto de la causa de las motas: la purga corta o la pistola sin limpiar. Vacío si no se pidió la rutina o no hay causa.
func texto_causa_motas() -> String:
	if not pedida:
		return ""
	var partes := PackedStringArray()
	if carga_polvo() > 0.0:
		partes.append("pieza sin pasar el trapo antiestático (polvo pegado a la chapa)")
	if restos_pendientes():
		var restos := " (restos de %s)" % restos_de if not restos_de.is_empty() else ""
		partes.append("pistola sin limpiar %s%s" % ["entre capas" if entre_capas else "tras el intento anterior", restos])
	if not purga_buena():
		var necesarios := "hacen falta unos %s s" % FormatoEs.num(segundos_purga_necesarios(), 0)
		if purga_s > 0.0:
			partes.append("pistola sin purgar (purgaste %s s; %s)" % [FormatoEs.num(purga_s, 1), necesarios])
		else:
			partes.append("pistola sin purgar (%s)" % necesarios)
	if partes.is_empty():
		partes.append("restos en la pistola (purgaste %s s)" % FormatoEs.num(purga_s, 1))
	return "; ".join(partes)


## Paso de la rutina del que salen las motas (para el informe): «limpieza» si la pistola venía sin limpiar, «purga» si quedaban restos de la
## pistola y «antiestatico» si solo es el polvo de la pieza.
func paso_de_las_motas() -> String:
	if restos_pendientes():
		return "limpieza"
	if carga_polvo() > 0.0 and purga_buena():
		return "antiestatico"
	return "purga"


## Texto de la causa del abanico torcido (vacío si la boquilla no tuerce el abanico en este intento).
func texto_causa_abanico() -> String:
	if asimetria_abanico() <= 0.0:
		return ""
	if probeta_veces <= 0:
		return "abanico torcido (boquilla sucia); no hiciste la prueba de abanico"
	return "abanico torcido (boquilla sucia); hiciste la prueba de abanico pero no limpiaste la boquilla"


# --- Lo que sale de la mezcla ----------------------------------------------------------------

## ml mezclados (lo que hay en el vaso más lo vertido en el depósito de la pistola).
func total_ml() -> float:
	return base_ml + endurecedor_ml + diluyente_ml


## true si hay una mezcla de verdad (base suficiente), no solo un poco de líquido en el vaso.
func hay_mezcla(base_minima_ml: float) -> bool:
	return base_ml > 0.0 and base_ml >= base_minima_ml


## Relación endurecedor ÷ base de la mezcla (0 si no hay base).
func relacion_endurecedor() -> float:
	return endurecedor_ml / base_ml if base_ml > 0.0 else 0.0


## Cuánto se aparta el endurecedor de la relación de la ficha, en %: (endurecedor ÷ base) ÷ (la de la ficha) − 1.
## 0 si la ficha no lleva endurecedor o no hay base.
func error_endurecedor_pct() -> float:
	if ficha_endurecedor <= 0.0 or ficha_base <= 0.0 or base_ml <= 0.0:
		return 0.0
	return ((endurecedor_ml / base_ml) / (ficha_endurecedor / ficha_base) - 1.0) * 100.0


## Diluyente en % sobre base + endurecedor (la ficha lo da igual).
func diluyente_pct() -> float:
	var base_y_endurecedor := base_ml + endurecedor_ml
	return diluyente_ml / base_y_endurecedor * 100.0 if base_y_endurecedor > 0.0 else 0.0


## VISCOSIDAD_BAJA, VISCOSIDAD_BIEN o VISCOSIDAD_ALTA de la mezcla frente al rango de la ficha. Sin rango en la
## ficha, siempre BIEN.
func estado_viscosidad() -> int:
	if viscosidad_s <= 0.0 or viscosidad_min_s <= 0.0 or viscosidad_max_s <= 0.0:
		return VISCOSIDAD_BIEN
	if viscosidad_s < viscosidad_min_s - 0.05:
		return VISCOSIDAD_BAJA
	if viscosidad_s > viscosidad_max_s + 0.05:
		return VISCOSIDAD_ALTA
	return VISCOSIDAD_BIEN


## true si el endurecedor está fuera de la tolerancia de la ficha (solo sale como aviso en el informe).
func endurecedor_fuera_de_tolerancia() -> bool:
	return ficha_endurecedor > 0.0 and absf(error_endurecedor_pct()) > ficha_tolerancia_endurecedor_pct


## ml que se han vertido en el depósito de la pistola (lo que llevaba ya al abrir la mesa no cuenta: no lo ha echado el alumno ahora).
func deposito_mesa_ml() -> float:
	return deposito_base_ml + deposito_endurecedor_ml + deposito_diluyente_ml


## Viscosidad (s en copa Ford 4) de lo que hay en el depósito, con la temperatura del taller; es la de la pintura que sale. Sin pintura vertida, la de la
## mezcla del vaso.
func viscosidad_deposito_s(producto: FichaProducto, cfg: ConfiguracionRutina) -> float:
	if producto == null or cfg == null or deposito_base_ml <= 0.0:
		return viscosidad_s
	return ModeloMezcla.viscosidad_s(producto, cfg, deposito_base_ml, deposito_endurecedor_ml, deposito_diluyente_ml, temperatura_c)


## true si en el depósito entró menos de lo que pide la pieza.
func mezcla_corta() -> bool:
	return pintura_necesaria_ml > 0.0 and deposito_ml < pintura_necesaria_ml


## true si la pistola se ha quedado sin pintura el tiempo suficiente para avisar.
func se_quedo_sin_pintura() -> bool:
	return segundos_sin_pintura > 0.0 and segundos_sin_pintura >= segundos_minimos_sin_pintura


## Total de ml que han pasado al depósito: el de empezar y lo rellenado.
func pintura_total_ml() -> float:
	var total := deposito_ml
	for relleno: Dictionary in rellenos:
		total += float(relleno.get("ml", 0.0))
	return total


# --- Textos para el informe ---------------------------------------------------------------------

## «3,4 : 1» (base : endurecedor de la mezcla) o «sin endurecedor». Vacío si no hay base.
func texto_relacion() -> String:
	if base_ml <= 0.0:
		return ""
	if ficha_endurecedor <= 0.0 and endurecedor_ml <= 0.0:
		return "sin endurecedor"
	if endurecedor_ml <= 0.0:
		return "sin endurecedor"
	return "%s : 1" % _razon(base_ml / endurecedor_ml)


## «3 : 1» de la ficha, o «sin endurecedor».
func texto_relacion_ficha() -> String:
	if ficha_endurecedor <= 0.0 or ficha_base <= 0.0:
		return "sin endurecedor"
	return "%s : 1" % _razon(ficha_base / ficha_endurecedor)


## «3» o «3,4»: con decimal solo si hace falta.
static func _razon(valor: float) -> String:
	return FormatoEs.num(valor, 0 if is_equal_approx(valor, roundf(valor)) else 1)


## «12–16 s» del rango de viscosidad de la ficha (vacío si no lo da).
func texto_rango_viscosidad() -> String:
	if viscosidad_min_s <= 0.0 or viscosidad_max_s <= 0.0:
		return ""
	return "%s–%s s" % [FormatoEs.num(viscosidad_min_s, 0), FormatoEs.num(viscosidad_max_s, 0)]


## Líneas del informe, una por paso (para la pantalla de resultados). Vacío si no se pidió la rutina.
func lineas_informe() -> PackedStringArray:
	var lineas := PackedStringArray()
	if not pedida:
		return lineas
	if preparacion == PREPARACION_YA_PREPARADA:
		lineas.append("Preparación: pintura ya preparada (sin pasar por la mesa): mezcla de la ficha (%s s de copa), depósito lleno, pistola limpia y purgada y pieza limpia y antiestática." % FormatoEs.num(viscosidad_s, 1))
		lineas.append_array(lineas_rellenos())
		for aviso in avisos():
			lineas.append(aviso)
		return lineas
	if misma_mezcla:
		lineas.append(texto("informe_misma_mezcla").replace("{edad}", _texto_edad()).replace("{ml}", FormatoEs.num(deposito_mesa_ml(), 0)))
		if not ayuda_falta().is_empty():
			lineas.append(texto("informe_ayuda_pistola").replace("{falta}", ayuda_falta()))
	if base_ml <= 0.0 and total_ml() <= 0.0:
		lineas.append("Mezcla: no mezclaste nada.")
	else:
		var mezcla := "Mezcla: %s, con %s de diluyente" % [texto_relacion(), FormatoEs.pct(diluyente_pct())]
		var pide := "la ficha pide %s" % texto_relacion_ficha()
		if ficha_diluyente_max_pct > 0.0:
			pide += " con %s–%s %% de diluyente" % [FormatoEs.num(ficha_diluyente_min_pct, 0), FormatoEs.num(ficha_diluyente_max_pct, 0)]
		mezcla += " (%s)." % pide
		lineas.append(mezcla)
		var viscosidad := "Viscosidad de tu mezcla: %s s" % FormatoEs.num(viscosidad_s, 1)
		if not texto_rango_viscosidad().is_empty():
			viscosidad += " (la ficha pide %s)" % texto_rango_viscosidad()
		viscosidad += ". Taller a %s °C." % FormatoEs.num(temperatura_c, 0)
		if derramado_ml >= 0.5:
			viscosidad += " Derramaste %s ml." % FormatoEs.num(derramado_ml, 0)
		lineas.append(viscosidad)
	if medida_hecha and medida_valida:
		lineas.append("Medida con la copa: %s s; la mezcla tenía %s s (error %s s)." % [FormatoEs.num(medido_s, 1),
				FormatoEs.num(medida_real_s, 1), FormatoEs.num(absf(medido_s - medida_real_s), 1)])
	elif medida_hecha:
		lineas.append("Medida con la copa no válida: %s." % medida_motivo)
	else:
		lineas.append("Viscosidad: no la mediste con la copa (la mezcla tenía %s s)." % FormatoEs.num(viscosidad_s, 1))
	lineas.append_array(lineas_vaso())
	lineas.append_array(lineas_copa())
	if not misma_mezcla:
		lineas.append_array(lineas_deposito())
	if reinicios > 0 and not misma_mezcla:
		lineas.append("Empezaste la mezcla de nuevo %s: tiraste %s ml al reiniciar." % [
				"1 vez" if reinicios == 1 else "%d veces" % reinicios, FormatoEs.num(tirado_reinicio_ml, 0)])
	if not misma_mezcla:
		lineas.append_array(lineas_pistola())
	lineas.append_array(lineas_antiestatico())
	for aviso in avisos():
		lineas.append(aviso)
	if sin_descuento:
		lineas.append("Los defectos de la rutina no restan nota en este nivel.")
	return lineas


## Lo que faltó en la pistola que se dio como ayuda al repetir con la misma mezcla (texto de data/rutina/), o "".
func ayuda_falta() -> String:
	if ayuda_sin_purgar and ayuda_sin_limpiar:
		return texto("falta_limpiar_y_purgar")
	if ayuda_sin_purgar:
		return texto("falta_purgar")
	if ayuda_sin_limpiar:
		return texto("falta_limpiar")
	return ""


## «hace 12 min» (o «hace 40 s»): lo que tenía la mezcla al empezar este intento.
func _texto_edad() -> String:
	if edad_mezcla_s >= 60.0:
		return "hecha hace %s min" % FormatoEs.num(edad_mezcla_s / 60.0, 0)
	return "hecha hace %s s" % FormatoEs.num(edad_mezcla_s, 0)


## Línea del informe del vaso medidor: la tanda y, en cada paso, hasta dónde llegó el nivel frente a su línea (textos de data/rutina/).
func lineas_vaso() -> PackedStringArray:
	var lineas := PackedStringArray()
	var pasos: Array = lectura_vaso.get("pasos", [])
	if not pedida or pasos.is_empty():
		return lineas
	var partes := PackedStringArray()
	var graduado := bool(lectura_vaso.get("graduado", false))
	for paso: Dictionary in pasos:
		var clave := String(paso["paso"])
		var objetivo := FormatoEs.num(float(paso["objetivo_ml"]), 0)
		var linea := texto("linea_" + clave)
		if clave == "diluyente":
			linea = texto("linea_diluyente" if bool(paso["en_regla"]) else "linea_diluyente_fuera").replace("{pct}", _razon(float(paso["pct"])))
		var juicio := texto("juicio_bien")
		if not bool(paso["bien"]):
			var error := float(paso["error_ml"])
			juicio = texto("juicio_pasado" if error > 0.0 else "juicio_corto").replace("{ml}", FormatoEs.num(absf(error), 0))
		if graduado and clave == "pintura":
			partes.append("%s %s ml" % [texto("componente_pintura"), FormatoEs.num(float(paso["leido_ml"]), 0)])
			continue
		partes.append(texto("paso_vaso").replace("{componente}", texto("componente_" + clave)).replace("{leido}",
				FormatoEs.num(float(paso["leido_ml"]), 0)).replace("{linea}", linea).replace("{objetivo}", objetivo).replace("{juicio}", juicio))
	var plantilla := texto("informe_vaso_graduado" if graduado else "informe_vaso")
	lineas.append(plantilla.replace("{relacion}", String(lectura_vaso.get("relacion", ""))).replace("{tanda}",
			str(int(lectura_vaso.get("tanda", 0)))).replace("{pasos}", "; ".join(partes)))
	return lineas


## Línea del informe del trapo antiestático (si se pasó por la pieza y cuánto la cubrió).
func lineas_antiestatico() -> PackedStringArray:
	var lineas := PackedStringArray()
	if not pedida:
		return lineas
	var pct := FormatoEs.pct(antiestatico_cobertura * 100.0)
	if antiestatico_hecho:
		lineas.append("Trapo antiestático: lo pasaste por el %s de la pieza: bien." % pct)
	elif antiestatico_cobertura > 0.0:
		lineas.append("Trapo antiestático: solo lo pasaste por el %s de la pieza (hace falta el %s): queda polvo pegado a la chapa." % [pct,
				FormatoEs.pct(antiestatico_cobertura_minima * 100.0)])
	else:
		lineas.append("Trapo antiestático: no lo pasaste por la pieza: queda polvo pegado a la chapa (sale en forma de motas).")
	return lineas


## Líneas del informe de lo rellenado mientras se pintaba con la pintura «ya preparada» (el depósito se repone lleno).
func lineas_rellenos() -> PackedStringArray:
	var lineas := PackedStringArray()
	var total := 0.0
	for relleno: Dictionary in rellenos:
		total += float(relleno.get("ml", 0.0))
	if total > 0.0:
		lineas.append("Rellenaste el depósito %s (%s ml más)." % ["1 vez" if rellenos.size() == 1 else "%d veces" % rellenos.size(),
				FormatoEs.num(total, 0)])
	return lineas


## Líneas del informe del depósito de la pistola: cuánto se echó a mano, y lo que sobró en el vaso.
func lineas_deposito() -> PackedStringArray:
	var lineas := PackedStringArray()
	if not pedida:
		return lineas
	var echado := deposito_mesa_ml()
	if echado <= 0.0:
		lineas.append("Depósito: no llenaste el depósito de la pistola (sin pintura en el depósito, solo sale aire).")
		return lineas
	var texto := "Depósito: echaste %s ml en el depósito de la pistola" % FormatoEs.num(echado, 0)
	if vaso_ml >= 0.5:
		texto += "; te sobraron %s ml en el vaso" % FormatoEs.num(vaso_ml, 0)
	lineas.append(texto + ".")
	return lineas


## Líneas del informe de la copa: lo que se quedó en el vaso de recogida (y se descontó de la mezcla) y lo que rebosó a la bandeja.
func lineas_copa() -> PackedStringArray:
	var lineas := PackedStringArray()
	if not pedida:
		return lineas
	if recogida_ml >= 0.5:
		lineas.append("Copa: %s ml se quedaron en el vaso de recogida sin volver a la mezcla (se descontaron: la pistola llevó %s ml menos)." % [
				FormatoEs.num(recogida_ml, 0), FormatoEs.num(recogida_ml, 0)])
	elif devuelto_copa_ml >= 0.5:
		lineas.append("Copa: devolviste a la mezcla %s ml del vaso de recogida%s." % [FormatoEs.num(devuelto_copa_ml, 0),
				" (vuelven solos: data/rutina/)" if devolver_copa_sola else ""])
	if rebosado_copa_ml >= 0.5:
		lineas.append("Copa: rebosaron %s ml a la bandeja (se tiran)." % FormatoEs.num(rebosado_copa_ml, 0))
	return lineas


## Líneas del informe de la pistola: purga, limpieza y prueba de abanico (en el estilo de docs/propuesta-fase-3d.md).
func lineas_pistola() -> PackedStringArray:
	var lineas := PackedStringArray()
	if not pedida or ml_purga <= 0.0:
		return lineas
	var necesarios := FormatoEs.num(segundos_purga_necesarios(), 0)
	if purga_ml <= 0.0:
		lineas.append("Purga: no purgaste la pistola en el cubo; hacen falta unos %s s." % necesarios)
	elif purga_buena():
		lineas.append("Purga: %s s en el cubo (%s ml): bien." % [FormatoEs.num(purga_s, 1), FormatoEs.num(purga_ml, 0)])
	else:
		lineas.append("Purga: %s s en el cubo (%s ml); hacen falta unos %s s." % [FormatoEs.num(purga_s, 1),
				FormatoEs.num(purga_ml, 0), necesarios])
	if pistola_sin_limpiar:
		var restos := " (restos de %s)" % restos_de if not restos_de.is_empty() else ""
		if limpieza_trapo_hecha:
			lineas.append("Limpieza: la pistola venía sin limpiar%s y la limpiaste con el trapo." % restos)
		else:
			lineas.append("Limpieza: la pistola venía sin limpiar%s y no la limpiaste." % restos)
	elif limpieza_trapo_hecha:
		lineas.append("Limpieza: limpiaste la pistola con el trapo.")
	if probeta_veces > 0:
		var texto := "Prueba de abanico: hecha (%s %s a %s cm)." % [probeta_veces, "vez" if probeta_veces == 1 else "veces",
				FormatoEs.num(probeta_distancia_m * 100.0, 0)]
		if boquilla_sucia:
			texto += " La boquilla estaba sucia y %s." % (("la limpiaste después de ver la mancha torcida" if limpiada_tras_probeta
					else "la limpiaste") if boquilla_limpiada else "no la limpiaste")
		lineas.append(texto)
	elif boquilla_sucia:
		lineas.append("Prueba de abanico: no la hiciste y la boquilla estaba sucia%s." % (
				" (la limpiaste igualmente)" if boquilla_limpiada else ""))
	else:
		lineas.append("Prueba de abanico: no la hiciste (la boquilla estaba limpia: esta vez no ha tenido consecuencia).")
	return lineas


## Avisos que no se dibujan en la pintura y solo salen en el informe: endurecedor mal dosificado y pintura corta.
func avisos() -> PackedStringArray:
	var lista := PackedStringArray()
	if not pedida:
		return lista
	if endurecedor_fuera_de_tolerancia():
		var error := error_endurecedor_pct()
		lista.append("Endurecedor de %s (%s %%): en el taller la pintura quedaría %s." % [
				"menos" if error < 0.0 else "más", FormatoEs.num(error, 0),
				"blanda y sin brillo" if error < 0.0 else "quebradiza y con riesgo de cuarteado"])
	if mezcla_corta():
		lista.append("Echaste %s ml en el depósito y la pieza pedía unos %s ml." % [FormatoEs.num(pintura_total_ml(), 0),
				FormatoEs.num(pintura_necesaria_ml, 0)])
	return lista


## Texto de la causa «te quedaste sin pintura: echaste X ml en el depósito y la pieza pedía unos Y» (vacío si no pasó).
func texto_sin_pintura() -> String:
	if not se_quedo_sin_pintura():
		return ""
	return "te quedaste sin pintura: echaste %s ml en el depósito y la pieza pedía unos %s ml" % [
			FormatoEs.num(pintura_total_ml(), 0), FormatoEs.num(pintura_necesaria_ml, 0)]


## Texto de la causa de un descuelgue o una chorrera por una mezcla demasiado diluida (vacío si la mezcla estaba bien).
func texto_causa_diluida() -> String:
	if not pedida or estado_viscosidad() != VISCOSIDAD_BAJA:
		return ""
	return "la mezcla estaba muy diluida (%s s de copa; la ficha pide %s): descuelga antes" % [
			FormatoEs.num(viscosidad_s, 1), texto_rango_viscosidad()]


## Texto de la causa de una piel de naranja por una mezcla demasiado espesa (vacío si la mezcla estaba bien).
func texto_causa_espesa() -> String:
	if not pedida or estado_viscosidad() != VISCOSIDAD_ALTA:
		return ""
	return "viscosidad alta (%s s de copa; la ficha pide %s): mala atomización" % [
			FormatoEs.num(viscosidad_s, 1), texto_rango_viscosidad()]


## Todo, para el JSON del informe (sección «rutina»).
func a_diccionario() -> Dictionary:
	var d := {
		"pedida": pedida,
		"nivel": nivel,
		"examen": examen,
		"sin_descuento": sin_descuento,
		"temperatura_taller_c": temperatura_c,
	}
	if not pedida:
		return d
	d["preparacion"] = preparacion
	d["producto_id"] = producto_id
	# Con qué mezcla se pintó este intento (la misma en los que la repiten) y si la pistola se entregó limpia como ayuda.
	d["mezcla_usada"] = {
		"id": mezcla_id,
		"misma_mezcla": misma_mezcla,
		"intento_origen": intento_origen,
		"edad_s": edad_mezcla_s,
		"vida_util_s": vida_util_s,
		"pistola_dada_limpia": misma_mezcla,
		"ayuda_sin_purgar": ayuda_sin_purgar,
		"ayuda_sin_limpiar": ayuda_sin_limpiar,
	}
	d["vaso"] = {"id": vaso_id, "lectura": lectura_vaso.duplicate(true)}
	d["pasos"] = {
		"mezcla": {
			"hecho": hay_mezcla(0.0),
			"base_ml": base_ml,
			"endurecedor_ml": endurecedor_ml,
			"diluyente_ml": diluyente_ml,
			"relacion": texto_relacion(),
			"relacion_ficha": texto_relacion_ficha(),
			"diluyente_pct": diluyente_pct(),
			"endurecedor_error_pct": error_endurecedor_pct(),
			"viscosidad_s": viscosidad_s,
			"viscosidad_ficha_s": [viscosidad_min_s, viscosidad_max_s],
			"viscosidad_estado": ["baja", "bien", "alta"][estado_viscosidad() + 1],
			"derramado_ml": derramado_ml,
		},
		"viscosidad": {
			"medida": medida_hecha,
			"medido_s": medido_s,
			"real_s": medida_real_s,
			"error_s": absf(medido_s - medida_real_s) if medida_hecha else 0.0,
			"valida": medida_valida,
			"motivo": medida_motivo,
			"veces": medidas,
			"recogida_sin_devolver_ml": recogida_ml,
			"devuelto_a_la_mezcla_ml": devuelto_copa_ml,
			"rebosado_ml": rebosado_copa_ml,
			"devolver_sola": devolver_copa_sola,
		},
		"reinicio": {
			"veces": reinicios,
			"tirado_ml": tirado_reinicio_ml,
		},
		"purga": {
			"hecha": purga_ml > 0.0,
			"segundos": purga_s,
			"ml": purga_ml,
			"fuera_del_cubo_ml": purga_fuera_ml,
			"residuo": residuo_pistola(),
			"buena": purga_buena(),
			"necesarios_s": segundos_purga_necesarios(),
			"sin_limpiar": pistola_sin_limpiar,
		},
		"limpieza": {
			"trapo": limpieza_trapo_hecha,
			"frotado_m": frotado_m,
			"boquilla": boquilla_limpiada,
			"giro_grados": giro_boquilla_grados,
		},
		"antiestatico": {
			"hecho": antiestatico_hecho,
			"cobertura": antiestatico_cobertura,
			"cobertura_minima": antiestatico_cobertura_minima,
		},
		"probeta": {
			"hecha": probeta_veces > 0,
			"veces": probeta_veces,
			"distancia_m": probeta_distancia_m,
			"desviacion": probeta_desviacion,
			"torcida": probeta_torcida,
			"boquilla_sucia": boquilla_sucia,
			"sembrada": boquilla_sembrada,
			"asimetria": boquilla_asimetria,
		},
		"deposito": {
			"ml": deposito_ml,
			"vertido_ml": deposito_mesa_ml(),
			"sobrante_ml": vaso_ml,
			"necesaria_ml": pintura_necesaria_ml,
			"rellenos": rellenos.duplicate(true),
			"segundos_sin_pintura": segundos_sin_pintura,
		},
	}
	d["avisos"] = Array(avisos())
	return d


## Lo que la mesa necesita saber de la pistola al abrirse (se vuelve a «Antes de pintar» en el mismo intento): lo purgado, lo limpiado,
## la prueba de abanico y cuánto tuerce el abanico la boquilla (si está sucia).
func previa_pistola() -> Dictionary:
	return {
		"purga_ml": purga_ml, "purga_s": purga_s, "purga_fuera_ml": purga_fuera_ml,
		"frotado_m": frotado_m, "giro_grados": giro_boquilla_grados,
		"probeta_veces": probeta_veces, "probeta_distancia_m": probeta_distancia_m,
		"probeta_desviacion": probeta_desviacion, "probeta_torcida": probeta_torcida,
		"asimetria": boquilla_asimetria if boquilla_sucia else 0.0,
		"sin_limpiar": pistola_sin_limpiar,
	}
