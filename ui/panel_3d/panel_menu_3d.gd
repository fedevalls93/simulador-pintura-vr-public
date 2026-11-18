class_name PanelMenu3D
extends Node3D
## Panel de menú colocado en el mundo 3D: una interfaz 2D (Control) dibujada en
## un SubViewport y pegada a un rectángulo con marco.
##
## Se maneja igual en VR y en escritorio: un puntero (PunteroMando o PunteroRaton)
## calcula dónde corta su rayo al panel con interseccion_rayo() y le envía los
## eventos de ratón con enviar_*(). El panel está en el grupo "paneles_menu".
## Ningún campo de texto del panel abre el teclado del sistema (en las Pico tapa la
## escena y bloquea el simulador): se escribe con TecladoVirtual.
## La cara visible mira hacia +Z local.

const GRUPO := &"paneles_menu"
## Grosor y margen del marco que rodea la pantalla (m).
const MARCO_GROSOR_M := 0.025
const MARCO_MARGEN_M := 0.02
const ACENTO_ALTO_M := 0.008

## Tamaño de la pantalla en el mundo (m).
@export var tamano_m: Vector2 = Vector2(0.8, 0.5)
## Resolución de la interfaz (px). Misma proporción que tamano_m.
@export var resolucion_px: Vector2i = Vector2i(1280, 800)
## Tamaño (px) con el que se maquetan los controles. Vector2i.ZERO = el mismo que
## resolucion_px. Si es mayor, la interfaz se dibuja reducida en resolucion_px: así
## un panel se maqueta una vez y en las Pico se dibuja con menos píxeles (preset de
## calidad) sin que cambie la colocación de nada.
@export var resolucion_logica_px: Vector2i = Vector2i.ZERO
## Si false, los punteros lo ignoran.
@export var interactivo: bool = true
## Si el alumno lo puede coger con el grip del mando libre (o la rueda pulsada) y
## dejarlo donde quiera. Todo panel agarrable lleva el componente de anclaje a la pared
## (AnclajePanel, ui/anclaje/); el único que no se agarra es el menú de mano
## (RegistroPaneles).
@export var agarrable: bool = true

## Veces por segundo que se redibuja la interfaz (0 = en cada frame). La pone el
## preset de calidad (frecuencia_panel_menu_hz); en las Pico ahorra GPU. Al recibir
## un evento del puntero se redibuja enseguida, así que responde igual.
var frecuencia_redibujado_hz: float = 0.0
var viewport: SubViewport = null
## El componente que lo ancla a la pared de la cabina (null en el menú de mano).
var anclaje: AnclajePanel = null
var _desde_redibujado_s: float = 0.0
## Todo lo que se ve del panel (pantalla, marco y franja): se encoge en vertical al abrirse la
## portada como una persiana (establecer_apertura) sin tocar la escala del panel.
var _visual: Node3D = null
var _pantalla: MeshInstance3D = null
var _contenido_pendiente: Control = null
var _ultimo_pixel: Vector2 = Vector2(-1.0, -1.0)


func _ready() -> void:
	add_to_group(GRUPO)
	viewport = SubViewport.new()
	viewport.name = "Interfaz"
	viewport.size = resolucion_px
	_aplicar_resolucion_logica()
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.gui_embed_subwindows = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	get_tree().node_added.connect(_al_anadir_nodo)
	var calidad := get_node_or_null(^"/root/Calidad")
	if calidad != null:
		calidad.preset_aplicado.connect(_al_aplicar_preset)
		if calidad.get(&"preset_actual") != null:
			_al_aplicar_preset(calidad.preset_actual)
	set_process(frecuencia_redibujado_hz > 0.0)
	if _contenido_pendiente != null:
		viewport.add_child(_contenido_pendiente)
		_contenido_pendiente = null

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var quad := QuadMesh.new()
	quad.size = tamano_m
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = viewport.get_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_pantalla = MeshInstance3D.new()
	_pantalla.name = "Pantalla"
	_pantalla.mesh = quad
	_pantalla.material_override = material
	_pantalla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(_pantalla)
	_crear_marco()
	if not is_visible_in_tree():
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


## Cambia los píxeles con que se dibuja (p. ej. el preset de calidad de las Pico).
## La maqueta (resolucion_logica_px) no cambia.
func establecer_resolucion(px: Vector2i) -> void:
	if px.x <= 0 or px.y <= 0:
		return
	if resolucion_logica_px == Vector2i.ZERO:
		resolucion_logica_px = resolucion_px
	resolucion_px = px
	if viewport != null:
		viewport.size = px
		_aplicar_resolucion_logica()
		_redibujar()


