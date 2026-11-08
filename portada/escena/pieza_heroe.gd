class_name PiezaHeroe
extends Node3D
## Pieza protagonista de la portada: un tramo de ala (perfil NACA 2412) recién pintado,
## colgado con dos cadenas de un balancín amarillo, que cuelga a su vez de un carro en
## una viga del techo, como en las cabinas con transportador aéreo.
##
## Es decorado: no se pinta ni se evalúa (las piezas de las prácticas son de pieces/).
## Se construye por código; el origen de este nodo está en el suelo, bajo la pieza, con
## la cara de arriba del ala (extradós) mirando hacia +Z.
## La pieza gira despacio de un lado a otro sobre su gancho y se balancea un poco.

## Medidas del tramo de ala (m). Decorado, no son valores técnicos de pintura.
const ENVERGADURA_M := 1.3
const CUERDA_RAIZ_M := 0.62
const CUERDA_PUNTA_M := 0.46
## Retroceso del borde de ataque de la raíz a la punta (flecha).
const FLECHA_M := 0.07
## Perfil NACA 2412: curvatura máxima 2 % al 40 % de la cuerda, espesor 12 %.
const CURVATURA := 0.02
const POSICION_CURVATURA := 0.4
const ESPESOR := 0.12
## Fracción de la envergadura donde están los cáncamos de las cadenas.
const POSICION_CANCAMOS := [0.2, 0.8]
const SEPARACION_TECHO_VIGA_M := 0.12
const ALTO_VIGA_M := 0.16
const ALTO_CARRO_M := 0.08
const LARGO_GANCHO_M := 0.14
const ALTURA_BALANCIN_SOBRE_PIEZA_M := 0.3
const PASO_ESLABON_M := 0.028

## Altura del centro de la pieza sobre el suelo (m).
@export var altura_pieza_m: float = 1.62
## Altura del techo sobre el suelo (m): la viga va justo debajo.
@export var altura_techo_m: float = 2.8
## Giro de un lado a otro: amplitud (grados) y periodo (s).
@export var amplitud_giro_grados: float = 55.0
@export var periodo_giro_s: float = 44.0
@export var color_pintura: Color = Color(0.09, 0.2, 0.36)
@export var color_franja: Color = Color(0.949, 0.718, 0.02)
@export_range(16, 256) var divisiones_perfil: int = 64
@export_range(4, 128) var divisiones_envergadura: int = 24

## Extremos de la viga en coordenadas de este nodo (la pone Portada a lo largo de la cabina).
var extremos_viga: Array[Vector3] = [Vector3(-3.5, 0.0, 0.0), Vector3(3.5, 0.0, 0.0)]
## Nodo que gira (gancho, balancín, cadenas y ala).
var giratorio: Node3D = null
## La malla del ala.
var ala: MeshInstance3D = null

var _tiempo: float = 0.0


func _ready() -> void:
	construir()


## (Re)construye toda la pieza con los valores actuales.
func construir() -> void:
	for hijo: Node in get_children():
		remove_child(hijo)
		hijo.free()
	var acero := _material_metal(Color(0.32, 0.34, 0.36), 0.38, 0.85)
	var acero_oscuro := _material_metal(Color(0.12, 0.13, 0.14), 0.5, 0.7)
	var amarillo := _material_metal(color_franja, 0.42, 0.15)

	var alto_giro := altura_techo_m - SEPARACION_TECHO_VIGA_M - ALTO_VIGA_M - ALTO_CARRO_M - LARGO_GANCHO_M
	_construir_viga(acero)
	_construir_carro(acero_oscuro, altura_techo_m - SEPARACION_TECHO_VIGA_M - ALTO_VIGA_M)

	giratorio = Node3D.new()
	giratorio.name = "Giratorio"
	giratorio.position = Vector3(0.0, alto_giro, 0.0)
	add_child(giratorio)
	# Gancho giratorio: varilla y anilla.
	_caja(giratorio, "Gancho", Vector3(0.025, LARGO_GANCHO_M, 0.025), Vector3(0.0, LARGO_GANCHO_M * 0.5, 0.0), acero_oscuro)
	var y_pieza := altura_pieza_m - alto_giro
	var y_borde_ataque := y_pieza + CUERDA_RAIZ_M * 0.5
	var y_balancin := y_borde_ataque + ALTURA_BALANCIN_SOBRE_PIEZA_M
	_cadena(giratorio, Vector3(0.0, 0.0, 0.0), Vector3(0.0, y_balancin + 0.03, 0.0), acero_oscuro, "CadenaGancho")
	# Balancín amarillo (como los de los talleres).
	_caja(giratorio, "Balancin", Vector3(ENVERGADURA_M * 0.72, 0.05, 0.06), Vector3(0.0, y_balancin, 0.0), amarillo)

	ala = MeshInstance3D.new()
	ala.name = "Ala"
	ala.mesh = generar_malla_ala(divisiones_perfil, divisiones_envergadura)
	ala.material_override = crear_material_pintura(color_pintura, color_franja)
	ala.position = Vector3(0.0, y_pieza, 0.0)
	giratorio.add_child(ala)
	for fraccion: float in POSICION_CANCAMOS:
		var x := (fraccion - 0.5) * ENVERGADURA_M
		var cima := Vector3(x, y_pieza + _borde_ataque_y(fraccion), 0.0)
		var cancamo := MeshInstance3D.new()
		cancamo.name = "Cancamo%d" % roundi(fraccion * 100.0)
		var aro := TorusMesh.new()
		aro.inner_radius = 0.011
		aro.outer_radius = 0.02
		aro.rings = 12
		aro.ring_segments = 8
		cancamo.mesh = aro
		cancamo.material_override = acero_oscuro
		cancamo.position = cima + Vector3(0.0, 0.026, 0.0)
		cancamo.rotation = Vector3(0.0, 0.0, PI * 0.5)
		giratorio.add_child(cancamo)
		var extremo_balancin := Vector3(signf(x) * ENVERGADURA_M * 0.33, y_balancin - 0.025, 0.0)
		_cadena(giratorio, cancamo.position + Vector3(0.0, 0.02, 0.0), extremo_balancin, acero_oscuro, "Cadena%d" % roundi(fraccion * 100.0))
	avanzar(0.0)


