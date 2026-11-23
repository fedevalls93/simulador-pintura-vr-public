class_name CriteriosEvaluacion
extends Resource
## Todo lo que decide la nota de una práctica: rangos de buena técnica, umbrales
## de defectos, pesos de la nota, cómo se detectan pasadas y defectos, niveles,
## recomendaciones e informes.
##
## Valores reales en res://data/evaluacion/<id>.tres (un único fichero por juego
## de criterios). La ficha de la pieza dice cuál usa (criterios_evaluacion_id).
## El peso y la importancia de cada zona de la pieza (bordes, remaches…) están en
## la propia ficha de la pieza (FichaPieza.zonas), no aquí.

## Tipos de defecto que detecta evaluation/ (claves de penalizacion_defectos y
## valor de "tipo" en ResultadoEvaluacion.defectos).
## "descuelgue": la película HÚMEDA pasó del umbral de descuelgue de ese sitio (más bajo en
##   superficies verticales y con productos poco viscosos; lo calcula paint/).
## "piel_naranja": la pintura de esa zona se echó lejos, demasiado deprisa o con poca presión.
## "pulverizado_seco": buena parte de la pintura llegó seca (pistola lejos o presión alta).
## "mota": granos en la película (rutina de preparación, fase 3d: pistola sin purgar ni limpiar). Cada mota mide ~1 mm, así que se
##   agrupan por ZONA AFECTADA (agrupacion_*): lo que cuenta es el área de esa zona frente a area_minima_defecto_cm2.
const TIPOS_DEFECTO := ["descuelgue", "exceso_espesor", "falta_espesor", "sin_cubrir", "piel_naranja",
		"pulverizado_seco", "mota"]
## Tipo de mano que se evalúa (se elige antes de pintar): normal o capa fina (mano de niebla
## o capa abierta), cada una con su espesor objetivo (FichaProducto).
const MANO_NORMAL := "normal"
const MANO_CAPA_FINA := "capa_fina"
## Defecto aparte: la pintura que ha descolgado de verdad (paint/ la simula y la manda
## en las capas del mapa). No va en penalizacion_defectos: resta puntos de nota
## directamente (puntos_chorrera…).
const TIPO_CHORRERA := "chorrera"

## Identificador único; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre legible.
@export var nombre: String = ""

@export_group("Distancia boquilla–pieza (m)")
@export var distancia_optima_min_m: float = 0.0
@export var distancia_optima_max_m: float = 0.0
@export var distancia_aceptable_min_m: float = 0.0
@export var distancia_aceptable_max_m: float = 0.0

@export_group("Velocidad de pasada")
## Anchura de la ventana de velocidad óptima: ± este % de la velocidad correcta (la que
## deposita el espesor objetivo con el equipo de la práctica; ver VelocidadCorrecta). En una
## práctica la pone el nivel de dificultad; no hay velocidades fijas en m/s.
@export var velocidad_tolerancia_pct: float = 0.0
## Velocidad de pasada correcta (m/s) con el equipo de la práctica. NO se escribe en
## data/: la calcula quien conoce el equipo (GestorSesion en directo, Evaluador al evaluar)
## y se recalcula si el alumno cambia boquilla, caudal, abanico o presión. 0 = aún sin calcular.
@export var velocidad_correcta_m_s: float = 0.0

## Límites de la velocidad óptima (m/s): la velocidad correcta ± velocidad_tolerancia_pct.
## Sin velocidad correcta calculada valen 0 y nada cuenta como óptimo.
var velocidad_optima_min_m_s: float:
	get: return velocidad_correcta_m_s * (1.0 - velocidad_tolerancia_pct / 100.0)
var velocidad_optima_max_m_s: float:
	get: return velocidad_correcta_m_s * (1.0 + velocidad_tolerancia_pct / 100.0)

