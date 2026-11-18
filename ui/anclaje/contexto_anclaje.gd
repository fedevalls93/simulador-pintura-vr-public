class_name ContextoAnclaje
extends RefCounted
## Lo que el anclaje necesita saber de la cabina y del alumno para colocar un panel en una pared.
## Son datos, no nodos: quien monta la escena (InterfazSesion, Portada) los rellena con lo que le
## dice la cabina (booth/) y los ajustes del jugador.

## Caja interior de la cabina (global).
var interior: AABB = AABB()
## Dónde empieza el alumno: en el suelo, con su −Z mirando hacia la pieza (Cabina.obtener_punto_alumno()).
var pie: Transform3D = Transform3D.IDENTITY
## Altura de los ojos del alumno de pie (m).
var altura_ojos_m: float = 1.6
## Hasta dónde sube la pared recta (m): por encima, el techo se dobla en chaflán.
var altura_pared_m: float = 2.2
## true con las gafas puestas; false en modo escritorio.
var con_gafas: bool = false
## La cabeza del alumno ahora (gafas o cámara de escritorio): Callable -> Node3D (o null).
var cabeza: Callable = Callable()


## Los ojos del alumno de pie en su sitio de la cabina (la referencia para tamaños y legibilidad).
func ojos() -> Vector3:
	return pie.origin + Vector3.UP * altura_ojos_m


## La cabeza de ahora, o null.
func cabeza_actual() -> Node3D:
	if cabeza.is_valid():
		var nodo: Variant = cabeza.call()
		if nodo is Node3D and is_instance_valid(nodo) and (nodo as Node3D).is_inside_tree():
			return nodo as Node3D
	return null