## Avanza el giro y el balanceo (lo llama _process; los tests, a mano).
func avanzar(delta: float) -> void:
	_tiempo += delta
	if giratorio == null:
		return
	var periodo := maxf(periodo_giro_s, 0.1)
	giratorio.rotation = Vector3(
		deg_to_rad(0.35) * sin(TAU * _tiempo / 6.1),
		deg_to_rad(amplitud_giro_grados) * sin(TAU * _tiempo / periodo),
		deg_to_rad(0.45) * sin(TAU * _tiempo / 4.7 + 1.3))


func _process(delta: float) -> void:
	avanzar(delta)


## Centro de la pieza en coordenadas globales.
func centro_global() -> Vector3:
	return global_transform * Vector3(0.0, altura_pieza_m, 0.0)


# --- Malla del ala ---------------------------------------------------------------------

## Punto del perfil NACA 4 cifras. x: fracción de cuerda (0 borde de ataque … 1 de salida).
## Devuelve Vector2(x, z) de la superficie de arriba (extrados) o de abajo.
static func punto_perfil(x: float, extrados: bool) -> Vector2:
	var t := ESPESOR
	var espesor := 5.0 * t * (0.2969 * sqrt(x) - 0.126 * x - 0.3516 * x * x + 0.2843 * x * x * x - 0.1036 * x * x * x * x)
	var m := CURVATURA
	var p := POSICION_CURVATURA
	var curva: float
	var pendiente: float
	if x < p:
		curva = m / (p * p) * (2.0 * p * x - x * x)
		pendiente = 2.0 * m / (p * p) * (p - x)
	else:
		curva = m / ((1.0 - p) * (1.0 - p)) * ((1.0 - 2.0 * p) + 2.0 * p * x - x * x)
		pendiente = 2.0 * m / ((1.0 - p) * (1.0 - p)) * (p - x)
	var angulo := atan(pendiente)
	var signo := 1.0 if extrados else -1.0
	return Vector2(x - signo * espesor * sin(angulo), curva + signo * espesor * cos(angulo))


## Fracciones de cuerda (espaciado de coseno: más puntos en los bordes) y lado de cada
## punto del perfil, del borde de salida por arriba al de salida por abajo.
## Devuelve [x, z, s] por punto, con s la fracción de cuerda con signo (− arriba, + abajo).
static func puntos_perfil(divisiones: int) -> Array[Vector3]:
	var mitad := maxi(divisiones / 2, 4)
	var puntos: Array[Vector3] = []
	for k in mitad + 1:
		var x := 0.5 * (1.0 + cos(PI * float(k) / mitad))
		var arriba := punto_perfil(x, true)
		puntos.append(Vector3(arriba.x, arriba.y, -x))
	for k in range(1, mitad + 1):
		var x := 0.5 * (1.0 - cos(PI * float(k) / mitad))
		var abajo := punto_perfil(x, false)
		puntos.append(Vector3(abajo.x, abajo.y, x))
	return puntos


