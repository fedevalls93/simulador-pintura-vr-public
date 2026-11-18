class_name ControladorRutina
extends Node3D
## La mesa de preparación y los gestos de la rutina física (fase 3d: «Mezclar», «Medir la viscosidad con la copa», purgar, limpiar y
## probar la pistola). Dibuja la mesa con sus objetos (bote de pintura de 1 l, de endurecedor de 0,5 l, botella de diluyente, vaso de mezcla
## con escalas, copa Ford 4 sobre su trípode con el vaso de recogida debajo, cubo de purga, probeta, trapo, botella de disolvente de limpieza,
## pulsador «Empezar la mezcla de nuevo», el cuadro con el termómetro y el cronómetro y el gancho de la pistola) y, cada fotograma, lee las
## manos y decide:
##
##   - qué objeto se coge y se suelta (AgarreObjetos: agarre por encima de un umbral, sin física);
##   - cuánto cae al inclinar un recipiente (Vertido: depende del ángulo y del tiempo) y dónde cae: los botes en el vaso, el vaso en la
##     copa, el vaso de recogida de vuelta en el vaso; lo que no cae en ningún recipiente se derrama;
##   - si el orificio de la copa está tapado por una mano, cuánto dura su hilo y qué mide el cronómetro (CopaViscosidad);
##   - si se pulsa el pulsador (la mezcla se tira y se vuelve a empezar).
##
## No decide qué pasa con la pintura: cuenta lo que ha hecho el alumno por señales y GestorSesion (core/) lo convierte en viscosidad, depósito
## y defectos. Tampoco sabe de gafas ni de ratón: recibe las manos como EntradaMano (core/tipos/) de quien se las dé (el rig de xr/), así que
## el mismo código decide el resultado con los dos manejos.
##
## Presupuesto (Pico): mallas sencillas con colores en los vértices (MallasSimples, ModelosMesa), materiales sin sombreado, sin texturas
## (salvo la probeta), luces ni sombras, sin partículas ni fluidos (los niveles son cilindros escalados y el chorro es un solo cilindro
## compartido). Un solo objeto con transparencia (el vaso de mezcla). Mientras se pinta no se dibuja nada (abierta = false).
## Rendimiento (docs/rendimiento.md, «Mesa: coger y verter»): en cada fotograma solo se mueven mallas; lo que cambia se avisa a los demás
## (señales) y se escribe en los textos 3D como mucho periodo_avisos_mesa_s (10 veces por segundo) y solo si cambia; la vibración se repite
## cada periodo_vibracion_s; los materiales solo se tocan cuando cambia su color. Ningún recurso se crea en cada fotograma.
##
## La pistola cuelga de su gancho y se COGE con la mano de la pistola: la purga, la limpieza y la probeta llegan por procesar_pistola(muestra)
## (la telemetría de gun/, que conecta core/principal): rutina/ no toca nodos de gun/.
##
## Interfaz pública: abrir() / cerrar(), establecer_fuente_manos(), procesar() (los tests lo llaman con gestos sintéticos), procesar_pistola(),
## reiniciar_mezcla(), hay_objeto_al_alcance(), punto_gancho(), mezcla(), estado_mesa(), señales de abajo. Ver rutina/README.md.

## Ha cambiado lo que hay en el vaso de mezcla (ml de cada componente y ml derramados). Como mucho cada periodo_avisos_mesa_s y al dejar de verter.
signal mezcla_cambiada(base_ml: float, endurecedor_ml: float, diluyente_ml: float, derramado_ml: float)
## Ha cambiado lo demás de la mesa (botes, copa, vaso de recogida, rebosado): el diccionario de estado_mesa(). Con la misma frecuencia.
signal recipientes_cambiados(estado: Dictionary)
## Se ha pulsado «Empezar la mezcla de nuevo»: los ml que se han tirado (todo lo que se había sacado de los botes).
signal mezcla_reiniciada(tirado_ml: float)
## Se ha hecho una medida con la copa (ver CopaViscosidad.medida_hecha).
signal medida_hecha(medido_s: float, real_s: float, valida: bool, motivo: String)
## La mesa se ha abierto (true) o cerrado (false).
signal abierta_cambiada(abierta: bool)
## Hay que hacer vibrar el mando de esa mano con esa amplitud (0–1). Como mucho cada periodo_vibracion_s mientras dura (o si cambia la fuerza).
signal vibracion_pedida(mano: StringName, amplitud: float)
## Lo purgado en el cubo ha cambiado (ml y segundos al cubo, ml fuera del cubo); sale como mucho cada 0,15 s y al dejar de disparar.
signal purga_cambiada(ml: float, segundos: float, fuera_ml: float)
## Lo limpiado ha cambiado (metros frotados con el trapo y grados girados con la boquilla en el cubo).
signal limpieza_cambiada(frotado_m: float, giro_grados: float)
## Se ha hecho una prueba de abanico en la probeta (cuántas van, distancia media, reparto desigual de la mancha y si sale torcida).
signal probeta_cambiada(veces: int, distancia_m: float, desviacion: float, torcida: bool)
## La mano de la pistola ha cogido la pistola del gancho / la ha vuelto a dejar (core/principal la cuelga o se la da a la mano).
signal pistola_cogida(mano: StringName)
signal pistola_soltada

const ID_LATA_BASE := &"lata_base"
const ID_LATA_ENDURECEDOR := &"lata_endurecedor"
const ID_LATA_DILUYENTE := &"lata_diluyente"
const ID_VASO := &"vaso"
const ID_RECOGIDA := &"recogida"
const ID_TRAPO := &"trapo"
const ID_PISTOLA := &"pistola"
const IDS_LATAS: Array[StringName] = [ID_LATA_BASE, ID_LATA_ENDURECEDOR, ID_LATA_DILUYENTE]
## Lo que se puede coger y verter (los botes y los dos vasos).
const IDS_VERTER: Array[StringName] = [ID_LATA_BASE, ID_LATA_ENDURECEDOR, ID_LATA_DILUYENTE, ID_VASO, ID_RECOGIDA]
const COMPONENTE_DE_LATA := {
	ID_LATA_BASE: ModeloMezcla.BASE,
	ID_LATA_ENDURECEDOR: ModeloMezcla.ENDURECEDOR,
	ID_LATA_DILUYENTE: ModeloMezcla.DILUYENTE,
}
## Dónde cae lo que se vierte (además de fuera).
const DESTINO_COPA := &"copa"
const DESTINO_NINGUNO := &""

## Cuadro de números de las ayudas y del termómetro: tamaño de letra y píxel.
const TAMANO_LETRA := 48
const PIXEL_TEXTO_M := 0.0006
const LIQUIDO_VASO := preload("res://rutina/liquido_vaso.gdshader")
const AMARILLO_AYUDA := Color(1.0, 0.8, 0.1)
const VERDE_AYUDA := Color(0.3, 1.0, 0.45)

@export var configuracion: ConfiguracionRutina

## true mientras la mesa está a la vista (la rutina se hace).
var abierta: bool = false
## Producto que se mezcla y temperatura del taller del intento.
var producto: FichaProducto = null
var temperatura_c: float = 20.0
## Con la ayuda visual de Fácil.
var ayuda_visual: bool = false

var _vaso: VasoMezcla = null
var _recogida: VasoMezcla = null
var _agarre: AgarreObjetos = null
var _copa: CopaViscosidad = null
var _latas: Dictionary = {}
var _fuente: Object = null
var _pistola_a_la_derecha: bool = true
var _espejo_construido: float = 0.0
var _ultimas_entradas: Array = []
var _gatillo_anterior: Dictionary = {}
var _agarre_anterior: Dictionary = {}
var _ultima_medida: Dictionary = {}
var _viscosidad_s: float = 0.0
var _gotas_reloj: float = 0.0
var _chorro_activo: bool = false
var _purga: PurgaPistola = null
var _limpieza: LimpiezaPistola = null
var _probeta: ProbetaAbanico = null
var _ultima_muestra: TelemetriaPistola = null
var _tiempo_muestra_s: float = -1.0
var _pistola_permitida: bool = true
## true si la pistola venía sin limpiar (hace falta purgar más hasta que se frota con el trapo) y cuánto tuerce el abanico la boquilla sucia.
var _sin_limpiar: bool = false
var _asimetria_base: float = 0.0
var _giro_basis_anterior: Dictionary = {}
var _aviso_s: float = 0.0
var _desde_emision_purga_s: float = 0.0
var _hay_cambio_purga: bool = false
var _desde_textura_s: float = 0.0
var _textura_sucia: bool = false
var _chorro_purga_activo: bool = false
var _rebosado_ml: float = 0.0
var _devuelto_ml: float = 0.0
var _pulsador_armado: Dictionary = {}
# Frecuencia de avisos, textos y vibración (rendimiento).
var _reloj_s: float = 0.0
var _desde_aviso_s: float = 0.0
var _hay_cambio_mezcla: bool = false
var _desde_textos_s: float = 0.0
var _vibracion_ultima: Dictionary = {}
var _producto_etiqueta: String = ""
var _altura_vaso_dibujada: float = -1.0

# Nodos.
var _mesa: Node3D = null
var _decorado: MeshInstance3D = null
var _nodo_vaso: Node3D = null
var _malla_liquido: MeshInstance3D = null
var _malla_resalte: MeshInstance3D = null
var _malla_chorro: MeshInstance3D = null
var _liquido_copa: MeshInstance3D = null
var _liquido_recogida: MeshInstance3D = null
var _mallas_objeto: Dictionary = {}
var _texto_temperatura: Label3D = null
var _texto_cronometro: Label3D = null
var _texto_cifras: Label3D = null
var _gancho: Node3D = null
var _marco: Transform3D = Transform3D.IDENTITY
var _punto_pistola: Marker3D = null
var _material_opaco: StandardMaterial3D = null
var _material_liquido_vaso: ShaderMaterial = null
var _material_liquido: StandardMaterial3D = null
var _material_resalte: StandardMaterial3D = null
var _material_chorro_purga: StandardMaterial3D = null
var _material_papel: StandardMaterial3D = null
var _textura_probeta: ImageTexture = null
var _malla_papel: MeshInstance3D = null
var _barra_limpio: MeshInstance3D = null
var _texto_barra: Label3D = null
var _texto_aviso: Label3D = null


