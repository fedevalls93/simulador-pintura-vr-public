class_name PantallaEvaluando
extends VBoxContainer
## Espera breve mientras evaluation/ calcula la nota.


func _init() -> void:
	add_theme_constant_override("separation", 24)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_CENTER
	var titulo := ComponentesUI.etiqueta("Calculando resultados…", "Titulo")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titulo)
	var barra := ProgressBar.new()
	barra.indeterminate = true
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(600.0, 16.0)
	barra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(barra)
	var texto := ComponentesUI.etiqueta("Se mide el espesor en toda la pieza y se revisa la técnica de cada pasada.", "Secundario", true)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(texto)