func _aplicar_resolucion_logica() -> void:
	if resolucion_logica_px != Vector2i.ZERO and resolucion_logica_px != resolucion_px:
		viewport.size_2d_override = resolucion_logica_px
		viewport.size_2d_override_stretch = true
	else:
		viewport.size_2d_override = Vector2i.ZERO
		viewport.size_2d_override_stretch = false


## Cada cuánto se redibuja (veces por segundo; 0 = en cada frame).
func establecer_frecuencia_redibujado(hz: float) -> void:
	frecuencia_redibujado_hz = maxf(hz, 0.0)
	set_process(frecuencia_redibujado_hz > 0.0)
	if viewport != null and is_visible_in_tree():
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if frecuencia_redibujado_hz <= 0.0 \
				else SubViewport.UPDATE_ONCE


## Cualquier campo de texto que aparezca dentro del panel (p. ej. al cambiar de
## pantalla del menú), sin teclado del sistema.
func _al_anadir_nodo(nodo: Node) -> void:
	if (nodo is LineEdit or nodo is TextEdit) and viewport != null and viewport.is_ancestor_of(nodo):
		ComponentesUI.sin_teclado_del_sistema(nodo)


func _al_aplicar_preset(preset: PresetCalidad) -> void:
	establecer_frecuencia_redibujado(preset.frecuencia_panel_menu_hz)


## Oculto no se dibuja (un SubViewport en UPDATE_ALWAYS gasta GPU aunque no se vea).
func _notification(que: int) -> void:
	if que == NOTIFICATION_VISIBILITY_CHANGED and viewport != null:
		if is_visible_in_tree():
			viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if frecuencia_redibujado_hz <= 0.0 \
					else SubViewport.UPDATE_ONCE
		else:
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	_desde_redibujado_s += delta
	if _desde_redibujado_s >= 1.0 / frecuencia_redibujado_hz:
		_redibujar()


func _redibujar() -> void:
	_desde_redibujado_s = 0.0
	if viewport != null and frecuencia_redibujado_hz > 0.0 and is_visible_in_tree():
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## Pone la interfaz 2D del panel (se escala al tamaño del viewport).
func establecer_contenido(contenido: Control) -> void:
	contenido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ComponentesUI.sin_teclado_del_sistema(contenido)
	if viewport == null:
		_contenido_pendiente = contenido
	else:
		viewport.add_child(contenido)


## Abre o cierra la «persiana» del panel (0 = cerrado, 1 = abierto): solo cambia cómo se ve, no su
## tamaño ni su escala. La usa la portada al aparecer el menú.
func establecer_apertura(apertura: float) -> void:
	if _visual != null:
		_visual.scale = Vector3(1.0, maxf(0.02, apertura), 1.0)


## Dónde corta un rayo (coordenadas globales) a la pantalla.
## Devuelve {} si no la corta, o {"distancia": m, "pixel": Vector2, "punto": Vector3}.
## Solo cuenta si el rayo llega por delante.
func interseccion_rayo(origen: Vector3, direccion: Vector3) -> Dictionary:
	if not is_visible_in_tree():
		return {}
	var inversa := global_transform.affine_inverse()
	var origen_local := inversa * origen
	var direccion_local := inversa.basis * direccion
	if direccion_local.z >= -0.000001:
		return {}
	var t := -origen_local.z / direccion_local.z
	if t < 0.0:
		return {}
	var punto_local := origen_local + direccion_local * t
	var mitad := tamano_m * 0.5
	if absf(punto_local.x) > mitad.x or absf(punto_local.y) > mitad.y:
		return {}
	var punto := global_transform * punto_local
	return {
		"distancia": origen.distance_to(punto),
		"pixel": local_a_pixel(Vector2(punto_local.x, punto_local.y)),
		"punto": punto,
	}


## Coordenadas locales (m, centro = 0) a píxel de la interfaz.
func local_a_pixel(local: Vector2) -> Vector2:
	return Vector2(
		(local.x / tamano_m.x + 0.5) * resolucion_px.x,
		(0.5 - local.y / tamano_m.y) * resolucion_px.y)


## Píxel dibujado (resolucion_px) a coordenadas de la maqueta (resolucion_logica_px), las
## de los controles de la interfaz.
func pixel_a_maqueta(pixel: Vector2) -> Vector2:
	if resolucion_logica_px == Vector2i.ZERO or resolucion_px.x <= 0 or resolucion_px.y <= 0:
		return pixel
	return pixel * Vector2(resolucion_logica_px) / Vector2(resolucion_px)