func _ready() -> void:
	if configuracion == null:
		configuracion = ConfiguracionRutina.por_defecto()
	if configuracion == null:
		push_error("ControladorRutina: no se encuentra data/rutina/por_defecto.tres.")
		return
	for error in configuracion.validar():
		push_error("ControladorRutina: data/rutina incorrecto: %s" % error)
	_vaso = VasoMezcla.new(configuracion)
	_recogida = VasoMezcla.recogida(configuracion)
	_agarre = AgarreObjetos.new(configuracion)
	_copa = CopaViscosidad.new(configuracion)
	_copa.medida_hecha.connect(_al_medir)
	_purga = PurgaPistola.new(configuracion)
	_purga.disparo_a_la_pieza.connect(func() -> void: _poner_aviso("Aún no estás pintando: dispara la pistola al cubo, a la probeta o al trapo."))
	_limpieza = LimpiezaPistola.new(configuracion)
	_construir()
	_agarre.cogido.connect(_al_coger)
	_agarre.soltado.connect(_al_soltar)
	_poner_visible(false)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not abierta or _fuente == null or not is_instance_valid(_fuente):
		return
	procesar(delta, [_fuente.call(&"entrada_mano", &"derecha"), _fuente.call(&"entrada_mano", &"izquierda")])


# --- Interfaz pública ------------------------------------------------------------------------

## Quién da las manos: un objeto con entrada_mano(mano: StringName) -> EntradaMano (el rig de xr/).
func establecer_fuente_manos(fuente: Object) -> void:
	_fuente = fuente


## Coloca el puesto de preparación (la mesa y el gancho; el cubo y la probeta van sobre la mesa): `marco` es el marco del puesto
## (ColocacionPuesto.marco: origen en el suelo bajo el centro de la mesa, +Z hacia el alumno), pegado a la pared izquierda y debajo del
## cartel. El puesto está siempre ahí; con la mano de la pistola solo se espeja el orden de los objetos sobre la mesa y el lado del gancho.
## Hay que llamarlo antes de abrir (y al cambiar de mano).
func colocar(marco: Transform3D, pistola_a_la_derecha: bool) -> void:
	_pistola_a_la_derecha = pistola_a_la_derecha
	var c := configuracion
	if c == null:
		return
	_marco = marco
	_mesa.global_transform = marco * Transform3D(Basis.IDENTITY, Vector3(0.0, c.altura_mesa_m, 0.0))
	_gancho.global_transform = marco * Transform3D(Basis.IDENTITY, ColocacionPuesto.posicion_gancho(c, _espejo()))
	if _espejo() != _espejo_construido:
		_construir_decorado()
	_colocar_objetos()
	_colocar_probeta()


## El marco del puesto con el que se colocó (origen en el suelo bajo el centro de la mesa, +Z hacia el alumno).
func marco_puesto() -> Transform3D:
	return _marco


## Abre la mesa para mezclar ese producto con esa temperatura del taller. Los botes están llenos y los vasos y la copa, vacíos (cada intento
## y cada relleno empiezan de cero), salvo que se pase lo que ya se había hecho en este intento (previa: base, endurecedor, diluyente y
## derramado en ml del vaso; "mesa": el estado_mesa() de entonces; "pistola": lo hecho con la pistola).
func abrir(producto_: FichaProducto, temperatura: float, con_ayuda: bool, previa: Dictionary = {}) -> void:
	if configuracion == null or producto_ == null:
		return
	producto = producto_
	temperatura_c = temperatura
	ayuda_visual = con_ayuda
	_vaciar_todo()
	_ultima_medida = {}
	_gatillo_anterior.clear()
	_agarre_anterior.clear()
	_pulsador_armado.clear()
	# Si ya se había mezclado algo en este intento (se vuelve a «Antes de pintar»), la mesa sigue como estaba.
	if not previa.is_empty():
		_vaso.base_ml = float(previa.get("base", 0.0))
		_vaso.endurecedor_ml = float(previa.get("endurecedor", 0.0))
		_vaso.diluyente_ml = float(previa.get("diluyente", 0.0))
		_vaso.derramado_ml = float(previa.get("derramado", 0.0))
		var mesa_previa: Dictionary = previa.get("mesa", {})
		if mesa_previa.is_empty():
			_latas[ID_LATA_BASE] = maxf(volumen_de(ID_LATA_BASE) - _vaso.base_ml, 0.0)
			_latas[ID_LATA_ENDURECEDOR] = maxf(volumen_de(ID_LATA_ENDURECEDOR) - _vaso.endurecedor_ml, 0.0)
			_latas[ID_LATA_DILUYENTE] = maxf(volumen_de(ID_LATA_DILUYENTE) - _vaso.diluyente_ml, 0.0)
		else:
			var latas: Dictionary = mesa_previa.get("latas", {})
			for id: StringName in IDS_LATAS:
				_latas[id] = clampf(float(latas.get(String(id), volumen_de(id))), 0.0, volumen_de(id))
			_copa.contenido.poner(mesa_previa.get("copa", {}))
			_recogida.poner(mesa_previa.get("recogida", {}))
			_rebosado_ml = float(mesa_previa.get("rebosado_ml", 0.0))
			_devuelto_ml = float(mesa_previa.get("devuelto_ml", 0.0))
	_agarre.reiniciar()
	_restaurar_pistola(previa.get("pistola", {}))
	_preparar_producto()
	_colocar_objetos()
	abierta = true
	_poner_visible(true)
	set_physics_process(true)
	_actualizar_visuales()
	_actualizar_textos()
	abierta_cambiada.emit(true)


func _vaciar_todo() -> void:
	_vaso.vaciar()
	_recogida.vaciar()
	_copa.reiniciar()
	_rebosado_ml = 0.0
	_devuelto_ml = 0.0
	for id: StringName in IDS_LATAS:
		_latas[id] = volumen_de(id)
	_hay_cambio_mezcla = false
	_altura_vaso_dibujada = -1.0


## «Empezar la mezcla de nuevo» (el pulsador de la mesa, o la tecla R sin gafas): se tira todo lo que se había sacado de los botes (lo del
## vaso, la copa, el vaso de recogida, lo derramado y lo rebosado), los botes vuelven a estar llenos y el cronómetro y lo medido, a cero.
## Devuelve los ml tirados (también por la señal mezcla_reiniciada; cuentan como pintura desperdiciada en el ahorro del informe).
func reiniciar_mezcla() -> float:
	if not abierta:
		return 0.0
	var tirado := 0.0
	for id: StringName in IDS_LATAS:
		tirado += volumen_de(id) - restante_ml(id)
	_agarre.soltar_todo()
	_agarre.reiniciar()
	_vaciar_todo()
	_ultima_medida = {}
	_colocar_objetos()
	_poner_aviso("Mezcla tirada (%s ml). Empieza de nuevo." % String.num(tirado, 0))
	mezcla_reiniciada.emit(tirado)
	_avisar_cambios()
	_actualizar_visuales()
	_actualizar_textos()
	return tirado


## Restaura lo que ya se había hecho con la pistola en este intento (EstadoRutina.previa_pistola): purga, limpieza y prueba. Papel nuevo en la probeta.
func _restaurar_pistola(previa: Dictionary) -> void:
	_purga.reiniciar(float(previa.get("purga_ml", 0.0)), float(previa.get("purga_s", 0.0)), float(previa.get("purga_fuera_ml", 0.0)))
	_limpieza.reiniciar(float(previa.get("giro_grados", 0.0)), float(previa.get("frotado_m", 0.0)))
	_sin_limpiar = bool(previa.get("sin_limpiar", false))
	_asimetria_base = float(previa.get("asimetria", 0.0))
	_ultima_muestra = null
	_tiempo_muestra_s = -1.0
	_giro_basis_anterior.clear()
	_chorro_purga_activo = false
	_hay_cambio_purga = false
	_aviso_s = 0.0
	_texto_aviso.text = ""
	_texto_aviso.visible = false
	establecer_pistola_permitida(_pistola_permitida)
	if _probeta != null:
		_probeta.reiniciar()
		_probeta.veces = int(previa.get("probeta_veces", 0))
		_probeta.distancia_m = float(previa.get("probeta_distancia_m", 0.0))
		_probeta.desviacion = float(previa.get("probeta_desviacion", 0.0))
		_probeta.torcida = bool(previa.get("probeta_torcida", false))
		_probeta.establecer_asimetria(0.0 if _limpieza.boquilla_limpia() else _asimetria_base)
		_subir_textura()


## Cierra la mesa: nada se dibuja. Lo que llevaban las manos vuelve a su sitio y lo pendiente se avisa ya.
func cerrar() -> void:
	if not abierta:
		return
	if _hay_cambio_mezcla:
		_avisar_cambios()
	abierta = false
	_agarre.soltar_todo()
	_agarre.reiniciar()
	_poner_visible(false)
	set_physics_process(false)
	abierta_cambiada.emit(false)


## Lo que hay ahora en el vaso de mezcla: {"base": ml, "endurecedor": ml, "diluyente": ml, "derramado": ml}.
func mezcla() -> Dictionary:
	return {"base": _vaso.base_ml, "endurecedor": _vaso.endurecedor_ml, "diluyente": _vaso.diluyente_ml,
			"derramado": _vaso.derramado_ml}


