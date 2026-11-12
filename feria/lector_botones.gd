class_name LectorBotones
extends RefCounted
## Lee qué botones de una combinación (CombinacionSalida) están apretados ahora: «izquierda:grip_click»
## en los mandos de las gafas o «tecla:F9» en el teclado del PC.


## Diccionario botón -> bool para los botones de la lista. Los mandos pueden ser null (sin gafas).
static func leer(botones: PackedStringArray, mando_izquierdo: XRController3D, mando_derecho: XRController3D) -> Dictionary:
	var apretados := {}
	for boton in botones:
		var partes := boton.split(":")
		if partes.size() != 2:
			continue
		var pulsado := false
		if partes[0] == "tecla":
			var tecla := OS.find_keycode_from_string(partes[1])
			pulsado = tecla != KEY_NONE and Input.is_key_pressed(tecla)
		else:
			var mando := mando_izquierdo if partes[0] == "izquierda" else mando_derecho
			pulsado = mando != null and is_instance_valid(mando) and mando.get_is_active() and mando.is_button_pressed(StringName(partes[1]))
		apretados[boton] = pulsado
	return apretados
