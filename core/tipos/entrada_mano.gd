class_name EntradaMano
extends RefCounted
## Lo que se sabe de una mano en este fotograma: dónde está, cómo se mueve y cuánto aprieta el agarre y el
## gatillo. Es lo único que lee la rutina física (rutina/) de las manos, y es igual con gafas y sin ellas:
## con gafas la rellena cada mando (RigAlumno.entrada_mano), y en escritorio un adaptador que la fabrica con
## el ratón y el teclado (xr/manos_escritorio.gd). Así el mismo código decide el resultado con los dos
## manejos y los tests pueden alimentar gestos sintéticos sin gafas ni escena.

## Qué mano es (RigAlumno.MANO_DERECHA o MANO_IZQUIERDA).
var mano: StringName = &"derecha"
## false si no hay seguimiento (mando sin señal): la mano no coge ni suelta nada.
var activa: bool = true
## Posición y orientación de la mano en coordenadas globales (m).
var pose: Transform3D = Transform3D.IDENTITY
## Velocidad de la mano (m/s, global).
var velocidad: Vector3 = Vector3.ZERO
## Botón de agarre (squeeze), de 0 (suelto) a 1 (a fondo).
var agarre: float = 0.0
## Gatillo, de 0 (suelto) a 1 (a fondo).
var gatillo: float = 0.0
## Giro de la boquilla pedido en este fotograma (grados): solo lo rellena el adaptador del ratón (la rueda, con la boquilla en el cubo).
## Con los mandos el giro sale de la propia pose de la muñeca.
var giro_grados: float = 0.0
## false si esta «mano» no es una mano de verdad (la que hace de gatillo del cronómetro con el teclado, sin gafas): no lleva la bola que marca el
## punto de agarre.
var con_marca: bool = true


static func crear(mano_: StringName, pose_: Transform3D, agarre_: float = 0.0, gatillo_: float = 0.0,
		velocidad_: Vector3 = Vector3.ZERO, activa_: bool = true) -> EntradaMano:
	var e := EntradaMano.new()
	e.mano = mano_
	e.pose = pose_
	e.agarre = agarre_
	e.gatillo = gatillo_
	e.velocidad = velocidad_
	e.activa = activa_
	return e
