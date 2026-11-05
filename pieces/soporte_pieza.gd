class_name SoportePieza
extends Node3D
## Base de los soportes que no son el caballete (soporte giratorio, colgador).
##
## Cada soporte se construye con primitivas, en coordenadas del puesto (origen en
## el suelo, +Z hacia el alumno), a partir de la pieza ya colocada: ajustar(pieza)
## lo rehace cuando cambia la pieza o su altura. Sin luz propia ni colisión: el
## rayo de medida de gun/ solo ve la capa "piezas".

const COLOR_ACERO := Color(0.23, 0.25, 0.27)
const COLOR_GOMA := Color(0.05, 0.05, 0.05)
const COLOR_MANDO := Color(0.95, 0.7, 0.08)

var _acero := _material(COLOR_ACERO, 0.6, 0.45)
var _goma := _material(COLOR_GOMA, 0.0, 0.9)
var _mando := _material(COLOR_MANDO, 0.1, 0.5)


## Tipo de soporte (PiezaGenerada.SOPORTE_*). Lo define cada soporte.
func tipo() -> StringName:
	return &""


## Rehace el soporte para la pieza (ya colocada en el puesto).
func ajustar(pieza: PiezaMontada) -> void:
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()
	if pieza != null:
		_construir(pieza)


## Lo implementa cada soporte: añade sus mallas como hijas.
func _construir(_pieza: PiezaMontada) -> void:
	pass


## Punto de sujeción k de la pieza en coordenadas del puesto.
static func punto_en_puesto(pieza: PiezaMontada, k: int) -> Vector3:
	return pieza.transform * pieza.puntos_sujecion_m[k]


## Caja de la malla de la pieza en coordenadas del puesto.
static func caja_en_puesto(pieza: PiezaMontada) -> AABB:
	return pieza.transform * pieza.obtener_malla().mesh.get_aabb()


func _caja(tamano: Vector3, posicion: Vector3, material: Material, giro: Basis = Basis.IDENTITY) -> MeshInstance3D:
	var caja := BoxMesh.new()
	caja.size = tamano
	return _instancia(caja, Transform3D(giro, posicion), material)


## Cilindro entre dos puntos.
func _cilindro_entre(desde: Vector3, hasta: Vector3, radio: float, material: Material) -> MeshInstance3D:
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = radio
	cilindro.bottom_radius = radio
	cilindro.height = maxf(desde.distance_to(hasta), 0.001)
	cilindro.radial_segments = 20
	cilindro.rings = 1
	var eje := (hasta - desde).normalized()
	var base := Basis.IDENTITY
	if not eje.is_equal_approx(Vector3.UP) and not eje.is_equal_approx(Vector3.DOWN):
		var lateral := Vector3.UP.cross(eje).normalized()
		base = Basis(lateral, eje, lateral.cross(eje))
	return _instancia(cilindro, Transform3D(base, (desde + hasta) * 0.5), material)


## Anillo (toro) centrado en `centro` con su eje en la dirección `eje`.
func _anillo(centro: Vector3, eje: Vector3, radio: float, grosor: float, material: Material) -> MeshInstance3D:
	var toro := TorusMesh.new()
	toro.inner_radius = radio - grosor
	toro.outer_radius = radio + grosor
	toro.rings = 32
	toro.ring_segments = 10
	var e := eje.normalized()
	var lateral := (Vector3.RIGHT if absf(e.dot(Vector3.RIGHT)) < 0.9 else Vector3.BACK).cross(e).normalized()
	return _instancia(toro, Transform3D(Basis(lateral, e, lateral.cross(e)), centro), material)


func _instancia(malla: Mesh, transformacion: Transform3D, material: Material) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	instancia.mesh = malla
	instancia.transform = transformacion
	instancia.material_override = material
	add_child(instancia)
	return instancia


static func _material(color: Color, metalico: float, rugosidad: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metalico
	material.roughness = rugosidad
	return material
