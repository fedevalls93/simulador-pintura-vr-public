extends PasoAsistente
## Paso «Preparación»: dos botones grandes. «Mezclar en la mesa» (la mesa de preparación: mezclar, medir la viscosidad, llenar la pistola,
## purgarla, la prueba de abanico y el trapo antiestático, con las manos) o «Ya preparada» (sin pasar por la mesa: la pintura sale como pide
## la ficha, la pistola llena, limpia y purgada y la pieza limpia y antiestática). Sale elegido lo que eligió el alumno la última vez
## (EleccionPractica.preparacion, que se recuerda con lo demás). Los textos, en data/asistente/.

## Preparación ("mesa" / "preparada") -> botón.
var botones: Dictionary = {}
var _grupo := ButtonGroup.new()


func construir() -> void:
	var rejilla := ComponentesUI.rejilla(2, 18)
	for preparacion: String in EleccionPractica.PREPARACIONES:
		var b := ComponentesUI.opcion(texto("preparacion_%s" % preparacion), texto("preparacion_%s_detalle" % preparacion), _grupo)
		b.name = "Preparacion_%s" % preparacion
		b.pressed.connect(_elegir.bind(preparacion))
		b.set_pressed_no_signal(preparacion == eleccion.preparacion)
		botones[preparacion] = b
		rejilla.add_child(b)
	add_child(rejilla)


func listo() -> bool:
	return eleccion.preparacion_lista()


func _elegir(preparacion: String) -> void:
	eleccion.elegir_preparacion(preparacion)
	avisar_cambio()
