class_name ConfiguracionRutina
extends Resource
## Todo lo que fija la rutina física de preparación (fase 3d de docs/propuesta-fase-3d.md): cómo se coge y se
## suelta, dónde está la mesa, cómo se vierte, cómo la mezcla da una viscosidad, cómo se mide con la copa y
## qué ayuda y qué penalización lleva cada nivel. Ningún valor técnico está en el código: todo sale de aquí.
## Valores reales en res://data/rutina/por_defecto.tres (todos «PENDIENTE VALIDAR (Fede)»; explicación en
## data/rutina/README.md). La usan rutina/ (los gestos), core/ (GestorSesion) y evaluation/ (por EstadoRutina).

const RUTA_POR_DEFECTO := "res://data/rutina/por_defecto.tres"

## Identificador; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""

@export_group("Agarre")
## Con el agarre (0–1) por encima de este valor, la mano coge el objeto que tiene al alcance.
@export var umbral_coger: float = 0.0
## Con el agarre por debajo de este valor, la mano suelta (menor que umbral_coger: no se cae por apretar un poco menos).
@export var umbral_soltar: float = 0.0
## Distancia máxima (m) de la mano al punto de agarre de un objeto para cogerlo.
@export var radio_agarre_m: float = 0.0
## Lo que tarda un objeto soltado en volver solo a su sitio de la mesa (s).
@export var segundos_volver_al_sitio: float = 0.0

@export_group("Puesto de preparación (m, respecto a la pared izquierda y al cartel de titulaciones)")
## El puesto (mesa, gancho de la pistola, cubo, probeta y el sitio del filtro de aire) es un bloque pegado a la pared izquierda de la
## cabina, debajo del cartel de titulaciones. Su marco (rutina/colocacion_puesto.gd): origen en el suelo bajo el centro de la mesa, +Z
## hacia el alumno (la normal de la pared) y +X a la derecha de quien mira la pared.
## Distancia de la pared al borde de atrás de la mesa.
@export var distancia_pared_mesa_m: float = 0.0
## Cuánto se desplaza el centro de la mesa, a lo largo de la pared, respecto al centro del cartel (+ = hacia la derecha de quien mira la
## pared, hacia la pieza). 0 = justo debajo del centro del cartel.
@export var desplazamiento_cartel_m: float = 0.0
## Altura de la tapa de la mesa sobre el suelo.
@export var altura_mesa_m: float = 0.0
## Ancho (a lo largo de la pared) y fondo de la tapa de la mesa.
@export var tamano_mesa_m: Vector2 = Vector2.ZERO
## Sitio del gancho de la pistola, respecto al centro de la tapa: x hacia el lado de la mano de la pistola (se espeja con la mano), altura
## sobre el SUELO y z hacia el alumno (negativo = hacia la pared). Un brazo lo une a la pared.
@export var posicion_gancho_m: Vector3 = Vector3.ZERO
## Sitio reservado del grupo de tratamiento del aire (PR 3d-3: manómetro + filtro con vaso y llave de purga, en un poste): su centro en el
## suelo (x hacia el lado de la mano de la pistola, se espeja; z hacia el alumno, respecto al centro de la tapa) y su radio. Todavía no se
## dibuja: cuenta como parte de lo que ocupa el puesto. Va en el lado contrario al del gancho.
@export var sitio_filtro_m: Vector2 = Vector2.ZERO
@export var radio_filtro_m: float = 0.0
## Dónde está de pie el alumno para trabajar en el puesto: a esta distancia del borde de delante de la mesa (hasta la línea de los hombros).
@export var distancia_de_pie_m: float = 0.0
## Los hombros: separación de cada uno al centro del cuerpo y cuánto por debajo de los ojos están (m).
@export var semiancho_hombros_m: float = 0.0
@export var bajada_hombros_m: float = 0.0
## Hasta dónde llega la mano desde el hombro sin dar un paso (m).
@export var alcance_brazo_m: float = 0.0
## Radio (m) de la zona de juego de las gafas a la que llega el alumno desde donde empieza (el borde del área de juego de las Pico).
@export var radio_zona_juego_m: float = 0.0
## Sitio de cada objeto en la tapa de la mesa (x a lo largo, z hacia el alumno), con el origen en el centro de la
## tapa. Para quien tiene la pistola en la derecha; con la izquierda se espeja.
@export var sitio_lata_base_m: Vector2 = Vector2.ZERO
@export var sitio_lata_endurecedor_m: Vector2 = Vector2.ZERO
@export var sitio_lata_diluyente_m: Vector2 = Vector2.ZERO
@export var sitio_vaso_m: Vector2 = Vector2.ZERO
@export var sitio_copa_m: Vector2 = Vector2.ZERO
## Sitio del cuadro del termómetro y el cronómetro (x a lo largo; z hacia el alumno, al fondo de la tapa).
@export var sitio_cuadro_m: Vector2 = Vector2.ZERO
## Altura sobre la tapa y tamaño del cuadro que enseña la temperatura del taller y el cronómetro.
@export var altura_cuadro_m: float = 0.0
@export var tamano_cuadro_m: Vector2 = Vector2.ZERO

