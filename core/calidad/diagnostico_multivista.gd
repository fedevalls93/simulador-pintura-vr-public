class_name DiagnosticoMultivista
extends Node
## Diagnóstico del error de render "multivista" que salía en cada frame en la Pico 4:
##   ERROR: Layers of our texture doesn't match view count for this framebuffer.
## (seguido de "Parameter framebuffer is null", "Mismatch fragment shader output
## mask…" y "!draw_list.active"). Es una pasada de render que mezcla una textura de
## una capa con la imagen de dos ojos de las gafas (o al revés).
##
## Lo crea el autoload Calidad. Escucha el registro de errores (Rendimiento) y, la
## primera vez que sale ese error:
##   1. Escribe en la consola (logcat) cómo está montado el render: gafas, vistas,
##      foveado, MSAA, escala y cada SubViewport de la escena (estado_render()).
##   2. Si el preset lo permite (diagnostico_multivista) y hay gafas, busca qué
##      ajuste lo provoca quitando de uno en uno (BiseccionAjustes): foveado, MSAA,
##      paneles de menú y demás SubViewports, efectos de la ventana. Cada prueba dura
##      menos de un segundo. Si al quitar uno el error deja de salir, se queda quitado
##      en esta sesión y lo dice:
##        [diagnostico] Multivista: el error desaparece sin foveado. Se deja quitado …
##      Esa línea es la que hay que pasar a Claude para dejar el arreglo fijo en data/.
## Mientras busca, el registro no calla los errores (los necesita para contar).

## Texto que identifica el error (es parte del mensaje de Godot).
const FRAGMENTO_ERROR := "view count"
const FRAMES_ASENTAR := 10
const FRAMES_MEDIDA := 30

## Ha terminado la búsqueda: estado es un BiseccionAjustes.ESTADO_* y culpable el
## nombre del ajuste (vacío si no se encontró).
signal diagnostico_terminado(estado: StringName, culpable: String)

## Si se busca el culpable (si no, solo se describe el render).
var buscar_culpable: bool = false

var _registro: RegistroErrores = null
var _biseccion: BiseccionAjustes = null
var _visto: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_conectar_registro.call_deferred()


func configurar(preset: PresetCalidad) -> void:
	buscar_culpable = preset.diagnostico_multivista


## Conecta con el registro de errores (lo usan los tests con uno propio).
func usar_registro(registro: RegistroErrores) -> void:
	if _registro != null and _registro.error_nuevo.is_connected(_al_error_nuevo):
		_registro.error_nuevo.disconnect(_al_error_nuevo)
	_registro = registro
	if _registro != null:
		_registro.error_nuevo.connect(_al_error_nuevo)


func en_marcha() -> bool:
	return _biseccion != null and not _biseccion.terminado()


func _conectar_registro() -> void:
	if _registro != null:
		return
	var rendimiento := get_node_or_null(^"/root/Rendimiento")
	if rendimiento != null and rendimiento.get(&"registro_errores") is RegistroErrores:
		usar_registro(rendimiento.get(&"registro_errores"))


func _al_error_nuevo(_clave: String, texto: String) -> void:
	if _visto or not texto.contains(FRAGMENTO_ERROR):
		return
	_visto = true
	print("[diagnostico] Multivista: ha salido «%s». Estado del render:" % texto)
	for linea: String in estado_render().split("\n"):
		print("[diagnostico]   ", linea)
	var vista := get_viewport()
	if not buscar_culpable or vista == null or not vista.use_xr:
		print("[diagnostico] Multivista: no se busca el culpable (sin gafas o desactivado en el preset).")
		return
	var sospechosos := sospechosos_actuales()
	var nombres := PackedStringArray()
	for sospechoso: Dictionary in sospechosos:
		nombres.append(sospechoso["nombre"])
	print("[diagnostico] Multivista: se prueba a quitar, de uno en uno: %s." % ", ".join(nombres))
	_registro.mantener_visible(true)
	_biseccion = BiseccionAjustes.new(sospechosos,
		func() -> int: return _registro.veces_que_contienen(FRAGMENTO_ERROR), FRAMES_ASENTAR, FRAMES_MEDIDA)
	set_process(true)


func _process(_delta: float) -> void:
	if _biseccion == null or not _biseccion.paso():
		return
	set_process(false)
	_registro.mantener_visible(false)
	for linea: String in _biseccion.informe:
		print("[diagnostico]   ", linea)
	match _biseccion.estado:
		BiseccionAjustes.ESTADO_ENCONTRADO:
			print("[diagnostico] Multivista: el error desaparece sin %s. Se deja quitado en esta sesión. Pasa esta línea a Claude." % _biseccion.culpable)
		BiseccionAjustes.ESTADO_INTERMITENTE:
			print("[diagnostico] Multivista: el error no sale en cada frame; no se puede aislar así. Pasa a Claude las líneas [diagnostico].")
		_:
			print("[diagnostico] Multivista: sigue saliendo sin ninguno de esos ajustes (viene del motor o del runtime de las gafas). Pasa a Claude las líneas [diagnostico].")
	diagnostico_terminado.emit(_biseccion.estado, _biseccion.culpable)


