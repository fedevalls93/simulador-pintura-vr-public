class_name CalculoAnclaje
extends RefCounted
## Lógica pura del anclaje de los paneles a la pared (sin nodos: se prueba en headless).
## El mismo cálculo decide el resultado con el mando y con el ratón.
##
## Paredes (vistas desde el alumno que empieza mirando a la pieza): «izquierda», «derecha»,
## «fondo» (detrás de la pieza) y «entrada» (detrás del alumno).

const PARED_IZQUIERDA := &"izquierda"
const PARED_DERECHA := &"derecha"
const PARED_FONDO := &"fondo"
const PARED_ENTRADA := &"entrada"
const PAREDES: Array[StringName] = [PARED_IZQUIERDA, PARED_DERECHA, PARED_FONDO, PARED_ENTRADA]

## Resultado de soltar un panel.
const SOLTAR_ACOPLAR := &"acoplar"
const SOLTAR_DEJAR := &"dejar"


## Dirección horizontal (unitaria) desde el alumno hacia una pared.
static func direccion_pared(pie: Transform3D, pared: StringName) -> Vector3:
	var adelante := _horizontal(-pie.basis.z, Vector3.FORWARD)
	var derecha := _horizontal(pie.basis.x, Vector3.RIGHT)
	match pared:
		PARED_IZQUIERDA:
			return -derecha
		PARED_FONDO:
			return adelante
		PARED_ENTRADA:
			return -adelante
	return derecha


## Distancia (m) desde `origen`, dentro de la caja, hasta donde `direccion` sale de ella.
static func distancia_a_pared(interior: AABB, origen: Vector3, direccion: Vector3) -> float:
	var mejor := INF
	for eje in 3:
		var d := direccion[eje]
		if absf(d) < 0.000001:
			continue
		var plano := interior.end[eje] if d > 0.0 else interior.position[eje]
		mejor = minf(mejor, (plano - origen[eje]) / d)
	return mejor if not is_inf(mejor) else 0.0


## Dónde queda el centro del panel acoplado y hacia dónde mira (+Z, la cara visible): al revés
## que la dirección a la pared. Devuelve la Transform3D SIN escala.
static func pose_en_pared(contexto: ContextoAnclaje, config: ConfiguracionAnclajes, ficha: FichaAnclajePanel) -> Transform3D:
	var ojos := contexto.ojos()
	var hacia := direccion_pared(contexto.pie, config.pared_de(ficha.id))
	var distancia := distancia_a_pared(contexto.interior, ojos, hacia)
	var adelante := _horizontal(-contexto.pie.basis.z, Vector3.FORWARD)
	# A lo largo de la pared: el avance del alumno hacia la pieza menos el retroceso común de los paneles
	# (si la pared es la del fondo o la de la entrada, el avance «adelante» no corre por ella: se usa su derecha).
	var tangente := adelante - hacia * adelante.dot(hacia)
	if tangente.length() < 0.1:
		tangente = _horizontal(contexto.pie.basis.x, Vector3.RIGHT)
	tangente = tangente.normalized()
	var centro := ojos + hacia * (distancia - config.separacion_pared_m) + tangente * (ficha.adelante_m - config.retroceso_paneles_m) \
			+ Vector3.UP * ficha.altura_sobre_ojos_m
	return Transform3D(Basis.looking_at(hacia, Vector3.UP), centro)


## Escala del panel acoplado en `centro` para los ojos de referencia: proporcional a la distancia
## real, para que se vea con el mismo ángulo visual que a la distancia de referencia.
static func escala_en_pared(ficha: FichaAnclajePanel, ojos: Vector3, centro: Vector3) -> float:
	return ficha.escala_ref * ficha.factor_tamano * ojos.distance_to(centro) / ficha.distancia_ref_m


## Transform3D completa (con escala) del panel acoplado.
static func transformacion_acoplada(contexto: ContextoAnclaje, config: ConfiguracionAnclajes, ficha: FichaAnclajePanel) -> Transform3D:
	var pose := pose_en_pared(contexto, config, ficha)
	var escala := escala_en_pared(ficha, contexto.ojos(), pose.origin)
	return Transform3D(pose.basis.scaled(Vector3.ONE * escala), pose.origin)