@export_group("Objetos (m)")
## Lata grande de 1 l (la pintura): radio y alto del cuerpo; la boca es su borde (por él se vierte).
@export var radio_lata_m: float = 0.0
@export var alto_lata_m: float = 0.0
## Lata pequeña de 0,5 l (el endurecedor): radio, alto y lo que lleva llena (ml).
@export var radio_lata_pequena_m: float = 0.0
@export var alto_lata_pequena_m: float = 0.0
@export var volumen_lata_pequena_ml: float = 0.0
## Botella de metal (el diluyente; la del disolvente de limpieza es igual): cuerpo (ancho, alto sin el cuello, fondo), radio de la boca,
## alto del cuello y lo que lleva llena (ml).
@export var tamano_botella_m: Vector3 = Vector3.ZERO
@export var radio_boca_botella_m: float = 0.0
@export var alto_cuello_botella_m: float = 0.0
@export var volumen_botella_ml: float = 0.0
## Vaso de mezcla con escalas (tronco de cono): radio interior del fondo y de la boca, alto y capacidad hasta el borde (ml; lo que no
## cabe se derrama). Las marcas se calculan con esta forma (volumen en función de la altura), no a ojo.
@export var radio_fondo_vaso_m: float = 0.0
@export var radio_boca_vaso_m: float = 0.0
@export var alto_vaso_m: float = 0.0
@export var capacidad_vaso_ml: float = 0.0
## Escala de volumen del vaso: hasta cuántos ml llega, una marca cada marca_vaso_ml y un número cada marca_larga_vaso_ml.
@export var escala_vaso_max_ml: float = 0.0
@export var marca_vaso_ml: float = 0.0
@export var marca_larga_vaso_ml: float = 0.0
## Columnas de mezcla del vaso (como las de un vaso de mezcla de taller): la relación n de cada una (n : 1) y el volumen V de la base
## (ml) de su primera marca; la segunda marca está a V × (1 + 1/n) (base + endurecedor), medido desde el fondo.
@export var columnas_mezcla_razon: PackedFloat32Array = PackedFloat32Array()
@export var columnas_mezcla_base_ml: PackedFloat32Array = PackedFloat32Array()
## Dónde va cada escala alrededor del vaso (grados; 0 = de cara al alumno con el vaso en su sitio, + hacia la derecha): la de ml y la
## primera columna de mezcla, y cuántos grados hay entre una columna y la siguiente.
@export var angulo_escala_ml_grados: float = 0.0
@export var angulo_primera_columna_grados: float = 0.0
@export var paso_columnas_grados: float = 0.0
## Alto de los números de las escalas (m).
@export var alto_numeros_vaso_m: float = 0.0
## Copa de viscosidad Ford 4 (100 ml, sobre trípode): radio interior del cuerpo cilíndrico, alto de la parte cilíndrica y de la cónica
## (de abajo, hasta el orificio), diámetro del orificio (el grosor del hilo) y radio del borde con el canal del rebosadero.
@export var capacidad_copa_ml: float = 0.0
@export var radio_copa_m: float = 0.0
@export var alto_cilindro_copa_m: float = 0.0
@export var alto_cono_copa_m: float = 0.0
@export var diametro_orificio_copa_m: float = 0.0
@export var radio_borde_copa_m: float = 0.0
## Altura del orificio de la copa sobre la tapa (el trípode la sostiene ahí, con el vaso de recogida debajo).
@export var altura_orificio_copa_m: float = 0.0
## Vaso de recogida (debajo de la copa): radio, alto y capacidad (ml).
@export var radio_recogida_m: float = 0.0
@export var alto_recogida_m: float = 0.0
@export var capacidad_recogida_ml: float = 0.0
## Sitio del disolvente de limpieza (botella que no se coge, junto al trapo) y del pulsador «Empezar la mezcla de nuevo».
@export var sitio_disolvente_m: Vector2 = Vector2.ZERO
@export var sitio_pulsador_m: Vector2 = Vector2.ZERO
## Pulsador: radio de la seta (m), altura máxima (m) de la mano sobre la seta para que cuente como pulsarla bajando el mando sobre ella
## (con el agarre o el gatillo basta estar a menos de radio_agarre_m), y hasta dónde llega el rayo del mando para pulsarlo con el gatillo (m).
@export var radio_pulsador_m: float = 0.0
@export var distancia_dedo_pulsador_m: float = 0.0
@export var alcance_rayo_pulsador_m: float = 0.0
## Textos de la mesa (etiquetas de los botes, pulsador y rótulo de la copa). «{producto}» se cambia por el nombre del producto elegido.
## Claves: lata_base, lata_endurecedor, lata_diluyente, disolvente, pulsador, copa, copa_serie.
@export var textos: Dictionary = {}
## Nombre corto de cada producto (clave = id de data/productos/) en la etiqueta del bote de pintura; si falta, su nombre.
@export var nombres_etiqueta: Dictionary = {}
## Alto de la letra de las etiquetas de los botes y del rótulo del pulsador (m; en la Pico, 1 cm a 50 cm son ~22 píxeles).
@export var alto_letra_etiquetas_m: float = 0.0

