class_name AgarrePanel
extends RefCounted
## Coger un panel flotante con el grip del mando libre (o la rueda pulsada en escritorio) y llevarlo
## pegado a la mano hasta soltarlo, sin que salte: guarda dónde estaba el panel respecto a la mano al
## cogerlo (sin escala: la escala del panel la lleva `escala`, que el componente de anclaje cambia al
## soltarlo de la pared). Sin nodos propios: se prueba en headless. Lo usa AnclajePanel.

var panel: PanelMenu3D = null
## Dónde está el panel respecto a la mano (posición y giro, sin escala).
var desfase := Transform3D.IDENTITY
## Escala con la que se lleva el panel.
var escala := Vector3.ONE


## Empieza a llevar el panel. mano: transformación global de la mano (o del rayo del ratón).
func coger(nuevo: PanelMenu3D, mano: Transform3D) -> bool:
	if nuevo == null or not nuevo.agarrable:
		return false
	panel = nuevo
	var actual := nuevo.global_transform
	escala = actual.basis.get_scale()
	desfase = mano.affine_inverse() * Transform3D(actual.basis.orthonormalized(), actual.origin)
	return true


## Dónde estaría el panel con esa mano (con su escala).
func pose_con(mano: Transform3D) -> Transform3D:
	var pose := mano * desfase
	return Transform3D(pose.basis.orthonormalized().scaled(escala), pose.origin)


## La mano se ha movido: el panel la sigue.
func mover(mano: Transform3D) -> void:
	if panel != null and is_instance_valid(panel):
		panel.global_transform = pose_con(mano)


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
