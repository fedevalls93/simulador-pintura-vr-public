class_name AireCabina
extends Node3D
## El aire de la cabina en la portada: gotitas de pulverizado que flotan y derivan hacia
## la extracción (en la cabina de tiro descendente, hacia la rejilla del suelo), nubes de
## bruma y haces de luz bajo las luminarias del techo.
##
## Todo en GPU y sin luces extra: las partículas "se iluminan" solas cuando pasan bajo un
## panel (ver neblina_pulverizado.gdshader). Lo que se pone depende de CalidadPortada:
## en las gafas standalone no hay haces ni bruma (muchas capas transparentes).
##
## Usa solo la interfaz pública de la cabina (booth/): sus luces y su caja interior.

## Medio largo y medio ancho de un panel de luz del techo (m), a lo largo del eje largo
## de la cabina y del corto. La cabina no da el tamaño de sus paneles; esto es decorado.
const SEMIEXTENSION_PANEL_M := Vector2(0.85, 0.2)
## Cuánto se abre el haz por cada metro que baja.
const APERTURA_HAZ := 0.22
## Tamaño del volumen de aire con gotitas alrededor de la pieza (m).
const VOLUMEN_NEBLINA_M := Vector3(3.4, 2.1, 3.0)
const VOLUMEN_BRUMA_M := Vector3(4.2, 1.6, 3.2)
const MAX_HACES := 8

var neblina: GPUParticles3D = null
var bruma: GPUParticles3D = null
var haces: Array[MeshInstance3D] = []

var _centros_paneles := PackedVector4Array()
var _semiextension := SEMIEXTENSION_PANEL_M


## Monta el aire. luces: las de la cabina (focos del techo que apuntan hacia abajo).
## interior: caja interior de la cabina (global). centro: centro de la pieza (global).
## aire: dirección del aire (global) y su velocidad (m/s).
func construir(luces: Array[Light3D], interior: AABB, centro: Vector3, calidad: CalidadPortada,
		aire: Vector3, velocidad_aire: float) -> void:
	for hijo: Node in get_children():
		remove_child(hijo)
		hijo.queue_free()
	haces.clear()
	neblina = null
	bruma = null
	# Paneles alargados a lo largo del eje largo de la cabina.
	_semiextension = SEMIEXTENSION_PANEL_M if interior.size.x >= interior.size.z \
			else Vector2(SEMIEXTENSION_PANEL_M.y, SEMIEXTENSION_PANEL_M.x)
	_centros_paneles = PackedVector4Array()
	for luz: Light3D in luces:
		if _centros_paneles.size() >= MAX_HACES:
			break
		var p := luz.global_position
		_centros_paneles.append(Vector4(p.x, p.y, p.z, 0.0))

	var suelo := interior.position.y if interior.has_volume() else 0.0
	if calidad.haces_luz:
		for k in _centros_paneles.size():
			var c := _centros_paneles[k]
			_crear_haz(Vector3(c.x, c.y - 0.03, c.z), maxf(0.5, c.y - suelo - 0.05), k)
	var direccion := aire.normalized() if not aire.is_zero_approx() else Vector3.RIGHT
	if calidad.particulas_neblina > 0:
		neblina = _crear_particulas("Neblina", calidad.particulas_neblina, _volumen(centro, VOLUMEN_NEBLINA_M, interior),
				direccion, velocidad_aire, false)
	if calidad.particulas_bruma > 0:
		bruma = _crear_particulas("Bruma", calidad.particulas_bruma, _volumen(centro, VOLUMEN_BRUMA_M, interior),
				direccion, velocidad_aire, true)


## Centros de los paneles de luz (para quien quiera iluminar otras partículas igual).
func centros_paneles() -> PackedVector4Array:
	return _centros_paneles


## Pasa a un material de partículas (neblina_pulverizado.gdshader) dónde están los haces.
func configurar_material_haces(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"haces", _centros_paneles)
	material.set_shader_parameter(&"num_haces", _centros_paneles.size())
	material.set_shader_parameter(&"semiextension_panel", _semiextension)
	material.set_shader_parameter(&"apertura", APERTURA_HAZ)