## Lo que se puede quitar en marcha, del más al menos probable (solo lo que está activo).
func sospechosos_actuales() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var raiz := get_viewport()
	var xr := XRServer.find_interface("OpenXR") as OpenXRInterface
	if xr != null and xr.is_initialized() and xr.is_foveation_supported() and xr.foveation_level > 0:
		var nivel := xr.foveation_level
		var dinamico := xr.foveation_dynamic
		var quitar_foveado := func() -> void:
			xr.foveation_dynamic = false
			xr.foveation_level = 0
		var poner_foveado := func() -> void:
			xr.foveation_level = nivel
			xr.foveation_dynamic = dinamico
		lista.append({"nombre": "foveado", "quitar": quitar_foveado, "poner": poner_foveado})
	if raiz != null and raiz.msaa_3d != Viewport.MSAA_DISABLED:
		var msaa := raiz.msaa_3d
		lista.append({"nombre": "MSAA",
			"quitar": func() -> void: raiz.msaa_3d = Viewport.MSAA_DISABLED,
			"poner": func() -> void: raiz.msaa_3d = msaa})
	var paneles: Array = get_tree().get_nodes_in_group(&"paneles_menu").filter(
		func(n: Node) -> bool: return n.has_method(&"pausar_redibujado"))
	var otras := _subviewports_ajenos_a(paneles)
	if not paneles.is_empty() or not otras.is_empty():
		var modos: Array = otras.map(func(v: SubViewport) -> int: return v.render_target_update_mode)
		var quitar_vistas := func() -> void:
			for p: Node in paneles:
				if is_instance_valid(p):
					p.call(&"pausar_redibujado", true)
			for v: SubViewport in otras:
				if is_instance_valid(v):
					v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var poner_vistas := func() -> void:
			for p: Node in paneles:
				if is_instance_valid(p):
					p.call(&"pausar_redibujado", false)
			for i: int in otras.size():
				if is_instance_valid(otras[i]):
					otras[i].render_target_update_mode = modos[i]
		lista.append({"nombre": "paneles de menú y otras vistas (SubViewport)",
			"quitar": quitar_vistas, "poner": poner_vistas})
	if raiz != null and (not is_equal_approx(raiz.scaling_3d_scale, 1.0) or raiz.use_taa or raiz.use_debanding
			or raiz.screen_space_aa != Viewport.SCREEN_SPACE_AA_DISABLED):
		var escala := raiz.scaling_3d_scale
		var taa := raiz.use_taa
		var debanding := raiz.use_debanding
		var ssaa := raiz.screen_space_aa
		var quitar_efectos := func() -> void:
			raiz.scaling_3d_scale = 1.0
			raiz.use_taa = false
			raiz.use_debanding = false
			raiz.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		var poner_efectos := func() -> void:
			raiz.scaling_3d_scale = escala
			raiz.use_taa = taa
			raiz.use_debanding = debanding
			raiz.screen_space_aa = ssaa
		lista.append({"nombre": "escala 3D y efectos de la ventana",
			"quitar": quitar_efectos, "poner": poner_efectos})
	return lista


## Descripción del render para la consola: gafas, vista principal y SubViewports.
func estado_render() -> String:
	var lineas := PackedStringArray()
	var xr := XRServer.find_interface("OpenXR") as OpenXRInterface
	if xr != null and xr.is_initialized():
		lineas.append("gafas: %d vistas, imagen %s por ojo, foveado %s (nivel %d, dinámico %s)" % [
			xr.get_view_count(), str(xr.get_render_target_size()),
			"sí" if xr.is_foveation_supported() else "no", xr.foveation_level, str(xr.foveation_dynamic)])
	else:
		lineas.append("gafas: no (OpenXR sin arrancar)")
	var raiz := get_viewport()
	if raiz != null:
		lineas.append("ventana: use_xr %s, msaa_3d %d, escala 3D %.2f (modo %d), vrs %d, taa %s, debanding %s, aa pantalla %d" % [
			str(raiz.use_xr), raiz.msaa_3d, raiz.scaling_3d_scale, raiz.scaling_3d_mode, raiz.vrs_mode,
			str(raiz.use_taa), str(raiz.use_debanding), raiz.screen_space_aa])
		var camara := raiz.get_camera_3d()
		lineas.append("cámara de la ventana: %s (%s)" % [
			camara.name if camara != null else "ninguna", camara.get_class() if camara != null else "-"])
	for vista: SubViewport in _subviewports():
		var camara := vista.get_camera_3d()
		lineas.append("SubViewport %s: %s, use_xr %s, 3D %s, msaa_3d %d, vrs %d, actualizar %d, cámara %s" % [
			_ruta_corta(vista), str(vista.size), str(vista.use_xr), "no" if vista.disable_3d else "sí",
			vista.msaa_3d, vista.vrs_mode, vista.render_target_update_mode,
			camara.name if camara != null else "ninguna"])
	return "\n".join(lineas)


func _subviewports() -> Array[SubViewport]:
	var lista: Array[SubViewport] = []
	for nodo: Node in get_tree().root.find_children("*", "SubViewport", true, false):
		lista.append(nodo as SubViewport)
	return lista


func _subviewports_ajenos_a(paneles: Array) -> Array[SubViewport]:
	var lista: Array[SubViewport] = []
	for vista: SubViewport in _subviewports():
		var de_panel := false
		for p: Node in paneles:
			if p.is_ancestor_of(vista):
				de_panel = true
		if not de_panel and vista.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			lista.append(vista)
	return lista


func _ruta_corta(nodo: Node) -> String:
	var ruta := str(get_tree().root.get_path_to(nodo))
	return ruta if ruta.length() <= 60 else "…" + ruta.right(59)
