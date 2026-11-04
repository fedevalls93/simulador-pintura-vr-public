extends Node3D
## Escena de arranque.
##
## De momento solo detecta si hay gafas (OpenXR inicializado) o si se trabaja
## en modo escritorio. Cuando exista xr/, esta escena instanciará el rig, la
## cabina, la pieza y la pistola y les pasará el modo detectado.

## true si OpenXR arrancó con unas gafas conectadas.
var modo_vr: bool = false


func _ready() -> void:
	var interfaz_xr := XRServer.find_interface("OpenXR")
	modo_vr = interfaz_xr != null and interfaz_xr.is_initialized()
	if modo_vr:
		print("[principal] Gafas detectadas (OpenXR): modo VR.")
	else:
		print("[principal] Sin gafas: modo escritorio.")