@export_group("Vertido")
## Volumen de cada lata (ml).
@export var volumen_lata_ml: float = 0.0
## Inclinación (grados desde la vertical) a la que empieza a caer con la lata llena y con la lata vacía.
@export var inclinacion_lata_llena_grados: float = 0.0
@export var inclinacion_lata_vacia_grados: float = 0.0
## Cuántos grados más de inclinación hacen falta para llegar al caudal máximo.
@export var rango_inclinacion_grados: float = 0.0
## Caudal máximo al verter (ml/s).
@export var caudal_vertido_max_ml_s: float = 0.0
## Hasta qué distancia del eje del vaso (m) cuenta como «dentro» el pico de la lata (tolera la puntería).
@export var tolerancia_vertido_m: float = 0.0
## Vibración del mando (0–1) con el caudal máximo.
@export var vibracion_vertido: float = 0.0

@export_group("Mezcla y viscosidad")
## Viscosidad × exp(−k × (diluyente − recomendado)): fracciones en volumen sobre base + endurecedor.
## k = 2: un 10 % más de diluyente baja la viscosidad un 18 %.
@export var k_diluyente: float = 0.0
## Viscosidad × exp(−k × (fracción de endurecedor − la de la ficha)).
@export var k_endurecedor: float = 0.0
## Viscosidad × exp(−k × (temperatura − temperatura_referencia)): 0,025 = un 2,5 % por grado.
@export var k_temperatura: float = 0.0
## Temperatura (°C) a la que está dada la viscosidad de las fichas.
@export var temperatura_referencia_c: float = 0.0
## Temperatura del taller de cada intento: al azar entre estas dos (°C).
@export var temperatura_min_c: float = 0.0
@export var temperatura_max_c: float = 0.0
## Menos base que esto (ml) y no se cuenta como mezcla.
@export var base_minima_ml: float = 0.0
## Margen con el que se estima la pintura que pide la pieza: manos, rebote (overspray) y desperdicio.
@export var margen_pintura_necesaria: float = 0.0
## Fracción de la caja que envuelve la pieza que se cuenta como superficie que se pinta (0,5 = la mitad de las
## seis caras: un panel plano cuenta su cara).
@export var fraccion_superficie_pieza: float = 0.0
## Segundos con la pistola sin pintura (gatillo apretado y depósito vacío) a partir de los que se avisa en el informe.
@export var segundos_minimos_sin_pintura: float = 0.0

@export_group("Copa de viscosidad")
## La mano tapa el orificio de la copa si está a menos de esta distancia (m) de él; la medida vale si estuvo tapado al menos
## segundos_tapado_minimo antes de soltar (con la copa llena hasta rebosar).
@export var distancia_tapar_orificio_m: float = 0.0
@export var segundos_tapado_minimo: float = 0.0
## Gatillo (0–1) a partir del cual se pulsa el cronómetro (con la otra mano).
@export var umbral_gatillo_cronometro: float = 0.0
## Error (s) hasta el que una medida se considera buena.
@export var error_maximo_medida_s: float = 0.0
## Cuánto dura la fase de gotas tras cortarse el chorro (s) y cuántas veces por segundo parpadea.
@export var segundos_gotas: float = 0.0
@export var gotas_por_segundo: float = 0.0
## Grosor del chorro de las latas y del vaso (m; el de la copa es el diámetro del orificio).
@export var grosor_chorro_m: float = 0.0
## true = lo que cae de la copa al vaso de recogida vuelve solo a la mezcla al cortarse el hilo; false = hay que volcar el vaso de
## recogida en el de mezcla (si no, se descuenta de la mezcla y lo dice el informe).
@export var devolver_copa_sola: bool = false

