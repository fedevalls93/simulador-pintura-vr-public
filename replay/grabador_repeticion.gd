class_name GrabadorRepeticion
extends RefCounted
## Va llenando la GrabacionRepeticion de la práctica en curso con lo que pasa
## por el EventBus (se lo pasa el nodo Repeticion; aquí no hay nodos, así se
## prueba sin escena).
##
##   iniciar()    al empezar la práctica (EventBus.sesion_iniciada)
##   anadir()     cada muestra de la pistola (EventBus.telemetria_pistola_actualizada)
##   anadir_secado()  cada «Dejar secar» (EventBus.secado_adelantado)
##   terminar()   al acabar (EventBus.sesion_terminada). Si se completa, pasa a ser
##                la `ultima`; si se cancela, se descarta (no habrá informe).
##   al_evaluar() cuando llega la nota (EventBus.evaluacion_lista): le añade los
##                defectos con su momento.
##
## Se graban exactamente las mismas muestras que recibe paint/ para pintar,
## así que al reproducirlas la pintura sale igual.

## Grabación de la práctica en curso (null si no hay ninguna).
var actual: GrabacionRepeticion = null
## Última práctica completada (null si no hay ninguna).
var ultima: GrabacionRepeticion = null

var _grabando: bool = false


func esta_grabando() -> bool:
	return _grabando


func iniciar(id_sesion: String, pieza: FichaPieza, producto: FichaProducto, pistola: FichaPistola,
		alumno: String = "", modo: String = "") -> void:
	actual = GrabacionRepeticion.new()
	actual.id_sesion = id_sesion
	actual.pieza_id = pieza.id if pieza != null else ""
	actual.producto_id = producto.id if producto != null else ""
	actual.pistola_id = pistola.id if pistola != null else ""
	actual.alumno = alumno
	actual.modo = modo
	_grabando = true


## Añade una muestra de la pistola (solo mientras se graba). Una muestra con un
## tiempo anterior al de la última no puede reproducirse y se ignora.
func anadir(muestra: TelemetriaPistola) -> void:
	if not _grabando or muestra == null:
		return
	if muestra.tiempo_s < actual.telemetria.ultimo_tiempo_s():
		push_warning("GrabadorRepeticion: muestra fuera de orden (%.3f s); no se graba." % muestra.tiempo_s)
		return
	actual.telemetria.anadir(muestra)


## «Dejar secar» (EventBus.secado_adelantado): se apunta tras la última muestra grabada.
func anadir_secado(segundos: float) -> void:
	if not _grabando or segundos <= 0.0:
		return
	actual.secados.append(Vector2(actual.tamano(), segundos))


## Dónde está la malla pintable de la pieza (coordenadas globales).
func fijar_transformacion_pieza(transformacion: Transform3D) -> void:
	if actual == null:
		return
	actual.transformacion_pieza = transformacion
	actual.tiene_transformacion_pieza = true


## Fin de la práctica. Devuelve la grabación si se ha completado (null si se canceló
## o no era la práctica que se estaba grabando).
func terminar(id_sesion: String, motivo: StringName, fecha_iso: String = "") -> GrabacionRepeticion:
	if actual == null or id_sesion != actual.id_sesion:
		return null
	_grabando = false
	var grabacion := actual
	actual = null
	if motivo != &"completada":
		return null
	grabacion.fecha_iso = fecha_iso if not fecha_iso.is_empty() else Time.get_datetime_string_from_system()
	ultima = grabacion
	return grabacion


## Ha llegado la nota: si es de la última práctica, le añade los defectos.
## Devuelve la grabación (null si el resultado es de otra práctica).
func al_evaluar(resultado: ResultadoEvaluacion) -> GrabacionRepeticion:
	if resultado == null or ultima == null or resultado.id_sesion != ultima.id_sesion:
		return null
	ultima.anadir_resultado(resultado)
	return ultima
