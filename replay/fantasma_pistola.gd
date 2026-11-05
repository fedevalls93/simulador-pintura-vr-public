class_name FantasmaPistola
extends Node3D
## La pistola de la repetición: el modelo de gun/ semitransparente (para no
## confundirla con la que el alumno tiene en la mano) y, si se quiere, su cono de
## pulverización. Solo se dibuja: no tiene lógica, no lee el gatillo ni publica
## telemetría.
##
## El modelo y la posición de la boquilla se leen de la escena de la pistola
## (gun/pistola.tscn: nodos "Modelo" y "PuntaBoquilla", ver gun/README.md) sin
## instanciar su script. Así, si se cambia el modelo de la pistola, la repetición
## usa el nuevo. Si no se encuentran, se dibuja una pistola simplificada.
##
## Uso: colocar(telemetria) en cada frame. La telemetría trae la posición de la
## boquilla, el eje de pulverización y el eje del abanico: con eso se recoloca
## toda la pistola (convención de gun/: −Z = eje de pulverización, +X = eje mayor
## del abanico, en el marcador de la punta).

const ESCENA_PISTOLA := "res://gun/pistola.tscn"
const NODO_MODELO := "Modelo"
const NODO_PUNTA := "PuntaBoquilla"

## Dónde está la punta de la boquilla respecto al origen de la pistola (mano).
var punta_local: Transform3D = Transform3D.IDENTITY
## true si el modelo sale de gun/pistola.tscn (false = pistola simplificada).
var usa_modelo_de_gun: bool = false

var _ficha: FichaPistola = null
var _punta: Node3D = null
var _cono: ConoPulverizacion = null
var _material: StandardMaterial3D = null


## Construye la pistola. color: el de la pistola (con transparencia en el alfa).
func configurar(ficha_pistola: FichaPistola, color: Color, mostrar_cono: bool) -> void:
	_ficha = ficha_pistola
	name = "PistolaRepeticion"
	_material = StandardMaterial3D.new()
	_material.albedo_color = color
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	_material.emission_enabled = true
	_material.emission = Color(color, 1.0) * 0.35
	_material.roughness = 0.4
	var modelo := _modelo_de_gun()
	usa_modelo_de_gun = modelo != null
	if modelo == null:
		modelo = _modelo_simplificado()
	modelo.name = "Modelo"
	add_child(modelo)
	_aplicar_material(modelo)
	_punta = Node3D.new()
	_punta.name = "Punta"
	_punta.transform = punta_local
	add_child(_punta)
	if mostrar_cono:
		_cono = ConoPulverizacion.new()
		_cono.name = "Cono"
		_cono.color = Color(color, 1.0)
		_punta.add_child(_cono)


## Coloca la pistola según una muestra de telemetría (coordenadas globales).
func colocar(m: TelemetriaPistola) -> void:
	if m == null:
		return
	var boquilla := Transform3D(base_boquilla(m.direccion, m.eje_abanico), m.posicion_boquilla_m)
	global_transform = boquilla * punta_local.affine_inverse()
	if _cono != null and _ficha != null and _ficha.distancia_referencia_m > 0.0:
		# Como el cono de gun/: semiejes por metro de distancia (el abanico crece en línea recta).
		var por_metro := 0.5 / _ficha.distancia_referencia_m
		var longitud := m.distancia_superficie_m if m.apunta_a_pieza else -1.0
		_cono.actualizar(m.anchura_abanico_m * por_metro, m.alto_abanico_m * por_metro, longitud,
				m.apertura_gatillo if m.gatillo_pulsado else 0.0)


## Posición global de la punta de la boquilla (para los tests).
func posicion_boquilla() -> Vector3:
	return _punta.global_position if _punta != null else global_position


## Base de la punta de la boquilla: −Z = dirección de pulverización, +X = eje del abanico.
static func base_boquilla(direccion: Vector3, eje_abanico: Vector3) -> Basis:
	var z := -direccion.normalized()
	if z.length_squared() < 0.5:
		z = Vector3.BACK
	var x := eje_abanico - z * eje_abanico.dot(z)
	if x.length_squared() < 1e-6:
		# Eje del abanico no válido: cualquiera perpendicular al de pulverización.
		x = Vector3.UP.cross(z) if absf(z.y) < 0.99 else Vector3.RIGHT
	x = x.normalized()
	var y := z.cross(x)
	return Basis(x, y, z)


## El modelo de gun/pistola.tscn (sin su script) y la posición de su boquilla. null si no se encuentran.
func _modelo_de_gun() -> Node3D:
	if not ResourceLoader.exists(ESCENA_PISTOLA):
		return null
	var escena := load(ESCENA_PISTOLA) as PackedScene
	if escena == null:
		return null
	var estado := escena.get_state()
	var modelo: Node3D = null
	var transformacion_modelo := Transform3D.IDENTITY
	var punta_encontrada := false
	for i in estado.get_node_count():
		# Solo los hijos directos de la raíz de la pistola.
		if str(estado.get_node_path(i, true)) != ".":
			continue
		var nombre := str(estado.get_node_name(i))
		var transformacion := Transform3D.IDENTITY
		for p in estado.get_node_property_count(i):
			if estado.get_node_property_name(i, p) == &"transform":
				transformacion = estado.get_node_property_value(i, p)
		if nombre == NODO_PUNTA:
			punta_local = transformacion
			punta_encontrada = true
		elif nombre == NODO_MODELO and estado.get_node_instance(i) != null:
			var instancia := estado.get_node_instance(i).instantiate() as Node3D
			if instancia != null:
				modelo = instancia
				transformacion_modelo = transformacion
	if modelo == null or not punta_encontrada:
		if modelo != null:
			modelo.free()
		punta_local = Transform3D.IDENTITY
		return null
	modelo.transform = transformacion_modelo
	return modelo


## Pistola simplificada (cuerpo y boquilla), con la boquilla en el origen.
func _modelo_simplificado() -> Node3D:
	punta_local = Transform3D.IDENTITY
	var raiz := Node3D.new()
	var cuerpo := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.03, 0.04, 0.15)
	cuerpo.mesh = caja
	cuerpo.position = Vector3(0.0, 0.0, 0.09)
	raiz.add_child(cuerpo)
	var boquilla := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.008
	cilindro.bottom_radius = 0.012
	cilindro.height = 0.03
	boquilla.mesh = cilindro
	boquilla.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	boquilla.position = Vector3(0.0, 0.0, 0.015)
	raiz.add_child(boquilla)
	return raiz


func _aplicar_material(nodo: Node) -> void:
	var malla := nodo as GeometryInstance3D
	if malla != null:
		malla.material_override = _material
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for hijo in nodo.get_children():
		_aplicar_material(hijo)
