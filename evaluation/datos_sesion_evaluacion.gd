class_name DatosSesionEvaluacion
extends RefCounted
## Todo lo que se sabe de una práctica terminada, salvo el mapa de espesor.
## Lo rellena RegistroSesion (escuchando EventBus) o un test con datos fabricados.

var id_sesion: String = ""
## Nombre del alumno tal como se escribió (se usa también para su carpeta de informes).
var alumno: String = ""
## Número de intento. 0 = el siguiente al último guardado en el histórico del alumno.
var intento: int = 0
## Fecha y hora ISO 8601. Vacía = ahora.
var fecha_iso: String = ""
## Modo de la práctica: "aprendizaje", "examen" o "tutorial" (los de GestorSesion).
## Vacío = desconocido (p. ej. en los tests que fabrican la sesión).
var modo: String = ""

var pieza: FichaPieza = null
var producto: FichaProducto = null
var pistola: FichaPistola = null
var criterios: CriteriosEvaluacion = null

## Muestras de la pistola ordenadas por tiempo.
var muestras: Array[TelemetriaPistola] = []
## Pintura que salió por la boquilla según paint/ (ml). Negativo = desconocido:
## se calcula integrando el caudal de la telemetría.
var volumen_emitido_ml: float = -1.0
## Pintura que llegó a la pieza según paint/ (ml). Solo se usa si el mapa no
## tiene tamaño real; si lo tiene, manda el mapa (única fuente de verdad).
var volumen_depositado_ml: float = -1.0


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if pieza == null:
		errores.append("Falta la ficha de la pieza.")
	if producto == null:
		errores.append("Falta la ficha del producto.")
	if pistola == null:
		errores.append("Falta la ficha de la pistola.")
	if criterios == null:
		errores.append("Faltan los criterios de evaluación.")
	for i in range(1, muestras.size()):
		if muestras[i].tiempo_s < muestras[i - 1].tiempo_s:
			errores.append("Las muestras de telemetría no están ordenadas por tiempo.")
			break
	return errores
