extends SceneTree
## Capturas de los vasos medidores (docs/capturas/vasos/): cada vaso de data/rutina/vasos/ tal como se dibuja en la mesa (vidrio, líquido y lo impreso),
## de frente y girado para ver sus reglas de diluyente, vacío y con líquido claro y oscuro (el nivel tiene que verse a través de las marcas). Fondo gris
## de cabina. No es un test.
##
## Uso (necesita pantalla):  tools/capturas.sh vasos

const CARPETA := "res://docs/capturas/vasos"
const TAMANO := Vector2i(900, 1100)
const FONDO := Color(0.55, 0.57, 0.6)
const LIQUIDO_CLARO := Color(0.93, 0.93, 0.9)

var _vista: SubViewport
var _camara: Camera3D
var _raiz: Node3D


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA))
	var cfg := ConfiguracionRutina.por_defecto()
	_vista = SubViewport.new()
	_vista.size = TAMANO
	_vista.own_world_3d = true
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vista)
	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.background_mode = Environment.BG_COLOR
	entorno.environment.background_color = FONDO
	_vista.add_child(entorno)
	_camara = Camera3D.new()
	_camara.fov = 30.0
	_vista.add_child(_camara)
	for vaso in FichaVasoMedidor.todos():
		var forma := VasoMezcla.medidor(cfg, vaso)
		var giros := [0.0] if vaso.graduado() else [0.0, -60.0, 60.0, -120.0, 120.0]
		for liquido: Array in [["vacio", Color(0, 0, 0, 0), 0.0], ["claro", LIQUIDO_CLARO, 0.55], ["oscuro", cfg.color_liquido, 0.55]]:
			for giro: float in giros:
				if liquido[0] != "vacio" and giro != 0.0 and giro != 60.0:
					continue
				_montar(cfg, vaso, forma, liquido[1], float(liquido[2]), giro)
				for k in 4:
					await process_frame
				var nombre := "%s-%s%s.png" % [vaso.id, liquido[0], "" if giro == 0.0 else "-giro%+d" % roundi(giro)]
				_vista.get_texture().get_image().save_png(CARPETA.path_join(nombre))
				print("Captura: ", nombre)
	quit()


## El vaso girado `giro` grados (para ver las reglas de los lados) con líquido de ese color hasta esa fracción de su marca más alta.
func _montar(cfg: ConfiguracionRutina, vaso: FichaVasoMedidor, forma: VasoMezcla, color: Color, fraccion: float, giro: float) -> void:
	if _raiz != null:
		_raiz.queue_free()
	_raiz = Node3D.new()
	_vista.add_child(_raiz)
	_raiz.rotation_degrees.y = giro
	var vidrio := MeshInstance3D.new()
	vidrio.mesh = MallasSimples.fusionar(ModelosMesa.vidrio_vaso(vaso))
	vidrio.material_override = MallasSimples.material_color(Color(0.9, 0.93, 0.97, 0.3))
	_raiz.add_child(vidrio)
	var escalas := MeshInstance3D.new()
	escalas.mesh = MallasSimples.fusionar(ModelosMesa.escalas_vaso(cfg, vaso, forma))
	escalas.material_override = ModelosMesa.material_impreso()
	_raiz.add_child(escalas)
	if color.a > 0.0:
		var h := forma.altura_de_ml(vaso.marca_mas_alta_ml() * fraccion)
		var liquido := MeshInstance3D.new()
		liquido.mesh = MallasSimples.cilindro(forma.radio_a(h), vaso.radio_fondo_m, h, 32, true, false)
		liquido.material_override = MallasSimples.material_color(color)
		liquido.position.y = h * 0.5
		_raiz.add_child(liquido)
	# De frente, a la altura del centro del vaso, a la distancia justa para que quepa entero.
	var centro := Vector3(0.0, vaso.alto_m * 0.5, 0.0)
	_camara.position = centro + Vector3(0.0, 0.03, vaso.alto_m / (2.0 * tan(deg_to_rad(_camara.fov * 0.5))) * 1.25)
	_camara.look_at(centro)
