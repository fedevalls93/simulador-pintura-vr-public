class_name RegistroPasosAsistente
extends RefCounted
## Qué pantalla (PasoAsistente) dibuja cada id de paso de data/asistente/. Para un paso nuevo: su script aquí y
## su id en la lista «pasos» de la ficha del asistente.

const PASOS := {
	"nombre": preload("res://ui/asistente/pasos/paso_nombre.gd"),
	"dificultad": preload("res://ui/asistente/pasos/paso_dificultad.gd"),
	"pieza": preload("res://ui/asistente/pasos/paso_pieza.gd"),
	"pintura": preload("res://ui/asistente/pasos/paso_pintura.gd"),
	"producto": preload("res://ui/asistente/pasos/paso_producto.gd"),
	"equipo": preload("res://ui/asistente/pasos/paso_equipo.gd"),
	"preparacion": preload("res://ui/asistente/pasos/paso_preparacion.gd"),
	"resumen": preload("res://ui/asistente/pasos/paso_resumen.gd"),
}


static func ids() -> PackedStringArray:
	return PackedStringArray(PASOS.keys())


static func crear(id: String) -> PasoAsistente:
	if not PASOS.has(id):
		push_error("RegistroPasosAsistente: no hay pantalla para el paso «%s»." % id)
		return null
	return (PASOS[id] as GDScript).new() as PasoAsistente