## Lo demás de la mesa, para el informe y para volver a abrirla igual: lo que queda en cada bote, lo que hay en la copa y en el vaso de
## recogida (ml de cada componente), lo rebosado de la copa a la bandeja y lo devuelto del vaso de recogida a la mezcla (ml).
func estado_mesa() -> Dictionary:
	var latas := {}
	for id: StringName in IDS_LATAS:
		latas[String(id)] = restante_ml(id)
	return {"latas": latas, "copa": _copa.contenido.componentes(), "recogida": _recogida.componentes(),
			"rebosado_ml": _rebosado_ml, "devuelto_ml": _devuelto_ml}


## Lo que queda en un bote (ml).
func restante_ml(id: StringName) -> float:
	return float(_latas.get(id, 0.0))


## Lo que lleva lleno cada bote (ml): 1 l la pintura y el diluyente, 0,5 l el endurecedor.
func volumen_de(id: StringName) -> float:
	match id:
		ID_LATA_ENDURECEDOR:
			return configuracion.volumen_lata_pequena_ml
		ID_LATA_DILUYENTE:
			return configuracion.volumen_botella_ml
		ID_VASO:
			return _vaso.capacidad_ml
		ID_RECOGIDA:
			return _recogida.capacidad_ml
	return configuracion.volumen_lata_ml


## Radio de la boca (por cuyo borde se vierte) y alto de un recipiente que se coge: Vector2(radio, alto).
func forma_recipiente(id: StringName) -> Vector2:
	var c := configuracion
	match id:
		ID_LATA_ENDURECEDOR:
			return Vector2(c.radio_lata_pequena_m, c.alto_lata_pequena_m)
		ID_LATA_DILUYENTE:
			return Vector2(c.radio_boca_botella_m, c.tamano_botella_m.y + c.alto_cuello_botella_m)
		ID_VASO:
			return Vector2(c.radio_boca_vaso_m, c.alto_vaso_m)
		ID_RECOGIDA:
			return Vector2(c.radio_recogida_m, c.alto_recogida_m)
	return Vector2(c.radio_lata_m, c.alto_lata_m)


## true si hay un objeto de la mesa al alcance de esa mano en el último fotograma.
func hay_objeto_al_alcance(mano: StringName) -> bool:
	if not abierta:
		return false
	for entrada: EntradaMano in _ultimas_entradas:
		if entrada.mano == mano:
			return _agarre.al_alcance(entrada) != null
	return false


## Centro de la tapa de la mesa (global): hacia donde mira la cámara de escritorio.
func centro_mesa() -> Vector3:
	return _mesa.global_position


## Altura (global) de la tapa de la mesa.
func altura_tapa_m() -> float:
	return _mesa.global_position.y


## true si esa mano lleva ahora un objeto (lo usa el rig sin gafas para soltar un clic que no ha cogido nada).
func objeto_llevado_por(mano: StringName) -> bool:
	return abierta and _agarre != null and _agarre.llevado_por(mano) != null


## Sitio donde cuelga la pistola cuando la mesa está abierta (global).
func punto_gancho() -> Node3D:
	return _punto_pistola


## Pose global de un objeto de la mesa: la que tiene ahora, con lo que lleve cada mano.
func pose_objeto(id: StringName) -> Transform3D:
	return _agarre.objeto(id).pose


## El objeto de agarre (para quien necesite saber si lo lleva alguien: tests y xr/).
func objeto(id: StringName) -> AgarreObjetos.Objeto:
	return _agarre.objeto(id)


## Centro del fondo del vaso de mezcla (global), esté donde esté.
func centro_vaso() -> Vector3:
	return _agarre.objeto(ID_VASO).pose.origin


## Altura (global) de la superficie del líquido del vaso de mezcla.
func nivel_liquido_y() -> float:
	return centro_vaso().y + _vaso.altura_liquido_m()


## El orificio de la copa (global): donde se tapa con la mano.
func orificio_copa() -> Vector3:
	var c := configuracion
	return _mesa.global_transform * Vector3(c.sitio_copa_m.x * _espejo(), c.altura_orificio_copa_m, c.sitio_copa_m.y)


## Centro de la boca de la copa (global): donde se vierte.
func boca_copa() -> Vector3:
	return orificio_copa() + _mesa.global_transform.basis.y.normalized() * (configuracion.alto_cono_copa_m + configuracion.alto_cilindro_copa_m)


## Centro de la seta del pulsador (global, arriba).
func punto_pulsador() -> Vector3:
	var c := configuracion
	return _mesa.global_transform * Vector3(c.sitio_pulsador_m.x * _espejo(), ModelosMesa.ALTO_PULSADOR_M, c.sitio_pulsador_m.y)


## El vaso de recogida (cuentas) y el de mezcla.
func recogida() -> VasoMezcla:
	return _recogida


func vaso() -> VasoMezcla:
	return _vaso


## Viscosidad (s) que tiene ahora la mezcla del vaso con la temperatura del taller.
func viscosidad_actual_s() -> float:
	return _viscosidad_s


## La copa y su cronómetro (para el cuadro y los tests).
func copa() -> CopaViscosidad:
	return _copa


## La pistola y los ajustes con los que se calcula la mancha de la probeta (los de la práctica). Sin ellos no hay probeta. Hay que llamarlo antes de
## abrir (core/principal lo hace al abrir la mesa).
func configurar_equipo(ficha: FichaPistola, ajustes: AjustesPintura) -> void:
	if configuracion == null or ficha == null or ajustes == null:
		_probeta = null
		return
	_probeta = ProbetaAbanico.new(configuracion, ModeloPulverizacion.crear(ficha, ajustes))
	_probeta.prueba_hecha.connect(_al_hacer_prueba)
	_probeta.mancha_actualizada.connect(func() -> void: _textura_sucia = true)
	_colocar_probeta()


## false = la pistola no se puede coger (se rellena pintando: no se purga ni se hace la prueba).
func establecer_pistola_permitida(permitida: bool) -> void:
	_pistola_permitida = permitida
	if _agarre != null:
		_agarre.objeto(ID_PISTOLA).disponible = permitida


## Presión de entrada (bar) con la que sale el abanico de la probeta.
func establecer_presion(presion_bar: float) -> void:
	if _probeta != null:
		_probeta.establecer_presion(presion_bar)


## true si la pistola está ahora en una mano (cogida del gancho).
func pistola_en_mano() -> bool:
	return abierta and _agarre != null and _agarre.objeto(ID_PISTOLA).esta_llevado()


## Coge la pistola del gancho sin acercar la mano (la tecla de escritorio) con la mano de la pistola, o la cuelga otra vez.
func coger_pistola() -> bool:
	if not abierta or not _pistola_permitida or pistola_en_mano():
		return false
	var mano := _mano_pistola()
	return _agarre.coger_a_la_fuerza(ID_PISTOLA, mano, _agarre.objeto(ID_PISTOLA).pose)


func colgar_pistola() -> void:
	if _agarre != null:
		_agarre.soltar_objeto(ID_PISTOLA)


## Centro de la boca del cubo de purga (global).
func centro_boca() -> Vector3:
	return _mesa.global_transform * Vector3(configuracion.sitio_cubo_m.x * _espejo(), configuracion.alto_cubo_m, configuracion.sitio_cubo_m.y)


## true si la boquilla de la última muestra de la pistola está dentro del cubo (a menos de distancia_boquilla_cubo_m de su boca).
func boquilla_en_cubo() -> bool:
	return abierta and _ultima_muestra != null and _limpieza.boquilla_en_cubo(_ultima_muestra.posicion_boquilla_m, centro_boca())


func purga() -> PurgaPistola:
	return _purga


func limpieza() -> LimpiezaPistola:
	return _limpieza


func probeta() -> ProbetaAbanico:
	return _probeta


## Residuo (0–1) que tiene ahora la pistola con lo purgado: lo mismo que cuenta EstadoRutina.residuo_pistola().
func residuo_actual() -> float:
	var ml_efectivos := configuracion.ml_purga * (configuracion.factor_purga_sin_limpiar if _sin_limpiar and not _limpieza.pistola_limpia() else 1.0)
	return exp(-_purga.ml / ml_efectivos)


## Un fotograma de la pistola (la telemetría de gun/; core/principal la conecta). Cuenta lo que se purga en el cubo y lo que se
## echa sobre la probeta. Con la mesa cerrada no hace nada.
func procesar_pistola(muestra: TelemetriaPistola) -> void:
	if not abierta or muestra == null:
		return
	var delta := clampf(muestra.tiempo_s - _tiempo_muestra_s, 0.0, 0.1) if _tiempo_muestra_s >= 0.0 else 0.0
	_tiempo_muestra_s = muestra.tiempo_s
	_ultima_muestra = muestra
	var antes := _purga.ml + _purga.ml_fuera
	_purga.procesar(delta, muestra, centro_boca())
	if _purga.ml + _purga.ml_fuera != antes:
		_hay_cambio_purga = true
	if _purga.purgando:
		_vibrar(_mano_pistola(), configuracion.vibracion_purga)
	if _probeta != null:
		_probeta.procesar(delta, muestra)


