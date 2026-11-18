class_name GestosMesa
extends RefCounted
## Gestos sintéticos para probar la mesa de preparación (ControladorRutina) sin gafas ni ratón: coger un objeto, llevarlo con su pico sobre un punto
## inclinado unos grados y verter durante unos segundos. Los usan los tests de tests/rutina/ (también el que pasa por la escena principal).

const DT := 1.0 / 72.0


## Pone la mano en el punto de agarre del objeto (con el agarre suelto) y aprieta: lo coge. Devuelve la pose de la mano.
static func coger(mesa: ControladorRutina, id: StringName, mano: StringName = &"derecha", otras: Array = []) -> Transform3D:
	var punto := mesa.pose_objeto(id) * mesa.objeto(id).punto_agarre
	var pose := Transform3D(Basis.IDENTITY, punto)
	mesa.procesar(DT, [EntradaMano.crear(mano, pose, 0.0)] + otras)
	mesa.procesar(DT, [EntradaMano.crear(mano, pose, 1.0)] + otras)
	return pose


## La pose de la mano que deja el objeto (que ya lleva) en `objetivo`.
static func mano_para(mesa: ControladorRutina, id: StringName, objetivo: Transform3D) -> Transform3D:
	return objetivo * mesa.objeto(id).desfase.affine_inverse()


## La pose de un recipiente inclinado `grados` (hacia +X) con su pico (el borde más bajo de la boca) en `punto_pico`.
static func pose_con_el_pico_en(mesa: ControladorRutina, id: StringName, grados: float, punto_pico: Vector3) -> Transform3D:
	var base := Basis(Vector3.BACK, -deg_to_rad(grados))
	var forma := mesa.forma_recipiente(id)
	var pico_local := Vertido.punto_pico(Transform3D(base, Vector3.ZERO), forma.x, forma.y)
	return Transform3D(base, punto_pico - pico_local)


## Coge el recipiente con esa mano, lo lleva con su pico en `punto_pico`, inclinado `grados`, y lo mantiene así `segundos`. Devuelve la pose de la mano.
static func verter(mesa: ControladorRutina, id: StringName, grados: float, punto_pico: Vector3, segundos: float,
		mano: StringName = &"derecha", otras: Array = []) -> Transform3D:
	coger(mesa, id, mano, otras)
	var pose := mano_para(mesa, id, pose_con_el_pico_en(mesa, id, grados, punto_pico))
	for k in roundi(segundos / DT):
		mesa.procesar(DT, [EntradaMano.crear(mano, pose, 1.0)] + otras)
	return pose


## Suelta lo que lleva esa mano (agarre a 0 en esa pose) y deja pasar un fotograma.
static func soltar(mesa: ControladorRutina, mano: StringName, pose: Transform3D, otras: Array = []) -> void:
	mesa.procesar(DT, [EntradaMano.crear(mano, pose, 0.0)] + otras)


## Un fotograma de la pistola (la telemetría de gun/) con la boquilla y la dirección dadas.
static func muestra_pistola(posicion_boquilla: Vector3, direccion: Vector3, eje_abanico: Vector3, tiempo_s: float) -> TelemetriaPistola:
	var m := TelemetriaPistola.new()
	m.posicion_boquilla_m = posicion_boquilla
	m.direccion = direccion
	m.eje_abanico = eje_abanico
	m.tiempo_s = tiempo_s
	return m