@export_group("Escritorio (ratón y teclado, sin gafas)")
## La mano del ratón flota sobre la tapa de la mesa: altura inicial, mínima y máxima sobre ella (m) y cuánto cambia
## con cada paso de Mayús + rueda.
@export var escritorio_altura_inicial_m: float = 0.0
@export var escritorio_altura_min_m: float = 0.0
@export var escritorio_altura_max_m: float = 0.0
@export var escritorio_paso_altura_m: float = 0.0
## Grados que inclina (o gira) cada muesca de la rueda y máximo de inclinación hacia cada lado.
@export var escritorio_grados_por_muesca: float = 0.0
@export var escritorio_inclinacion_max_grados: float = 0.0
## Tecla del cronómetro (el gatillo de la otra mano): nombre de tecla de Godot.
@export var escritorio_tecla_cronometro: String = ""
## Si un clic no coge nada, el agarre se suelta solo a los pocos segundos (para poder volver a intentarlo).
@export var escritorio_segundos_clic: float = 0.0

@export_group("Cubo de purga y probeta (m, en el sistema de la mesa: x a lo largo, z hacia el alumno, y sobre la tapa)")
## Sitio de la boca del cubo de purga (x a lo largo, z hacia el alumno, con el origen en el centro de la tapa; para quien tiene la
## pistola en la derecha, con la izquierda se espeja), su radio y su alto.
@export var sitio_cubo_m: Vector2 = Vector2.ZERO
@export var radio_cubo_m: float = 0.0
@export var alto_cubo_m: float = 0.0
## Sitio del pie de la probeta (papel de enmascarar en un soporte vertical), su altura sobre la tapa y su tamaño (ancho × alto).
@export var sitio_probeta_m: Vector2 = Vector2.ZERO
@export var altura_probeta_m: float = 0.0
@export var tamano_probeta_m: Vector2 = Vector2.ZERO
## Rejilla en la que se calcula la mancha de la probeta (celdas a lo ancho y a lo alto: 64 × 32 = 8 KB de textura).
@export var rejilla_probeta: Vector2i = Vector2i.ZERO
## Cada cuántos segundos se sube la mancha a la textura de la probeta.
@export var periodo_textura_probeta_s: float = 0.0
## Sitio del trapo con disolvente en la tapa (el gancho de la pistola está en «Mesa»).
@export var sitio_trapo_m: Vector2 = Vector2.ZERO

@export_group("Purgar la pistola")
## Pintura (ml) que hay que disparar en el cubo para que el residuo de la pistola baje a 1/e: residuo = exp(−ml ÷ ml_purga).
@export var ml_purga: float = 0.0
## Residuo (0–1) por debajo del cual la purga se da por buena.
@export var residuo_bueno: float = 0.0
## Si la pistola viene sin limpiar (restos del intento o de la capa anterior), hace falta purgar este número de veces más.
@export var factor_purga_sin_limpiar: float = 1.0
## Hasta qué distancia (m) de la boca del cubo cuenta que se apunta a él (el gatillo cuenta cuando la pistola deja salir pintura:
## su `umbral_apertura_pintura` de data/ajustes_pistola/).
@export var distancia_maxima_cubo_m: float = 0.0
## Vibración del mando (0–1) al disparar en el cubo.
@export var vibracion_purga: float = 0.0
## Aviso «¿Has purgado la pistola?» (una vez por capa, la primera vez que se aprieta el gatillo sobre la pieza con el residuo sin
## bajar al bueno): en qué niveles sale y cuántos segundos se enseña. En Fácil no hay aviso (hay una barra de «limpio» en el cubo).
@export var niveles_con_aviso_purga: PackedStringArray = PackedStringArray()
@export var segundos_aviso_purga: float = 0.0

@export_group("Limpiar la pistola")
## Giro de la muñeca (grados, acumulado alrededor del eje de la pistola) con la boquilla dentro del cubo para limpiarla: 720° = 2 vueltas.
@export var giro_limpiar_boquilla_grados: float = 0.0
## Distancia (m) de la boquilla al centro de la boca del cubo para que cuente que está «dentro» al girarla.
@export var distancia_boquilla_cubo_m: float = 0.0
## Trapo con disolvente: a qué distancia (m) de la boquilla frota, cuánto hay que frotar (m recorridos), velocidad máxima útil (m/s;
## más deprisa cuenta la mitad) y vibración (0–1).
@export var radio_trapo_m: float = 0.0
@export var frotado_minimo_m: float = 0.0
@export var velocidad_maxima_frotado_m_s: float = 0.0
@export var vibracion_frotado: float = 0.0