## Tamaño de la maqueta (px): el que tienen los controles de la interfaz.
func tamano_maqueta() -> Vector2i:
	return resolucion_logica_px if resolucion_logica_px != Vector2i.ZERO else resolucion_px


## Los enviar_*() reciben el píxel DIBUJADO (el que devuelve interseccion_rayo(), de
## resolucion_px) y lo pasan a la maqueta: el SubViewport reparte los eventos en las
## coordenadas de los controles (resolucion_logica_px). Si no se convierte, con la
## resolución reducida de las Pico (pausa y menú de mano) el clic cae al 75 % del sitio.
func enviar_movimiento(pixel: Vector2, boton_pulsado: bool) -> void:
	pixel = pixel_a_maqueta(pixel)
	var evento := InputEventMouseMotion.new()
	evento.position = pixel
	evento.global_position = pixel
	evento.relative = pixel - _ultimo_pixel if _ultimo_pixel.x >= 0.0 else Vector2.ZERO
	evento.button_mask = MOUSE_BUTTON_MASK_LEFT if boton_pulsado else 0
	_ultimo_pixel = pixel
	_empujar(evento)


func enviar_boton(pixel: Vector2, pulsado: bool, boton: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	pixel = pixel_a_maqueta(pixel)
	var evento := InputEventMouseButton.new()
	evento.position = pixel
	evento.global_position = pixel
	evento.button_index = boton
	evento.pressed = pulsado
	evento.button_mask = MOUSE_BUTTON_MASK_LEFT if (pulsado and boton == MOUSE_BUTTON_LEFT) else 0
	_ultimo_pixel = pixel
	_empujar(evento)


## Rueda del ratón (desplazar listas).
func enviar_rueda(pixel: Vector2, hacia_arriba: bool) -> void:
	enviar_boton(pixel, true, MOUSE_BUTTON_WHEEL_UP if hacia_arriba else MOUSE_BUTTON_WHEEL_DOWN)
	enviar_boton(pixel, false, MOUSE_BUTTON_WHEEL_UP if hacia_arriba else MOUSE_BUTTON_WHEEL_DOWN)


## El puntero ha salido del panel: quita el resaltado de los botones.
func enviar_salida() -> void:
	enviar_movimiento(Vector2(-1000.0, -1000.0), false)
	_ultimo_pixel = Vector2(-1.0, -1.0)


## Reenvía una tecla (escritorio) si hay un campo de texto con el foco.
## Devuelve true si la ha usado.
func enviar_tecla(evento: InputEventKey) -> bool:
	if viewport == null or not (viewport.gui_get_focus_owner() is LineEdit):
		return false
	# Esc (pausa), Tab (menú de mano) y las teclas de función son del simulador, no del campo.
	var codigo := evento.keycode if evento.keycode != KEY_NONE else evento.physical_keycode
	if codigo == KEY_ESCAPE or codigo == KEY_TAB or (codigo >= KEY_F1 and codigo <= KEY_F12):
		return false
	_empujar(evento)
	return true


func _empujar(evento: InputEvent) -> void:
	if viewport != null:
		viewport.push_input(evento, true)
		_redibujar()


func _crear_marco() -> void:
	var marco := MeshInstance3D.new()
	marco.name = "Marco"
	var caja := BoxMesh.new()
	caja.size = Vector3(tamano_m.x + MARCO_MARGEN_M * 2.0, tamano_m.y + MARCO_MARGEN_M * 2.0, MARCO_GROSOR_M)
	marco.mesh = caja
	marco.position = Vector3(0.0, 0.0, -MARCO_GROSOR_M * 0.5 - 0.001)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("1b1f22")
	material.metallic = 0.4
	material.roughness = 0.55
	marco.material_override = material
	_visual.add_child(marco)
	# Franja amarilla en el canto superior: misma seña que la cabecera de la interfaz.
	var acento := MeshInstance3D.new()
	acento.name = "Acento"
	var tira := BoxMesh.new()
	tira.size = Vector3(tamano_m.x + MARCO_MARGEN_M * 2.0, ACENTO_ALTO_M, MARCO_GROSOR_M + 0.002)
	acento.mesh = tira
	acento.position = Vector3(0.0, tamano_m.y * 0.5 + MARCO_MARGEN_M + ACENTO_ALTO_M * 0.5, -MARCO_GROSOR_M * 0.5)
	var material_acento := StandardMaterial3D.new()
	material_acento.albedo_color = TemaIndustrial.ACENTO
	material_acento.roughness = 0.5
	acento.material_override = material_acento
	_visual.add_child(acento)
