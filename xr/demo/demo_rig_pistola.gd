extends Node3D
## Escena de prueba de xr/ + gun/: rig, pistola y un panel donde apuntar.
##
## Sirve para probar la pistola mientras core/ no monte la escena principal.
## Hace de gestor de sesión provisional: al arrancar emite
## EventBus.sesion_iniciada (con las fichas por defecto de data/) y con la
## tecla G termina la sesión, guarda la telemetría grabada en un CSV y empieza
## otra. Cuando exista GestorSesion (core/) esta escena seguirá valiendo como
## banco de pruebas, pero la sesión la llevará él.
##
## Se abre en Godot y se ejecuta con F6 ("Ejecutar escena actual").

const ID_PIEZA := "panel_plano"
const ID_PISTOLA := "hvlp_gravedad_1_3"

@onready var _rig: RigAlumno = $Rig
@onready var _pistola: Pistola = $Pistola

var _id_sesion: String = ""


func _ready() -> void:
	_rig.sujetar_herramienta(_pistola)
	_pistola.establecer_fuente_entrada(_rig)
	_empezar_sesion()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).physical_keycode == KEY_G:
		_terminar_y_guardar()
		_empezar_sesion()


func _empezar_sesion() -> void:
	var pieza := Fichas.pieza(ID_PIEZA)
	var producto := Fichas.producto(pieza.producto_id) if pieza != null else null
	var ficha_pistola := Fichas.pistola(ID_PISTOLA)
	_id_sesion = "demo_%s" % Time.get_datetime_string_from_system().replace(":", "-")
	EventBus.sesion_iniciada.emit(_id_sesion, pieza, producto, ficha_pistola)
	print("[demo] Sesión %s empezada. Pulsa G para guardar la telemetría." % _id_sesion)


func _terminar_y_guardar() -> void:
	EventBus.sesion_terminada.emit(_id_sesion, &"completada")
	var grabacion := _pistola.obtener_grabacion()
	var ruta := "user://telemetria_%s.csv" % _id_sesion
	var error := grabacion.guardar_csv(ruta)
	if error == OK:
		print("[demo] %d muestras (%.1f s) guardadas en %s" % [
				grabacion.tamano(), grabacion.duracion_s(), ProjectSettings.globalize_path(ruta)])
	else:
		push_error("[demo] No se pudo guardar %s (error %d)." % [ruta, error])
