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

## Muestras de la pistola ordenadas por tiempo (las usa la evaluación).
var muestras: Array[TelemetriaPistola] = []
## Lo mismo grabado por columnas mientras se pinta (RegistroSesion): añadir una muestra
## no crea objetos ni copia nada. con_muestras() la pasa a "muestras" (en el hilo de la
## evaluación). null si las muestras se dieron directamente (tests).
var grabacion: GrabacionTelemetria = null
## Nivel de dificultad de la práctica (data/dificultad/): id y nombre. Vacío = medio.
var dificultad_id: String = ""
var dificultad_nombre: String = ""
## Equipo con el que se pintó: boquilla (mm; 0 = la de la ficha de la pistola).
var boquilla_mm: float = 0.0
## Presión de aire media con la que se pintó (bar; la mide paint/ y viaja en el mapa de
## espesor). 0 = la de data/ajustes_pintura/. Sirve para calcular la velocidad correcta.
var presion_bar: float = 0.0
## Lo que cuesta una práctica real (data/ahorro/), para el resumen de ahorro. null = el de
## por defecto. Lo carga RegistroSesion en el hilo principal: cargar un recurso dentro del
## hilo de la evaluación dejaba un objeto sin liberar al cerrar el programa.
var parametros_ahorro: ParametrosAhorro = null
## Ajustes de pintura y de pistola de data/, para calcular la velocidad correcta. null = los de
## por defecto. Los carga RegistroSesion en el hilo principal (por lo mismo que parametros_ahorro).
var ajustes_pintura: AjustesPintura = null
var ajustes_pistola: AjustesPistola = null
## La rutina de preparación de este intento (EstadoRutina, core/tipos/): la mezcla del alumno, su viscosidad y lo que ha medido,
## con la ficha del producto ya copiada (en el hilo de la evaluación no se cargan fichas). null = no hay (los tests): como si no se
## hubiera pedido. Es una copia: el intento siguiente no la cambia.
var rutina: EstadoRutina = null
## Pintura que salió por la boquilla según paint/ (ml). Negativo = desconocido:
## se calcula integrando el caudal de la telemetría.
var volumen_emitido_ml: float = -1.0
## Pintura que llegó a la pieza según paint/ (ml). Solo se usa si el mapa no
## tiene tamaño real; si lo tiene, manda el mapa (única fuente de verdad).
var volumen_depositado_ml: float = -1.0


## Copia con "muestras" rellenas desde la grabación por columnas (si hace falta). Solo
## datos: se llama en el hilo de la evaluación, y las muestras creadas se liberan allí
## al acabar (crear y liberar decenas de miles de objetos en el hilo principal eran
## tirones de decenas de ms al empezar la práctica siguiente).
func con_muestras() -> DatosSesionEvaluacion:
	if grabacion == null or not muestras.is_empty():
		return self
	var copia := copiar()
	copia.grabacion = null
	copia.muestras = grabacion.a_muestras()
	return copia


## Copia de los datos (las fichas y los criterios son los mismos objetos; las muestras, las mismas).
func copiar() -> DatosSesionEvaluacion:
	var copia := DatosSesionEvaluacion.new()
	copia.id_sesion = id_sesion
	copia.alumno = alumno
	copia.intento = intento
	copia.fecha_iso = fecha_iso
	copia.modo = modo
	copia.pieza = pieza
	copia.producto = producto
	copia.pistola = pistola
	copia.criterios = criterios
	copia.volumen_emitido_ml = volumen_emitido_ml
	copia.volumen_depositado_ml = volumen_depositado_ml
	copia.dificultad_id = dificultad_id
	copia.dificultad_nombre = dificultad_nombre
	copia.boquilla_mm = boquilla_mm
	copia.parametros_ahorro = parametros_ahorro
	copia.presion_bar = presion_bar
	copia.ajustes_pintura = ajustes_pintura
	copia.ajustes_pistola = ajustes_pistola
	copia.rutina = rutina
	copia.muestras = muestras
	copia.grabacion = grabacion
	return copia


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