## Un fotograma con las manos de este fotograma (la llama _physics_process; los tests, con gestos sintéticos).
func procesar(delta: float, entradas: Array) -> void:
	if not abierta or configuracion == null:
		return
	_reloj_s += delta
	_ultimas_entradas = entradas
	var flancos := _flancos(entradas)
	_agarre.actualizar(entradas, delta)
	var gatillo_usado := _procesar_pulsador(entradas, flancos)
	var vertiendo := _verter(delta)
	_viscosidad_s = ModeloMezcla.viscosidad_s(producto, configuracion, _vaso.base_ml, _vaso.endurecedor_ml,
			_vaso.diluyente_ml, temperatura_c)
	vertiendo = _medir(delta, entradas, flancos, gatillo_usado) or vertiendo
	if vertiendo:
		_hay_cambio_mezcla = true
	_desde_aviso_s += delta
	if _hay_cambio_mezcla and (_desde_aviso_s >= configuracion.periodo_avisos_mesa_s or not vertiendo):
		_avisar_cambios()
	_procesar_limpieza(delta, entradas)
	_procesar_purga_y_probeta(delta)
	_actualizar_visuales()
	_desde_textos_s += delta
	if _desde_textos_s >= configuracion.periodo_avisos_mesa_s:
		_actualizar_textos()


## Avisa ya de lo que ha cambiado en la mesa (vaso y demás recipientes).
func _avisar_cambios() -> void:
	_hay_cambio_mezcla = false
	_desde_aviso_s = 0.0
	mezcla_cambiada.emit(_vaso.base_ml, _vaso.endurecedor_ml, _vaso.diluyente_ml, _vaso.derramado_ml)
	recipientes_cambiados.emit(estado_mesa())


## Lo que se ha apretado en ESTE fotograma (el cambio de suelto a apretado) de cada mano: {mano: {"gatillo": bool, "agarre": bool}}.
func _flancos(entradas: Array) -> Dictionary:
	var flancos := {}
	for entrada: EntradaMano in entradas:
		var gatillo := entrada.activa and entrada.gatillo >= configuracion.umbral_gatillo_cronometro
		var agarre := entrada.activa and entrada.agarre >= configuracion.umbral_coger
		flancos[entrada.mano] = {"gatillo": gatillo and not bool(_gatillo_anterior.get(entrada.mano, false)),
				"agarre": agarre and not bool(_agarre_anterior.get(entrada.mano, false))}
		_gatillo_anterior[entrada.mano] = gatillo
		_agarre_anterior[entrada.mano] = agarre
	return flancos


## Pide vibrar a esa mano: se repite cada periodo_vibracion_s mientras dura, o antes si la fuerza cambia (no en cada fotograma).
func _vibrar(mano: StringName, amplitud: float) -> void:
	var ultima: Array = _vibracion_ultima.get(mano, [-INF, 0.0])
	if _reloj_s - float(ultima[0]) < configuracion.periodo_vibracion_s \
			and absf(amplitud - float(ultima[1])) < configuracion.cambio_minimo_vibracion:
		return
	_vibracion_ultima[mano] = [_reloj_s, amplitud]
	vibracion_pedida.emit(mano, amplitud)


# --- Verter -----------------------------------------------------------------------------------

## Cada recipiente que lleva una mano y está inclinado deja caer lo que toque donde caiga. Devuelve true si algo se ha vertido.
func _verter(delta: float) -> bool:
	var hubo := false
	var mayor_caudal := 0.0
	var pico_chorro := Vector3.ZERO
	var y_destino := 0.0
	for id: StringName in IDS_VERTER:
		var o := _agarre.objeto(id)
		var restante := _contenido_ml(id)
		if not o.esta_llevado() or restante <= 0.0:
			continue
		var forma := forma_recipiente(id)
		var inclinacion := Vertido.inclinacion_grados(o.pose.basis.y)
		var caudal := Vertido.caudal_ml_s(configuracion, inclinacion, restante / volumen_de(id))
		if caudal <= 0.0:
			continue
		var ml := minf(caudal * delta, restante)
		var sale := _sacar(id, ml)
		var pico := Vertido.punto_pico(o.pose, forma.x, forma.y)
		var destino := _destino(pico, id)
		var y_cae := _echar(destino, sale)
		if id == ID_RECOGIDA and destino == ID_VASO:
			# Lo de la copa vuelve a la mezcla.
			_devuelto_ml += ml
		hubo = true
		_vibrar(o.mano, configuracion.vibracion_vertido * caudal / configuracion.caudal_vertido_max_ml_s)
		if caudal > mayor_caudal:
			mayor_caudal = caudal
			pico_chorro = pico
			y_destino = y_cae
	_chorro_activo = mayor_caudal > 0.0
	if _chorro_activo:
		var grosor := configuracion.grosor_chorro_m * clampf(mayor_caudal / configuracion.caudal_vertido_max_ml_s, 0.25, 1.0)
		_poner_chorro(pico_chorro, y_destino, grosor)
	return hubo


## ml que lleva un recipiente que se coge.
func _contenido_ml(id: StringName) -> float:
	match id:
		ID_VASO:
			return _vaso.total_ml()
		ID_RECOGIDA:
			return _recogida.total_ml()
	return restante_ml(id)


## Saca ml de un recipiente: de un bote, su componente; de un vaso, la mezcla en su proporción. Devuelve los ml de cada componente.
func _sacar(id: StringName, ml: float) -> Dictionary:
	match id:
		ID_VASO:
			return _vaso.sacar(ml)
		ID_RECOGIDA:
			return _recogida.sacar(ml)
	_latas[id] = maxf(restante_ml(id) - ml, 0.0)
	return {COMPONENTE_DE_LATA[id]: ml}


## Dónde cae lo que sale de un pico (global): la copa, el vaso de mezcla o el de recogida (nunca en el mismo recipiente), o ninguno.
func _destino(pico: Vector3, origen: StringName) -> StringName:
	if _copa.contenido.recibe(pico, orificio_copa(), configuracion.radio_copa_m):
		return DESTINO_COPA
	if origen != ID_VASO and _vaso.recibe(pico, centro_vaso()):
		return ID_VASO
	if origen != ID_RECOGIDA and _recogida.recibe(pico, _agarre.objeto(ID_RECOGIDA).pose.origin, configuracion.radio_recogida_m):
		return ID_RECOGIDA
	return DESTINO_NINGUNO


## Echa una mezcla en un destino (lo que no cabe, o lo que no cae en ningún recipiente, se derrama). Devuelve la altura (global) a la
## que llega el chorro.
func _echar(destino: StringName, mezcla_: Dictionary) -> float:
	var total := 0.0
	for c: StringName in mezcla_:
		total += float(mezcla_[c])
	match destino:
		DESTINO_COPA:
			_copa.recibir(mezcla_)
			return orificio_copa().y + _copa.contenido.altura_liquido_m()
		ID_VASO:
			_vaso.anadir_mezcla(mezcla_)
			return nivel_liquido_y()
		ID_RECOGIDA:
			_vaso.derramado_ml += total - _recogida.anadir_mezcla(mezcla_)
			_recogida.derramado_ml = 0.0
			return _agarre.objeto(ID_RECOGIDA).pose.origin.y + _recogida.altura_liquido_m()
	_vaso.derramar(total)
	return _mesa.global_position.y


# --- Medir con la copa -------------------------------------------------------------------------

## El orificio, el hilo y el cronómetro. Devuelve true si ha salido mezcla por el orificio (algo ha cambiado).
func _medir(delta: float, entradas: Array, flancos: Dictionary, gatillo_usado: Dictionary) -> bool:
	var gatillo := false
	var tapada := false
	var orificio := orificio_copa()
	for entrada: EntradaMano in entradas:
		if not entrada.activa:
			continue
		# El cronómetro es el gatillo de una mano que no lleva la pistola (ese gatillo dispara la pistola) y que no ha pulsado el pulsador.
		if bool((flancos.get(entrada.mano, {}) as Dictionary).get("gatillo", false)) and not gatillo_usado.has(entrada.mano) \
				and _agarre.objeto(ID_PISTOLA).mano != entrada.mano:
			gatillo = true
		# Tapa el orificio una mano libre junto a él.
		if _agarre.llevado_por(entrada.mano) == null and entrada.pose.origin.distance_to(orificio) <= configuracion.distancia_tapar_orificio_m:
			tapada = true
	var copa_ := _copa.contenido
	var viscosidad_copa := ModeloMezcla.viscosidad_s(producto, configuracion, copa_.base_ml, copa_.endurecedor_ml, copa_.diluyente_ml, temperatura_c)
	var habia := _copa.nivel_ml()
	var sale := _copa.actualizar(delta, tapada, viscosidad_copa, gatillo)
	# Lo que ha rebosado al verter en la copa (en este fotograma) cae a la bandeja.
	_rebosado_ml += _copa.rebosado_ml
	_copa.rebosado_ml = 0.0
	var cambio := not sale.is_empty() or habia != _copa.nivel_ml()
	if not sale.is_empty():
		# Lo que sale por el orificio cae en el vaso de recogida si está debajo (en su sitio); si no, en la bandeja.
		var r := _agarre.objeto(ID_RECOGIDA)
		var debajo := not r.esta_llevado() and Vector2(r.pose.origin.x - orificio.x, r.pose.origin.z - orificio.z).length() <= configuracion.radio_recogida_m
		var total := 0.0
		for c: StringName in sale:
			total += float(sale[c])
		if debajo:
			_vaso.derramado_ml += total - _recogida.anadir_mezcla(sale)
			_recogida.derramado_ml = 0.0
		else:
			_vaso.derramar(total)
		if _copa.nivel_ml() <= 0.0 and configuracion.devolver_copa_sola and _recogida.total_ml() > 0.0:
			# Configurable (data/rutina/): lo de la copa vuelve solo a la mezcla al cortarse el hilo.
			var vuelve := _recogida.total_ml()
			_vaso.anadir_mezcla(_recogida.sacar(vuelve))
			_devuelto_ml += vuelve
	_actualizar_chorro_copa(orificio)
	return cambio