@export_group("Solape entre pasadas (%)")
@export var solape_objetivo_pct: float = 0.0
## Margen por debajo del objetivo (pasadas separadas) sin perder nota.
@export var solape_tolerancia_pct: float = 0.0
## Margen por encima del objetivo (pasadas muy juntas) sin perder nota. 0 = el mismo
## que por debajo (solape_tolerancia_pct).
@export var solape_tolerancia_superior_pct: float = 0.0

@export_group("Ángulo respecto a la normal (grados)")
## Desviación máxima respecto a la perpendicular.
@export var angulo_maximo_grados: float = 0.0
## En un canto la técnica buena es apuntar a la bisectriz, a unos 45° de la cara y del
## canto: ahí se permiten estos grados más (evaluation/CantosMapa). Se juzga el ángulo
## que pasa de angulo_extra_canto_grados con el mismo angulo_maximo_grados que una cara.
@export var angulo_extra_canto_grados: float = 0.0
## Una muestra apunta a un canto si su punto de impacto está a menos de esta distancia
## (m) del borde de la pieza en el mapa. También es hasta dónde la franja del canto
## del mapa se une a la zona de la ficha que tiene al lado (ZonasMapa).
@export var distancia_canto_m: float = 0.0

@export_group("Defectos")
## Hay descuelgue si el espesor húmedo supera este factor × el húmedo objetivo.
@export var factor_descuelgue: float = 0.0
## Zona "sin cubrir" si el espesor seco es menor que esta fracción del objetivo.
@export var fraccion_sin_cubrir: float = 0.0
## Área mínima de una mancha para contarla como defecto (cm²).
@export var area_minima_defecto_cm2: float = 0.0
## Área (en % de la pieza) a la que la severidad por tamaño llega al máximo.
@export var area_severidad_maxima_pct: float = 0.0
## Máximo de defectos que se listan de cada tipo (los más graves).
@export var maximo_defectos_por_tipo: int = 0
## Cuánto resta de la puntuación de defectos (0–1) un defecto de severidad 1 en una
## zona de peso 1. Una clave por cada tipo de TIPOS_DEFECTO.
@export var penalizacion_defectos: Dictionary = {}
## Defectos pequeños y dispersos (motas): una mota suelta mide mucho menos que area_minima_defecto_cm2, así que se agrupan por zona
## afectada. La densidad (defectos por dm²) se suaviza con un radio de agrupación; es zona afectada donde la densidad pasa del
## mínimo y hay al menos `agrupacion_numero_minimo` defectos en ese radio; cada zona conectada es UN defecto (con su área y su número).
@export var agrupacion_radio_m: float = 0.0
@export var agrupacion_densidad_minima_dm2: float = 0.0
@export var agrupacion_numero_minimo: int = 0
## Velocidad por debajo de la cual se considera que la pistola está parada (m/s).
@export var velocidad_parada_m_s: float = 0.0
## Tiempo parado encima de una zona que se señala como causa (s).
@export var tiempo_parada_causa_s: float = 0.0
## Número de pasadas encima de una zona que se señala como solape excesivo.
@export var pasadas_excesivas: int = 0

@export_group("Piel de naranja y pulverizado seco")
## Piel de naranja: una zona la tiene si al menos esta fracción (0–1) de la pintura que
## recibió salió en malas condiciones: más lejos de piel_naranja_distancia_m, más deprisa
## que piel_naranja_factor_velocidad × la velocidad correcta, o con menos presión que el
## mínimo del producto (FichaProducto.presion_minima_bar).
@export var piel_naranja_distancia_m: float = 0.0
@export var piel_naranja_factor_velocidad: float = 0.0
@export var piel_naranja_fraccion_minima: float = 0.0
## Pulverizado seco: una zona lo tiene si al menos esta fracción (0–1) de su película llegó
## seca (paint/ lo calcula con la distancia y la presión de cada gota).
@export var pulverizado_seco_fraccion_minima: float = 0.0
## Presión (bar) que se señala como causa del pulverizado seco: por encima del máximo del
## producto más este margen.
@export var pulverizado_seco_margen_presion_bar: float = 0.0

