extends GutTest
## El nivel del líquido se lee siempre, sea cual sea el color del producto (arreglos de la mesa, 18 nov 2026, 2.ª tanda): con pintura blanca no se veía
## hasta dónde llegaba. El líquido de la rutina lleva un tono oscuro de contraste de data/rutina/ (no el color del producto), con un anillo fino de
## nivel sobre su superficie, el borde de las bocas marcado, el exceso rebosado en el canal de la copa con el mismo tono, un indicador de «llena» y de
## «orificio tapado». Lo mismo en el vaso de mezcla, el de recogida y el depósito de la pistola.

const DT := 1.0 / 72.0

var cfg: ConfiguracionRutina
var mesa: ControladorRutina


func before_each() -> void:
	cfg = ConfiguracionRutina.por_defecto()
	mesa = ControladorRutina.new()
	add_child_autofree(mesa)
	mesa.colocar(Transform3D.IDENTITY, true)


func _abrir(producto: FichaProducto, previa := {}) -> void:
	mesa.abrir(producto, 20.0, false, previa)


## Luminancia relativa (WCAG) de un color y contraste entre dos.
func _luminancia(c: Color) -> float:
	var canal := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * canal.call(c.r) + 0.7152 * canal.call(c.g) + 0.0722 * canal.call(c.b)


func _contraste(a: Color, b: Color) -> float:
	var la := _luminancia(a)
	var lb := _luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Los colores de vértice de una malla se guardan en 8 bits: se comparan con ese margen.