func _actualizar_chorro_copa(orificio: Vector3) -> void:
	if _chorro_activo:
		return
	if not (_copa.chorro_visible or _copa.gotas_visibles):
		if _malla_chorro.visible and not _chorro_purga_activo:
			_malla_chorro.visible = false
		return
	var r := _agarre.objeto(ID_RECOGIDA)
	var y_destino := _mesa.global_position.y
	if not r.esta_llevado() and Vector2(r.pose.origin.x - orificio.x, r.pose.origin.z - orificio.z).length() <= configuracion.radio_recogida_m:
		y_destino = r.pose.origin.y + _recogida.altura_liquido_m()
	if _copa.chorro_visible:
		_poner_chorro(orificio, y_destino, configuracion.diametro_orificio_copa_m)
	else:
		# Gotas: el hilo se corta y cae a golpes cortos.
		_gotas_reloj += get_physics_process_delta_time()
		if fmod(_gotas_reloj * configuracion.gotas_por_segundo, 1.0) < 0.5:
			_poner_chorro(orificio, orificio.y - minf(orificio.y - y_destino, 0.03), configuracion.diametro_orificio_copa_m * 1.4)
		elif _malla_chorro.visible:
			_malla_chorro.visible = false


func _al_medir(medido_s: float, real_s: float, valida: bool, motivo: String) -> void:
	_ultima_medida = {"medido_s": medido_s, "real_s": real_s, "valida": valida, "motivo": motivo}
	medida_hecha.emit(medido_s, real_s, valida, motivo)


# --- El pulsador «Empezar la mezcla de nuevo» ---------------------------------------------------

## Se pulsa bajando la mano sobre la seta, apretando el agarre o el gatillo con la mano junto a ella, o con el rayo del mando y el gatillo.
## Una sola vez por gesto (se rearma al alejar la mano). Devuelve las manos cuyo gatillo ha servido para pulsarlo (no son el cronómetro).
func _procesar_pulsador(entradas: Array, flancos: Dictionary) -> Dictionary:
	var usado := {}
	var seta := punto_pulsador()
	var c := configuracion
	for entrada: EntradaMano in entradas:
		if not entrada.activa or _agarre.llevado_por(entrada.mano) != null:
			continue
		var p := entrada.pose.origin
		var horizontal := Vector2(p.x - seta.x, p.z - seta.z).length()
		var encima := p.y - seta.y
		var dedo := horizontal <= c.radio_pulsador_m and encima <= c.distancia_dedo_pulsador_m and encima >= -0.05
		var cerca := p.distance_to(seta) <= c.radio_agarre_m
		var f: Dictionary = flancos.get(entrada.mano, {})
		var con_boton := cerca and (bool(f.get("agarre", false)) or bool(f.get("gatillo", false)))
		var con_rayo := bool(f.get("gatillo", false)) and _rayo_toca(p, -entrada.pose.basis.z, seta)
		var armado: bool = _pulsador_armado.get(entrada.mano, true)
		if (dedo and armado) or con_boton or con_rayo:
			if bool(f.get("gatillo", false)):
				usado[entrada.mano] = true
			_pulsador_armado[entrada.mano] = false
			_vibrar(entrada.mano, 0.5)
			reiniciar_mezcla()
			return usado
		if horizontal > c.radio_pulsador_m * 2.0 or encima > c.distancia_dedo_pulsador_m + 0.03:
			_pulsador_armado[entrada.mano] = true
	return usado


## true si el rayo (origen y dirección) pasa a menos del radio de la seta (algo más) dentro del alcance.
func _rayo_toca(origen: Vector3, direccion: Vector3, centro: Vector3) -> bool:
	var d := direccion.normalized()
	var t := (centro - origen).dot(d)
	if t <= 0.0 or t > configuracion.alcance_rayo_pulsador_m:
		return false
	return (origen + d * t).distance_to(centro) <= configuracion.radio_pulsador_m * 1.3


# --- Purgar, limpiar y probeta ---------------------------------------------------------------------

## El trapo con disolvente frota la boquilla; la mano de la pistola gira la muñeca con la boquilla en el cubo.
func _procesar_limpieza(delta: float, entradas: Array) -> void:
	var antes_frotado := _limpieza.frotado_m
	var antes_giro := _limpieza.giro_grados
	var boquilla := _ultima_muestra.posicion_boquilla_m if _ultima_muestra != null else _punto_pistola.global_position
	var trapo := _agarre.objeto(ID_TRAPO)
	if trapo.esta_llevado():
		if _limpieza.frotar(delta, trapo.pose * trapo.punto_agarre, boquilla) > 0.0:
			_vibrar(trapo.mano, configuracion.vibracion_frotado)
	else:
		_limpieza.soltar_trapo()
	var en_cubo := boquilla_en_cubo()
	for entrada: EntradaMano in entradas:
		var lleva_pistola := _agarre.objeto(ID_PISTOLA).mano == entrada.mano
		if lleva_pistola:
			var antes: Variant = _giro_basis_anterior.get(entrada.mano)
			if antes is Basis:
				var eje := _ultima_muestra.direccion if _ultima_muestra != null else -entrada.pose.basis.z
				_limpieza.girar_mano(eje, antes, entrada.pose.basis, en_cubo)
			_limpieza.anadir_giro(entrada.giro_grados, en_cubo)
			_giro_basis_anterior[entrada.mano] = entrada.pose.basis
		else:
			_giro_basis_anterior.erase(entrada.mano)
	if _limpieza.frotado_m != antes_frotado or _limpieza.giro_grados != antes_giro:
		if _limpieza.boquilla_limpia() and antes_giro < configuracion.giro_limpiar_boquilla_grados and _probeta != null:
			# Boquilla limpia: el abanico sale simétrico y se pone otro papel para repetir la prueba.
			_probeta.establecer_asimetria(0.0)
			_probeta.limpiar_papel()
			_textura_sucia = true
		limpieza_cambiada.emit(_limpieza.frotado_m, _limpieza.giro_grados)


## Emite lo purgado (como mucho cada 0,15 s), sube la mancha de la probeta a su textura (cada periodo) y apaga el aviso.
func _procesar_purga_y_probeta(delta: float) -> void:
	_desde_emision_purga_s += delta
	if _hay_cambio_purga and (_desde_emision_purga_s >= 0.15 or not _purga.purgando):
		_hay_cambio_purga = false
		_desde_emision_purga_s = 0.0
		purga_cambiada.emit(_purga.ml, _purga.segundos, _purga.ml_fuera)
	_desde_textura_s += delta
	if _textura_sucia and _probeta != null and _desde_textura_s >= configuracion.periodo_textura_probeta_s:
		_textura_sucia = false
		_desde_textura_s = 0.0
		_subir_textura()
	if _aviso_s > 0.0:
		_aviso_s -= delta
		if _aviso_s <= 0.0:
			_texto_aviso.text = ""
			_texto_aviso.visible = false


func _subir_textura() -> void:
	var color := producto.color if producto != null else Color(0.5, 0.5, 0.6)
	var imagen := _probeta.imagen(color, ayuda_visual)
	if _textura_probeta == null:
		_textura_probeta = ImageTexture.create_from_image(imagen)
		_material_papel.albedo_texture = _textura_probeta
	else:
		_textura_probeta.update(imagen)


func _poner_aviso(texto: String) -> void:
	_texto_aviso.text = texto
	_texto_aviso.visible = true
	_aviso_s = 3.0


func _al_hacer_prueba(distancia_m: float, desviacion: float, torcida: bool) -> void:
	probeta_cambiada.emit(_probeta.veces, distancia_m, desviacion, torcida)


func _al_coger(id: StringName, mano: StringName) -> void:
	if id == ID_PISTOLA:
		_giro_basis_anterior.erase(mano)
		pistola_cogida.emit(mano)


func _al_soltar(id: StringName, _mano: StringName) -> void:
	if id == ID_PISTOLA:
		# La pistola vuelve sola al gancho: nada se cae al suelo.
		var o := _agarre.objeto(ID_PISTOLA)
		o.volviendo = false
		o.pose = o.sitio
		pistola_soltada.emit()
	elif id == ID_TRAPO:
		_limpieza.soltar_trapo()


func _mano_pistola() -> StringName:
	return &"derecha" if _pistola_a_la_derecha else &"izquierda"


# --- Chorro compartido ---------------------------------------------------------------------------

## Pone el cilindro del chorro entre un punto y una altura. El material solo se cambia si es otro (cambiarlo obliga a rehacer la instancia).
func _poner_chorro(desde: Vector3, y_destino: float, grosor: float, material: Material = null) -> void:
	var largo := maxf(desde.y - y_destino, 0.002)
	if not _malla_chorro.visible:
		_malla_chorro.visible = true
	var mat := material if material != null else _material_liquido
	if _malla_chorro.material_override != mat:
		_malla_chorro.material_override = mat
	_malla_chorro.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(grosor, largo, grosor)),
			Vector3(desde.x, desde.y - largo * 0.5, desde.z))


# --- Construcción de la mesa -------------------------------------------------------------------

func _espejo() -> float:
	return 1.0 if _pistola_a_la_derecha else -1.0


