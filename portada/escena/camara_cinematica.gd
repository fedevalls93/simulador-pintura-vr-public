class_name CamaraCinematica
extends Camera3D
## Cámara de la portada sin gafas (escritorio y monitor del PC): recorrido lento y
## cinematográfico alrededor de la pieza.
##
##   1. Entrada: empieza muy cerca de la punta amarilla del ala y se aleja despacio
##      girando hasta ver la pieza entera en la cabina.
##   2. Después da vueltas suaves sin fin (radio, altura y giro con periodos distintos,
##      así nunca se repite igual).
##   3. Con el menú a la vista (peso_menu → 1) se aparta un poco y deja la pieza a la
##      izquierda de la imagen, porque el panel del menú va a la derecha. Si la portada le da una
##      vista_menu (el panel del menú está anclado a una pared de la cabina), va a esa vista:
##      desde los ojos del alumno de pie, mirando al panel.
## El título cuelga de esta cámara en escritorio, así que se lee siempre.
## Con gafas NO se usa: en VR la cabeza no se mueve nunca sola (marea); allí lo que se
## mueve es la pieza.
## La posición sale de pose(), una función pura: se puede comprobar en los tests que la
## cámara nunca se sale de la cabina.

## Duración del plano de entrada (s).
@export var duracion_entrada_s: float = 8.0
## Centro de la pieza (global).
var objetivo: Vector3 = Vector3.ZERO
## Dirección horizontal desde la pieza hacia donde está el espectador.
var frente: Vector3 = Vector3.BACK
## Caja (global) de la que no sale la cámara. Sin volumen = sin límite.
var limites: AABB = AABB()
## 0 = encuadre de la entrada; 1 = encuadre con el menú (pieza a la izquierda).
var peso_menu: float = 0.0
## Vista con el menú a la vista: {"posicion": Vector3, "mira": Vector3} (global). Vacía = el encuadre
## de siempre (pieza a la izquierda).
var vista_menu: Dictionary = {}
## Segundos desde que empezó el recorrido.
var tiempo: float = 0.0


func _ready() -> void:
	fov = 50.0
	near = 0.05
	far = 60.0
	aplicar()


func _process(delta: float) -> void:
	avanzar(delta)


func avanzar(delta: float) -> void:
	tiempo += delta
	aplicar()


## Coloca la cámara en la pose del tiempo actual.
func aplicar() -> void:
	var p := pose(tiempo, objetivo, frente, peso_menu, duracion_entrada_s, limites, vista_menu)
	var posicion: Vector3 = p["posicion"]
	var mira: Vector3 = p["mira"]
	if posicion.is_equal_approx(mira):
		return
	look_at_from_position(posicion, mira, Vector3.UP)
	if attributes is CameraAttributesPractical:
		var atributos := attributes as CameraAttributesPractical
		atributos.dof_blur_far_distance = posicion.distance_to(objetivo) + 0.9


## Posición de la cámara y punto al que mira en el instante t (s).
## Devuelve {"posicion": Vector3, "mira": Vector3}.
static func pose(t: float, centro: Vector3, hacia_espectador: Vector3, menu: float,
		duracion_entrada: float, caja: AABB, vista: Dictionary = {}) -> Dictionary:
	var f := Vector3(hacia_espectador.x, 0.0, hacia_espectador.z)
	f = f.normalized() if not f.is_zero_approx() else Vector3.BACK
	var derecha := Vector3.UP.cross(f).normalized()
	var giro: float
	var radio: float
	var cabeceo: float
	var desplazamiento_mira := Vector3.ZERO
	var entrada := clampf(t / maxf(duracion_entrada, 0.001), 0.0, 1.0)
	if entrada < 1.0:
		var e := _suavizar(entrada)
		giro = lerpf(38.0, -18.0, e)
		radio = lerpf(0.8, 2.55, e)
		cabeceo = lerpf(-5.0, 5.0, e)
		# Al principio mira a la franja amarilla de la punta (a la derecha de la pieza).
		desplazamiento_mira = derecha * lerpf(0.42, 0.0, e) + Vector3.UP * lerpf(-0.05, 0.0, e)
	else:
		var r := t - duracion_entrada
		giro = -18.0 + 22.0 * (1.0 - cos(TAU * r / 46.0))
		radio = 2.55 + 0.35 * (1.0 - cos(TAU * r / 31.0))
		cabeceo = 5.0 + 3.0 * (1.0 - cos(TAU * r / 37.0))
	# Con el menú: movimiento más corto, algo más lejos y la pieza a la izquierda.
	var m := _suavizar(clampf(menu, 0.0, 1.0))
	if m > 0.0:
		var r_menu := maxf(t - duracion_entrada, 0.0)
		giro = lerpf(giro, -6.0 + 9.0 * (1.0 - cos(TAU * r_menu / 52.0)), m)
		radio = lerpf(radio, 2.85 + 0.2 * (1.0 - cos(TAU * r_menu / 33.0)), m)
		cabeceo = lerpf(cabeceo, 4.0 + 2.0 * (1.0 - cos(TAU * r_menu / 41.0)), m)
	var g := deg_to_rad(giro)
	var c := deg_to_rad(cabeceo)
	var direccion := (f * cos(g) + derecha * sin(g)) * cos(c) + Vector3.UP * sin(c)
	var posicion := centro + direccion * radio
	if caja.has_volume():
		posicion = posicion.clamp(caja.position, caja.end)
	var mira := centro + desplazamiento_mira
	if m > 0.0:
		# Mirar a la derecha de la pieza la deja en la parte izquierda de la imagen.
		var derecha_camara := Vector3.UP.cross(posicion - mira).normalized()
		mira += derecha_camara * 0.68 * m + Vector3.UP * 0.12 * m
	if m > 0.0 and not vista.is_empty():
		posicion = posicion.lerp(vista["posicion"], m)
		mira = mira.lerp(vista["mira"], m)
	return {"posicion": posicion, "mira": mira}


## Rampa suave (sin tirones al empezar ni al acabar).
static func _suavizar(x: float) -> float:
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)