## Caja de "tamano" alrededor de "centro", sin salirse del interior de la cabina.
static func _volumen(centro: Vector3, tamano: Vector3, interior: AABB) -> AABB:
	var caja := AABB(centro - tamano * 0.5, tamano)
	if not interior.has_volume():
		return caja
	var dentro := interior.grow(-0.2)
	var inicio := caja.position.clamp(dentro.position, dentro.end)
	var fin := caja.end.clamp(dentro.position, dentro.end)
	return AABB(inicio, (fin - inicio).max(Vector3(0.1, 0.1, 0.1)))


func _crear_haz(posicion: Vector3, alto: float, indice: int) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://portada/escena/haz_luz.gdshader")
	material.set_shader_parameter(&"semiextension_panel", _semiextension)
	material.set_shader_parameter(&"apertura", APERTURA_HAZ)
	material.set_shader_parameter(&"alto", alto)
	var haz := MeshInstance3D.new()
	haz.name = "Haz%d" % indice
	haz.mesh = QuadMesh.new()
	haz.material_override = material
	haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# El shader mueve los vértices: la caja de visibilidad debe cubrir todo el haz.
	var radio := maxf(_semiextension.x, _semiextension.y) + alto * APERTURA_HAZ + 0.2
	haz.custom_aabb = AABB(Vector3(-radio, -alto - 0.1, -radio), Vector3(radio * 2.0, alto + 0.2, radio * 2.0))
	add_child(haz)
	haz.global_position = posicion
	haces.append(haz)


func _crear_particulas(nombre: String, cantidad: int, volumen: AABB, direccion: Vector3,
		velocidad: float, es_bruma: bool) -> GPUParticles3D:
	var proceso := ParticleProcessMaterial.new()
	proceso.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proceso.emission_box_extents = volumen.size * 0.5
	proceso.direction = direccion
	proceso.spread = 35.0
	proceso.initial_velocity_min = velocidad * 0.4
	proceso.initial_velocity_max = velocidad * 1.3
	proceso.gravity = Vector3(0.0, -0.004 if not es_bruma else 0.0, 0.0)
	if es_bruma:
		proceso.scale_min = 0.55
		proceso.scale_max = 1.35
		proceso.angle_min = -180.0
		proceso.angle_max = 180.0
		proceso.angular_velocity_min = -4.0
		proceso.angular_velocity_max = 4.0
	else:
		proceso.scale_min = 0.006
		proceso.scale_max = 0.016
		# Remolinos suaves del aire.
		proceso.turbulence_enabled = true
		proceso.turbulence_noise_strength = 0.6
		proceso.turbulence_noise_scale = 2.4
		proceso.turbulence_noise_speed = Vector3(0.03, 0.01, 0.03)
		proceso.turbulence_influence_min = 0.02
		proceso.turbulence_influence_max = 0.07

	var material := ShaderMaterial.new()
	material.shader = preload("res://portada/escena/bruma.gdshader") if es_bruma \
			else preload("res://portada/escena/neblina_pulverizado.gdshader")
	configurar_material_haces(material)
	var cuadrado := QuadMesh.new()
	cuadrado.material = material

	var particulas := GPUParticles3D.new()
	particulas.name = nombre
	particulas.amount = cantidad
	particulas.lifetime = 22.0 if es_bruma else 15.0
	particulas.preprocess = particulas.lifetime
	particulas.randomness = 0.5
	particulas.local_coords = false
	particulas.process_material = proceso
	particulas.draw_pass_1 = cuadrado
	particulas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particulas.visibility_aabb = AABB(-volumen.size * 0.5 - Vector3.ONE, volumen.size + Vector3.ONE * 2.0)
	add_child(particulas)
	particulas.global_position = volumen.get_center()
	return particulas