## Ángulo (°) entre la dirección de la mirada y la dirección a un punto.
static func angulo_a_mirada(ojos: Vector3, mirada: Vector3, punto: Vector3) -> float:
	var hacia := punto - ojos
	if hacia.is_zero_approx() or mirada.is_zero_approx():
		return 0.0
	return rad_to_deg(mirada.normalized().angle_to(hacia.normalized()))


## true si la zona de anclaje está a la vista: a menos de angulo_max_grados de la mirada.
static func a_la_vista(ojos: Vector3, mirada: Vector3, punto: Vector3, angulo_max_grados: float) -> bool:
	return angulo_a_mirada(ojos, mirada, punto) <= angulo_max_grados


## Qué fracción (0–1) del camino hacia la pared recorre el panel que se lleva, por el imán: 0 fuera
## del radio del imán, y crece hasta `fuerza` al llegar al radio de acople (y se queda ahí dentro).
static func peso_iman(distancia: float, config: ConfiguracionAnclajes) -> float:
	if distancia >= config.radio_iman_m:
		return 0.0
	var tramo := maxf(config.radio_iman_m - config.radio_acople_m, 0.0001)
	var fraccion := clampf((config.radio_iman_m - distancia) / tramo, 0.0, 1.0)
	return config.fuerza_iman * fraccion * fraccion * (3.0 - 2.0 * fraccion)


## true si el panel está lo bastante cerca de su zona para acoplarse al soltarlo.
static func esta_en_zona(distancia: float, config: ConfiguracionAnclajes) -> bool:
	return distancia <= config.radio_acople_m


## Qué se hace al soltar el panel: pegarlo a la pared o dejarlo donde está.
static func decision_al_soltar(distancia: float, config: ConfiguracionAnclajes) -> StringName:
	return SOLTAR_ACOPLAR if esta_en_zona(distancia, config) else SOLTAR_DEJAR


## Mezcla dos poses (posición y giro por interpolación esférica; escala por interpolación
## lineal) para el imán.
static func mezclar(a: Transform3D, b: Transform3D, peso: float) -> Transform3D:
	if peso <= 0.0:
		return a
	if peso >= 1.0:
		return b
	var escala := a.basis.get_scale().lerp(b.basis.get_scale(), peso)
	var giro := a.basis.orthonormalized().get_rotation_quaternion().slerp(b.basis.orthonormalized().get_rotation_quaternion(), peso)
	return Transform3D(Basis(giro).scaled(escala), a.origin.lerp(b.origin, peso))


## Pone un panel delante de los ojos (mirando a ellos), a `distancia` m y `bajada` m por debajo.
## Solo gira sobre la vertical: no se tumba si se mira al suelo. Con la escala indicada.
static func pose_delante(ojos: Vector3, mirada: Vector3, distancia: float, bajada: float, escala: float) -> Transform3D:
	var delante := _horizontal(mirada, Vector3.FORWARD)
	var centro := ojos + delante * distancia + Vector3.DOWN * bajada
	return Transform3D(Basis.looking_at(delante, Vector3.UP).scaled(Vector3.ONE * escala), centro)


## Los cuatro rincones y el centro del panel (mundo), para comprobar que se ve o que cabe.
static func puntos_del_panel(transformacion: Transform3D, tamano_m: Vector2) -> Array[Vector3]:
	var mitad := tamano_m * 0.5
	return [transformacion.origin,
			transformacion * Vector3(-mitad.x, -mitad.y, 0.0), transformacion * Vector3(mitad.x, -mitad.y, 0.0),
			transformacion * Vector3(-mitad.x, mitad.y, 0.0), transformacion * Vector3(mitad.x, mitad.y, 0.0)]


static func _horizontal(v: Vector3, defecto: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if not v.is_zero_approx() else defecto
