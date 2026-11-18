class_name CosteEscena
extends RefCounted
## Recuento de lo que cuesta dibujar una escena: luces en tiempo real, sombras,
## sondas de reflejos, decals, partículas, niebla, mallas y triángulos.
##
## Solo cuenta lo que está visible (lo oculto no se dibuja). Funciona sin tarjeta
## gráfica (headless), así que sirve para tests que vigilan el presupuesto de las
## Pico (tests/rendimiento/test_coste_escena_pico.gd) y para la medición de
## tests/rendimiento/medicion_escena_pico.gd. Las llamadas de dibujo reales solo se
## pueden medir con tarjeta (las escribe el monitor de rendimiento en la consola).


## Devuelve un diccionario con el recuento de lo visible bajo `raiz`.
static func contar(raiz: Node) -> Dictionary:
	var r := {
		"luces": 0,
		"luces_con_sombra": 0,
		"focos": 0,
		"omnidireccionales": 0,
		"direccionales": 0,
		"sondas_reflejos": 0,
		"sondas_reflejos_cada_frame": 0,
		"decals": 0,
		"particulas": 0,
		"volumenes_niebla": 0,
		"mallas": 0,
		"triangulos": 0,
		"materiales": 0,
		"materiales_por_pixel": 0,
		"subvistas": 0,
		"subvistas_cada_frame": 0,
	}
	var materiales := {}
	for nodo: Node in [raiz] + raiz.find_children("*", "", true, false):
		var n3d := nodo as Node3D
		if n3d != null and not n3d.is_visible_in_tree():
			continue
		if nodo is Light3D:
			r.luces += 1
			if (nodo as Light3D).shadow_enabled:
				r.luces_con_sombra += 1
			if nodo is SpotLight3D:
				r.focos += 1
			elif nodo is OmniLight3D:
				r.omnidireccionales += 1
			elif nodo is DirectionalLight3D:
				r.direccionales += 1
		elif nodo is ReflectionProbe:
			r.sondas_reflejos += 1
			if (nodo as ReflectionProbe).update_mode == ReflectionProbe.UPDATE_ALWAYS:
				r.sondas_reflejos_cada_frame += 1
		elif nodo is Decal:
			r.decals += 1
		elif nodo is GPUParticles3D or nodo is CPUParticles3D:
			r.particulas += 1
		elif nodo is FogVolume:
			r.volumenes_niebla += 1
		elif nodo is MeshInstance3D:
			var malla := nodo as MeshInstance3D
			if malla.mesh == null:
				continue
			r.mallas += 1
			r.triangulos += malla.mesh.get_faces().size() / 3
			for i in malla.mesh.get_surface_count():
				var material := malla.get_active_material(i)
				if material != null:
					materiales[material] = true
		elif nodo is MultiMeshInstance3D:
			# Un multimalla es UNA llamada de dibujo con todas sus instancias: cuenta como una malla y sus triángulos son los de la malla por las instancias.
			var multi := (nodo as MultiMeshInstance3D).multimesh
			if multi == null or multi.mesh == null:
				continue
			var instancias := multi.visible_instance_count if multi.visible_instance_count >= 0 else multi.instance_count
			r.mallas += 1
			r.triangulos += multi.mesh.get_faces().size() / 3 * instancias
			var material_multi := (nodo as MultiMeshInstance3D).material_override
			if material_multi != null:
				materiales[material_multi] = true
		elif nodo is SubViewport:
			var vista := nodo as SubViewport
			if vista.render_target_update_mode == SubViewport.UPDATE_DISABLED:
				continue
			r.subvistas += 1
			if vista.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
				r.subvistas_cada_frame += 1
	r.materiales = materiales.size()
	for material: Material in materiales:
		var base := material as BaseMaterial3D
		if base != null and base.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL:
			r.materiales_por_pixel += 1
	return r
