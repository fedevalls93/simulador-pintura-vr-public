class_name ResultadoEvaluacion
extends Resource
## Resultado completo de una práctica: nota, métricas y defectos.
##
## Lo rellena evaluation/ y lo publica con EventBus.evaluacion_lista.
## ui/ lo muestra y evaluation/ lo exporta a JSON + CSV + PNG.
## Espesores siempre en película seca (µm).

## Versión del formato del informe; subirla si cambian los campos.
## 2: zonas de la ficha de la pieza (con id y nombre) y criterios en un solo fichero.
## 3: dificultad, chorreras, equipo y ahorro (evaluation/: ResultadoEvaluacionCompleto).
## 4: tipo de mano (normal / capa fina), húmedo y seco, transparencia del fondo, piel de naranja,
##    pulverizado seco y descuentos de la nota con su motivo.
const VERSION_FORMATO := 4

@export_group("Identificación")
@export var id_sesion: String = ""
## Fecha y hora de fin, formato ISO 8601 (Time.get_datetime_string_from_system()).
@export var fecha_iso: String = ""
@export var pieza_id: String = ""
@export var producto_id: String = ""
@export var pistola_id: String = ""
@export var duracion_s: float = 0.0

@export_group("Nota")
@export var nota: float = 0.0
@export var nota_maxima: float = 0.0
## Puntuación de cada apartado (0–1). Claves: espesor, uniformidad, tecnica,
## eficiencia, defectos (las mismas que CriteriosEvaluacion.pesos_normalizados()).
@export var puntuaciones_parciales: Dictionary = {}
## Explicación para el alumno si la nota se ha limitado (p. ej. una zona crítica
## sin cubrir). Vacío si no.
@export var motivo_tope_nota: String = ""

@export_group("Espesor (seco, µm)")
@export var espesor_medio_um: float = 0.0
## Uniformidad: desviación estándar del espesor.
@export var espesor_desviacion_um: float = 0.0
@export var espesor_minimo_um: float = 0.0
@export var espesor_maximo_um: float = 0.0
@export var porcentaje_en_tolerancia: float = 0.0
@export var porcentaje_sin_cubrir: float = 0.0
@export var porcentaje_sobrecargado: float = 0.0

@export_group("Técnica")
@export var distancia_media_m: float = 0.0
@export var distancia_desviacion_m: float = 0.0
@export var velocidad_media_m_s: float = 0.0
@export var velocidad_desviacion_m_s: float = 0.0
@export var angulo_medio_grados: float = 0.0
@export var solape_medio_pct: float = 0.0
## Veces que se apretó el gatillo apuntando a la pieza (debe empezarse fuera).
@export var arranques_sobre_pieza: int = 0
## Veces que se soltó el gatillo apuntando a la pieza (debe pararse fuera).
@export var paradas_sobre_pieza: int = 0

@export_group("Consumo")
@export var pintura_emitida_ml: float = 0.0
@export var pintura_depositada_ml: float = 0.0
## Fracción de la pintura emitida que llegó a la pieza (0–1).
@export var eficiencia_transferencia: float = 0.0

@export_group("Defectos")
## Cada defecto es un diccionario con las claves:
##   "tipo": String       (p. ej. "descuelgue", "sin_cubrir")
##   "causa": String      (texto para el alumno, p. ej. "te paraste 1,5 s a 12 cm")
##   "posicion_uv": Vector2
##   "severidad": float   (0–1)
@export var defectos: Array[Dictionary] = []

@export_group("Recomendaciones")
## Frases para el alumno, de la más a la menos importante.
@export var recomendaciones: PackedStringArray = PackedStringArray()

## Mapa de calor del espesor seco en el espacio UV de la pieza (el mismo encuadre
## que el mapa de espesor; transparente fuera de la pieza). pieces/ lo pinta sobre
## la propia pieza en la vista "espesor". No se guarda en el JSON.
var mapa_calor: Image = null
## Rutas del informe exportado: "json", "csv", "png" e "historial". Vacío si no se
## ha exportado. No se guarda en el JSON.
var rutas_informe: Dictionary = {}


## Añade un defecto con el formato acordado.
func anadir_defecto(tipo: String, causa: String, posicion_uv: Vector2, severidad: float) -> void:
	defectos.append({
		"tipo": tipo,
		"causa": causa,
		"posicion_uv": posicion_uv,
		"severidad": clampf(severidad, 0.0, 1.0),
	})


## Versión serializable a JSON del resultado (sin el mapa de calor).
func a_diccionario() -> Dictionary:
	var lista_defectos: Array = []
	for defecto: Dictionary in defectos:
		var copia: Dictionary = defecto.duplicate()
		var posicion: Variant = copia.get("posicion_uv", Vector2.ZERO)
		if posicion is Vector2:
			copia["posicion_uv"] = [posicion.x, posicion.y]
		lista_defectos.append(copia)
	return {
		"version_formato": VERSION_FORMATO,
		"id_sesion": id_sesion,
		"fecha_iso": fecha_iso,
		"pieza_id": pieza_id,
		"producto_id": producto_id,
		"pistola_id": pistola_id,
		"duracion_s": duracion_s,
		"nota": nota,
		"nota_maxima": nota_maxima,
		"puntuaciones_parciales": puntuaciones_parciales.duplicate(),
		"motivo_tope_nota": motivo_tope_nota,
		"espesor_medio_um": espesor_medio_um,
		"espesor_desviacion_um": espesor_desviacion_um,
		"espesor_minimo_um": espesor_minimo_um,
		"espesor_maximo_um": espesor_maximo_um,
		"porcentaje_en_tolerancia": porcentaje_en_tolerancia,
		"porcentaje_sin_cubrir": porcentaje_sin_cubrir,
		"porcentaje_sobrecargado": porcentaje_sobrecargado,
		"distancia_media_m": distancia_media_m,
		"distancia_desviacion_m": distancia_desviacion_m,
		"velocidad_media_m_s": velocidad_media_m_s,
		"velocidad_desviacion_m_s": velocidad_desviacion_m_s,
		"angulo_medio_grados": angulo_medio_grados,
		"solape_medio_pct": solape_medio_pct,
		"arranques_sobre_pieza": arranques_sobre_pieza,
		"paradas_sobre_pieza": paradas_sobre_pieza,
		"pintura_emitida_ml": pintura_emitida_ml,
		"pintura_depositada_ml": pintura_depositada_ml,
		"eficiencia_transferencia": eficiencia_transferencia,
		"defectos": lista_defectos,
		"recomendaciones": Array(recomendaciones),
	}