func _construir() -> void:
	var c := configuracion
	_material_opaco = MallasSimples.material_opaco()
	var vidrio := MallasSimples.material_color(Color(0.9, 0.93, 0.97, 0.3))
	_material_liquido = MallasSimples.material_color(Color(0.78, 0.8, 0.35))
	_material_liquido_vaso = ShaderMaterial.new()
	_material_liquido_vaso.shader = LIQUIDO_VASO
	_material_resalte = MallasSimples.material_color(AMARILLO_AYUDA)
	_material_chorro_purga = MallasSimples.material_color(Color(0.6, 0.65, 0.7))

	_mesa = Node3D.new()
	_mesa.name = "Mesa"
	add_child(_mesa)
	# Lo que no se mueve (tapa, cuadro, copa con su trípode, cubo, soporte de la probeta, disolvente y pulsador) va en una sola malla que se
	# rehace al cambiar de mano (_construir_decorado).
	_decorado = _anadir_malla(_mesa, "Decorado", null, _material_opaco)

	# Textos del cuadro del termómetro y el cronómetro, de pie al fondo de la mesa.
	var cuadro := Node3D.new()
	cuadro.name = "Cuadro"
	_mesa.add_child(cuadro)
	cuadro.position = Vector3(c.sitio_cuadro_m.x, 0.0, c.sitio_cuadro_m.y)
	_texto_temperatura = _crear_texto(cuadro, "Temperatura", Vector3(0.0, c.altura_cuadro_m + c.tamano_cuadro_m.y * 0.22, 0.012),
			TAMANO_LETRA, Color(1.0, 0.85, 0.2))
	_texto_cronometro = _crear_texto(cuadro, "CronometroMesa", Vector3(0.0, c.altura_cuadro_m - c.tamano_cuadro_m.y * 0.22, 0.012),
			TAMANO_LETRA, Color(0.9, 0.95, 1.0))
	_texto_aviso = _crear_texto(cuadro, "Aviso", Vector3(0.0, c.altura_cuadro_m + c.tamano_cuadro_m.y * 0.75, 0.012), 36, Color(1.0, 0.45, 0.2))
	_texto_aviso.visible = false

	# Gancho de la pistola.
	_gancho = Node3D.new()
	_gancho.name = "Gancho"
	add_child(_gancho)
	var metal := Color(0.35, 0.37, 0.4)
	# Un brazo une la placa del gancho a la pared (que queda en z = pared − sitio del gancho, en su sistema).
	var al_muro: float = ColocacionPuesto.z_pared_local(c) - c.posicion_gancho_m.z
	var largo_brazo := maxf(-al_muro - 0.035, 0.0)
	var gancho := [MallasSimples.parte(MallasSimples.caja(Vector3(0.06, 0.5, 0.03)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, -0.1, -0.02)), metal),
			MallasSimples.parte(MallasSimples.caja(Vector3(0.02, 0.02, 0.1)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.03)), Color(0.8, 0.7, 0.1)),
			MallasSimples.parte(MallasSimples.caja(Vector3(0.03, 0.03, largo_brazo)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, -0.035 - largo_brazo * 0.5)), metal)]
	_anadir_malla(_gancho, "Soporte", MallasSimples.fusionar(gancho), _material_opaco)
	_punto_pistola = Marker3D.new()
	_punto_pistola.name = "PuntoPistola"
	_gancho.add_child(_punto_pistola)
	_punto_pistola.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.02, 0.08))

	# Vaso de mezcla (se coge): vidrio, líquido, escalas impresas y la columna iluminada de Fácil. Sigue a su pose.
	_nodo_vaso = Node3D.new()
	_nodo_vaso.name = "Vaso"
	add_child(_nodo_vaso)
	_nodo_vaso.top_level = true
	_anadir_malla(_nodo_vaso, "Vidrio", MallasSimples.fusionar(ModelosMesa.vidrio_vaso(c)), vidrio)
	_malla_liquido = _anadir_malla(_nodo_vaso, "Liquido", MallasSimples.cilindro(c.radio_fondo_vaso_m, c.radio_fondo_vaso_m, 1.0, 16, true, false),
			_material_liquido_vaso)
	_anadir_malla(_nodo_vaso, "Escalas", MallasSimples.fusionar(ModelosMesa.escalas_vaso(c, _vaso)), _material_opaco)
	_malla_resalte = _anadir_malla(_nodo_vaso, "ColumnaFacil", MallasSimples.rectangulo(Vector2(0.018, 1.0)), _material_resalte)
	_malla_resalte.visible = false
	_texto_cifras = _crear_texto(_nodo_vaso, "Cifras", Vector3(0.0, c.alto_vaso_m + 0.07, 0.0), 40, VERDE_AYUDA)
	_texto_cifras.visible = false
	_mallas_objeto[ID_VASO] = _nodo_vaso

	# Botes (la pintura se rehace al cambiar de producto: su etiqueta lleva el nombre) y vaso de recogida.
	_mallas_objeto[ID_LATA_BASE] = _anadir_malla(self, String(ID_LATA_BASE), null, _material_opaco)
	_mallas_objeto[ID_LATA_ENDURECEDOR] = _anadir_malla(self, String(ID_LATA_ENDURECEDOR), MallasSimples.fusionar(ModelosMesa.lata(
			c.radio_lata_pequena_m, c.alto_lata_pequena_m, c.texto("lata_endurecedor"), c.alto_letra_etiquetas_m, ModelosMesa.AMARILLO)), _material_opaco)
	var diluyente := _anadir_malla(self, String(ID_LATA_DILUYENTE), MallasSimples.fusionar(ModelosMesa.botella(c, ModelosMesa.AZUL_BOTELLA)),
			_material_opaco)
	_mallas_objeto[ID_LATA_DILUYENTE] = diluyente
	var etiqueta_diluyente := ModelosMesa.etiqueta(c.texto("lata_diluyente"), c.alto_letra_etiquetas_m, c.tamano_botella_m.x * 0.84)
	etiqueta_diluyente.name = "Etiqueta"
	etiqueta_diluyente.transform = ModelosMesa.pose_texto_botella(c)
	diluyente.add_child(etiqueta_diluyente)
	# Las etiquetas planas de lo que no se mueve (disolvente de limpieza y cartel del pulsador): se colocan con la mesa (espejo).
	var etiqueta_disolvente := ModelosMesa.etiqueta(c.texto("disolvente"), c.alto_letra_etiquetas_m, c.tamano_botella_m.x * 0.84)
	etiqueta_disolvente.name = "EtiquetaDisolvente"
	_mesa.add_child(etiqueta_disolvente)
	var etiqueta_pulsador := ModelosMesa.etiqueta(c.texto("pulsador"), c.alto_letra_etiquetas_m * 0.85, ModelosMesa.ANCHO_CARTEL_M * 0.92)
	etiqueta_pulsador.name = "EtiquetaPulsador"
	_mesa.add_child(etiqueta_pulsador)
	var recogida := _anadir_malla(self, String(ID_RECOGIDA), MallasSimples.fusionar(ModelosMesa.recogida(c)), _material_opaco)
	_mallas_objeto[ID_RECOGIDA] = recogida
	_liquido_recogida = _anadir_malla(recogida, "Liquido", MallasSimples.cilindro(c.radio_recogida_m, c.radio_recogida_m, 0.002, 16, true, false),
			_material_liquido)
	_liquido_recogida.visible = false
	# Nivel de la copa (un disco a la altura del líquido).
	_liquido_copa = _anadir_malla(_mesa, "LiquidoCopa", MallasSimples.cilindro(1.0, 1.0, 0.002, 14, true, false), _material_liquido)
	_liquido_copa.visible = false

	# Probeta (papel con su textura de 64 × 32) y barra de «limpio» (Fácil).
	var imagen_papel := Image.create(c.rejilla_probeta.x, c.rejilla_probeta.y, false, Image.FORMAT_RGBA8)
	imagen_papel.fill(Color(0.93, 0.9, 0.82))
	_textura_probeta = ImageTexture.create_from_image(imagen_papel)
	_material_papel = StandardMaterial3D.new()
	_material_papel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material_papel.albedo_texture = _textura_probeta
	_material_papel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_material_papel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var plano := QuadMesh.new()
	plano.size = c.tamano_probeta_m
	_malla_papel = _anadir_malla(_mesa, "Probeta", plano, _material_papel)
	# La barra usa el material con color de vértice de la mesa (sin material nuevo); su estado lo dice el color del texto.
	_barra_limpio = _anadir_malla(_mesa, "BarraLimpio", MallasSimples.fusionar([MallasSimples.parte(
			MallasSimples.caja(Vector3(1.0, 0.02, 0.02)), Transform3D.IDENTITY, Color(0.3, 1.0, 0.45))]), _material_opaco)
	_barra_limpio.visible = false
	_texto_barra = _crear_texto(_mesa, "TextoLimpio", Vector3.ZERO, 30, Color(0.9, 0.95, 1.0))
	_texto_barra.visible = false

	# El chorro: un solo cilindro de 1 m de largo que se escala.
	_malla_chorro = _anadir_malla(self, "Chorro", MallasSimples.cilindro(0.5, 0.5, 1.0, 8, false, false), _material_liquido)
	_malla_chorro.visible = false
	_malla_chorro.top_level = true

	var trapo := [MallasSimples.parte(MallasSimples.caja(Vector3(0.1, 0.018, 0.08)), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.009, 0.0)),
			Color(0.45, 0.65, 0.9)), MallasSimples.parte(MallasSimples.caja(Vector3(0.06, 0.012, 0.05)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.022, 0.0)), Color(0.55, 0.75, 0.95))]
	_mallas_objeto[ID_TRAPO] = _anadir_malla(self, "Trapo", MallasSimples.fusionar(trapo), _material_opaco)

	for id: StringName in IDS_VERTER + [ID_TRAPO]:
		(_mallas_objeto[id] as Node3D).top_level = true
		_agarre.registrar(id, Transform3D.IDENTITY, _punto_agarre(id))
	# La pistola colgada: no tiene malla propia (la dibuja gun/); solo se coge con la mano de la pistola.
	_agarre.registrar(ID_PISTOLA, Transform3D.IDENTITY, Vector3.ZERO)
	_construir_decorado()


