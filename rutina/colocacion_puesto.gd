class_name ColocacionPuesto
extends RefCounted
## Dónde está el puesto de preparación (lógica pura, sin nodos: se prueba en headless). El puesto es UN bloque (la mesa, el gancho de la
## pistola, el cubo de purga, la probeta con su soporte y el sitio reservado del filtro de aire) pegado a la pared izquierda de la cabina,
## debajo del cartel de titulaciones. Su sitio sale de la pared y del cartel (Cabina.obtener_punto_cartel()) y de data/rutina/: no depende
## del caballete ni de la pieza.
##
## Marco del puesto: origen en el suelo bajo el centro de la mesa, +Z hacia el alumno (la normal de la pared, hacia dentro de la cabina),
## +Y hacia arriba y +X a la derecha de quien mira la pared (el alumno trabaja de cara al cartel). Con la mano de la pistola solo se espeja
## el orden de los objetos y el lado del gancho (ControladorRutina): el puesto no cambia de pared.


## El marco del puesto. `cartel` es el punto del cartel (+Z hacia el interior de la cabina, el origen sobre el plano de la pared) y
## `suelo_y` la altura del suelo.
static func marco(cartel: Transform3D, suelo_y: float, c: ConfiguracionRutina) -> Transform3D:
	var normal := _horizontal(cartel.basis.z, Vector3.BACK)
	var lateral := _horizontal(cartel.basis.x, Vector3.RIGHT)
	var origen := Vector3(cartel.origin.x, suelo_y, cartel.origin.z) + lateral * c.desplazamiento_cartel_m \
			+ normal * (c.distancia_pared_mesa_m + c.tamano_mesa_m.y * 0.5)
	return Transform3D(Basis(lateral, Vector3.UP, normal), origen)


## Dónde está el plano de la pared, en el marco: la z (negativa) del lado de atrás de la mesa más lo que la separa de ella.
static func z_pared_local(c: ConfiguracionRutina) -> float:
	return -(c.tamano_mesa_m.y * 0.5 + c.distancia_pared_mesa_m)


## Dónde cuelga el gancho (en el marco): en el lado de la pistola. `espejo` es +1 con la pistola en la derecha y −1 con la izquierda.
static func posicion_gancho(c: ConfiguracionRutina, espejo: float) -> Vector3:
	return Vector3(espejo * c.posicion_gancho_m.x, c.posicion_gancho_m.y, c.posicion_gancho_m.z)


## Dónde está de pie el alumno (en el suelo, en el marco): delante del centro de la mesa, a `distancia_de_pie_m` de su borde de delante.
static func punto_de_pie(c: ConfiguracionRutina) -> Vector3:
	return Vector3(0.0, 0.0, c.tamano_mesa_m.y * 0.5 + c.distancia_de_pie_m)


## El hombro de una mano (en el marco) de un alumno que mira la pared desde `punto_de_pie` con los ojos a `altura_ojos_m`. La derecha
## de quien mira la pared es +X.
static func hombro(c: ConfiguracionRutina, altura_ojos_m: float, mano_derecha: bool) -> Vector3:
	var p := punto_de_pie(c)
	return Vector3(p.x + (c.semiancho_hombros_m if mano_derecha else -c.semiancho_hombros_m), altura_ojos_m - c.bajada_hombros_m, p.z)


## true si la mano, desde ese hombro, llega a ese punto sin dar un paso. Todo en el mismo sistema.
static func alcanza(c: ConfiguracionRutina, hombro_: Vector3, punto: Vector3, holgura_m: float = 0.0) -> bool:
	return hombro_.distance_to(punto) <= c.alcance_brazo_m + holgura_m


## Lo que ocupa el puesto en el suelo (en el marco), como rectángulos (x, z): la mesa, el gancho con su poste y el sitio del filtro. `espejo`
## es +1 con la pistola en la derecha y −1 con la izquierda.
static func huellas_suelo(c: ConfiguracionRutina, espejo: float) -> Dictionary:
	var mesa := Rect2(Vector2(-c.tamano_mesa_m.x * 0.5, -c.tamano_mesa_m.y * 0.5), c.tamano_mesa_m)
	var gancho := posicion_gancho(c, espejo)
	# El gancho: su poste (4 cm, 19 cm detrás del agarre de la pistola) y la pistola colgada (hasta 8 cm por delante del agarre), de 8 cm de ancho.
	var gancho_rect := Rect2(Vector2(gancho.x - 0.04, gancho.z - 0.21), Vector2(0.08, 0.29))
	var filtro := Vector2(c.sitio_filtro_m.x * espejo, c.sitio_filtro_m.y)
	var filtro_rect := Rect2(filtro - Vector2.ONE * c.radio_filtro_m, Vector2.ONE * c.radio_filtro_m * 2.0)
	return {"mesa": mesa, "gancho": gancho_rect, "filtro": filtro_rect}


## Lo que ocupa todo el puesto sobre la pared (x en el marco) y hacia dentro (z hasta el borde de delante de la mesa).
static func huella_total(c: ConfiguracionRutina, espejo: float) -> Rect2:
	var total := Rect2()
	var primero := true
	for r: Rect2 in huellas_suelo(c, espejo).values():
		total = r if primero else total.merge(r)
		primero = false
	return total


static func _horizontal(v: Vector3, defecto: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if not v.is_zero_approx() else defecto
