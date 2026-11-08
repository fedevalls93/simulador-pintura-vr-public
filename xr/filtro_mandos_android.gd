class_name FiltroMandosAndroid
extends RefCounted
## En las Pico (Android), el sistema presenta cada mando también como un mando de juegos
## (gamepad), además de por OpenXR. Godot recibe entonces los botones dos veces: por
## OpenXR (los que usa el simulador, data/controles/) y como botones de gamepad.
##
## Los botones propios de Pico (menú, sistema…) Godot los traduce a números de botón de
## gamepad que no existen (p. ej. 734 = código de tecla de Android − 188 + 20, la regla
## de Godot para botones que no conoce) y el motor escribe
##     ERROR: Index (int)p_button = 734 is out of bounds ((int)JoyButton::MAX = 128)
## en core/input/input.cpp y descarta el evento. Eso pasa dentro del motor, antes de
## que el simulador vea nada: no se puede quitar desde aquí, y no hace daño.
##
## Lo que sí se evita aquí:
##   - que los botones de gamepad que Godot sí entiende (A, B, gatillos…) hagan algo por
##     segunda vez: se quitan de todas las acciones de entrada de Godot (ui_accept,
##     ui_cancel, flechas…), que si no moverían el foco de los menús o pulsarían botones;
##   - que el error asuste: el registro de errores lo reconoce y escribe una vez de dónde
##     viene (RegistroErrores.CONOCIDOS) y no lo cuenta como error;
##   - y escribe en el registro qué mandos de juego ve Android, para saber cuál es.
## Detalle para Fede: docs/controles.md («Error del botón 734»).

static var _aplicado := false


## Lo llaman los rigs al arrancar (una vez por programa). En Android, o si se pide.
static func aplicar(forzar: bool = false) -> void:
	if _aplicado or not (forzar or OS.has_feature("android")):
		return
	_aplicado = true
	var quitados := quitar_gamepad_de_acciones()
	print("[controles] Mandos de juego (gamepad) que ve el sistema: %s. Se ignoran: los mandos van por OpenXR (%d asignaciones de gamepad quitadas de las acciones de Godot)." % [
		", ".join(nombres_conectados()) if not nombres_conectados().is_empty() else "ninguno", quitados])
	if not Input.joy_connection_changed.is_connected(_al_conectar):
		Input.joy_connection_changed.connect(_al_conectar)


## Quita los eventos de gamepad (botones y ejes) de todas las acciones del InputMap.
## Devuelve cuántos ha quitado.
static func quitar_gamepad_de_acciones() -> int:
	var quitados := 0
	for accion: StringName in InputMap.get_actions():
		for evento: InputEvent in InputMap.action_get_events(accion):
			if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
				InputMap.action_erase_event(accion, evento)
				quitados += 1
	return quitados


static func nombres_conectados() -> PackedStringArray:
	var nombres := PackedStringArray()
	for dispositivo in Input.get_connected_joypads():
		nombres.append("«%s»" % Input.get_joy_name(dispositivo))
	return nombres


static func _al_conectar(dispositivo: int, conectado: bool) -> void:
	if conectado:
		print("[controles] El sistema presenta un mando de juegos: «%s» (se ignora; los mandos van por OpenXR)." % \
				Input.get_joy_name(dispositivo))
