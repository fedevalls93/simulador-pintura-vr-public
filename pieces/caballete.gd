@tool
class_name Caballete
extends Node3D
## Caballete de la cabina: base en H, columna telescópica y brazo que sujeta la
## pieza por detrás. La parte móvil sube o baja con establecer_altura().
##
## Coordenadas locales: el origen está en el suelo, justo debajo del punto de
## sujeción; la pieza queda delante (+Z) y la columna detrás (-Z).
## Es geometría sencilla hecha con primitivas (no usa luz en tiempo real propia).

## Distancia horizontal entre la columna y la cara trasera de la pieza (m).
@export var distancia_brazo_m: float = 0.3:
	set(valor):
		distancia_brazo_m = valor
		_reconstruir()
## Altura del tubo fijo de la columna (m).
@export var altura_tubo_fijo_m: float = 0.75:
	set(valor):
		altura_tubo_fijo_m = valor
		_reconstruir()
## Altura del punto de sujeción sobre el suelo (m).
@export var altura_m: float = 1.2:
	set(valor):
		altura_m = valor
		_colocar_parte_movil()

const RADIO_TUBO_FIJO := 0.03
const RADIO_TUBO_MOVIL := 0.022
const SOLAPE_TUBOS := 0.2
const COLOR_ACERO := Color(0.23, 0.25, 0.27)
const COLOR_GOMA := Color(0.05, 0.05, 0.05)
const COLOR_MANDO := Color(0.95, 0.7, 0.08)

var _parte_movil: Node3D = null
var _tubo_movil: MeshInstance3D = null


func _ready() -> void:
	_reconstruir()


## Sube o baja la sujeción. La altura es la del punto de sujeción sobre el suelo.
func establecer_altura(altura: float) -> void:
	altura_m = altura


func _reconstruir() -> void:
	if not is_inside_tree():
		return
	for hijo in get_children():
		if hijo.has_meta(&"generado"):
			remove_child(hijo)
			hijo.queue_free()
	var acero := _material(COLOR_ACERO, 0.6, 0.45)
	var goma := _material(COLOR_GOMA, 0.0, 0.9)
	var mando := _material(COLOR_MANDO, 0.1, 0.5)
	var z_columna := -distancia_brazo_m

	# Base en H: dos patines laterales y un travesaño.
	var fijo := _nodo("ParteFija", self)
	for lado in [-1.0, 1.0]:
		_caja(fijo, Vector3(0.06, 0.04, 0.62), Vector3(lado * 0.28, 0.02 + 0.012, z_columna), acero)
		for extremo in [-1.0, 1.0]:
			_caja(fijo, Vector3(0.08, 0.012, 0.08), Vector3(lado * 0.28, 0.006, z_columna + extremo * 0.27), goma)
	_caja(fijo, Vector3(0.56, 0.04, 0.06), Vector3(0.0, 0.032, z_columna), acero)
	# Tubo fijo y mando de bloqueo.
	_cilindro(fijo, RADIO_TUBO_FIJO, altura_tubo_fijo_m, Vector3(0.0, 0.052 + altura_tubo_fijo_m * 0.5, z_columna), acero)
	var pomo := _cilindro(fijo, 0.012, 0.07, Vector3(0.05, altura_tubo_fijo_m - 0.03, z_columna), mando)
	pomo.rotation = Vector3(0.0, 0.0, PI * 0.5)

	# Parte móvil: tubo interior, brazo y placa de sujeción.
	_parte_movil = _nodo("ParteMovil", self)
	_tubo_movil = _cilindro(_parte_movil, RADIO_TUBO_MOVIL, 1.0, Vector3.ZERO, acero)
	_caja(_parte_movil, Vector3(0.04, 0.04, distancia_brazo_m), Vector3(0.0, 0.0, -distancia_brazo_m * 0.5 - 0.01), acero)
	_caja(_parte_movil, Vector3(0.1, 0.1, 0.012), Vector3(0.0, 0.0, -0.006), goma)
	_colocar_parte_movil()


## Coloca la parte móvil a la altura pedida y estira el tubo interior hasta el tubo fijo.
func _colocar_parte_movil() -> void:
	if _parte_movil == null:
		return
	_parte_movil.position = Vector3(0.0, altura_m, 0.0)
	var base_tubo := 0.052 + altura_tubo_fijo_m - SOLAPE_TUBOS
	var largo := maxf(0.05, altura_m + 0.02 - base_tubo)
	var cilindro := _tubo_movil.mesh as CylinderMesh
	cilindro.height = largo
	_tubo_movil.position = Vector3(0.0, 0.02 - largo * 0.5, -distancia_brazo_m)


func _nodo(nombre: String, padre: Node) -> Node3D:
	var nodo := Node3D.new()
	nodo.name = nombre
	nodo.set_meta(&"generado", true)
	padre.add_child(nodo)
	return nodo


func _caja(padre: Node3D, tamano: Vector3, posicion: Vector3, material: Material) -> MeshInstance3D:
	var caja := BoxMesh.new()
	caja.size = tamano
	return _instancia(padre, caja, posicion, material)


func _cilindro(padre: Node3D, radio: float, alto: float, posicion: Vector3, material: Material) -> MeshInstance3D:
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = radio
	cilindro.bottom_radius = radio
	cilindro.height = alto
	cilindro.radial_segments = 20
	return _instancia(padre, cilindro, posicion, material)


func _instancia(padre: Node3D, malla: Mesh, posicion: Vector3, material: Material) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	instancia.mesh = malla
	instancia.position = posicion
	instancia.material_override = material
	padre.add_child(instancia)
	return instancia


static func _material(color: Color, metalico: float, rugosidad: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metalico
	material.roughness = rugosidad
	return material