static func _cuerda(fraccion: float) -> float:
	return lerpf(CUERDA_RAIZ_M, CUERDA_PUNTA_M, fraccion)


## Altura del borde de ataque respecto al centro de la pieza.
static func _borde_ataque_y(fraccion: float) -> float:
	return CUERDA_RAIZ_M * 0.5 - fraccion * FLECHA_M


static func _posicion(fraccion: float, punto: Vector3) -> Vector3:
	var cuerda := _cuerda(fraccion)
	return Vector3((fraccion - 0.5) * ENVERGADURA_M, _borde_ataque_y(fraccion) - punto.x * cuerda, punto.y * cuerda)


## Malla del tramo de ala centrada en el origen: borde de ataque arriba, envergadura en X,
## extradós hacia +Z. Revestimiento liso (normales suaves, borde de salida vivo) y
## costillas planas en los extremos. Triángulos en sentido horario vistos desde fuera.
## UV / UV2 / COLOR: ver pintura_recien_aplicada.gdshader.
static func generar_malla_ala(divisiones_perfil_malla: int, divisiones_envergadura_malla: int) -> ArrayMesh:
	var perfil := puntos_perfil(divisiones_perfil_malla)
	var columnas := perfil.size()
	var filas := maxi(divisiones_envergadura_malla, 1) + 1
	var posiciones := PackedVector3Array()
	var normales := PackedVector3Array()
	var tangentes := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var uvs2 := PackedVector2Array()
	var colores := PackedColorArray()
	var indices := PackedInt32Array()

	for j in filas:
		var fraccion := float(j) / (filas - 1)
		for i in columnas:
			posiciones.append(_posicion(fraccion, perfil[i]))
	for j in filas:
		var fraccion := float(j) / (filas - 1)
		for i in columnas:
			var a_lo_largo := posiciones[j * columnas + mini(i + 1, columnas - 1)] - posiciones[j * columnas + maxi(i - 1, 0)]
			var a_lo_ancho := posiciones[mini(j + 1, filas - 1) * columnas + i] - posiciones[maxi(j - 1, 0) * columnas + i]
			var normal := a_lo_ancho.cross(a_lo_largo).normalized()
			normales.append(normal)
			var tangente := a_lo_ancho.normalized()
			# Binormal = normal × tangente · w debe ir hacia donde crece UV.y (a lo largo del perfil).
			var w := 1.0 if normal.cross(tangente).dot(a_lo_largo) >= 0.0 else -1.0
			tangentes.append_array([tangente.x, tangente.y, tangente.z, w])
			uvs.append(Vector2(fraccion * ENVERGADURA_M, perfil[i].z))
			uvs2.append(Vector2(_cuerda(fraccion), 0.0))
			colores.append(Color(1.0, 1.0, 1.0, 1.0))
	for j in filas - 1:
		for i in columnas - 1:
			var a := j * columnas + i
			var b := (j + 1) * columnas + i
			var c := (j + 1) * columnas + i + 1
			var d := j * columnas + i + 1
			indices.append_array([a, d, c, a, c, b])

	# Costillas de los extremos: el contorno del perfil sin repetir el borde de salida.
	for extremo: int in [0, filas - 1]:
		var fraccion := float(extremo) / (filas - 1)
		var normal := Vector3.LEFT if extremo == 0 else Vector3.RIGHT
		var contorno := PackedVector2Array()
		var base := posiciones.size()
		for i in columnas - 1:
			var p := posiciones[extremo * columnas + i]
			contorno.append(Vector2(p.y, p.z))
			posiciones.append(p)
			normales.append(normal)
			tangentes.append_array([0.0, 0.0, 1.0, 1.0])
			uvs.append(Vector2(fraccion * ENVERGADURA_M, 0.0))
			uvs2.append(Vector2(_cuerda(fraccion), 0.0))
			colores.append(Color(1.0, 1.0, 1.0, 0.0))
		var triangulos := Geometry2D.triangulate_polygon(contorno)
		for k in range(0, triangulos.size(), 3):
			var a := base + triangulos[k]
			var b := base + triangulos[k + 1]
			var c := base + triangulos[k + 2]
			var cruz := (posiciones[b] - posiciones[a]).cross(posiciones[c] - posiciones[a])
			if cruz.dot(normal) > 0.0:
				indices.append_array([a, c, b])
			else:
				indices.append_array([a, b, c])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = posiciones
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_TANGENT] = tangentes
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uvs2
	arrays[Mesh.ARRAY_COLOR] = colores
	arrays[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malla


static func crear_material_pintura(color: Color, franja: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://portada/escena/pintura_recien_aplicada.gdshader")
	material.set_shader_parameter(&"color_pintura", color)
	material.set_shader_parameter(&"color_franja", franja)
	material.set_shader_parameter(&"envergadura_m", ENVERGADURA_M)
	return material


# --- Viga, carro y cadenas -------------------------------------------------------------------

func _construir_viga(material: Material) -> void:
	if extremos_viga.size() < 2:
		return
	var a := Vector3(extremos_viga[0].x, 0.0, extremos_viga[0].z)
	var b := Vector3(extremos_viga[1].x, 0.0, extremos_viga[1].z)
	var largo := a.distance_to(b)
	if largo < 0.01:
		return
	var viga := Node3D.new()
	viga.name = "Viga"
	viga.position = (a + b) * 0.5 + Vector3(0.0, altura_techo_m - SEPARACION_TECHO_VIGA_M - ALTO_VIGA_M, 0.0)
	var eje := (b - a).normalized()
	viga.basis = Basis(eje, Vector3.UP, eje.cross(Vector3.UP))
	add_child(viga)
	# Perfil en doble T a lo largo de su X local.
	_caja(viga, "AlaInferior", Vector3(largo, 0.014, 0.12), Vector3(0.0, 0.007, 0.0), material)
	_caja(viga, "Alma", Vector3(largo, ALTO_VIGA_M - 0.028, 0.012), Vector3(0.0, ALTO_VIGA_M * 0.5, 0.0), material)
	_caja(viga, "AlaSuperior", Vector3(largo, 0.014, 0.12), Vector3(0.0, ALTO_VIGA_M - 0.007, 0.0), material)
	# Soportes al techo cada 1,5 m.
	var soportes := maxi(1, floori(largo / 1.5))
	for k in soportes + 1:
		var x := lerpf(-largo * 0.5 + 0.3, largo * 0.5 - 0.3, float(k) / soportes)
		_caja(viga, "Soporte%d" % k, Vector3(0.03, SEPARACION_TECHO_VIGA_M, 0.03),
			Vector3(x, ALTO_VIGA_M + SEPARACION_TECHO_VIGA_M * 0.5, 0.0), material)


func _construir_carro(material: Material, y_bajo_viga: float) -> void:
	_caja(self, "Carro", Vector3(0.22, ALTO_CARRO_M, 0.16), Vector3(0.0, y_bajo_viga - ALTO_CARRO_M * 0.5, 0.0), material)


## Cadena de eslabones de "desde" a "hasta" (un solo MultiMesh: una llamada de dibujo).
func _cadena(padre: Node3D, desde: Vector3, hasta: Vector3, material: Material, nombre: String) -> void:
	var largo := desde.distance_to(hasta)
	if largo < PASO_ESLABON_M:
		return
	var eslabon := TorusMesh.new()
	eslabon.inner_radius = 0.0045
	eslabon.outer_radius = 0.0085
	eslabon.rings = 8
	eslabon.ring_segments = 6
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = eslabon
	var cantidad := floori(largo / PASO_ESLABON_M) + 1
	multi.instance_count = cantidad
	var direccion := (hasta - desde).normalized()
	var lateral := direccion.cross(Vector3.FORWARD)
	if lateral.length() < 0.01:
		lateral = direccion.cross(Vector3.RIGHT)
	lateral = lateral.normalized()
	var frente := lateral.cross(direccion).normalized()
	# El aro del toro está en su plano XZ: X local -> lateral, Z local -> a lo largo de la
	# cadena (alargado) y el eje del aro (Y local) -> -frente, para que la base no sea un espejo.
	var base_eslabon := Basis(lateral, -frente, direccion) * Basis.from_scale(Vector3(1.0, 1.0, 1.75))
	for k in cantidad:
		# Cada eslabón, girado 90° sobre la cadena respecto al anterior.
		var base := base_eslabon if k % 2 == 0 else Basis(direccion, PI * 0.5) * base_eslabon
		multi.set_instance_transform(k, Transform3D(base, desde + direccion * (k * PASO_ESLABON_M)))
	var instancia := MultiMeshInstance3D.new()
	instancia.name = nombre
	instancia.multimesh = multi
	instancia.material_override = material
	padre.add_child(instancia)


func _caja(padre: Node3D, nombre: String, tamano: Vector3, centro: Vector3, material: Material) -> MeshInstance3D:
	var malla := BoxMesh.new()
	malla.size = tamano
	var instancia := MeshInstance3D.new()
	instancia.name = nombre
	instancia.mesh = malla
	instancia.material_override = material
	instancia.position = centro
	padre.add_child(instancia)
	return instancia


func _material_metal(color: Color, rugosidad: float, metalico: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rugosidad
	material.metallic = metalico
	return material
