class_name PantallaRecuperando
extends VBoxContainer
## Mientras se rehace un intento recuperado (GestorSesion.ESTADO_RECUPERANDO).

var barra: ProgressBar = null


func _init() -> void:
	add_theme_constant_override("separation", 24)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_CENTER
	var titulo := ComponentesUI.etiqueta("Recuperando el intento…", "Titulo")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titulo)
	barra = ProgressBar.new()
	barra.min_value = 0.0
	barra.max_value = 1.0
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(600.0, 16.0)
	barra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(barra)
	var texto := ComponentesUI.etiqueta(
		"Se vuelve a poner en la pieza la pintura que había. No sueltes la pistola: al acabar, sigue pintando donde lo dejaste.",
		"Secundario", true)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(texto)
	GestorSesion.recuperacion_progreso.connect(_al_avanzar)


func _al_avanzar(hechas: int, total: int) -> void:
	barra.value = float(hechas) / total if total > 0 else 1.0