@export_group("Prueba de abanico (probeta)")
## Distancia (m) y ángulo (grados) máximos de la pasada o disparo para que la prueba cuente como hecha.
@export var distancia_minima_probeta_m: float = 0.0
@export var distancia_maxima_probeta_m: float = 0.0
@export var angulo_maximo_probeta_grados: float = 0.0
## Un disparo o pasada tiene que echar al menos esta pintura (ml) sobre la probeta para que cuente.
@export var ml_minimos_probeta: float = 0.0
## Segundos sin disparar que separan una prueba de la siguiente (un disparo o una pasada = una prueba).
@export var segundos_entre_pruebas_probeta: float = 0.0
## Boquilla sucia «sembrada» al azar: probabilidad (0–1) por nivel (clave = id de data/dificultad/; vacío = 0) y asimetría
## del abanico (0–1: 0,3 = un lado carga un 30 % más y el otro un 30 % menos) entre las dos cifras.
@export var probabilidad_boquilla_sucia: Dictionary = {}
@export var asimetria_boquilla_min: float = 0.0
@export var asimetria_boquilla_max: float = 0.0
## Cuánto se desvía el reparto entre los dos lados de la mancha (0 = simétrica; 1 = todo en un lado) para decir que sale «torcida».
@export var desviacion_mancha_torcida: float = 0.0

@export_group("Motas (defecto que sale con el chorro)")
## Sitios posibles de motas: densidad máxima por dm² de pieza. Con la carga de suciedad s, salen motas en una fracción s de ellos.
@export var densidad_maxima_motas_dm2: float = 0.0
## Espesor húmedo (µm) que añade una mota en su texel (un grano de ~1 mm; es un relieve, no cuenta para la pintura gastada).
@export var espesor_mota_um: float = 0.0
## Rejilla de referencia (celdas por lado, en UV) con la que se reparten los sitios: así los sitios no dependen de la resolución del
## mapa y la cuenta es la misma en el PC (2048) que en las Pico (512).
@export var rejilla_sitios: int = 0

@export_group("Escritorio: giro de la boquilla")
## Grados que gira la boquilla cada muesca de la rueda cuando está dentro del cubo (720° = 24 muescas de 30°).
@export var escritorio_grados_giro_boquilla_por_muesca: float = 0.0

@export_group("Rendimiento de la mesa")
## Cada cuánto (s) se avisa de lo que cambia la mesa (vaso, purga) a quien la escucha y se reescriben sus textos 3D: 0,1 = 10 veces por
## segundo. Al dejar de verter se avisa siempre. No es un valor de pintura.
@export var periodo_avisos_mesa_s: float = 0.1
## Cada cuánto (s) se repite el pulso de vibración del mando mientras dura (verter, purgar, frotar), salvo que la fuerza cambie más que
## cambio_minimo_vibracion (0–1).
@export var periodo_vibracion_s: float = 0.1
@export var cambio_minimo_vibracion: float = 0.1

@export_group("Ayuda visual de Fácil")
## Volumen total de mezcla que sugiere la marca del vaso (ml): lo bastante para poder medir con la copa y pintar la pieza.
@export var volumen_mezcla_sugerido_ml: float = 0.0
## Cuántos ml de margen se da por «acertado» al llegar a la marca (la marca se pone verde).
@export var tolerancia_marca_ml: float = 0.0
## Fracción (0–1) de lo que pide la marca a partir de la cual el componente se da por echado y la marca pasa al siguiente.
@export var fraccion_marca_cumplida: float = 0.0

@export_group("Niveles")
## Niveles (ids de data/dificultad/) con ayuda visual en la mesa: la marca de la relación en el vaso, las cifras
## de cada componente, la zona verde del cronómetro y lo que hay que añadir.
@export var niveles_con_ayuda: PackedStringArray = PackedStringArray()
## Niveles en los que los defectos que sale de la rutina se enseñan pero no restan nota. En examen restan siempre.
@export var niveles_sin_descuento: PackedStringArray = PackedStringArray()


## Volumen (ml) de un tronco de cono de radios r0 (abajo) y r1 (arriba) y alto h (m).
static func volumen_tronco_cono_ml(r0: float, r1: float, h: float) -> float:
	return PI * h * (r0 * r0 + r0 * r1 + r1 * r1) / 3.0 * 1.0e6


## Volumen (ml) de la copa con su forma: la parte cónica (del orificio al cuerpo) más la cilíndrica.
func volumen_copa_ml() -> float:
	return volumen_tronco_cono_ml(diametro_orificio_copa_m * 0.5, radio_copa_m, alto_cono_copa_m) \
			+ PI * radio_copa_m * radio_copa_m * alto_cilindro_copa_m * 1.0e6


## Nombre del producto para la etiqueta de su bote (corto, en mayúsculas).
func nombre_etiqueta(producto: FichaProducto) -> String:
	if producto == null:
		return ""
	return String(nombres_etiqueta.get(producto.id, producto.nombre)).to_upper()


