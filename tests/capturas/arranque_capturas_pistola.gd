extends SceneTree
## Captura de la pistola de perfil (docs/capturas/pistola-perfil.png) y en tres cuartos
## (docs/capturas/pistola-tres-cuartos.png), con el modelo de PC (assets/pistola/pistola_pc.glb, que
## genera tools/generar_pistola.py). La punta de la boquilla (PuntaBoquilla de gun/pistola.tscn) se
## marca con una bolita roja. Fondo gris de cabina. No es un test.
##
## Uso (necesita pantalla):  tools/capturas.sh pistola

const CARPETA := "res://docs/capturas"
const TAMANO := Vector2i(1000, 1100)
const FONDO := Color(0.66, 0.67, 0.69)
## Centro aproximado de la pistola respecto a su agarre (m): a donde mira la cámara.
const CENTRO := Vector3(0.0, 0.15, -0.04)


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	var vista := SubViewport.new()
	vista.size = TAMANO
	vista.own_world_3d = true
	vista.msaa_3d = Viewport.MSAA_4X
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vista)
	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.background_mode = Environment.BG_COLOR
	entorno.environment.background_color = FONDO
	entorno.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.environment.ambient_light_color = Color(0.85, 0.87, 0.9)
	entorno.environment.ambient_light_energy = 0.6
	vista.add_child(entorno)
	for datos: Array in [[Vector3(-40, 30, 0), 1.6], [Vector3(-20, 150, 0), 0.8], [Vector3(60, -60, 0), 0.4]]:
		var luz := DirectionalLight3D.new()
		luz.rotation_degrees = datos[0]
		luz.light_energy = datos[1]
		vista.add_child(luz)
	var pistola := (load("res://gun/pistola.tscn") as PackedScene).instantiate() as Node3D
	pistola.process_mode = Node.PROCESS_MODE_DISABLED
	vista.add_child(pistola)
	var cono := pistola.find_child("Cono", true, false) as Node3D
	if cono != null:
		cono.visible = false
	var marca := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.003
	esfera.height = 0.006
	var rojo := StandardMaterial3D.new()
	rojo.albedo_color = Color(0.9, 0.1, 0.05)
	rojo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	esfera.material = rojo
	marca.mesh = esfera
	marca.position = (pistola.get_node("PuntaBoquilla") as Node3D).position
	pistola.add_child(marca)
	var camara := Camera3D.new()
	camara.fov = 30.0
	vista.add_child(camara)
	# Perfil: la cámara a la derecha de la pistola (boquilla hacia la izquierda de la imagen).
	for toma: Array in [["pistola-perfil.png", Vector3(0.95, 0.0, 0.0)], ["pistola-tres-cuartos.png", Vector3(0.62, 0.28, -0.62)]]:
		camara.position = CENTRO + (toma[1] as Vector3)
		camara.look_at(CENTRO, Vector3.UP)
		for k in 6:
			await process_frame
		vista.get_texture().get_image().save_png(CARPETA.path_join(toma[0]))
		print("Captura: ", toma[0])
	quit()
