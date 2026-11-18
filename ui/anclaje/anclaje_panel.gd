class_name AnclajePanel
extends Node
## Componente que ancla un panel de menú (PanelMenu3D) a una pared de la cabina. Lo llevan TODOS los
## paneles de menú (RegistroPaneles) menos el menú de mano, y se comportan igual:
##
## 1. ACOPLADO por defecto: el panel está pegado a la pared, a la altura de los ojos, de frente al
##    alumno que la mira, y grande (se agranda con la distancia: mismo ángulo visual que a la
##    distancia de referencia, ver FichaAnclajePanel). El tamaño de su imagen es fijo: no cuesta
##    rendimiento.
## 2. DESACOPLAR: coger el panel (grip del mando libre, o la rueda pulsada del ratón) y moverlo un
##    poco lo suelta de la pared; viene hacia la mano y se lleva donde se quiera.
## 3. ACOPLAR: al llevarlo cerca de su zona de la pared lo atrae un imán suave y se ve el aviso «se
##    acoplará aquí»; soltarlo a menos de radio_acople_m lo pega solo. «Volver a la pared» (un botón
##    bajo el panel mientras está suelto, o el doble clic del botón central del ratón) lo devuelve de
##    golpe.
## 4. Un panel soltado se queda donde el alumno lo dejó, también al cambiar de pantalla (regla en
##    data/anclaje_paneles/).
##
## El mismo código decide el resultado con el mando y con el ratón: quien lo usa solo le da la mano
## (una función que devuelve la Transform3D de la mano o del rayo del ratón). Las medidas, las
## paredes y el comportamiento salen de ConfiguracionAnclajes (data/anclaje_paneles/); la geometría,
## de CalculoAnclaje (lógica pura con sus tests).
##
## Uso: AnclajePanel.instalar(panel, config, id_panel, proveedor_contexto) y luego establecer_perfil()
## si el panel cambia de papel (el principal: menú, práctica, feria).

## El panel se ha soltado de la pared (false) o se ha acoplado (true).
signal acoplado_cambiado(acoplado: bool)

const TEXTO_VOLVER := "Volver a la pared"
const TEXTO_AVISO := "SE ACOPLARÁ AQUÍ"
## Metadato del panel pequeño que lleva el botón «Volver a la pared» (RegistroPaneles.es_asa()).
const META_ASA := &"asa_de_anclaje"

var panel: PanelMenu3D = null
var config: ConfiguracionAnclajes = null
## Qué panel del registro es ahora (RegistroPaneles.IDS).
var id: StringName = &""
## Devuelve el ContextoAnclaje de ahora (cabina, alumno y su cabeza).
var proveedor: Callable = Callable()
var acoplado: bool = true
## «Volver a la pared»: un botón bajo el panel, en su propio panelito (asa), que solo se ve con el panel
## suelto. Va fuera de la imagen del panel para no tapar ningún control de ninguna pantalla.
var boton_volver: Button = null
var asa: PanelMenu3D = null

var _agarre := AgarrePanel.new()
var _fuente_mano: Callable = Callable()
## Se ha apretado para coger pero la mano aún no se ha movido lo bastante para soltarlo de la pared.
var _pendiente: bool = false
var _distancia_agarre: float = 1.0
var _punto_inicial := Vector3.ZERO
var _fase_traer: float = 1.0
var _desfase_origen := Transform3D.IDENTITY
var _desfase_destino := Transform3D.IDENTITY
var _escala_origen := Vector3.ONE
var _escala_destino := Vector3.ONE
var _movimiento: Tween = null
var _aviso: Node3D = null
var _aviso_marco: MeshInstance3D = null


## Crea el componente y lo cuelga del panel (cuando el panel esté listo). El panel queda acoplado.
static func instalar(panel_: PanelMenu3D, configuracion: ConfiguracionAnclajes, id_panel: StringName,
		proveedor_contexto: Callable) -> AnclajePanel:
	var nuevo := AnclajePanel.new()
	nuevo.name = "Anclaje"
	nuevo.config = configuracion
	nuevo.id = id_panel
	nuevo.proveedor = proveedor_contexto
	nuevo.panel = panel_
	panel_.anclaje = nuevo
	if panel_.is_node_ready():
		panel_.add_child(nuevo)
	else:
		panel_.ready.connect(func() -> void: panel_.add_child(nuevo), CONNECT_ONE_SHOT)
	return nuevo


