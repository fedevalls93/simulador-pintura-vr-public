class_name PantallaCuentaAtras
extends VBoxContainer
## Cuenta atrás antes de pintar (3, 2, 1). En aprendizaje recuerda las zonas críticas.
## Si llega a 0 y la pieza aún se está preparando (GestorSesion.esperando_preparacion),
## lo dice hasta que se puede empezar.

var numero: Label = null
var aviso_preparando: Label = null


func _init() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_CENTER
	var rotulo := ComponentesUI.etiqueta("PREPÁRATE · %s" % String(GestorSesion.modo).to_upper(), "Rotulo")
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(rotulo)
	numero = ComponentesUI.etiqueta(str(ceili(GestorSesion.segundos_restantes_cuenta_atras())), "Enorme")
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	numero.add_theme_color_override("font_color", TemaIndustrial.ACENTO)
	numero.add_theme_font_size_override("font_size", 260)
	add_child(numero)
	aviso_preparando = ComponentesUI.etiqueta("Preparando la pieza…", "Subtitulo")
	aviso_preparando.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(aviso_preparando)
	_al_actualizar(ceili(GestorSesion.segundos_restantes_cuenta_atras()))
	var consejo := "Empieza y termina cada pasada fuera de la pieza."
	if GestorSesion.ayudas_visuales_activas():
		consejo += " Las zonas críticas están marcadas en color."
	else:
		consejo += " Modo examen: sin ayudas."
	var texto := ComponentesUI.etiqueta(consejo, "Subtitulo", true)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(texto)
	add_child(ComponentesUI.separador_vertical(20.0))
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	var cancelar := ComponentesUI.boton("Cancelar", "BotonPeligro")
	cancelar.custom_minimum_size.x = 260.0
	cancelar.pressed.connect(func() -> void: GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA))
	fila.add_child(cancelar)
	add_child(fila)
	GestorSesion.cuenta_atras_actualizada.connect(_al_actualizar)


func _al_actualizar(segundos: int) -> void:
	var preparando := segundos <= 0 and GestorSesion.esperando_preparacion()
	numero.text = "…" if preparando else str(segundos)
	aviso_preparando.visible = preparando