## Texto de la mesa (data/rutina/, «textos») con el nombre del producto puesto.
func texto(clave: String, producto: String = "") -> String:
	return String(textos.get(clave, "")).replace("{producto}", producto)


static func por_defecto() -> ConfiguracionRutina:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		return null
	return load(RUTA_POR_DEFECTO) as ConfiguracionRutina


## true si en ese nivel (id de data/dificultad/) hay ayuda visual en la mesa. En examen nunca.
func tiene_ayuda(nivel: String, examen: bool) -> bool:
	return not examen and niveles_con_ayuda.has(nivel)


## true si los defectos de la rutina no restan nota en ese nivel. En examen restan siempre.
func sin_descuento(nivel: String, examen: bool) -> bool:
	return not examen and niveles_sin_descuento.has(nivel)


## Probabilidad (0–1) de que la boquilla salga sucia «sembrada» en ese nivel (0 si no está en la ficha).
func probabilidad_sucia(nivel: String) -> float:
	return float(probabilidad_boquilla_sucia.get(nivel, 0.0))


## Superficie estimada (m²) que se pinta de una pieza, con la caja que la envuelve.
func superficie_pieza_m2(pieza: FichaPieza) -> float:
	if pieza == null:
		return 0.0
	var d := pieza.dimensiones_m
	return fraccion_superficie_pieza * 2.0 * (d.x * d.y + d.x * d.z + d.y * d.z)


