class_name ConfiguracionSesion
extends Resource
## Ajustes del flujo de una práctica (cuenta atrás, caballete, historial, cambio
## de alumno y robustez).
##
## Valores reales en res://data/sesion/por_defecto.tres. Los usa GestorSesion.

## Identificador; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Pistola que se usa en las prácticas (id de data/pistolas/).
@export var pistola_id: String = ""
## Nivel de dificultad con el que empieza el menú (id de data/dificultad/).
@export var dificultad_por_defecto: String = "facil"
## Nivel de dificultad con el que se evalúa siempre el tutorial (id de data/dificultad/).
@export var dificultad_tutorial: String = "facil"

@export_group("Panel de cobertura en directo (VR, mientras se pinta)")
## Se enseña en aprendizaje (nunca en examen ni en el tutorial).
@export var panel_cobertura: bool = true
## Cada cuántos segundos se lee el mapa (lectura pequeña, sin parar la imagen).
@export var intervalo_panel_cobertura_s: float = 1.5
## Lado del mapa reducido que se lee para el panel (texels).
@export var lado_mapa_panel_cobertura: int = 96

@export_group("Tiempos (s)")
## Cuenta atrás antes de empezar a pintar. 0 = sin cuenta atrás.
@export var segundos_cuenta_atras: float = 0.0
## Tiempo máximo pintando. 0 = sin límite (el alumno pulsa "Terminar").
@export var duracion_maxima_s: float = 0.0
## Cuánto se espera al resultado de evaluation/ antes de mostrar la pantalla sin nota.
@export var segundos_max_espera_evaluacion: float = 0.0
## Si al acabar la cuenta atrás paint/ aún prepara la pieza, cuánto se espera como
## mucho (la imagen no se para). Pasado ese tiempo se empieza igual y la pieza se
## termina de preparar parando la imagen. Sin cuenta atrás no se espera nada.
@export var segundos_max_espera_preparacion: float = 30.0
## En resultados, cada cuántos segundos se alterna acabado / mapa de espesor. 0 = no alternar.
@export var segundos_alternar_vista: float = 0.0

@export_group("Caballete (m)")
## Rango de altura del centro de la pieza que el alumno puede elegir.
@export var altura_soporte_min_m: float = 0.0
@export var altura_soporte_max_m: float = 0.0
## Altura si la ficha de la pieza no indica la suya.
@export var altura_soporte_defecto_m: float = 0.0
## Cuánto sube o baja cada pulsación de los botones de altura.
@export var paso_altura_m: float = 0.0

@export_group("Historial")
## Fichero JSON con el historial de intentos (user:// = carpeta de datos del usuario).
@export var ruta_historial: String = ""
## Fichero JSON con la lista de nombres del asistente de la práctica y lo último que eligió cada uno (ListaJugadores).
@export var ruta_jugadores: String = "user://jugadores/jugadores.json"
## Intentos que se guardan como máximo (se borran los más antiguos).
@export var max_intentos_historial: int = 0

@export_group("Cambio de alumno")
## Práctica rápida: al pulsar «Siguiente alumno» se mantienen la pieza, el producto
## y el modo y solo se pide el nombre. Al arrancar se recuerdan los del último intento.
@export var practica_rapida: bool = true

@export_group("Rutina de preparación")
## La mesa de preparación (fase 3d): mezclar y medir la viscosidad con las manos, antes de pintar. Con false, nada de
## eso existe: el equipo sale preparado como dice la ficha (útil para probar o si hay un puesto sin sitio para la mesa).
## La práctica rápida, el modo feria y el tutorial no la piden nunca, con esto activado o no.
@export var rutina_fisica_activa: bool = false

@export_group("Robustez")
## Carpeta del guardado automático del intento en curso (para recuperarlo si el
## programa se cierra de golpe).
@export var carpeta_recuperacion: String = "user://recuperacion"
## Cada cuántos segundos se guarda el intento en curso.
@export var intervalo_guardado_s: float = 1.0
## Al recuperar un intento, muestras de telemetría que se repiten como máximo en
## cada frame (además del límite de milisegundos del preset de calidad).
@export var muestras_por_frame_recuperacion: int = 60
## Pausar la práctica si se quitan las gafas o el mando de la pistola pierde la
## señal (batería, fuera de la vista de las cámaras).
@export var pausa_automatica: bool = true
## Segundos que el mando de la pistola puede estar sin señal antes de pausar
## (evita pausas por cortes de un instante).
@export var segundos_gracia_mando: float = 0.5


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if pistola_id.is_empty():
		errores.append("Falta pistola_id.")
	if segundos_cuenta_atras < 0.0 or duracion_maxima_s < 0.0 or segundos_alternar_vista < 0.0:
		errores.append("Los tiempos no pueden ser negativos.")
	if segundos_max_espera_preparacion < 0.0:
		errores.append("segundos_max_espera_preparacion no puede ser negativo.")
	if segundos_max_espera_evaluacion <= 0.0:
		errores.append("La espera máxima de evaluación debe ser mayor que 0.")
	if not (0.0 < altura_soporte_min_m and altura_soporte_min_m <= altura_soporte_defecto_m
			and altura_soporte_defecto_m <= altura_soporte_max_m):
		errores.append("Caballete: debe cumplirse 0 < mínima ≤ por defecto ≤ máxima.")
	if paso_altura_m <= 0.0:
		errores.append("El paso de altura debe ser mayor que 0.")
	if ruta_historial.is_empty():
		errores.append("Falta ruta_historial.")
	if max_intentos_historial <= 0:
		errores.append("max_intentos_historial debe ser mayor que 0.")
	if carpeta_recuperacion.is_empty():
		errores.append("Falta carpeta_recuperacion.")
	if intervalo_guardado_s <= 0.0:
		errores.append("intervalo_guardado_s debe ser mayor que 0.")
	if muestras_por_frame_recuperacion <= 0:
		errores.append("muestras_por_frame_recuperacion debe ser mayor que 0.")
	if segundos_gracia_mando < 0.0:
		errores.append("segundos_gracia_mando no puede ser negativo.")
	if dificultad_por_defecto.is_empty():
		errores.append("Falta dificultad_por_defecto.")
	if dificultad_tutorial.is_empty():
		errores.append("Falta dificultad_tutorial.")
	if intervalo_panel_cobertura_s <= 0.0 or lado_mapa_panel_cobertura < 8:
		errores.append("Panel de cobertura: intervalo > 0 y lado del mapa ≥ 8.")
	return errores
