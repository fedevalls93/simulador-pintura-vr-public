extends GutTest
## Error del botón 734 en las Pico (xr/filtro_mandos_android.gd): Android presenta los
## mandos también como gamepad. Sin gafas se comprueba que los botones de gamepad se
## quitan de las acciones de Godot (no pueden pulsar nada por segunda vez) y que la
## portada no cuenta un botón de gamepad como pulsación.

const ACCION := &"prueba_filtro_gamepad"


func after_each() -> void:
	if InputMap.has_action(ACCION):
		InputMap.erase_action(ACCION)


func test_quita_los_botones_y_ejes_de_gamepad_de_las_acciones() -> void:
	InputMap.add_action(ACCION)
	var boton := InputEventJoypadButton.new()
	boton.button_index = JOY_BUTTON_A
	var eje := InputEventJoypadMotion.new()
	eje.axis = JOY_AXIS_LEFT_X
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_ENTER
	for evento: InputEvent in [boton, eje, tecla]:
		InputMap.action_add_event(ACCION, evento)
	var antes := 0
	for accion: StringName in InputMap.get_actions():
		for evento: InputEvent in InputMap.action_get_events(accion):
			if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
				antes += 1
	var quitados := FiltroMandosAndroid.quitar_gamepad_de_acciones()
	assert_eq(quitados, antes, "quita todos los de gamepad (también los de ui_accept, ui_cancel…)")
	var quedan := InputMap.action_get_events(ACCION)
	assert_eq(quedan.size(), 1, "la tecla se queda")
	assert_true(quedan[0] is InputEventKey)
	assert_false(InputMap.action_has_event(&"ui_accept", boton), "el botón A del gamepad ya no acepta en los menús")
	# Se restauran las acciones de Godot para los demás tests.
	InputMap.load_from_project_settings()


func test_la_portada_no_cuenta_un_boton_de_gamepad() -> void:
	var rig := RigPortada.new()
	add_child_autofree(rig)
	await wait_process_frames(1)
	watch_signals(rig)
	var boton := InputEventJoypadButton.new()
	boton.button_index = JOY_BUTTON_A
	boton.pressed = true
	rig._unhandled_input(boton)
	assert_signal_not_emitted(rig, "boton_pulsado", "en las Pico ya avisa OpenXR: contaría dos veces")
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_ENTER
	tecla.pressed = true
	rig._unhandled_input(tecla)
	assert_signal_emitted(rig, "boton_pulsado")