## Pintura (ml de mezcla) que pide la pieza: superficie × película húmeda del producto ÷ eficiencia de la
## pistola × margen. Es una estimación para avisar (y para el informe), no lo que se gasta de verdad.
func pintura_necesaria_ml(pieza: FichaPieza, producto: FichaProducto, pistola: FichaPistola) -> float:
	if pieza == null or producto == null or pistola == null or pistola.eficiencia_transferencia_base <= 0.0:
		return 0.0
	var humedo_um := producto.seco_a_humedo_um(pieza.objetivo_seco_um(producto))
	# 1 µm de película sobre 1 m² son exactamente 1 ml.
	return superficie_pieza_m2(pieza) * humedo_um / pistola.eficiencia_transferencia_base * margen_pintura_necesaria


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if not (0.0 < umbral_soltar and umbral_soltar < umbral_coger and umbral_coger <= 1.0):
		errores.append("Agarre: debe cumplirse 0 < soltar < coger ≤ 1.")
	if radio_agarre_m <= 0.0 or segundos_volver_al_sitio < 0.0:
		errores.append("Agarre: radio mayor que 0 y tiempo de vuelta no negativo.")
	if altura_mesa_m <= 0.0 or tamano_mesa_m.x <= 0.0 or tamano_mesa_m.y <= 0.0:
		errores.append("Mesa: altura y tamaño mayores que 0.")
	if distancia_pared_mesa_m < 0.0 or radio_filtro_m <= 0.0 or distancia_de_pie_m <= 0.0 or semiancho_hombros_m <= 0.0 \
			or bajada_hombros_m <= 0.0 or alcance_brazo_m <= 0.0 or radio_zona_juego_m <= 0.0:
		errores.append("Puesto: la distancia a la pared no puede ser negativa y el radio del filtro, el sitio de pie, los hombros, el alcance y la zona de juego deben ser mayores que 0.")
	if posicion_gancho_m.y <= altura_mesa_m or posicion_gancho_m.y > 1.8:
		errores.append("Puesto: el gancho debe quedar por encima de la tapa de la mesa y al alcance (hasta 1,8 m del suelo).")
	if radio_lata_m <= 0.0 or alto_lata_m <= 0.0 or radio_lata_pequena_m <= 0.0 or alto_lata_pequena_m <= 0.0 \
			or tamano_botella_m.x <= 0.0 or tamano_botella_m.y <= 0.0 or tamano_botella_m.z <= 0.0 or radio_boca_botella_m <= 0.0 \
			or volumen_lata_pequena_ml <= 0.0 or volumen_botella_ml <= 0.0:
		errores.append("Botes: radios, altos y volúmenes mayores que 0.")
	if radio_fondo_vaso_m <= 0.0 or radio_boca_vaso_m < radio_fondo_vaso_m or alto_vaso_m <= 0.0:
		errores.append("Vaso: radio del fondo mayor que 0, boca no menor que el fondo y alto mayor que 0.")
	if capacidad_vaso_ml <= 0.0 or marca_vaso_ml <= 0.0 or marca_larga_vaso_ml < marca_vaso_ml or escala_vaso_max_ml > capacidad_vaso_ml:
		errores.append("Vaso: capacidad y marcas mayores que 0 (la larga no menor que la corta) y la escala dentro de la capacidad.")
	if capacidad_vaso_ml > volumen_tronco_cono_ml(radio_fondo_vaso_m, radio_boca_vaso_m, alto_vaso_m) + 1.0:
		errores.append("La capacidad del vaso no cabe en su forma (radios y alto).")
	if columnas_mezcla_razon.size() != columnas_mezcla_base_ml.size():
		errores.append("Vaso: cada columna de mezcla necesita su relación y su volumen de base.")
	for k in mini(columnas_mezcla_razon.size(), columnas_mezcla_base_ml.size()):
		if columnas_mezcla_razon[k] <= 0.0 or columnas_mezcla_base_ml[k] <= 0.0 \
				or columnas_mezcla_base_ml[k] * (1.0 + 1.0 / maxf(columnas_mezcla_razon[k], 0.001)) > capacidad_vaso_ml:
			errores.append("Vaso: la columna %d (relación y base mayores que 0, y la segunda marca dentro del vaso)." % (k + 1))
	if capacidad_copa_ml <= 0.0 or radio_copa_m <= 0.0 or alto_cilindro_copa_m <= 0.0 or alto_cono_copa_m <= 0.0 \
			or diametro_orificio_copa_m <= 0.0 or radio_borde_copa_m <= radio_copa_m or altura_orificio_copa_m <= 0.0:
		errores.append("Copa: capacidad, radios, altos, orificio y altura mayores que 0 (el borde, más ancho que el cuerpo).")
	elif absf(volumen_copa_ml() - capacidad_copa_ml) > 2.0:
		errores.append("Copa: su forma (%s ml) no da su capacidad (%s ml)." % [String.num(volumen_copa_ml(), 1), String.num(capacidad_copa_ml, 1)])
	if radio_recogida_m <= 0.0 or alto_recogida_m <= 0.0 or capacidad_recogida_ml < capacidad_copa_ml \
			or alto_recogida_m >= altura_orificio_copa_m:
		errores.append("Vaso de recogida: radio y alto mayores que 0, cabe lo de la copa y cabe debajo de ella.")
	if radio_pulsador_m <= 0.0 or distancia_dedo_pulsador_m <= 0.0 or alcance_rayo_pulsador_m <= 0.0:
		errores.append("Pulsador: radio, distancia del dedo y alcance del rayo mayores que 0.")
	for clave in ["lata_base", "lata_endurecedor", "lata_diluyente", "disolvente", "pulsador", "copa", "copa_serie", "aviso_relleno"]:
		if String(textos.get(clave, "")).strip_edges().is_empty():
			errores.append("Falta el texto «%s» de la mesa." % clave)
	if alto_letra_etiquetas_m <= 0.0 or alto_numeros_vaso_m <= 0.0:
		errores.append("Los altos de letra de las etiquetas y de los números del vaso deben ser mayores que 0.")
	if periodo_avisos_mesa_s <= 0.0 or periodo_vibracion_s <= 0.0 or cambio_minimo_vibracion < 0.0:
		errores.append("Rendimiento: periodos mayores que 0 y cambio mínimo de vibración no negativo.")
	if volumen_lata_ml <= 0.0 or caudal_vertido_max_ml_s <= 0.0 or rango_inclinacion_grados <= 0.0 or tolerancia_vertido_m <= 0.0:
		errores.append("Vertido: volumen, caudal, rango de inclinación y tolerancia mayores que 0.")
	if not (0.0 < inclinacion_lata_llena_grados and inclinacion_lata_llena_grados < inclinacion_lata_vacia_grados
			and inclinacion_lata_vacia_grados + rango_inclinacion_grados <= 180.0):
		errores.append("Vertido: debe cumplirse 0 < inclinación llena < inclinación vacía y que quepa en 180°.")
	if vibracion_vertido < 0.0 or vibracion_vertido > 1.0:
		errores.append("La vibración del vertido debe estar entre 0 y 1.")
	if k_diluyente < 0.0 or k_endurecedor < 0.0 or k_temperatura < 0.0:
		errores.append("Los coeficientes de la mezcla no pueden ser negativos.")
	if temperatura_min_c > temperatura_max_c:
		errores.append("La temperatura mínima del taller no puede pasar de la máxima.")
	if base_minima_ml < 0.0 or margen_pintura_necesaria <= 0.0 or fraccion_superficie_pieza <= 0.0 \
			or segundos_minimos_sin_pintura < 0.0:
		errores.append("Mezcla: base mínima no negativa, margen y fracción de superficie mayores que 0.")
	if distancia_tapar_orificio_m <= 0.0 or segundos_tapado_minimo < 0.0 or error_maximo_medida_s <= 0.0:
		errores.append("Copa: distancia para tapar el orificio y error de una medida buena mayores que 0 (tiempo tapado no negativo).")
	if not (0.0 < escritorio_altura_min_m and escritorio_altura_min_m <= escritorio_altura_inicial_m
			and escritorio_altura_inicial_m <= escritorio_altura_max_m) or escritorio_paso_altura_m <= 0.0:
		errores.append("Escritorio: debe cumplirse 0 < altura mínima ≤ inicial ≤ máxima y un paso de altura mayor que 0.")
	if escritorio_grados_por_muesca <= 0.0 or escritorio_inclinacion_max_grados <= 0.0 or escritorio_segundos_clic <= 0.0:
		errores.append("Escritorio: grados por muesca, inclinación máxima y segundos del clic mayores que 0.")
	if OS.find_keycode_from_string(escritorio_tecla_cronometro) == KEY_NONE:
		errores.append("Escritorio: la tecla del cronómetro «%s» no existe." % escritorio_tecla_cronometro)
	if umbral_gatillo_cronometro <= 0.0 or umbral_gatillo_cronometro > 1.0:
		errores.append("Copa: el umbral del gatillo del cronómetro debe estar entre 0 y 1.")
	if radio_cubo_m <= 0.0 or alto_cubo_m <= 0.0 or tamano_probeta_m.x <= 0.0 or tamano_probeta_m.y <= 0.0 \
			or rejilla_probeta.x < 2 or rejilla_probeta.y < 2 or periodo_textura_probeta_s <= 0.0:
		errores.append("Cubo y probeta: radio, alto, tamaño, rejilla (mínimo 2 × 2) y periodo mayores que 0.")
	if ml_purga <= 0.0 or residuo_bueno <= 0.0 or residuo_bueno >= 1.0 or factor_purga_sin_limpiar < 1.0 \
			or distancia_maxima_cubo_m <= 0.0 or vibracion_purga < 0.0 or vibracion_purga > 1.0:
		errores.append("Purga: ml, residuo bueno (entre 0 y 1), factor ≥ 1 y distancia mayores que 0 (vibración entre 0 y 1).")
	if segundos_aviso_purga <= 0.0:
		errores.append("El aviso de la purga debe durar más de 0 segundos.")
	if giro_limpiar_boquilla_grados <= 0.0 or distancia_boquilla_cubo_m <= 0.0 or radio_trapo_m <= 0.0 \
			or frotado_minimo_m <= 0.0 or velocidad_maxima_frotado_m_s <= 0.0 or vibracion_frotado < 0.0 or vibracion_frotado > 1.0:
		errores.append("Limpieza: giro, distancias, frotado y velocidad mayores que 0 (vibración entre 0 y 1).")
	if distancia_minima_probeta_m <= 0.0 or distancia_maxima_probeta_m < distancia_minima_probeta_m \
			or angulo_maximo_probeta_grados <= 0.0 or ml_minimos_probeta < 0.0 or segundos_entre_pruebas_probeta <= 0.0:
		errores.append("Probeta: distancias (mínima ≤ máxima), ángulo máximo, ml mínimos y segundos entre pruebas no válidos.")
	for nivel: String in probabilidad_boquilla_sucia:
		var probabilidad := float(probabilidad_boquilla_sucia[nivel])
		if probabilidad < 0.0 or probabilidad > 1.0:
			errores.append("La probabilidad de boquilla sucia de «%s» debe estar entre 0 y 1." % nivel)
	if not (0.0 <= asimetria_boquilla_min and asimetria_boquilla_min <= asimetria_boquilla_max and asimetria_boquilla_max < 1.0) \
			or desviacion_mancha_torcida <= 0.0:
		errores.append("Boquilla sucia: debe cumplirse 0 ≤ asimetría mínima ≤ máxima < 1 y la desviación de la mancha torcida mayor que 0.")
	if densidad_maxima_motas_dm2 <= 0.0 or espesor_mota_um <= 0.0 or rejilla_sitios < 8:
		errores.append("Motas: densidad y espesor mayores que 0 y rejilla de sitios de al menos 8.")
	if escritorio_grados_giro_boquilla_por_muesca <= 0.0:
		errores.append("Escritorio: los grados de giro de la boquilla por muesca deben ser mayores que 0.")
	if volumen_mezcla_sugerido_ml <= 0.0 or tolerancia_marca_ml <= 0.0 or fraccion_marca_cumplida <= 0.0 or fraccion_marca_cumplida > 1.0:
		errores.append("Ayuda de Fácil: volumen sugerido y tolerancia de la marca mayores que 0 y la fracción cumplida entre 0 y 1.")
	if segundos_gotas < 0.0 or gotas_por_segundo <= 0.0 or grosor_chorro_m <= 0.0:
		errores.append("Copa: gotas y grosor del chorro mayores que 0.")
	return errores