## Punto de agarre de cada objeto (en su sistema): los botes por el cuerpo, los vasos por el lado de cara al alumno, el trapo por encima.
func _punto_agarre(id: StringName) -> Vector3:
	var forma := forma_recipiente(id)
	match id:
		ID_TRAPO:
			return Vector3(0.0, 0.015, 0.0)
		ID_LATA_DILUYENTE:
			return Vector3(0.0, configuracion.tamano_botella_m.y * 0.5, 0.0)
		ID_VASO, ID_RECOGIDA:
			return Vector3(0.0, forma.y * 0.5, forma.x)
	return Vector3(0.0, forma.y * 0.5, 0.0)


## La malla de lo que no se mueve, con las x espejadas según la mano de la pistola.
func _construir_decorado() -> void:
	var c := configuracion
	var e := _espejo()
	_espejo_construido = e
	var madera := Color(0.55, 0.42, 0.28)
	var metal := Color(0.35, 0.37, 0.4)
	var ancho := c.tamano_mesa_m.x
	var fondo := c.tamano_mesa_m.y
	var patas := 0.04
	var alto_patas := c.altura_mesa_m - 0.03
	var partes: Array = [MallasSimples.parte(MallasSimples.caja(Vector3(ancho, 0.03, fondo)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, -0.015, 0.0)), madera)]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(patas, alto_patas, patas)),
					Transform3D(Basis.IDENTITY, Vector3(sx * (ancho * 0.5 - patas), -0.03 - alto_patas * 0.5, sz * (fondo * 0.5 - patas))), metal))
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(ancho - 2.0 * patas, 0.02, fondo - 2.0 * patas)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, -0.03 - alto_patas * 0.6, 0.0)), metal))
	# Cuadro del termómetro y el cronómetro.
	var cuadro := Vector3(c.sitio_cuadro_m.x * e, 0.0, c.sitio_cuadro_m.y)
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(c.tamano_cuadro_m.x, c.tamano_cuadro_m.y, 0.015)),
			Transform3D(Basis.IDENTITY, cuadro + Vector3(0.0, c.altura_cuadro_m, 0.0)), Color(0.1, 0.11, 0.13)))
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(0.03, c.altura_cuadro_m - c.tamano_cuadro_m.y * 0.5, 0.03)),
			Transform3D(Basis.IDENTITY, cuadro + Vector3(0.0, (c.altura_cuadro_m - c.tamano_cuadro_m.y * 0.5) * 0.5, -0.01)), metal))
	# Cubo de purga (boca abierta: un disco oscuro arriba) y soporte de la probeta.
	var cubo := Vector3(c.sitio_cubo_m.x * e, 0.0, c.sitio_cubo_m.y)
	partes.append(MallasSimples.parte(MallasSimples.cilindro(c.radio_cubo_m, c.radio_cubo_m * 0.85, c.alto_cubo_m, 12, false, false),
			Transform3D(Basis.IDENTITY, cubo + Vector3(0.0, c.alto_cubo_m * 0.5, 0.0)), Color(0.5, 0.52, 0.56)))
	partes.append(MallasSimples.parte(MallasSimples.cilindro(c.radio_cubo_m * 0.98, c.radio_cubo_m * 0.98, 0.002, 12, true, false),
			Transform3D(Basis.IDENTITY, cubo + Vector3(0.0, c.alto_cubo_m - 0.01, 0.0)), Color(0.05, 0.05, 0.06)))
	var soporte := Vector3(c.sitio_probeta_m.x * e, 0.0, c.sitio_probeta_m.y)
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(c.tamano_probeta_m.x * 0.5, 0.02, 0.1)),
			Transform3D(Basis.IDENTITY, soporte + Vector3(0.0, 0.01, 0.0)), metal))
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(0.025, c.altura_probeta_m + c.tamano_probeta_m.y * 0.5, 0.015)),
			Transform3D(Basis.IDENTITY, soporte + Vector3(0.0, (c.altura_probeta_m + c.tamano_probeta_m.y * 0.5) * 0.5, -0.012)), metal))
	# Copa con su trípode y bandeja, disolvente de limpieza y pulsador.
	for parte: Dictionary in ModelosMesa.copa(c, c.texto("copa"), c.texto("copa_serie")):
		parte["pose"] = Transform3D(Basis.IDENTITY, Vector3(c.sitio_copa_m.x * e, 0.0, c.sitio_copa_m.y)) * parte["pose"]
		partes.append(parte)
	for parte: Dictionary in ModelosMesa.botella(c, ModelosMesa.VERDE_BOTELLA):
		parte["pose"] = Transform3D(Basis.IDENTITY, Vector3(c.sitio_disolvente_m.x * e, 0.0, c.sitio_disolvente_m.y)) * parte["pose"]
		partes.append(parte)
	for parte: Dictionary in ModelosMesa.pulsador(c, c.texto("pulsador")):
		parte["pose"] = Transform3D(Basis.IDENTITY, Vector3(c.sitio_pulsador_m.x * e, 0.0, c.sitio_pulsador_m.y)) * parte["pose"]
		partes.append(parte)
	_decorado.mesh = MallasSimples.fusionar(partes)


## Lo que depende del producto (al abrir): la etiqueta del bote de pintura (con su nombre y la muestra de su color, solo si cambia), el color
## del líquido y la columna de mezcla de Fácil.
func _preparar_producto() -> void:
	var c := configuracion
	var nombre := producto.nombre if producto != null else ""
	var clave := "%s|%s" % [nombre, producto.color.to_html() if producto != null else ""]
	if clave != _producto_etiqueta:
		_producto_etiqueta = clave
		(_mallas_objeto[ID_LATA_BASE] as MeshInstance3D).mesh = MallasSimples.fusionar(ModelosMesa.lata(c.radio_lata_m, c.alto_lata_m,
				c.texto("lata_base", c.nombre_etiqueta(producto)), c.alto_letra_etiquetas_m, ModelosMesa.PAPEL,
				producto.color if producto != null else Color(0, 0, 0, 0)))
	var color := producto.color if producto != null else Color(0.8, 0.8, 0.3)
	if _material_liquido.albedo_color != color:
		_material_liquido.albedo_color = color
	_material_liquido_vaso.set_shader_parameter(&"color", color)
	# Columna de Fácil (si la ficha tiene una relación base : endurecedor que esté en el vaso): rectángulo detrás de sus dos marcas.
	var k := _columna_de_la_ficha()
	if k >= 0:
		var alturas := ModelosMesa.alturas_columna(c, _vaso, k)
		var abajo: float = alturas[0] - 0.006
		var arriba: float = alturas[1] + 0.017
		var angulo := deg_to_rad(c.angulo_primera_columna_grados + c.paso_columnas_grados * k)
		var b := Basis(Vector3.UP, angulo)
		var medio := (abajo + arriba) * 0.5
		_malla_resalte.transform = Transform3D(b * Basis.from_scale(Vector3(1.0, arriba - abajo, 1.0)),
				b * Vector3(0.0, medio, _vaso.radio_a(medio) + 0.0012))


## La columna del vaso con la relación base : endurecedor de la ficha (−1 si no hay: sin endurecedor u otra relación).
func _columna_de_la_ficha() -> int:
	if producto == null or producto.mezcla_endurecedor <= 0.0 or producto.mezcla_base <= 0.0:
		return -1
	var n := producto.mezcla_base / producto.mezcla_endurecedor
	for k in configuracion.columnas_mezcla_razon.size():
		if absf(configuracion.columnas_mezcla_razon[k] - n) < 0.01:
			return k
	return -1


