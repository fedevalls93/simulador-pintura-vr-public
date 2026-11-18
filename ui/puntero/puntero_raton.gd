class_name PunteroRaton
extends Node
## Puntero de escritorio: el ratón maneja los paneles 3D a través de la cámara activa.
##
## Clic izquierdo = pulsar, rueda = desplazar, doble clic de la rueda pulsada = devolver el panel a
## la pared, y el teclado escribe en el campo de texto que tenga el foco. Cuando el ratón está sobre un panel, el evento se
## marca como usado para que no llegue a la pistola (gun/ / xr/), y la señal
## apuntando_a_panel_cambiado avisa para que la pistola no pinte mientras tanto
## (core/principal la conecta con RigAlumno.establecer_gatillo_bloqueado).

## El ratón entra en un panel de menú (true) o sale de él (false).
signal apuntando_a_panel_cambiado(apuntando: bool)

var puntero := PunteroMenu.new()

var _apuntando := false
## true si el último clic izquierdo empezó sobre un panel: su "soltar" también es
## del panel. Si empezó fuera (pintando), el soltar es de la pistola aunque acabe encima.
var _clic_en_panel := false


func apunta_a_panel() -> bool:
	return _apuntando


func _input(evento: InputEvent) -> void:
	if evento is InputEventMouse:
		var camara := get_viewport().get_camera_3d()
		if camara == null:
			return
		var posicion: Vector2 = (evento as InputEventMouse).position
		puntero.actualizar(get_tree(), camara.project_ray_origin(posicion), camara.project_ray_normal(posicion))
		_avisar_si_cambia(not puntero.impacto.is_empty())
		if evento is InputEventMouseButton:
			var boton := evento as InputEventMouseButton
			var usado := false
			match boton.button_index:
				MOUSE_BUTTON_LEFT:
					if boton.pressed:
						usado = puntero.pulsar(true)
						_clic_en_panel = usado
					else:
						if _clic_en_panel:
							puntero.pulsar(false)
							usado = true
						_clic_en_panel = false
				MOUSE_BUTTON_MIDDLE:
					# Doble clic de la rueda sobre un panel: lo devuelve a su sitio de la pared (AnclajePanel). La
					# rueda pulsada una vez lo coge: eso lo lleva quien monta la escena (acción «coger_panel»).
					if boton.pressed and boton.double_click and puntero.panel != null and puntero.panel.anclaje != null:
						puntero.panel.anclaje.volver_a_la_pared()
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


func _exit_tree() -> void:
	_avisar_si_cambia(false)


func _avisar_si_cambia(apuntando: bool) -> void:
	if apuntando != _apuntando:
		_apuntando = apuntando
		apuntando_a_panel_cambiado.emit(apuntando)