func _igual(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01


func _tiene(colores: PackedColorArray, color: Color) -> bool:
	for c in colores:
		if _igual(c, color):
			return true
	return false


func _blanca() -> FichaProducto:
	var blanca := Fichas.producto("acabado_poliuretano").duplicate() as FichaProducto
	blanca.color = Color.WHITE
	return blanca


func test_el_tono_del_liquido_contrasta_con_pintura_blanca_y_su_anillo_con_el_liquido() -> void:
	assert_gte(_contraste(cfg.color_liquido, Color.WHITE), 7.0, "oscuro: contra la pintura blanca se lee de sobra")
	assert_gte(_contraste(cfg.color_liquido, Color(0.9, 0.93, 0.97)), 7.0, "y contra el vidrio del vaso")
	assert_gte(_contraste(cfg.color_anillo_nivel, cfg.color_liquido), 4.5, "el anillo se ve sobre el líquido")
	assert_gte(_contraste(cfg.color_anillo_lleno, cfg.color_liquido), 4.5, "también el anillo de «lleno»")
	assert_gte(_contraste(cfg.color_borde_recipientes, Color(0.8, 0.82, 0.85)), 2.5, "el borde naranja se distingue del aluminio de la copa")
	assert_ne(cfg.color_anillo_nivel, cfg.color_anillo_lleno, "el anillo cambia de color al llenarse")
	assert_eq(cfg.color_liquido.a, 1.0, "opaco: la mesa solo admite un objeto con transparencia a la vez (el vidrio del vaso)")


func test_el_liquido_no_lleva_el_color_del_producto_ni_siquiera_el_blanco() -> void:
	for producto in [_blanca(), Fichas.producto("imprimacion_epoxi"), Fichas.producto("base_bicapa")]:
		_abrir(producto, {"base": 200.0, "endurecedor": 66.0, "mesa": {"recogida": {ModeloMezcla.BASE: 30.0}, "copa": {ModeloMezcla.BASE: 40.0}}})
		mesa.procesar(0.2, [])
		var vaso := mesa.get_node("Vaso/Liquido") as MeshInstance3D
		var color_vaso := ((vaso.material_override as ShaderMaterial).get_shader_parameter(&"color")) as Color
		assert_true(color_vaso.is_equal_approx(cfg.color_liquido), "%s: el líquido del vaso, con el tono de contraste" % producto.id)
		assert_ne(color_vaso, producto.color)
		var copa := mesa.get_node("Mesa/LiquidoCopa") as MeshInstance3D
		assert_true(copa.visible, "el líquido de la copa se ve")
		var colores_copa: PackedColorArray = copa.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		assert_true(_igual(colores_copa[0], cfg.color_liquido), "%s: el disco de líquido de la copa, del tono de contraste" % producto.id)
		# El del vaso de recogida va en la propia malla del vaso (una por escalón de nivel).
		var recogida := mesa.get_node("recogida") as MeshInstance3D
		var colores: PackedColorArray = recogida.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		assert_true(_tiene(colores, cfg.color_liquido), "%s: el líquido del vaso de recogida, del tono de contraste" % producto.id)
		assert_true(_tiene(colores, cfg.color_anillo_nivel), "con su anillo de nivel")


func test_el_chorro_de_lo_que_se_vierte_lleva_el_tono_de_contraste() -> void:
	_abrir(_blanca())
	var lata := ControladorRutina.ID_LATA_BASE
	var pico := mesa.centro_vaso() + Vector3(0.0, cfg.alto_vaso_m + 0.04, 0.0)
	GestosMesa.verter(mesa, lata, 90.0, pico, 1.0)
	var chorro := mesa.get_node("Chorro") as MeshInstance3D
	assert_true(chorro.visible)
	assert_true((chorro.material_override as StandardMaterial3D).albedo_color.is_equal_approx(cfg.color_liquido), "el chorro, también oscuro con pintura blanca")


func test_un_anillo_fino_marca_el_nivel_del_vaso_de_mezcla() -> void:
	_abrir(Fichas.producto("imprimacion_epoxi"))
	mesa.procesar(0.2, [])
	assert_false(mesa.estado_visual()["anillo_vaso"], "vaso vacío, sin anillo")
	mesa.vaso().base_ml = 300.0
	mesa.procesar(DT, [])
	assert_true(mesa.estado_visual()["anillo_vaso"], "con líquido, el anillo se ve siempre")
	var anillo := mesa.get_node("Vaso/AnilloNivel") as MeshInstance3D
	var altura := mesa.vaso().altura_liquido_m()
	assert_almost_eq(anillo.position.y, altura, 0.0001, "a la altura de la superficie del líquido")
	assert_almost_eq(anillo.scale.x, mesa.vaso().radio_a(altura) + 0.0003, 0.0001, "con el radio del vaso a esa altura (cónico)")
	var colores: PackedColorArray = anillo.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	assert_true(_igual(colores[0], cfg.color_anillo_nivel), "el anillo del vaso, amarillo")
	# Sube con el nivel.
	mesa.vaso().base_ml = 500.0
	mesa.procesar(DT, [])
	assert_gt(anillo.position.y, altura)


func test_la_copa_se_ve_llena_cuando_rebosa_y_el_orificio_se_ilumina_al_taparlo() -> void:
	_abrir(_blanca())
	var tapa := EntradaMano.crear(&"izquierda", Transform3D(Basis.IDENTITY, mesa.orificio_copa()), 0.0)
	mesa.procesar(DT, [tapa])
	var visual := mesa.estado_visual()
	assert_true(visual["orificio_iluminado"], "tapado, la zona del orificio se ilumina")
	assert_false(visual["copa_llena"])
	assert_false(visual["rebose"])
	# Se llena (el mismo vertido que los demás pasos) hasta rebosar por el canal.
	mesa.vaso().base_ml = 300.0
	mesa.vaso().endurecedor_ml = 100.0
	var boca := mesa.boca_copa() + Vector3(0.0, 0.04, 0.0)
	var pose := GestosMesa.verter(mesa, ControladorRutina.ID_VASO, 140.0, boca, 6.0, &"derecha", [tapa])
	assert_true(mesa.copa().esta_llena(), "ha rebosado")
	visual = mesa.estado_visual()
	assert_true(visual["copa_llena"], "el anillo de la copa cambia de color: llena")
	assert_true(visual["rebose"], "el exceso que cae al canal se ve")
	assert_true(visual["orificio_iluminado"])
	var disco := mesa.get_node("Mesa/LiquidoCopa") as MeshInstance3D
	var colores: PackedColorArray = disco.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	assert_true(_igual(colores[colores.size() - 1], cfg.color_anillo_lleno), "anillo verde")
	# El exceso del canal y el hilo que cae llevan el mismo tono de contraste.
	var avisos := mesa.get_node("Mesa/AvisosCopa") as MeshInstance3D
	var colores_avisos: PackedColorArray = avisos.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	assert_true(_tiene(colores_avisos, cfg.color_liquido), "el rebose, con el tono de contraste")
	assert_true(_tiene(colores_avisos, cfg.color_orificio_tapado), "y la zona del orificio, iluminada")
	# Se destapa: se va todo.
	GestosMesa.soltar(mesa, &"derecha", pose)
	mesa.procesar(DT, [EntradaMano.crear(&"izquierda", Transform3D(Basis.IDENTITY, Vector3(5, 5, 5)), 0.0)])
	visual = mesa.estado_visual()
	assert_false(visual["orificio_iluminado"], "sin mano en el orificio, apagado")
	assert_false(visual["copa_llena"] and visual["rebose"])


func test_las_bocas_de_los_recipientes_llevan_un_borde_marcado() -> void:
	var borde := cfg.color_borde_recipientes
	var con_borde := func(partes: Array) -> int:
		var n := 0
		for p: Dictionary in partes:
			if _igual(p["color"] as Color, borde):
				n += 1
		return n
	var vaso := VasoMezcla.new(cfg)
	assert_eq(con_borde.call(ModelosMesa.copa(cfg, "Ford Cup")), 2, "la copa: la boca y el canal del rebosadero")
	assert_eq(con_borde.call(ModelosMesa.recogida(cfg)), 1, "el vaso de recogida")
	assert_eq(con_borde.call(ModelosMesa.escalas_vaso(cfg, vaso)), 1, "el vaso de mezcla")
	var deposito := VasoMezcla.deposito(cfg)
	var malla := ModelosMesa.nivel_deposito(cfg, deposito, 0.0, false)
	var colores: PackedColorArray = malla.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	assert_true(_tiene(colores, borde), "el depósito de la pistola: el borde de la boca, aunque esté vacío")


func test_el_deposito_de_la_pistola_tiene_nivel_anillo_y_marca_de_lleno_con_el_mismo_tono() -> void:
	_abrir(_blanca(), {"mesa": {"deposito": {ModeloMezcla.BASE: 150.0, ModeloMezcla.ENDURECEDOR: 50.0}}})
	mesa.procesar(0.2, [])
	var nivel := mesa.get_node("NivelDeposito") as MeshInstance3D
	assert_true(nivel.visible)
	var colores: PackedColorArray = nivel.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	assert_true(_tiene(colores, cfg.color_liquido), "el líquido del depósito, del tono de contraste")
	assert_true(_tiene(colores, cfg.color_anillo_nivel), "con su anillo")
	assert_true(_tiene(colores, cfg.color_borde_recipientes), "y la boca marcada")
	assert_false(mesa.estado_visual()["deposito_lleno"])
	var lleno := ControladorRutina.new()
	add_child_autofree(lleno)
	lleno.colocar(Transform3D.IDENTITY, true)
	lleno.abrir(_blanca(), 20.0, false, {"mesa": {"deposito": {ModeloMezcla.BASE: 450.0, ModeloMezcla.ENDURECEDOR: 150.0}}})
	lleno.procesar(0.2, [])
	assert_true(lleno.estado_visual()["deposito_lleno"], "lleno, la marca cambia de color")
	var colores_lleno: PackedColorArray = (lleno.get_node("NivelDeposito") as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	assert_true(_tiene(colores_lleno, cfg.color_anillo_lleno))
	assert_false(_tiene(colores_lleno, cfg.color_borde_recipientes), "la marca naranja de la boca pasa a verde")


func test_un_solo_objeto_con_transparencia_visible_aunque_todo_se_vea() -> void:
	_abrir(_blanca(), {"base": 200.0, "endurecedor": 66.0, "mesa": {"deposito": {ModeloMezcla.BASE: 150.0}, "copa": {ModeloMezcla.BASE: 60.0},
			"recogida": {ModeloMezcla.BASE: 30.0}}})
	mesa.procesar(0.2, [EntradaMano.crear(&"derecha", Transform3D(Basis.IDENTITY, mesa.punto_gancho().global_position), 0.0)])
	var transparentes := 0
	for nodo: Node in mesa.find_children("*", "GeometryInstance3D", true, false):
		var g := nodo as GeometryInstance3D
		var m := g.material_override as BaseMaterial3D
		if g.is_visible_in_tree() and m != null and (m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA \
				or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS):
			transparentes += 1
	assert_eq(transparentes, 1, "solo el vidrio del vaso: los niveles, las bolas y la zona de agarre son opacos o con tramado")
