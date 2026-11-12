class_name ListaCompleta
extends ScrollContainer
## Lista que se enseña entera: pide tanto alto como su contenido, así que el panel la reparte
## sin tener que desplazarla. Sigue siendo un ScrollContainer como red de seguridad: si un día
## el contenido no cupiera (más piezas o productos en data/), se desplaza en lugar de cortarse,
## y tools/comprobar_menus.sh (y tools/check.sh) fallan diciendo cuánto alto falta.
## (El alto mínimo se copia del contenido: un ScrollContainer normal no lo pide.)


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	child_entered_tree.connect(_al_entrar_hijo)


func _al_entrar_hijo(hijo: Node) -> void:
	var control := hijo as Control
	if control == null or control is ScrollBar:
		return
	control.minimum_size_changed.connect(_copiar_alto.bind(control))
	_copiar_alto.call_deferred(control)


func _copiar_alto(control: Control) -> void:
	if is_instance_valid(control) and control.get_parent() == self:
		custom_minimum_size.y = control.get_combined_minimum_size().y