@export_group("Chorreras (descuelgues de verdad)")
## Una chorrera más corta que esto (lo que cae la pintura, m) no se cuenta.
@export var longitud_minima_chorrera_m: float = 0.0
## Puntos de nota que resta cada chorrera, más lo que resta por cada cm de largo.
@export var puntos_chorrera: float = 0.0
@export var puntos_chorrera_por_cm: float = 0.0
## Lo máximo que pueden restar todas las chorreras juntas (puntos de nota).
@export var puntos_chorreras_maximo: float = 0.0

@export_group("Dificultad (la pone PerfilDificultad.aplicar; no se escribe en data/evaluacion)")
## Multiplica la anchura de la tolerancia de espesor de la ficha (1 = la de la ficha).
@export var factor_tolerancia_espesor: float = 1.0
## Multiplica lo que restan los defectos y las chorreras (1 = lo de este fichero).
@export var factor_penalizacion_defectos: float = 1.0
## Multiplica lo que resta la falta de uniformidad (1 = lo de coeficiente_variacion_maximo).
@export var factor_penalizacion_uniformidad: float = 1.0
## Nivel con el que se han ajustado estos criterios (vacío = sin ajustar).
@export var dificultad_id: String = ""
@export var dificultad_nombre: String = ""

@export_group("Tipo de mano (lo pone GestorSesion al elegirlo; no se escribe en data/evaluacion)")
## MANO_NORMAL o MANO_CAPA_FINA: con qué espesor objetivo se evalúa (FichaProducto).
@export var tipo_mano: String = MANO_NORMAL

@export_group("Nota")
@export var nota_maxima: float = 0.0
@export var peso_espesor: float = 0.0
@export var peso_uniformidad: float = 0.0
@export var peso_tecnica: float = 0.0
@export var peso_eficiencia: float = 0.0
@export var peso_defectos: float = 0.0
## Coeficiente de variación (desviación / media) al que la uniformidad puntúa 0.
@export var coeficiente_variacion_maximo: float = 0.0
## Eficiencia: con esta fracción de la eficiencia base de la pistola (0–1) el apartado ya puntúa
## entero. En una pieza de taller las pasadas empiezan y acaban fuera de ella, así que una buena
## técnica no llega a la eficiencia de la pistola con todo el abanico dentro. 1 = la de la pistola.
@export var fraccion_eficiencia_buena: float = 1.0

@export_group("Técnica: pesos dentro del apartado")
@export var peso_tecnica_distancia: float = 0.0
@export var peso_tecnica_velocidad: float = 0.0
@export var peso_tecnica_angulo: float = 0.0
@export var peso_tecnica_solape: float = 0.0
@export var peso_tecnica_gatillo: float = 0.0
## Parte de la puntuación de distancia que da el tiempo en rango aceptable pero no óptimo (0–1).
@export var credito_distancia_aceptable: float = 0.0

@export_group("Detección de pasadas")
## Las muestras más separadas que esto en el tiempo se tratan como un hueco (s).
@export var intervalo_maximo_muestra_s: float = 0.0
## Por debajo de esta velocidad no se usa la dirección del movimiento (m/s).
@export var velocidad_minima_direccion_m_s: float = 0.0
## Giro de la dirección del movimiento que separa dos pasadas (grados).
@export var angulo_cambio_pasada_grados: float = 0.0
## Recorrido mínimo sobre la pieza para contar una pasada (m).
@export var longitud_minima_pasada_m: float = 0.0
## Dos pasadas se comparan para el solape si sus direcciones difieren menos de esto (grados).
@export var angulo_maximo_pasadas_paralelas_grados: float = 0.0
## Manos: una pasada empieza una mano nueva si llega tras una pausa sin pintar de al
## menos esto (s) desde la anterior. El solape solo se mide entre pasadas de la misma mano.
@export var pausa_nueva_mano_s: float = 0.0
## Manos: una pasada también empieza mano nueva si vuelve hacia atrás (contra el
## avance de la mano) más de este número de anchuras de franja (vuelta al principio).
@export var retroceso_nueva_mano_franjas: float = 0.0

