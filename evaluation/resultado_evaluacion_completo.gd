class_name ResultadoEvaluacionCompleto
extends ResultadoEvaluacion
## ResultadoEvaluacion (core/) con los datos que añade evaluation/: alumno,
## intento, nivel, métricas por zona, detalle de técnica, pasadas y
## recomendaciones. Es un ResultadoEvaluacion, así que viaja por
## EventBus.evaluacion_lista sin cambiar core/.
##
## Los campos heredados de espesor (medio, desviación, %…) son por ÁREA real de
## la pieza; los "ponderados" tienen en cuenta el peso de cada zona.

@export_group("Alumno")
@export var alumno: String = ""
@export var intento: int = 0
## Modo de la práctica: "aprendizaje" (con ayudas), "examen" (sin ayudas) o
## "tutorial". Vacío = desconocido.
@export var modo: String = ""
@export var pieza_nombre: String = ""
@export var producto_nombre: String = ""
@export var criterios_id: String = ""

@export_group("Resultado")
## "no apto", "apto", "bien" o "excelente".
@export var nivel: String = ""
## Nivel de dificultad con el que se ha evaluado (data/dificultad/).
@export var dificultad_id: String = ""
@export var dificultad_nombre: String = ""

@export_group("Chorreras")
## Chorreras (pintura que ha descolgado): numero, longitud_total_m, longitud_maxima_m y
## puntos (lo que han restado de la nota). Cada una está además en "defectos" (tipo
## "chorrera") con su causa; en la lista solo van las más graves.
@export var chorreras: Dictionary = {}

@export_group("Equipo")
## Con qué se pintó: boquilla_mm, boquilla_adecuada, boquillas_producto (texto),
## presion_media_bar, presion_maxima_bar, presion_minima_producto_bar,
## presion_maxima_producto_bar, presion_en_rango, pulverizado_seco_pct (de la pieza),
## regulacion_caudal y regulacion_abanico (medias de los pomos mientras salía pintura).
@export var equipo: Dictionary = {}

@export_group("Ahorro")
## Lo ahorrado frente a pintar de verdad (ResumenAhorro.calcular).
@export var ahorro: Dictionary = {}

@export_group("Especificación (seco, µm)")
@export var espesor_objetivo_um: float = 0.0
@export var espesor_tolerancia_min_um: float = 0.0
@export var espesor_tolerancia_max_um: float = 0.0
@export var umbral_sin_cubrir_um: float = 0.0
@export var umbral_descuelgue_um: float = 0.0

@export_group("Espesor: extra")
## % entre "sin cubrir" y el mínimo de tolerancia.
@export var porcentaje_bajo_espesor: float = 0.0
## % por encima del umbral de descuelgue (incluido en porcentaje_sobrecargado).
@export var porcentaje_descuelgue: float = 0.0
@export var porcentaje_en_tolerancia_ponderado: float = 0.0
## Una entrada por zona de la ficha de la pieza: id, nombre, tipo, peso, critica,
## area_pct, medio_um, desviacion_um, minimo_um, maximo_um, en_tolerancia_pct,
## sin_cubrir_pct, bajo_pct, sobrecargado_pct.
@export var zonas: Array[Dictionary] = []

@export_group("Velocidad correcta")
## Velocidad de pasada que deposita el espesor objetivo con el equipo con que se pintó
## (m/s; core/velocidad_correcta.gd) y la anchura de la ventana óptima del nivel (± %).
@export var velocidad_correcta_m_s: float = 0.0
@export var velocidad_tolerancia_pct: float = 0.0

@export_group("Técnica: extra")
## Detalle: tiempo_pulverizando_s, distancia_pct_optimo, distancia_pct_aceptable,
## velocidad_pct_optimo, angulo_desviacion_grados, angulo_pct_correcto,
## solape_desviacion_pct, solape_pct_correcto, num_pasadas, num_manos, pares_solape,
## arranques_total, paradas_total.
@export var tecnica: Dictionary = {}
## Puntuación 0–1 de cada parte de la técnica (distancia, velocidad, angulo, solape, gatillo).
@export var puntuaciones_tecnica: Dictionary = {}
## Una entrada por pasada: inicio_s, fin_s, longitud_m, distancia_media_m,
## velocidad_media_m_s, angulo_medio_grados, anchura_abanico_m, mano (1, 2…) y
## solape_anterior_pct (con la pasada anterior de la misma mano; −1 = sin comparar).
@export var pasadas: Array[Dictionary] = []

## Espesor seco por texel (µm) y mapa del que sale; para dibujar el PNG. No van al JSON.
var espesor_seco_um: PackedFloat32Array = PackedFloat32Array()
var mapa: MapaEspesor = null
## Imagen del informe: el mapa de calor con su leyenda y los defectos numerados.
## (mapa_calor, el heredado, es la versión en UV que se pinta sobre la pieza.)
var imagen_informe: Image = null


## Límites de la ventana de velocidad óptima (m/s).
func velocidad_optima_min_m_s() -> float:
	return velocidad_correcta_m_s * (1.0 - velocidad_tolerancia_pct / 100.0)


func velocidad_optima_max_m_s() -> float:
	return velocidad_correcta_m_s * (1.0 + velocidad_tolerancia_pct / 100.0)


func a_diccionario() -> Dictionary:
	var datos: Dictionary = super()
	datos["alumno"] = alumno
	datos["intento"] = intento
	datos["modo"] = modo
	datos["pieza_nombre"] = pieza_nombre
	datos["producto_nombre"] = producto_nombre
	datos["criterios_id"] = criterios_id
	datos["nivel"] = nivel
	datos["dificultad_id"] = dificultad_id
	datos["dificultad"] = dificultad_nombre
	datos["velocidad_correcta_m_s"] = velocidad_correcta_m_s
	datos["velocidad_tolerancia_pct"] = velocidad_tolerancia_pct
	datos["chorreras"] = chorreras.duplicate(true)
	datos["equipo"] = equipo.duplicate(true)
	datos["ahorro"] = ahorro.duplicate(true)
	datos["espesor_objetivo_um"] = espesor_objetivo_um
	datos["espesor_tolerancia_min_um"] = espesor_tolerancia_min_um
	datos["espesor_tolerancia_max_um"] = espesor_tolerancia_max_um
	datos["umbral_sin_cubrir_um"] = umbral_sin_cubrir_um
	datos["umbral_descuelgue_um"] = umbral_descuelgue_um
	datos["porcentaje_bajo_espesor"] = porcentaje_bajo_espesor
	datos["porcentaje_descuelgue"] = porcentaje_descuelgue
	datos["porcentaje_en_tolerancia_ponderado"] = porcentaje_en_tolerancia_ponderado
	datos["zonas"] = zonas.duplicate(true)
	datos["tecnica"] = tecnica.duplicate(true)
	datos["puntuaciones_tecnica"] = puntuaciones_tecnica.duplicate()
	datos["pasadas"] = pasadas.duplicate(true)
	return datos
