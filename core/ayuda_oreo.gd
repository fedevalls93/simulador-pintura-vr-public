class_name AyudaOreo
extends RefCounted
## Ayuda de oreo del modo aprendizaje: mientras la mano anterior siga húmeda, avisa «espera X min
## antes de repasar», con el tiempo de oreo de la ficha del producto (FichaProducto.tiempo_oreo_s).
## Lógica pura: GestorSesion la alimenta con el tiempo y con cada muestra en la que sale pintura.
##
## La mano anterior ha terminado cuando pasa separacion_manos_s sin salir pintura (el mismo tiempo con
## el que paint/ separa una mano de otra: AjustesPintura.separacion_manos_s) y sigue húmeda hasta que
## pasa el oreo desde la última pintura. El tiempo es el de la práctica más lo que se salta con
## «Dejar secar» (adelantar); en pausa no corre. Mientras se está pintando una mano no avisa.
##
## Es una ayuda, no una nota: lo que cuenta es la pintura (evaluation/ da el descuelgue y su causa).

## Oreo del producto (s).
var oreo_s: float = 0.0
## Tiempo sin pintura (s) a partir del cual la mano anterior se da por terminada.
var separacion_manos_s: float = 0.0

## Segundos desde la última pintura; INF = todavía no ha salido pintura.
var _sin_pintura_s: float = INF


func _init(oreo_s_: float = 0.0, separacion_manos_s_: float = 0.0) -> void:
	oreo_s = oreo_s_
	separacion_manos_s = separacion_manos_s_


## Sale pintura hacia la pieza.
func registrar_pintura() -> void:
	_sin_pintura_s = 0.0


## Pasa el tiempo (s), real o saltado con «Dejar secar».
func avanzar(segundos: float) -> void:
	if segundos > 0.0 and _sin_pintura_s != INF:
		_sin_pintura_s += segundos


## true si la mano anterior ya ha terminado y todavía no ha oreado.
func mano_anterior_humeda() -> bool:
	return oreo_s > 0.0 and _sin_pintura_s >= separacion_manos_s and _sin_pintura_s < oreo_s


## «Mano húmeda: espera 10 min antes de repasar.» Vacío si no hay nada que esperar.
func texto() -> String:
	if not mano_anterior_humeda():
		return ""
	return "Mano húmeda: espera %s antes de repasar." % VentanaRepintado.texto_tiempo(oreo_s)
