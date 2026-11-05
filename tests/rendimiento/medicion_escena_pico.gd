extends GutTest
## Medición (no es un test: no lo ejecuta tools/check.sh) de lo que dibuja la escena
## principal en el menú con el preset de las Pico: llamadas de dibujo, triángulos y
## objetos que manda dibujar Godot, más el recuento de la escena (luces, sondas de
## reflejos, decals, partículas, mallas). Las cifras de docs/rendimiento.md
## («Pico: lo que se ha recortado») salen de aquí.
##
## Necesita una tarjeta con Vulkan (en Linux sin tarjeta, Vulkan por software:
## docs/dependencias.md) y el renderizador de las Pico (Mobile):
##     VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a tools/bin/godot \
##         --path . --xr-mode off --rendering-driver vulkan --rendering-method mobile \
##         -s res://addons/gut/gut_cmdln.gd \
##         -gtest=res://tests/rendimiento/medicion_escena_pico.gd -gexit
## Sin gafas solo se dibuja un ojo (la cámara del modo escritorio, mirando la pieza y
## el menú): en las gafas son dos ojos, así que llamadas y triángulos son el doble.
## El tiempo de GPU con Vulkan por software no se parece al de las gafas (lo hace la
## CPU): solo sirve para comparar antes y después en el mismo equipo.
## La vista usa la escala de resolución del preset; con la variable de entorno
## MEDIR_ESCALA (p. ej. MEDIR_ESCALA=1.0) se mide con otra, para separar lo que
## ahorra la escala de lo que ahorran los demás recortes.
## Sin tarjeta (headless) escribe solo el recuento de la escena.

const ESCENA := preload("res://core/principal.tscn")
## Lado de la vista: el de un ojo de las Pico con escala 1 sería 2160; aquí, menos,
## para que el render por software no tarde tanto (no cambia llamadas ni triángulos).
const LADO_VISTA := Vector2i(1080, 1080)
const FRAMES_ESPERA := 30
const FRAMES_MEDIDA := 60

var _vista: SubViewport
var _principal: Node3D
var _preset_original: PresetCalidad


func before_all() -> void:
	_preset_original = Calidad.preset_actual
	Calidad.aplicar(Calidad.cargar_preset(Calidad.PRESET_PICO))


func after_all() -> void:
	Calidad.aplicar(_preset_original)


func test_medir_escena_del_menu_en_pico() -> void:
	var preset := Calidad.preset_actual
	_vista = SubViewport.new()
	_vista.size = LADO_VISTA
	_vista.msaa_3d = preset.msaa_3d as Viewport.MSAA
	_vista.positional_shadow_atlas_size = preset.tamano_atlas_sombras
	var escala := preset.escala_resolucion
	if OS.has_environment("MEDIR_ESCALA"):
		escala = OS.get_environment("MEDIR_ESCALA").to_float()
	_vista.scaling_3d_scale = escala
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child_autofree(_vista)
	_principal = ESCENA.instantiate()
	# En las Pico no hay ventana del profesor (es una tercera cámara solo del PC).
	(_principal.get_node("InterfazSesion") as InterfazSesion).mostrar_panel_profesor = false
	_vista.add_child(_principal)
	var rid := _vista.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for i in FRAMES_ESPERA:
		await get_tree().process_frame

	var recuento := CosteEscena.contar(_principal)
	gut.p("== Escena (menú, preset %s, escala %.2f) ==" % [preset.id, escala])
	for clave: String in recuento:
		gut.p("  %s: %s" % [clave, str(recuento[clave])])

	if DisplayServer.get_name() == "headless":
		gut.p("Sin tarjeta: no hay llamadas de dibujo que medir.")
		pass_test("solo recuento")
		return
	var suma := {"llamadas": 0, "triangulos": 0, "objetos": 0, "llamadas_sombras": 0, "gpu_ms": 0.0}
	for i in FRAMES_MEDIDA:
		await get_tree().process_frame
		var visible := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
		var sombras := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
		suma.llamadas += RenderingServer.viewport_get_render_info(rid, visible,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		suma.triangulos += RenderingServer.viewport_get_render_info(rid, visible,
			RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		suma.objetos += RenderingServer.viewport_get_render_info(rid, visible,
			RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)
		suma.llamadas_sombras += RenderingServer.viewport_get_render_info(rid, sombras,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		suma.gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	gut.p("== Lo que dibuja Godot por frame (un ojo, media de %d frames) ==" % FRAMES_MEDIDA)
	gut.p("  llamadas de dibujo: %.0f" % (suma.llamadas / float(FRAMES_MEDIDA)))
	gut.p("  triángulos: %.0f" % (suma.triangulos / float(FRAMES_MEDIDA)))
	gut.p("  objetos: %.0f" % (suma.objetos / float(FRAMES_MEDIDA)))
	gut.p("  llamadas de dibujo de sombras: %.0f" % (suma.llamadas_sombras / float(FRAMES_MEDIDA)))
	gut.p("  GPU (software, solo para comparar): %.1f ms" % (suma.gpu_ms / FRAMES_MEDIDA))
	pass_test("medición")
