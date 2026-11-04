class_name PunteroRaton
extends Node
## Puntero de escritorio: el ratón maneja los paneles 3D a través de la cámara activa.
##
## Clic izquierdo = pulsar, rueda = desplazar, y el teclado escribe en el campo de
## texto que tenga el foco. Cuando el ratón está sobre un panel, el evento se
## marca como usado para que no llegue a la pistola (gun/ / xr/).

var puntero := PunteroMenu.new()


func _input(evento: InputEvent) -> void:
	if evento is InputEventMouse:
		var camara := get_viewport().get_camera_3d()
		if camara == null:
			return
		var posicion: Vector2 = (evento as InputEventMouse).position
		puntero.actualizar(get_tree(), camara.project_ray_origin(posicion), camara.project_ray_normal(posicion))
		if evento is InputEventMouseButton:
			var boton := evento as InputEventMouseButton
			var usado := false
			match boton.button_index:
				MOUSE_BUTTON_LEFT:
					usado = puntero.pulsar(boton.pressed)
				MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
					if boton.pressed:
						usado = puntero.rueda(boton.button_index == MOUSE_BUTTON_WHEEL_UP)
					else:
						usado = puntero.panel != null
			if usado:
				get_viewport().set_input_as_handled()
	elif evento is InputEventKey:
		for nodo in get_tree().get_nodes_in_group(PanelMenu3D.GRUPO):
			var panel := nodo as PanelMenu3D
			if panel != null and panel.is_visible_in_tree() and panel.enviar_tecla(evento):
				get_viewport().set_input_as_handled()
				return
