class_name GuiaTutorialLinea
extends Node3D
## Línea guía dibujada sobre la cara pintable de la pieza: por dónde tiene que ir
## la pasada (la siguiente, o la pasada recta del paso 2).
##
## La línea es horizontal en coordenadas de la pieza (ver PlanificadorPasadasTutorial)
## y se pega a la superficie con unos pocos rayos contra la capa de física
## "piezas" (solo al cambiar la línea, nunca por frame). Así sigue la curva del
## carenado y las pestañas. Fuera de la chapa sigue recta y más transparente:
## marca dónde apretar y soltar el gatillo.
##
## Solo dibuja: no tiene colisión, así que el rayo de medida de la pistola no la ve.

## Puntos de la línea (más = sigue mejor las curvas).
const PUNTOS := 41
## Hasta dónde se lanzan los rayos por delante y por detrás de la pieza (m, coordenadas de la pieza).
const ALCANCE_RAYO_M := 1.0

## Ancho de la línea (m). Solo aspecto visual.
@export var anchura_m: float = 0.006
## Separación de la superficie para que no se mezcle con la pintura (m).
@export var separacion_superficie_m: float = 0.003
@export var color: Color = TemaIndustrial.ACENTO
## Opacidad de la parte de la línea que queda fuera de la chapa.
@export var opacidad_fuera: float = 0.45

## Pieza sobre la que está la línea (null = oculta).
var pieza: Node3D = null
## Altura de la línea en coordenadas de la pieza (m).
var y_m: float = 0.0
var x_desde_m: float = 0.0
var x_hasta_m: float = 0.0
## Puntos de la superficie (coordenadas de la pieza), de x_desde_m a x_hasta_m.
var puntos_locales: PackedVector3Array = PackedVector3Array()
var normales_locales: PackedVector3Array = PackedVector3Array()
## Para cada punto, si el rayo encontró la pieza (1) o está fuera de la chapa (0).
var sobre_pieza: PackedByteArray = PackedByteArray()

var _malla: MeshInstance3D = null
var _material: StandardMaterial3D = null


func _ready() -> void:
	top_level = true
	visible = false
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.render_priority = 1
	_malla = MeshInstance3D.new()
	_malla.name = "Malla"
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malla.material_override = _material
	add_child(_malla)


## Muestra la línea a la altura y_local (m, coordenadas de la pieza) entre x_desde y x_hasta.
func mostrar(pieza_montada: Node3D, ficha: FichaPieza, y_local: float, x_desde: float, x_hasta: float) -> void:
	if pieza_montada == null or ficha == null:
		ocultar()
		return
	pieza = pieza_montada
	y_m = y_local
	x_desde_m = x_desde
	x_hasta_m = x_hasta
	_proyectar(ficha)
	_construir_malla()
	global_transform = pieza.global_transform
	visible = true


func ocultar() -> void:
	visible = false
	pieza = null


## Punto de la línea (global, ya separado de la superficie) a la x dada en
## coordenadas de la pieza (se limita a los extremos de la línea).
func punto_global(x_local: float) -> Vector3:
	if pieza == null or puntos_locales.is_empty():
		return global_position
	var n := puntos_locales.size()
	var f := 0.0
	if x_hasta_m != x_desde_m:
		f = clampf((x_local - x_desde_m) / (x_hasta_m - x_desde_m), 0.0, 1.0) * (n - 1)
	var i := mini(floori(f), n - 2) if n > 1 else 0
	var t := f - i
	var p := puntos_locales[i].lerp(puntos_locales[mini(i + 1, n - 1)], t)
	var normal := normales_locales[i].lerp(normales_locales[mini(i + 1, n - 1)], t).normalized()
	return pieza.global_transform * (p + normal * separacion_superficie_m)