func _anadir_malla(padre: Node, nombre: String, malla: Mesh, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nombre
	m.mesh = malla
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(m)
	return m


## Texto 3D del cuadro y de las ayudas. Se dibuja en la pasada opaca (recorte con suavizado por cobertura): no es un objeto con transparencia.
func _crear_texto(padre: Node3D, nombre: String, posicion: Vector3, tamano_letra: int, color: Color) -> Label3D:
	var t := Label3D.new()
	t.name = nombre
	t.position = posicion
	t.font_size = tamano_letra
	t.pixel_size = PIXEL_TEXTO_M
	t.modulate = color
	t.outline_size = 6
	t.shaded = false
	t.double_sided = true
	t.no_depth_test = false
	t.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	t.text = ""
	padre.add_child(t)
	return t


## Pone un texto solo si cambia (rehacer un Label3D es caro: vuelve a componer su malla).
static func _poner_texto(etiqueta: Label3D, texto: String) -> void:
	if etiqueta.text != texto:
		etiqueta.text = texto


static func _poner_color(etiqueta: Label3D, color: Color) -> void:
	if etiqueta.modulate != color:
		etiqueta.modulate = color


func _colocar_objetos() -> void:
	if _agarre == null or configuracion == null:
		return
	var c := configuracion
	var sitios := {
		ID_LATA_BASE: c.sitio_lata_base_m,
		ID_LATA_ENDURECEDOR: c.sitio_lata_endurecedor_m,
		ID_LATA_DILUYENTE: c.sitio_lata_diluyente_m,
		ID_VASO: c.sitio_vaso_m,
		ID_RECOGIDA: c.sitio_copa_m,
		ID_TRAPO: c.sitio_trapo_m,
	}
	var espejo := _espejo()
	for id: StringName in sitios:
		var sitio: Vector2 = sitios[id]
		var o := _agarre.objeto(id)
		var altura := 0.006 if id == ID_RECOGIDA else 0.0
		o.sitio = _mesa.global_transform * Transform3D(Basis.IDENTITY, Vector3(sitio.x * espejo, altura, sitio.y))
		if not o.esta_llevado() and not o.volviendo:
			o.pose = o.sitio
	# La pistola: cuelga del gancho y solo la coge la mano de la pistola.
	var pistola := _agarre.objeto(ID_PISTOLA)
	pistola.sitio = _punto_pistola.global_transform
	pistola.solo_mano = _mano_pistola()
	if not pistola.esta_llevado():
		pistola.pose = pistola.sitio
	_barra_limpio.position = Vector3(c.sitio_cubo_m.x * espejo, c.alto_cubo_m + 0.09, c.sitio_cubo_m.y)
	_malla_papel.position = Vector3(c.sitio_probeta_m.x * espejo, c.altura_probeta_m + c.tamano_probeta_m.y * 0.5, c.sitio_probeta_m.y)
	(_mesa.get_node("Cuadro") as Node3D).position = Vector3(c.sitio_cuadro_m.x * espejo, 0.0, c.sitio_cuadro_m.y)
	(_mesa.get_node("EtiquetaDisolvente") as Node3D).transform = Transform3D(Basis.IDENTITY,
			Vector3(c.sitio_disolvente_m.x * espejo, 0.0, c.sitio_disolvente_m.y)) * ModelosMesa.pose_texto_botella(c)
	(_mesa.get_node("EtiquetaPulsador") as Node3D).transform = Transform3D(Basis.IDENTITY,
			Vector3(c.sitio_pulsador_m.x * espejo, 0.0, c.sitio_pulsador_m.y)) * ModelosMesa.pose_texto_pulsador(c)
	for id: StringName in _mallas_objeto:
		(_mallas_objeto[id] as Node3D).global_transform = _agarre.objeto(id).pose


## El papel de la probeta: el centro (global) y la orientación de la mesa (la normal hacia el alumno).
func _colocar_probeta() -> void:
	if _probeta == null or _mesa == null or configuracion == null:
		return
	var c := configuracion
	_probeta.colocar(_mesa.global_transform * Vector3(c.sitio_probeta_m.x * _espejo(), c.altura_probeta_m + c.tamano_probeta_m.y * 0.5,
			c.sitio_probeta_m.y), _mesa.global_transform.basis)


func _poner_visible(si: bool) -> void:
	visible = si
	for id: StringName in _mallas_objeto:
		(_mallas_objeto[id] as Node3D).visible = si
	if _malla_chorro != null:
		_malla_chorro.visible = false
	if _mesa != null:
		_mesa.visible = si
	if _gancho != null:
		_gancho.visible = si


# --- Lo que se ve ---------------------------------------------------------------------------

## Lo que se mueve en cada fotograma: las mallas de los objetos (solo si se han movido) y los niveles (solo si cambian).
func _actualizar_visuales() -> void:
	if not abierta or configuracion == null:
		return
	for id: StringName in _mallas_objeto:
		var nodo := _mallas_objeto[id] as Node3D
		var pose := _agarre.objeto(id).pose
		if nodo.global_transform != pose:
			nodo.global_transform = pose
	var altura := _vaso.altura_liquido_m()
	if altura != _altura_vaso_dibujada:
		_altura_vaso_dibujada = altura
		_malla_liquido.visible = altura > 0.0005
		_malla_liquido.scale = Vector3(1.0, maxf(altura, 0.0001), 1.0)
		_malla_liquido.position = Vector3(0.0, altura * 0.5, 0.0)
		_malla_liquido.set_instance_shader_parameter(&"ensanche", _vaso.radio_a(altura) / configuracion.radio_fondo_vaso_m - 1.0)
	var ml_recogida := _recogida.total_ml()
	_liquido_recogida.visible = ml_recogida > 0.5
	if _liquido_recogida.visible:
		var y := _recogida.altura_liquido_m()
		if _liquido_recogida.position.y != y:
			_liquido_recogida.position = Vector3(0.0, y, 0.0)
	var copa_ := _copa.contenido
	_liquido_copa.visible = copa_.total_ml() > 0.3
	if _liquido_copa.visible:
		var h := copa_.altura_liquido_m()
		var r := copa_.radio_a(h)
		var t := Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), _mesa.global_transform.affine_inverse() * orificio_copa() + Vector3(0.0, h, 0.0))
		if _liquido_copa.transform != t:
			_liquido_copa.transform = t
	_actualizar_purga_visual()


## Los textos 3D y los colores de las ayudas: como mucho periodo_avisos_mesa_s y solo si cambian.
func _actualizar_textos() -> void:
	_desde_textos_s = 0.0
	if configuracion == null:
		return
	_poner_texto(_texto_temperatura, "TALLER  %s °C" % String.num(temperatura_c, 0))
	_actualizar_cronometro()
	_actualizar_ayuda()
	_actualizar_barra_limpio()


## El chorro de la purga (de la boquilla al cubo, gris el disolvente y del color del producto cuando sale limpia).
func _actualizar_purga_visual() -> void:
	_chorro_purga_activo = _purga.purgando and _ultima_muestra != null
	if _chorro_purga_activo:
		var limpio := producto.color if producto != null else Color(0.8, 0.8, 0.3)
		var color := Color(0.6, 0.65, 0.7).lerp(limpio, 1.0 - residuo_actual())
		if not _material_chorro_purga.albedo_color.is_equal_approx(color):
			_material_chorro_purga.albedo_color = color
		_poner_chorro(_ultima_muestra.posicion_boquilla_m, centro_boca().y, 0.006, _material_chorro_purga)


## Con ayuda visual (Fácil), la barra de «limpio» del cubo.
func _actualizar_barra_limpio() -> void:
	var con_barra := ayuda_visual and _pistola_permitida and abierta
	_barra_limpio.visible = con_barra
	_texto_barra.visible = con_barra
	if con_barra:
		var residuo := residuo_actual()
		var llenado := clampf(1.0 - residuo, 0.0, 1.0)
		var ancho := 0.2
		_barra_limpio.scale = Vector3(maxf(ancho * llenado, 0.002), 1.0, 1.0)
		_barra_limpio.position.x = configuracion.sitio_cubo_m.x * _espejo() - ancho * 0.5 * (1.0 - llenado)
		_poner_color(_texto_barra, VERDE_AYUDA if residuo <= configuracion.residuo_bueno else AMARILLO_AYUDA)
		_texto_barra.position = _barra_limpio.position + Vector3(0.0, 0.03, 0.0)
		_poner_texto(_texto_barra, "LIMPIO %d %%" % roundi(llenado * 100.0))


func _actualizar_cronometro() -> void:
	var segundos := _copa.cronometro_s
	_poner_texto(_texto_cronometro, "%s s" % String.num(segundos, 1).replace(".", ","))
	var color := Color(0.9, 0.95, 1.0)
	if ayuda_visual and producto != null and producto.viscosidad_min_ford4_s > 0.0 and not _copa.cronometro_corriendo \
			and segundos > 0.0:
		# Zona verde: lo que mide es lo que dura de verdad el hilo (la ficha pide un rango).
		var dentro := segundos >= producto.viscosidad_min_ford4_s and segundos <= producto.viscosidad_max_ford4_s
		color = VERDE_AYUDA if dentro else Color(1.0, 0.55, 0.2)
	_poner_color(_texto_cronometro, color)


## Ayuda visual de Fácil: la columna del vaso con la relación de la ficha se ilumina (verde al llegar a la marca que toca) y las cifras de cada
## componente; tras medir, el tiempo real y lo que hay que añadir. En Medio, Difícil y examen, nada: solo las escalas impresas.
func _actualizar_ayuda() -> void:
	var con_ayuda := ayuda_visual and producto != null
	_texto_cifras.visible = con_ayuda
	var k := _columna_de_la_ficha() if con_ayuda else -1
	_malla_resalte.visible = k >= 0
	if not con_ayuda:
		return
	var c := configuracion
	var b := c.columnas_mezcla_base_ml[k] if k >= 0 \
			else c.volumen_mezcla_sugerido_ml / ((1.0 + _razon_endurecedor()) * (1.0 + producto.diluyente_recomendado_pct / 100.0))
	var hecho := c.fraccion_marca_cumplida
	var base_referencia := _vaso.base_ml if _vaso.base_ml >= hecho * b else b
	var objetivos := ModeloMezcla.objetivos_para_base(producto, base_referencia)
	var e: float = objetivos["endurecedor"]
	var d: float = objetivos["diluyente"]
	var nivel_ml := base_referencia
	if _vaso.base_ml >= hecho * b:
		nivel_ml = base_referencia + e
		if e <= 0.0 or _vaso.endurecedor_ml >= hecho * e:
			nivel_ml = base_referencia + _vaso.endurecedor_ml + d
	var lineas := PackedStringArray()
	lineas.append("Base %d / %d ml" % [roundi(_vaso.base_ml), roundi(b)])
	if e > 0.0:
		lineas.append("Endurecedor %d / %d ml" % [roundi(_vaso.endurecedor_ml), roundi(e)])
	if d > 0.0:
		lineas.append("Diluyente %d / %d ml" % [roundi(_vaso.diluyente_ml), roundi(d)])
	if not _ultima_medida.is_empty():
		var por_anadir := ModeloMezcla.diluyente_a_anadir_ml(producto, c, _vaso.base_ml, _vaso.endurecedor_ml, _vaso.diluyente_ml, temperatura_c)
		lineas.append("Real %s s%s" % [String.num(float(_ultima_medida["real_s"]), 1).replace(".", ","),
				" · añade unos %d ml de diluyente" % roundi(por_anadir) if por_anadir >= 1.0 else ""])
	_poner_texto(_texto_cifras, "\n".join(lineas))
	if k >= 0:
		var acertado := absf(_vaso.total_ml() - nivel_ml) <= c.tolerancia_marca_ml
		var color := VERDE_AYUDA if acertado else AMARILLO_AYUDA
		if _material_resalte.albedo_color != color:
			_material_resalte.albedo_color = color


func _razon_endurecedor() -> float:
	return producto.mezcla_endurecedor / producto.mezcla_base if producto.mezcla_base > 0.0 else 0.0