@export_group("Tope por zona crítica sin cubrir")
## Si una zona crítica de la pieza (FichaPieza.zonas) queda sin cubrir por encima del
## límite, la nota no puede pasar de nota_tope_zona_critica.
@export var aplicar_tope_zona_critica: bool = true
## % de una zona crítica sin cubrir a partir del cual se aplica el tope.
@export var porcentaje_sin_cubrir_zona_critica: float = 0.0
## Nota máxima posible si se aplica el tope.
@export var nota_tope_zona_critica: float = 0.0

@export_group("Niveles (sobre nota_maxima)")
@export var umbral_apto: float = 0.0
@export var umbral_bien: float = 0.0
@export var umbral_excelente: float = 0.0

@export_group("Recomendaciones")
@export var numero_recomendaciones: int = 0
## Puntos de nota que tiene que costar un fallo para recomendar corregirlo.
@export var perdida_minima_recomendacion: float = 0.0

@export_group("Mapa e informes")
## Lado máximo (texels) del mapa de espesor con el que se evalúa: paint/ agrupa su
## mapa en bloques hasta este tamaño (conservando el volumen) al terminar la práctica.
@export var resolucion_mapa_evaluacion: int = 0
## Carpeta raíz de los informes; dentro hay una subcarpeta por alumno.
@export var carpeta_informes: String = ""


## true si se evalúa una capa fina.
func es_capa_fina() -> bool:
	return tipo_mano == MANO_CAPA_FINA


## Nombre del tipo de mano para el alumno ("mano normal" / "capa fina").
static func nombre_tipo_mano(tipo: String) -> String:
	return "capa fina" if tipo == MANO_CAPA_FINA else "mano normal"


## Pesos de la nota escalados para que sumen 1.
func pesos_normalizados() -> Dictionary:
	var pesos := {
		"espesor": peso_espesor,
		"uniformidad": peso_uniformidad,
		"tecnica": peso_tecnica,
		"eficiencia": peso_eficiencia,
		"defectos": peso_defectos,
	}
	var suma := peso_espesor + peso_uniformidad + peso_tecnica + peso_eficiencia + peso_defectos
	if suma <= 0.0:
		return pesos
	for clave: String in pesos.keys():
		pesos[clave] = float(pesos[clave]) / suma
	return pesos


## Pesos de las partes de la técnica (sin normalizar).
func pesos_tecnica() -> Dictionary:
	return {
		"distancia": peso_tecnica_distancia,
		"velocidad": peso_tecnica_velocidad,
		"angulo": peso_tecnica_angulo,
		"solape": peso_tecnica_solape,
		"gatillo": peso_tecnica_gatillo,
	}


## Penalización de un tipo de defecto (0 si no está definido), con el factor de la dificultad.
func penalizacion(tipo: String) -> float:
	return float(penalizacion_defectos.get(tipo, 0.0)) * factor_penalizacion_defectos


## Margen del solape por encima del objetivo (%).
func tolerancia_solape_superior() -> float:
	return solape_tolerancia_superior_pct if solape_tolerancia_superior_pct > 0.0 else solape_tolerancia_pct