## X (coordenadas de la pieza) a la que apunta la pistola: el punto de impacto o,
## si no apunta a la pieza, donde su eje corta el plano de la cara.
func x_apuntada(muestra: TelemetriaPistola) -> float:
	if pieza == null:
		return 0.0
	var inversa := pieza.global_transform.affine_inverse()
	if muestra.apunta_a_pieza:
		return (inversa * muestra.punto_impacto_m).x
	var origen := inversa * muestra.posicion_boquilla_m
	var eje := inversa.basis * muestra.direccion
	var z_cara := puntos_locales[puntos_locales.size() >> 1].z if not puntos_locales.is_empty() else 0.0
	if eje.z < -1e-3:
		var t := (z_cara - origen.z) / eje.z
		return origen.x + eje.x * t
	return origen.x


func _process(_delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(pieza) or not pieza.is_inside_tree():
		ocultar()
		return
	# Sigue a la pieza (por si se mueve el caballete).
	global_transform = pieza.global_transform


func _proyectar(ficha: FichaPieza) -> void:
	puntos_locales.resize(PUNTOS)
	normales_locales.resize(PUNTOS)
	sobre_pieza.resize(PUNTOS)
	var espacio: PhysicsDirectSpaceState3D = null
	if pieza.is_inside_tree() and pieza.get_world_3d() != null:
		espacio = pieza.get_world_3d().direct_space_state
	var mundo := pieza.global_transform
	var inversa := mundo.affine_inverse()
	var mascara := 1 << (PiezaMontada.CAPA_FISICA_PIEZAS - 1)
	for i in PUNTOS:
		var x := lerpf(x_desde_m, x_hasta_m, float(i) / (PUNTOS - 1))
		puntos_locales[i] = Vector3(x, y_m, ficha.dimensiones_m.z / 2.0)
		normales_locales[i] = Vector3.BACK
		sobre_pieza[i] = 0
		if espacio == null:
			continue
		var consulta := PhysicsRayQueryParameters3D.create(
			mundo * Vector3(x, y_m, ALCANCE_RAYO_M), mundo * Vector3(x, y_m, -ALCANCE_RAYO_M), mascara)
		var choque := espacio.intersect_ray(consulta)
		if choque.is_empty():
			continue
		puntos_locales[i] = inversa * (choque["position"] as Vector3)
		normales_locales[i] = (inversa.basis * (choque["normal"] as Vector3)).normalized()
		sobre_pieza[i] = 1
	_rellenar_fuera_de_la_pieza()


## Los puntos fuera de la chapa siguen a la misma profundidad que el punto de la
## chapa más cercano (la línea continúa recta más allá del borde).
func _rellenar_fuera_de_la_pieza() -> void:
	var primero := sobre_pieza.find(1)
	if primero < 0:
		return
	var ultimo := sobre_pieza.rfind(1)
	for i in PUNTOS:
		if sobre_pieza[i] == 1:
			continue
		var cercano := primero if i < primero else (ultimo if i > ultimo else _vecino_sobre_pieza(i))
		var punto := puntos_locales[i]
		punto.z = puntos_locales[cercano].z
		puntos_locales[i] = punto
		normales_locales[i] = normales_locales[cercano]


func _vecino_sobre_pieza(i: int) -> int:
	for d in range(1, PUNTOS):
		if i - d >= 0 and sobre_pieza[i - d] == 1:
			return i - d
		if i + d < PUNTOS and sobre_pieza[i + d] == 1:
			return i + d
	return i


func _construir_malla() -> void:
	var vertices := PackedVector3Array()
	var colores := PackedColorArray()
	var n := puntos_locales.size()
	for i in n:
		var anterior := puntos_locales[maxi(i - 1, 0)]
		var siguiente := puntos_locales[mini(i + 1, n - 1)]
		var tangente := (siguiente - anterior).normalized()
		if tangente.is_zero_approx():
			tangente = Vector3.RIGHT
		var normal := normales_locales[i]
		var lado := normal.cross(tangente).normalized() * (anchura_m / 2.0)
		var centro := puntos_locales[i] + normal * separacion_superficie_m
		var c := color
		c.a = color.a if sobre_pieza[i] == 1 else color.a * opacidad_fuera
		vertices.append(centro + lado)
		vertices.append(centro - lado)
		colores.append(c)
		colores.append(c)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colores
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	_malla.mesh = malla
