class_name AgarrePanel
extends RefCounted
## Coger un panel flotante con el grip del mando libre (o la rueda pulsada en
## escritorio) y llevarlo pegado a la mano hasta soltarlo, sin que salte: guarda dónde
## estaba el panel respecto a la mano al cogerlo. Sin nodos propios: se prueba en headless.

var panel: PanelMenu3D = null
var _desfase := Transform3D.IDENTITY


## Empieza a llevar el panel. mano: transformación global de la mano (o del rayo del ratón).
func coger(nuevo: PanelMenu3D, mano: Transform3D) -> bool:
	if nuevo == null or not nuevo.agarrable:
		return false
	panel = nuevo
	_desfase = mano.affine_inverse() * nuevo.global_transform
	return true


## La mano se ha movido: el panel la sigue.
func mover(mano: Transform3D) -> void:
	if panel != null and is_instance_valid(panel):
		panel.global_transform = mano * _desfase


## Suelta el panel. Devuelve el que se llevaba (null si ninguno).
func soltar() -> PanelMenu3D:
	var suelto := panel
	panel = null
	return suelto


func llevando() -> bool:
	return panel != null and is_instance_valid(panel)


## Transformación de "mano" para el ratón: en la cámara, mirando por el rayo del cursor.
static func mano_del_raton(camara: Camera3D, cursor: Vector2) -> Transform3D:
	var origen := camara.project_ray_origin(cursor)
	var direccion := camara.project_ray_normal(cursor)
	return Transform3D(Basis.looking_at(direccion, Vector3.UP), origen)