## Puntos de nota que restan unas chorreras (longitudes en m), con su tope.
func puntos_por_chorreras(longitudes_m: PackedFloat32Array) -> float:
	var puntos := 0.0
	for longitud in longitudes_m:
		puntos += puntos_chorrera + puntos_chorrera_por_cm * longitud * 100.0
	return minf(puntos * factor_penalizacion_defectos, puntos_chorreras_maximo * factor_penalizacion_defectos)


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if not (0.0 < distancia_aceptable_min_m
			and distancia_aceptable_min_m <= distancia_optima_min_m
			and distancia_optima_min_m <= distancia_optima_max_m
			and distancia_optima_max_m <= distancia_aceptable_max_m):
		errores.append("Distancias: debe cumplirse 0 < aceptable_min ≤ óptima_min ≤ óptima_max ≤ aceptable_max.")
	if velocidad_tolerancia_pct <= 0.0 or velocidad_tolerancia_pct >= 100.0:
		errores.append("La tolerancia de velocidad debe estar entre 0 y 100 %.")
	if velocidad_correcta_m_s < 0.0:
		errores.append("La velocidad correcta no puede ser negativa.")
	if solape_objetivo_pct <= 0.0 or solape_objetivo_pct >= 100.0:
		errores.append("El solape objetivo debe estar entre 0 y 100 %.")
	if solape_tolerancia_pct < 0.0 or solape_tolerancia_superior_pct < 0.0:
		errores.append("La tolerancia de solape no puede ser negativa.")
	if longitud_minima_chorrera_m < 0.0 or puntos_chorrera < 0.0 or puntos_chorrera_por_cm < 0.0 \
			or puntos_chorreras_maximo < 0.0:
		errores.append("Los valores de las chorreras no pueden ser negativos.")
	if factor_tolerancia_espesor <= 0.0 or factor_penalizacion_defectos < 0.0 or factor_penalizacion_uniformidad < 0.0:
		errores.append("Factores de dificultad incorrectos (tolerancia de espesor > 0, penalizaciones ≥ 0).")
	if angulo_maximo_grados <= 0.0 or angulo_maximo_grados >= 90.0:
		errores.append("El ángulo máximo debe estar entre 0 y 90 grados.")
	if angulo_extra_canto_grados < 0.0 or angulo_maximo_grados + angulo_extra_canto_grados >= 90.0:
		errores.append("El ángulo extra en cantos no puede ser negativo y, con el máximo, debe quedar por debajo de 90 grados.")
	if distancia_canto_m < 0.0:
		errores.append("La distancia de canto no puede ser negativa.")
	if factor_descuelgue <= 1.0:
		errores.append("El factor de descuelgue debe ser mayor que 1.")
	if fraccion_sin_cubrir <= 0.0 or fraccion_sin_cubrir >= 1.0:
		errores.append("La fracción sin cubrir debe estar entre 0 y 1.")
	if area_minima_defecto_cm2 <= 0.0:
		errores.append("El área mínima de defecto debe ser mayor que 0.")
	if area_severidad_maxima_pct <= 0.0:
		errores.append("El área de severidad máxima debe ser mayor que 0.")
	if agrupacion_radio_m <= 0.0 or agrupacion_densidad_minima_dm2 <= 0.0 or agrupacion_numero_minimo < 1:
		errores.append("La agrupación de defectos por zona afectada necesita radio, densidad mínima y número mínimo mayores que 0.")
	if maximo_defectos_por_tipo <= 0:
		errores.append("El máximo de defectos por tipo debe ser mayor que 0.")
	for tipo: String in TIPOS_DEFECTO:
		if not penalizacion_defectos.has(tipo):
			errores.append("Falta la penalización del defecto '%s'." % tipo)
		elif penalizacion(tipo) < 0.0:
			errores.append("La penalización de '%s' no puede ser negativa." % tipo)
	if velocidad_parada_m_s <= 0.0:
		errores.append("La velocidad de parada debe ser mayor que 0.")
	if tiempo_parada_causa_s <= 0.0:
		errores.append("El tiempo de parada debe ser mayor que 0.")
	if pasadas_excesivas < 2:
		errores.append("Las pasadas excesivas deben ser 2 o más.")
	if piel_naranja_distancia_m <= 0.0 or piel_naranja_factor_velocidad <= 1.0:
		errores.append("Piel de naranja: distancia mayor que 0 y factor de velocidad mayor que 1.")
	if piel_naranja_fraccion_minima <= 0.0 or piel_naranja_fraccion_minima > 1.0 \
			or pulverizado_seco_fraccion_minima <= 0.0 or pulverizado_seco_fraccion_minima > 1.0:
		errores.append("Piel de naranja y pulverizado seco: fracciones entre 0 y 1.")
	if pulverizado_seco_margen_presion_bar < 0.0:
		errores.append("El margen de presión del pulverizado seco no puede ser negativo.")
	if tipo_mano != MANO_NORMAL and tipo_mano != MANO_CAPA_FINA:
		errores.append("Tipo de mano desconocido: «%s»." % tipo_mano)
	if nota_maxima <= 0.0:
		errores.append("La nota máxima debe ser mayor que 0.")
	for peso: float in [peso_espesor, peso_uniformidad, peso_tecnica, peso_eficiencia, peso_defectos]:
		if peso < 0.0:
			errores.append("Ningún peso de la nota puede ser negativo.")
			break
	if peso_espesor + peso_uniformidad + peso_tecnica + peso_eficiencia + peso_defectos <= 0.0:
		errores.append("Al menos un peso de la nota debe ser mayor que 0.")
	if coeficiente_variacion_maximo <= 0.0:
		errores.append("El coeficiente de variación máximo debe ser mayor que 0.")
	if fraccion_eficiencia_buena <= 0.0 or fraccion_eficiencia_buena > 1.0:
		errores.append("La fracción de eficiencia buena debe estar entre 0 y 1.")
	var suma_tecnica := 0.0
	for peso: float in pesos_tecnica().values():
		if peso < 0.0:
			errores.append("Ningún peso de técnica puede ser negativo.")
		suma_tecnica += peso
	if suma_tecnica <= 0.0:
		errores.append("Al menos un peso de técnica debe ser mayor que 0.")
	if credito_distancia_aceptable < 0.0 or credito_distancia_aceptable > 1.0:
		errores.append("El crédito de distancia aceptable debe estar entre 0 y 1.")
	if intervalo_maximo_muestra_s <= 0.0:
		errores.append("El intervalo máximo entre muestras debe ser mayor que 0.")
	if velocidad_minima_direccion_m_s <= 0.0:
		errores.append("La velocidad mínima de dirección debe ser mayor que 0.")
	if angulo_cambio_pasada_grados <= 0.0 or angulo_cambio_pasada_grados >= 180.0:
		errores.append("El ángulo de cambio de pasada debe estar entre 0 y 180 grados.")
	if longitud_minima_pasada_m <= 0.0:
		errores.append("La longitud mínima de pasada debe ser mayor que 0.")
	if angulo_maximo_pasadas_paralelas_grados <= 0.0 or angulo_maximo_pasadas_paralelas_grados >= 90.0:
		errores.append("El ángulo de pasadas paralelas debe estar entre 0 y 90 grados.")
	if pausa_nueva_mano_s <= 0.0:
		errores.append("La pausa que separa dos manos debe ser mayor que 0.")
	if retroceso_nueva_mano_franjas <= 0.0:
		errores.append("El retroceso que separa dos manos debe ser mayor que 0.")
	if porcentaje_sin_cubrir_zona_critica < 0.0 or porcentaje_sin_cubrir_zona_critica > 100.0:
		errores.append("El % sin cubrir de zona crítica debe estar entre 0 y 100.")
	if nota_tope_zona_critica < 0.0 or nota_tope_zona_critica > nota_maxima:
		errores.append("La nota tope debe estar entre 0 y la nota máxima.")
	if not (0.0 < umbral_apto and umbral_apto <= umbral_bien and umbral_bien <= umbral_excelente
			and umbral_excelente <= nota_maxima):
		errores.append("Niveles: debe cumplirse 0 < apto ≤ bien ≤ excelente ≤ nota máxima.")
	if numero_recomendaciones <= 0:
		errores.append("El número de recomendaciones debe ser mayor que 0.")
	if perdida_minima_recomendacion < 0.0:
		errores.append("La pérdida mínima de recomendación no puede ser negativa.")
	if resolucion_mapa_evaluacion <= 0:
		errores.append("La resolución del mapa de evaluación debe ser mayor que 0.")
	if carpeta_informes.is_empty():
		errores.append("Falta la carpeta de informes.")
	return errores