func _ready() -> void:
	set_process(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_crear_asa()


func _exit_tree() -> void:
	_matar_movimiento()


# --- Estado -------------------------------------------------------------------------------------

func esta_acoplado() -> bool:
	return acoplado


func llevando() -> bool:
	return _agarre.llevando()


## true si el botón «Volver a la pared» se ve (el panel está suelto).
func boton_volver_visible() -> bool:
	return asa != null and asa.visible


## La ficha del panel que es ahora.
func ficha() -> FichaAnclajePanel:
	return config.ficha(id)


## Dónde está el panel acoplado (global, con escala). Sin contexto de cabina, donde está ahora.
func transformacion_acoplada() -> Transform3D:
	var contexto := _contexto()
	var f := ficha()
	if contexto == null or f == null:
		return panel.global_transform
	return CalculoAnclaje.transformacion_acoplada(contexto, config, f)


# --- Colocar ------------------------------------------------------------------------------------

## El panel cambia de papel (el principal: menú → práctica → feria). Acoplado, se va a su sitio nuevo
## de la pared; suelto, se queda donde está o vuelve a la pared según la regla de data/.
func establecer_perfil(nuevo: StringName, animar: bool = true) -> void:
	if not RegistroPaneles.IDS.has(nuevo):
		push_error("AnclajePanel: «%s» no es un panel del registro." % nuevo)
		return
	id = nuevo
	if llevando():
		return
	if acoplado or config.regla_cambio_de_pantalla == ConfiguracionAnclajes.REGLA_ACOPLAR:
		acoplar(animar)


## Lo pega a la pared (animado o de golpe).
func acoplar(animar: bool = true) -> void:
	var cambia := not acoplado
	acoplado = true
	_pendiente = false
	_ocultar_aviso()
	_mostrar_asa(false)
	_mover_a(transformacion_acoplada(), animar)
	if cambia:
		acoplado_cambiado.emit(true)


## «Volver a la pared»: si lo llevan, lo suelta; y lo pega de golpe a su sitio.
func volver_a_la_pared() -> void:
	if llevando():
		_agarre.soltar()
		set_process(false)
	acoplar(false)


## Vuelve a calcular el sitio acoplado (cambió la cabina, el alumno o el panel): sin animación.
## Suelto o llevado, no lo toca.
func recolocar() -> void:
	if acoplado and not llevando():
		acoplar(false)


## El panel se abre (la pausa). Si su pared está a la vista, sale acoplado en ella; si no (el alumno
## mira a otro lado), aparece delante de él, suelto, y se acopla al soltarlo o con «Volver a la
## pared». Los paneles que se quedan donde el alumno los dejó (acoplar_al_abrir = false) no se tocan
## si están sueltos. Si lo lleva el alumno, tampoco.
func abrir() -> void:
	var f := ficha()
	if f == null or llevando() or (not acoplado and not f.acoplar_al_abrir):
		return
	var contexto := _contexto()
	var cabeza := contexto.cabeza_actual() if contexto != null else null
	var destino := transformacion_acoplada()
	if cabeza == null or CalculoAnclaje.a_la_vista(cabeza.global_position, -cabeza.global_transform.basis.z,
			destino.origin, config.angulo_pared_visible_max_grados):
		acoplar(false)
		return
	_soltar_delante(contexto, cabeza)


## true si la zona de anclaje de este panel está ahora a la vista del alumno.
func pared_a_la_vista() -> bool:
	var contexto := _contexto()
	var cabeza := contexto.cabeza_actual() if contexto != null else null
	if cabeza == null:
		return true
	return CalculoAnclaje.a_la_vista(cabeza.global_position, -cabeza.global_transform.basis.z,
			transformacion_acoplada().origin, config.angulo_pared_visible_max_grados)


func _soltar_delante(contexto: ContextoAnclaje, cabeza: Node3D) -> void:
	_matar_movimiento()
	var distancia := config.distancia_delante_vr_m if contexto.con_gafas else config.distancia_delante_escritorio_m
	panel.global_transform = CalculoAnclaje.pose_delante(cabeza.global_position, -cabeza.global_transform.basis.z,
			distancia, config.bajada_delante_m, ficha().escala_ref)
	var cambia := acoplado
	acoplado = false
	_ocultar_aviso()
	_mostrar_asa(true)
	if cambia:
		acoplado_cambiado.emit(false)


# --- Coger, llevar y soltar ----------------------------------------------------------------------

## Empieza a llevar el panel. fuente_mano: Callable que devuelve la Transform3D global de la mano (o
## del rayo del ratón). Acoplado, el panel no se suelta de la pared hasta que la mano se mueve
## umbral_desacople_m. Devuelve false si el panel no se puede coger.
func coger(fuente_mano: Callable) -> bool:
	if llevando():
		return true
	if panel == null or not panel.agarrable or not fuente_mano.is_valid():
		return false
	var mano: Transform3D = fuente_mano.call()
	if not _agarre.coger(panel, mano):
		return false
	_fuente_mano = fuente_mano
	_matar_movimiento()
	_pendiente = acoplado
	_fase_traer = 1.0
	_distancia_agarre = panel.global_position.distance_to(mano.origin)
	_punto_inicial = mano.origin - mano.basis.z * _distancia_agarre
	set_process(true)
	return true


## Suelta lo que se lleva: cerca de su zona se pega a la pared; si no, se queda donde está.
func soltar() -> void:
	if not llevando():
		return
	var pendiente := _pendiente
	var pose := _agarre.pose_con(_mano())
	_agarre.soltar()
	set_process(false)
	_pendiente = false
	_ocultar_aviso()
	if pendiente:
		return
	var distancia := pose.origin.distance_to(transformacion_acoplada().origin)
	if CalculoAnclaje.decision_al_soltar(distancia, config) == CalculoAnclaje.SOLTAR_ACOPLAR:
		acoplar(true)


func _process(delta: float) -> void:
	if not llevando():
		set_process(false)
		return
	var mano := _mano()
	if _pendiente:
		var punto := mano.origin - mano.basis.z * _distancia_agarre
		if punto.distance_to(_punto_inicial) < config.umbral_desacople_m:
			return
		_despegar(mano)
	if _fase_traer < 1.0:
		_fase_traer = minf(_fase_traer + delta / maxf(config.duracion_movimiento_s, 0.001), 1.0)
		var t := _fase_traer * _fase_traer * (3.0 - 2.0 * _fase_traer)
		_agarre.desfase = _desfase_origen.interpolate_with(_desfase_destino, t)
		_agarre.escala = _escala_origen.lerp(_escala_destino, t)
	var pose := _agarre.pose_con(mano)
	var destino := transformacion_acoplada()
	var distancia := pose.origin.distance_to(destino.origin)
	# El imán atrae suavemente el panel hacia su zona; el aviso sale cuando soltarlo lo acoplaría.
	panel.global_transform = CalculoAnclaje.mezclar(pose, destino, CalculoAnclaje.peso_iman(distancia, config))
	if CalculoAnclaje.esta_en_zona(distancia, config):
		_mostrar_aviso(destino)
	else:
		_ocultar_aviso()


## La mano se ha movido lo bastante: el panel se suelta de la pared y viene hacia ella.
func _despegar(mano: Transform3D) -> void:
	_pendiente = false
	acoplado = false
	var actual := panel.global_transform
	_desfase_origen = _agarre.desfase
	_desfase_destino = Transform3D(mano.basis.orthonormalized().inverse() * actual.basis.orthonormalized(),
			Vector3(0.0, 0.0, -config.distancia_al_coger_m))
	_escala_origen = _agarre.escala
	_escala_destino = Vector3.ONE * ficha().escala_ref
	_fase_traer = 0.0
	_mostrar_asa(true)
	acoplado_cambiado.emit(false)


func _mano() -> Transform3D:
	if _fuente_mano.is_valid():
		return _fuente_mano.call()
	return panel.global_transform


# --- Movimiento ----------------------------------------------------------------------------------

func _mover_a(destino: Transform3D, animar: bool) -> void:
	_matar_movimiento()
	if not animar or config.duracion_movimiento_s <= 0.0 or not panel.is_inside_tree() or not panel.is_visible_in_tree():
		panel.global_transform = destino
		return
	var origen := panel.global_transform
	_movimiento = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_movimiento.tween_method(func(t: float) -> void:
		if is_instance_valid(panel):
			panel.global_transform = CalculoAnclaje.mezclar(origen, destino, t), 0.0, 1.0, config.duracion_movimiento_s)


func _matar_movimiento() -> void:
	if _movimiento != null and _movimiento.is_valid():
		_movimiento.kill()
	_movimiento = null


func _contexto() -> ContextoAnclaje:
	if not proveedor.is_valid():
		return null
	return proveedor.call() as ContextoAnclaje


# --- Botón «Volver a la pared» y aviso -------------------------------------------------------------

func _crear_asa() -> void:
	var alto_m := config.boton_volver_ancho_m * config.boton_volver_px.y / config.boton_volver_px.x
	asa = PanelMenu3D.new()
	asa.name = "Asa"
	asa.tamano_m = Vector2(config.boton_volver_ancho_m, alto_m)
	asa.resolucion_px = Vector2i(config.boton_volver_px)
	asa.agarrable = false
	asa.visible = not acoplado
	asa.set_meta(META_ASA, true)
	var raiz := Control.new()
	raiz.name = "AsaVolver"
	raiz.theme = TemaIndustrial.tema()
	boton_volver = ComponentesUI.boton(TEXTO_VOLVER, "BotonPrimario", config.boton_volver_px.y)
	boton_volver.name = "VolverALaPared"
	boton_volver.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	boton_volver.pressed.connect(volver_a_la_pared)
	raiz.add_child(boton_volver)
	asa.establecer_contenido(raiz)
	panel.add_child(asa)
	# Justo bajo el borde de abajo del panel (y de su marco), centrado.
	asa.position = Vector3(0.0, -(panel.tamano_m.y * 0.5 + PanelMenu3D.MARCO_MARGEN_M + config.boton_volver_separacion_m + alto_m * 0.5), 0.0)


func _mostrar_asa(si: bool) -> void:
	if asa != null:
		asa.visible = si


func _mostrar_aviso(destino: Transform3D) -> void:
	if _aviso == null:
		_crear_aviso()
	_aviso.visible = true
	_aviso.global_transform = destino


func _ocultar_aviso() -> void:
	if _aviso != null:
		_aviso.visible = false


## Un marco amarillo translúcido, en la zona donde se acoplaría, con el texto. Se crea la primera vez
## que hace falta (un panel que no se suelta no gasta nada).
func _crear_aviso() -> void:
	_aviso = Node3D.new()
	_aviso.name = "AvisoAcople"
	_aviso.top_level = true
	_aviso.visible = false
	panel.add_child(_aviso)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = config.color_aviso
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = panel.tamano_m + Vector2.ONE * config.grosor_borde_aviso_m * 2.0
	_aviso_marco = MeshInstance3D.new()
	_aviso_marco.mesh = quad
	_aviso_marco.material_override = material
	_aviso_marco.position = Vector3(0.0, 0.0, 0.004)
	_aviso_marco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aviso.add_child(_aviso_marco)
	var texto := Label3D.new()
	texto.text = TEXTO_AVISO
	texto.font_size = 96
	texto.pixel_size = panel.tamano_m.x / 1400.0
	texto.modulate = TemaIndustrial.ACENTO
	texto.outline_modulate = Color.BLACK
	texto.outline_size = 14
	texto.position = Vector3(0.0, panel.tamano_m.y * 0.5 + config.grosor_borde_aviso_m + 0.06, 0.006)
	texto.no_depth_test = true
	_aviso.add_child(texto)
