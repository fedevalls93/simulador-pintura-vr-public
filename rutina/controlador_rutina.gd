class_name ControladorRutina
extends Node3D
## La mesa de preparación y los gestos de la rutina física (fase 3d: «Mezclar», «Medir la viscosidad con la copa», purgar, limpiar y
## probar la pistola, pasar el trapo antiestático). Dibuja la mesa con sus objetos (bote de pintura de 1 l, de endurecedor de 0,5 l, botella
## de diluyente, el vaso medidor de la proporción del producto (data/rutina/vasos/), copa Ford 4 sobre su trípode con el vaso de recogida debajo y su cronómetro grande, cubo de
## purga, cartón de pruebas con su pulsador «Cartón nuevo», trapo con disolvente, trapo antiestático, botella de disolvente de limpieza,
## pulsador «Empezar la mezcla de nuevo», el cuadro con el termómetro y la guía y el gancho de la pistola) y, cada fotograma, lee las
## manos y decide:
##
##   - qué objeto se coge y se suelta (AgarreObjetos: agarre por encima de un umbral, sin física);
##   - cuánto cae al inclinar un recipiente (Vertido: depende del ángulo y del tiempo) y dónde cae: los botes en el vaso, el vaso en la
##     copa, el vaso de recogida de vuelta en el vaso; lo que no cae en ningún recipiente se derrama;
##   - si el orificio de la copa está tapado por una mano, cuánto dura su hilo y qué mide el cronómetro, que va solo (CopaViscosidad);
##   - si se pulsa un pulsador (la mezcla se tira y se vuelve a empezar; el cartón de pruebas queda en blanco);
##   - por dónde pasa el trapo antiestático sobre la pieza (TrapoAntiestatico).
##
## No decide qué pasa con la pintura: cuenta lo que ha hecho el alumno por señales y GestorSesion (core/) lo convierte en viscosidad, depósito
## y defectos. Tampoco sabe de gafas ni de ratón: recibe las manos como EntradaMano (core/tipos/) de quien se las dé (el rig de xr/), así que
## el mismo código decide el resultado con los dos manejos.
##
## Presupuesto (Pico): mallas sencillas con colores en los vértices (MallasSimples, ModelosMesa), materiales sin sombreado, sin texturas
## (salvo el cartón de pruebas, que pinta paint/), luces ni sombras, sin partículas ni fluidos (los niveles son cilindros escalados y el chorro es
## un solo cilindro compartido). Un solo objeto con transparencia (el vaso de mezcla). Mientras se pinta no se dibuja nada (abierta = false).
## Rendimiento (docs/rendimiento.md, «Mesa: coger y verter»): en cada fotograma solo se mueven mallas; lo que cambia se avisa a los demás
## (señales) y se escribe en los textos 3D como mucho periodo_avisos_mesa_s (10 veces por segundo) y solo si cambia; la vibración se repite
## cada periodo_vibracion_s; los materiales solo se tocan cuando cambia su color. Ningún recurso se crea en cada fotograma.
##
## La pistola cuelga de su gancho y se COGE con la mano de la pistola: la purga, la limpieza y el cartón llegan por procesar_pistola(muestra)
## (la telemetría de gun/, que conecta core/principal): rutina/ no toca nodos de gun/. El nivel del depósito lo dibuja gun/ (su barra de nivel):
## la mesa solo cuenta cuánto hay (deposito_cambiado).
##
## El nivel se lee siempre (arreglos del 18 nov, 2.ª tanda): el líquido NO lleva el color del producto sino un tono oscuro de contraste (data/rutina/),
## con un anillo fino sobre su superficie (amarillo; verde con el recipiente lleno), los bordes de las bocas marcados y, en la copa, la zona del
## orificio que se ilumina al taparlo y el exceso que rebosa al canal. Las manos llevan una bola que marca su punto de agarre; la pistola colgada,
## una zona de agarre generosa y un cartel que dice con qué mano se coge. El depósito de la pistola se llena a mano: el vaso se vierte en su boca
## (la posición sale de la telemetría de la pistola; el chorro cae VERTICAL dentro de ella aunque la pistola esté inclinada) y solo lo que llega
## ahí es pintura disponible. El cuadro de la mesa guía por pasos (GuiaRutina).
## Los objetos con transparencia: solo el vidrio del vaso (las bolas y la zona de agarre se dibujan con transparencia por tramado: pasada opaca).
##
## Interfaz pública: abrir() / cerrar(), establecer_fuente_manos(), establecer_pieza(), procesar() (los tests lo llaman con gestos sintéticos),
## procesar_pistola(), reiniciar_mezcla(), carton_nuevo(), hay_objeto_al_alcance(), punto_gancho(), mezcla(), estado_mesa(), señales de abajo.
## Ver rutina/README.md.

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
## Se ha hecho una prueba de abanico en el cartón (cuántas van, distancia media, asimetría del abanico y si sale torcida).
signal probeta_cambiada(veces: int, distancia_m: float, desviacion: float, torcida: bool)
## Ha cambiado lo que cubre el trapo antiestático de la pieza (fracción 0–1). Como mucho cada periodo_avisos_mesa_s.
signal antiestatico_cambiado(cobertura: float)
## Ha cambiado lo que hay en el depósito de la pistola (ml) y lo que cabe: gun/ lo enseña en su barra de nivel mientras la mesa está abierta.
signal deposito_cambiado(ml: float, capacidad_ml: float)
## La mano de la pistola ha cogido la pistola del gancho / la ha vuelto a dejar (core/principal la cuelga o se la da a la mano).
signal pistola_cogida(mano: StringName)
signal pistola_soltada
## Se ha intentado coger la pistola con la mano que no es la suya (el cartel y el mando avisan de cuál toca).
signal aviso_mano_pistola(mano: StringName)

const ID_LATA_BASE := &"lata_base"
const ID_LATA_ENDURECEDOR := &"lata_endurecedor"
const ID_LATA_DILUYENTE := &"lata_diluyente"
const ID_VASO := &"vaso"
const ID_RECOGIDA := &"recogida"
const ID_TRAPO := &"trapo"
const ID_TRAPO_ANTIESTATICO := &"trapo_antiestatico"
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
const DESTINO_DEPOSITO := &"deposito"
const DESTINO_NINGUNO := &""

## Letra del cuadro de la mesa (termómetro, y título y texto de la guía) y lo que mide un píxel de los textos 3D.
const TAMANO_LETRA_CUADRO := 30
const TAMANO_LETRA_TITULO_GUIA := 40
const TAMANO_LETRA_TEXTO_GUIA := 28
## Tamaño de la letra con que se compone el cronómetro grande (su alto real sale de data/rutina/: alto_letra_cronometro_m).
const TAMANO_LETRA_CRONOMETRO := 64
const PIXEL_TEXTO_M := 0.0006
const LIQUIDO_VASO := preload("res://rutina/liquido_vaso.gdshader")
const AMARILLO_AYUDA := Color(1.0, 0.8, 0.1)
const VERDE_AYUDA := Color(0.3, 1.0, 0.45)
## Las tres piezas del multimalla de las manos: la derecha, la izquierda y la zona de agarre de la pistola.
const BOLA_DERECHA := 0
const BOLA_IZQUIERDA := 1
const HALO_PISTOLA := 2

@export var configuracion: ConfiguracionRutina

## true mientras la mesa está a la vista (la rutina se hace).
var abierta: bool = false
## Producto que se mezcla y temperatura del taller del intento.
var producto: FichaProducto = null
var temperatura_c: float = 20.0
## Con la ayuda visual de Fácil.
var ayuda_visual: bool = false
## Cuánta guía lleva el cuadro de la mesa en este nivel (ConfiguracionRutina.GUIA_*): al abrir, quien monta la escena (core/principal) lo pone según el nivel.
var modo_guia: int = ConfiguracionRutina.GUIA_NINGUNA

## El vaso medidor que pide la ficha del producto (FichaVasoMedidor.para_producto) y su forma (para el nivel). Los de data/rutina/vasos/ se cargan
## una vez. Si la ficha no tiene vaso, la mesa no se abre y error_vaso() dice por qué.
var _vaso: VasoMezcla = null
var _ficha_vaso: FichaVasoMedidor = null
var _vasos: Array[FichaVasoMedidor] = []
var _error_vaso: String = ""
var _recogida: VasoMezcla = null
## Lo que se ha vertido en el depósito de la pistola (en esta apertura de la mesa) y lo que ya llevaba al abrirla (al rellenar pintando).
var _deposito: VasoMezcla = null
var _deposito_previo_ml: float = 0.0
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
var _antiestatico: TrapoAntiestatico = null
var _hay_cambio_antiestatico: bool = false
var _viscosidad_s: float = 0.0
var _gotas_reloj: float = 0.0
var _chorro_activo: bool = false
var _purga: PurgaPistola = null
var _limpieza: LimpiezaPistola = null
var _carton: CartonPruebas = null
var _ficha_pistola: FichaPistola = null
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
## Qué ve ahora el recipiente de cada parte (para tocarlas solo si cambian): las escalas del vaso (la clave de su resalte de Fácil; "" sin resalte),
## estado de la copa y del depósito. Las mallas de las escalas de este vaso, por clave de resalte (se hacen la primera vez que hacen falta).
var _escalas_dibujadas: String = "-"
var _mallas_escalas: Dictionary = {}
## Lo impreso en el vaso (sin resalte), hecho una vez por vaso: cada malla de resalte lo copia como su primera superficie.
var _arrays_escalas: Array = []
var _disco_normal: ArrayMesh = null
var _disco_lleno: ArrayMesh = null
var _copa_llena_dibujada: bool = false
var _aviso_copa_dibujado: int = -1
var _avisos_copa_mallas: Array = []
var _pose_boca_deposito: Transform3D = Transform3D.IDENTITY
var _deposito_avisado: float = -1.0
var _modo_escritorio: bool = false
var _aviso_mano_s: float = 0.0
var _alcance_anterior: Dictionary = {}
var _poses_multi: Array = [Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY]
var _colores_multi: Array = [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]
var _paso_guia: StringName = &""

# Nodos.
var _mesa: Node3D = null
var _decorado: MeshInstance3D = null
var _nodo_vaso: Node3D = null
var _malla_liquido: MeshInstance3D = null
var _malla_anillo_vaso: MeshInstance3D = null
var _malla_escalas: MeshInstance3D = null
var _malla_vidrio: MeshInstance3D = null
var _malla_avisos_copa: MeshInstance3D = null
var _multi_manos: MultiMeshInstance3D = null
var _cartel_gancho: Label3D = null
var _guia_titulo: Label3D = null
var _guia_texto: Label3D = null
var _malla_chorro: MeshInstance3D = null
var _liquido_copa: MeshInstance3D = null
var _mallas_recogida: Dictionary = {}
var _nivel_recogida_dibujado: int = -1
var _mallas_objeto: Dictionary = {}
var _texto_temperatura: Label3D = null
var _texto_cronometro: Label3D = null
var _texto_cifras: Label3D = null
var _gancho: Node3D = null
var _marco: Transform3D = Transform3D.IDENTITY
var _punto_pistola: Marker3D = null
var _material_opaco: StandardMaterial3D = null
var _material_liquido_vaso: ShaderMaterial = null
## El chorro compartido (el del líquido de la rutina y el de la purga): un solo material, solo cambia su color.
var _material_chorro: StandardMaterial3D = null
var _material_multi: StandardMaterial3D = null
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
	_vasos = FichaVasoMedidor.todos()
	for vaso in _vasos:
		for error in vaso.validar():
			push_error("ControladorRutina: data/rutina/vasos incorrecto: %s" % error)
	if _vasos.is_empty():
		push_error("ControladorRutina: no hay vasos medidores en data/rutina/vasos/.")
		return
	# Hasta que se abra la mesa con un producto, la forma del primer vaso (solo para montar los nodos: no se ve hasta abrir, y abrir pone el del producto).
	_ficha_vaso = _vasos[0]
	_vaso = VasoMezcla.medidor(configuracion, _ficha_vaso)
	_recogida = VasoMezcla.recogida(configuracion)
	_deposito = VasoMezcla.deposito(configuracion)
	_agarre = AgarreObjetos.new(configuracion)
	_copa = CopaViscosidad.new(configuracion)
	_copa.medida_hecha.connect(_al_medir)
	_copa.aviso_pedido.connect(func(clave: String) -> void: _poner_aviso(configuracion.texto(clave), configuracion.segundos_aviso_copa))
	_purga = PurgaPistola.new(configuracion)
	_purga.disparo_a_la_pieza.connect(func() -> void: _poner_aviso("Aún no estás pintando: dispara la pistola al cubo o al cartón de pruebas."))
	_limpieza = LimpiezaPistola.new(configuracion)
	_antiestatico = TrapoAntiestatico.new(configuracion)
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


## Sin gafas (true): la pistola se coge con la tecla G (el cartel lo dice) y no se dibuja la zona de agarre. Con gafas (false), con el mando.
func establecer_modo_escritorio(escritorio: bool) -> void:
	if escritorio == _modo_escritorio:
		return
	_modo_escritorio = escritorio
	if _cartel_gancho != null:
		_actualizar_cartel_gancho()


## Coloca el puesto de preparación (la mesa y el gancho; el cubo y el cartón van sobre la mesa): `marco` es el marco del puesto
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
	_actualizar_cartel_gancho()
	_colocar_objetos()


## Los puntos (globales) de la cara de la pieza por la que se pasa el trapo antiestático (TrapoAntiestatico.puntos_de_malla). Quien monta la
## escena (core/principal) lo pone al abrir la mesa, con la pieza en su sitio.
func establecer_pieza(puntos: PackedVector3Array) -> void:
	_antiestatico.establecer_puntos(puntos)


## El marco del puesto con el que se colocó (origen en el suelo bajo el centro de la mesa, +Z hacia el alumno).
func marco_puesto() -> Transform3D:
	return _marco


## Abre la mesa para mezclar ese producto con esa temperatura del taller. Los botes están llenos y los vasos y la copa, vacíos (cada intento
## y cada relleno empiezan de cero), salvo que se pase lo que ya se había hecho en este intento (previa: base, endurecedor, diluyente y
## derramado en ml del vaso; "mesa": el estado_mesa() de entonces; "pistola": lo hecho con la pistola).
func abrir(producto_: FichaProducto, temperatura: float, con_ayuda: bool, previa: Dictionary = {}) -> void:
	if configuracion == null or producto_ == null:
		return
	# El vaso medidor de la proporción de la ficha (nunca uno por defecto): sin vaso para ella, la mesa no se abre y error_vaso() dice por qué.
	var eleccion := FichaVasoMedidor.para_producto(producto_, _vasos)
	_error_vaso = String(eleccion["error"])
	if eleccion["vaso"] == null:
		push_error("ControladorRutina: %s" % _error_vaso)
		return
	_poner_vaso(eleccion["vaso"])
	producto = producto_
	temperatura_c = temperatura
	ayuda_visual = con_ayuda
	_vaciar_todo()
	_ultima_medida = {}
	_gatillo_anterior.clear()
	_agarre_anterior.clear()
	_pulsador_armado.clear()
	_alcance_anterior.clear()
	_aviso_mano_s = 0.0
	# Al rellenar pintando, el depósito de la pistola ya lleva pintura: solo cabe lo que falta.
	_deposito_previo_ml = clampf(float(previa.get("deposito_previo_ml", 0.0)), 0.0, configuracion.capacidad_deposito_ml)
	_deposito.capacidad_ml = configuracion.capacidad_deposito_ml - _deposito_previo_ml
	# Si ya se había mezclado algo en este intento (se vuelve a «Antes de pintar»), la mesa sigue como estaba.
	if not previa.is_empty():
		var mesa_previa: Dictionary = previa.get("mesa", {})
		_deposito.poner(mesa_previa.get("deposito", {}))
		if mesa_previa.has("vaso"):
			_vaso.poner(mesa_previa["vaso"])
		else:
			_vaso.base_ml = float(previa.get("base", 0.0))
			_vaso.endurecedor_ml = float(previa.get("endurecedor", 0.0))
			_vaso.diluyente_ml = float(previa.get("diluyente", 0.0))
		_vaso.derramado_ml = float(previa.get("derramado", 0.0))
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
	_antiestatico.reiniciar(float(previa.get("antiestatico", 0.0)))
	_hay_cambio_antiestatico = false
	_restaurar_pistola(previa.get("pistola", {}))
	_preparar_producto()
	_colocar_objetos()
	abierta = true
	_pose_boca_deposito = pose_boca_deposito()
	_poner_visible(true)
	set_physics_process(true)
	_actualizar_visuales()
	_actualizar_textos()
	_deposito_avisado = -1.0
	_avisar_deposito()
	abierta_cambiada.emit(true)


func _vaciar_todo() -> void:
	_vaso.vaciar()
	_deposito.vaciar()
	_recogida.vaciar()
	_copa.reiniciar()
	_rebosado_ml = 0.0
	_devuelto_ml = 0.0
	for id: StringName in IDS_LATAS:
		_latas[id] = volumen_de(id)
	_hay_cambio_mezcla = false
	_altura_vaso_dibujada = -1.0
	_nivel_recogida_dibujado = -1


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


## Restaura lo que ya se había hecho con la pistola en este intento (EstadoRutina.previa_pistola): purga, limpieza y prueba. El cartón, en blanco.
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
	if _carton != null:
		# Rellenando pintando no se prueba el abanico: el cartón no se prepara (no cuesta nada).
		if _pistola_permitida:
			_carton.preparar(producto, _ficha_pistola, 0.0 if _limpieza.boquilla_limpia() else _asimetria_base, int(previa.get("probeta_veces", 0)))
		else:
			_carton.liberar()
			_carton.veces = int(previa.get("probeta_veces", 0))
		_carton.distancia_m = float(previa.get("probeta_distancia_m", 0.0))
		_carton.desviacion = float(previa.get("probeta_desviacion", 0.0))
		_carton.torcida = bool(previa.get("probeta_torcida", false))


## Cierra la mesa: nada se dibuja. Lo que llevaban las manos vuelve a su sitio y lo pendiente se avisa ya.
func cerrar() -> void:
	if not abierta:
		return
	if _hay_cambio_mezcla:
		_avisar_cambios()
	if _hay_cambio_antiestatico:
		_avisar_antiestatico()
	abierta = false
	_agarre.soltar_todo()
	_agarre.reiniciar()
	if _carton != null:
		_carton.liberar()
	_poner_visible(false)
	set_physics_process(false)
	abierta_cambiada.emit(false)


## Lo que se ha mezclado: lo que hay en el vaso más lo que ya se ha vertido en el depósito de la pistola (ml de cada componente) y lo derramado:
## {"base": ml, "endurecedor": ml, "diluyente": ml, "derramado": ml}. Es lo que se evalúa (la relación, el diluyente, la viscosidad).
func mezcla() -> Dictionary:
	return {"base": _vaso.base_ml + _deposito.base_ml, "endurecedor": _vaso.endurecedor_ml + _deposito.endurecedor_ml,
			"diluyente": _vaso.diluyente_ml + _deposito.diluyente_ml, "derramado": _vaso.derramado_ml}


## Lo que queda en el vaso de mezcla (sin lo del depósito): {"base", "endurecedor", "diluyente", "derramado"} en ml.
func contenido_vaso() -> Dictionary:
	return {"base": _vaso.base_ml, "endurecedor": _vaso.endurecedor_ml, "diluyente": _vaso.diluyente_ml, "derramado": _vaso.derramado_ml}


## Lo que se ha vertido en el depósito de la pistola (ml de cada componente; sin lo que ya llevaba al abrir) y cuánto cabe aún.
func contenido_deposito() -> Dictionary:
	return {"base": _deposito.base_ml, "endurecedor": _deposito.endurecedor_ml, "diluyente": _deposito.diluyente_ml,
			"total": _deposito.total_ml(), "previo": _deposito_previo_ml, "capacidad": configuracion.capacidad_deposito_ml}


## ml que hay en el depósito de la pistola (lo que llevaba al abrir la mesa más lo vertido).
func deposito_ml() -> float:
	return _deposito_previo_ml + _deposito.total_ml()


## true si el depósito de la pistola está lleno (lo que se eche de más se derrama).
func deposito_lleno() -> bool:
	return deposito_ml() >= configuracion.capacidad_deposito_ml - 0.01


## Lo demás de la mesa, para el informe y para volver a abrirla igual: lo que queda en cada bote, lo que hay en el vaso, en la copa, en el vaso de
## recogida y en el depósito de la pistola (ml de cada componente), lo rebosado de la copa a la bandeja y lo devuelto del vaso de recogida a la mezcla (ml).
func estado_mesa() -> Dictionary:
	var latas := {}
	for id: StringName in IDS_LATAS:
		latas[String(id)] = restante_ml(id)
	return {"latas": latas, "copa": _copa.contenido.componentes(), "recogida": _recogida.componentes(),
			"vaso": _vaso.componentes(), "deposito": _deposito.componentes(), "deposito_previo_ml": _deposito_previo_ml,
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
			return Vector2(_ficha_vaso.radio_boca_m, _ficha_vaso.alto_m)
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


## El vaso medidor de la mesa (el de la proporción del producto con que se abrió).
func ficha_vaso() -> FichaVasoMedidor:
	return _ficha_vaso


## Por qué no se ha podido abrir la mesa con el último producto (la ficha no tiene vaso medidor); vacío si se abrió.
func error_vaso() -> String:
	return _error_vaso


## Lo que se lee en el vaso con lo mezclado (vaso + depósito; ModeloMezcla.lectura_vaso): la tanda y, en cada paso, el nivel frente a su línea.
func lectura_vaso() -> Dictionary:
	var m := mezcla()
	return ModeloMezcla.lectura_vaso(_ficha_vaso, _vaso, producto, m["base"], m["endurecedor"], m["diluyente"])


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


## Centro de la seta del pulsador «Cartón nuevo» (global, arriba).
func punto_boton_carton() -> Vector3:
	var c := configuracion
	return _mesa.global_transform * Vector3(c.sitio_boton_carton_m.x * _espejo(), ModelosMesa.ALTO_PULSADOR_M, c.sitio_boton_carton_m.y)


## Centro del cartón de pruebas (global).
func centro_carton() -> Vector3:
	return _carton.global_position if _carton != null else Vector3.ZERO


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


## La pistola de la práctica, con la que se pinta el cartón de pruebas. Sin ella no se pinta el cartón. Hay que llamarlo antes de abrir
## (core/principal lo hace al abrir la mesa).
func configurar_equipo(ficha: FichaPistola) -> void:
	_ficha_pistola = ficha


## false = la pistola no se puede coger (se rellena pintando: no se purga ni se hace la prueba).
func establecer_pistola_permitida(permitida: bool) -> void:
	_pistola_permitida = permitida
	if _agarre != null:
		_agarre.objeto(ID_PISTOLA).disponible = permitida


## Presión de entrada (bar) con la que sale el abanico en el cartón.
func establecer_presion(presion_bar: float) -> void:
	if _carton != null:
		_carton.establecer_presion(presion_bar)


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


func carton() -> CartonPruebas:
	return _carton


## El trapo antiestático (lo que lleva cubierto de la pieza).
func antiestatico() -> TrapoAntiestatico:
	return _antiestatico


## true si esa mano lleva ahora el trapo antiestático (sin gafas, el ratón lo pasa por la pieza: ManosEscritorio.consulta_punto_frotado).
func lleva_trapo_antiestatico(mano: StringName) -> bool:
	return abierta and _agarre != null and _agarre.objeto(ID_TRAPO_ANTIESTATICO).mano == mano


## «Cartón nuevo» (el pulsador junto al cartón): en blanco otra vez para repetir la prueba. Devuelve false si no hay cartón que pintar.
func carton_nuevo() -> bool:
	if not abierta or _carton == null or not _carton.listo():
		return false
	_carton.en_blanco()
	_poner_aviso(configuracion.texto("carton_nuevo"))
	return true


## Residuo (0–1) que tiene ahora la pistola con lo purgado: lo mismo que cuenta EstadoRutina.residuo_pistola().
func residuo_actual() -> float:
	var ml_efectivos := configuracion.ml_purga * (configuracion.factor_purga_sin_limpiar if _sin_limpiar and not _limpieza.pistola_limpia() else 1.0)
	return exp(-_purga.ml / ml_efectivos)


## Un fotograma de la pistola (la telemetría de gun/; core/principal la conecta). Cuenta lo que se purga en el cubo y pinta el cartón de
## pruebas. Con la mesa cerrada no hace nada.
func procesar_pistola(muestra: TelemetriaPistola) -> void:
	if not abierta or muestra == null:
		return
	var delta := clampf(muestra.tiempo_s - _tiempo_muestra_s, 0.0, 0.1) if _tiempo_muestra_s >= 0.0 else 0.0
	_tiempo_muestra_s = muestra.tiempo_s
	_ultima_muestra = muestra
	_pose_boca_deposito = pose_boca_deposito()
	var antes := _purga.ml + _purga.ml_fuera
	_purga.procesar(delta, muestra, centro_boca())
	if _purga.ml + _purga.ml_fuera != antes:
		_hay_cambio_purga = true
	if _purga.purgando:
		_vibrar(_mano_pistola(), configuracion.vibracion_purga)
	if _carton != null and _carton.listo():
		_carton.procesar(delta, muestra)


## Un fotograma con las manos de este fotograma (la llama _physics_process; los tests, con gestos sintéticos).
func procesar(delta: float, entradas: Array) -> void:
	if not abierta or configuracion == null:
		return
	_reloj_s += delta
	_ultimas_entradas = entradas
	_pose_boca_deposito = pose_boca_deposito()
	var flancos := _flancos(entradas)
	_agarre.actualizar(entradas, delta)
	_procesar_alcance(entradas, flancos)
	if _aviso_mano_s > 0.0:
		_aviso_mano_s -= delta
		if _aviso_mano_s <= 0.0:
			_actualizar_cartel_gancho()
	_procesar_pulsadores(entradas, flancos)
	var vertiendo := _verter(delta)
	_viscosidad_s = ModeloMezcla.viscosidad_s(producto, configuracion, _vaso.base_ml, _vaso.endurecedor_ml,
			_vaso.diluyente_ml, temperatura_c)
	vertiendo = _medir(delta, entradas) or vertiendo
	if vertiendo:
		_hay_cambio_mezcla = true
	_desde_aviso_s += delta
	if _hay_cambio_mezcla and (_desde_aviso_s >= configuracion.periodo_avisos_mesa_s or not vertiendo):
		_avisar_cambios()
	_procesar_limpieza(delta, entradas)
	_procesar_antiestatico()
	_procesar_purga(delta)
	_actualizar_visuales()
	_desde_textos_s += delta
	if _desde_textos_s >= configuracion.periodo_avisos_mesa_s:
		_actualizar_textos()


## Qué tiene al alcance cada mano: la bola de la mano se pone de otro color y el mando vibra un pulso corto al pasar a tener algo al alcance. Y, si se
## aprieta el agarre junto a la pistola con la mano que no es la suya, el cartel dice cuál toca (y el mando vibra).
func _procesar_alcance(entradas: Array, flancos: Dictionary) -> void:
	var c := configuracion
	var pistola := _agarre.objeto(ID_PISTOLA)
	for entrada: EntradaMano in entradas:
		var mano := entrada.mano
		var lleva := _agarre.llevado_por(mano) != null
		var al_alcance := entrada.activa and not lleva and _agarre.al_alcance(entrada) != null
		if al_alcance and not bool(_alcance_anterior.get(mano, false)):
			_vibrar(mano, c.vibracion_alcance)
		_alcance_anterior[mano] = al_alcance
		var apretada := bool((flancos.get(mano, {}) as Dictionary).get("agarre", false))
		if apretada and entrada.activa and not lleva and not al_alcance and _pistola_permitida and not pistola.esta_llevado() and mano != _mano_pistola() \
				and entrada.pose.origin.distance_to(pistola.punto_agarre_global()) <= pistola.radio_efectivo(c.radio_agarre_m):
			_aviso_mano_s = c.segundos_aviso_mano
			_vibrar(mano, c.vibracion_aviso_mano)
			_actualizar_cartel_gancho()
			aviso_mano_pistola.emit(mano)


## Avisa ya de lo que ha cambiado en la mesa (vaso y demás recipientes) y del trapo antiestático.
func _avisar_cambios() -> void:
	_hay_cambio_mezcla = false
	_desde_aviso_s = 0.0
	var m := mezcla()
	mezcla_cambiada.emit(m["base"], m["endurecedor"], m["diluyente"], m["derramado"])
	recipientes_cambiados.emit(estado_mesa())
	_avisar_deposito()
	if _hay_cambio_antiestatico:
		_avisar_antiestatico()


func _avisar_antiestatico() -> void:
	_hay_cambio_antiestatico = false
	antiestatico_cambiado.emit(_antiestatico.cobertura())


## Lo que hay en el depósito (solo si ha cambiado): gun/ lo enseña en su barra de nivel.
func _avisar_deposito() -> void:
	var ml := deposito_ml()
	if ml == _deposito_avisado:
		return
	_deposito_avisado = ml
	deposito_cambiado.emit(ml, configuracion.capacidad_deposito_ml)


## Lo que se ha apretado en ESTE fotograma (el cambio de suelto a apretado) de cada mano: {mano: {"gatillo": bool, "agarre": bool}}.
func _flancos(entradas: Array) -> Dictionary:
	var flancos := {}
	for entrada: EntradaMano in entradas:
		var gatillo := entrada.activa and entrada.gatillo >= configuracion.umbral_gatillo_pulsador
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
		if destino == DESTINO_DEPOSITO:
			pico = _pico_en_la_boca(pico)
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


## Dónde cae lo que sale de un pico (global): la copa, el depósito de la pistola, el vaso de mezcla o el de recogida (nunca en el mismo recipiente), o
## ninguno (se derrama).
func _destino(pico: Vector3, origen: StringName) -> StringName:
	if _copa.contenido.recibe(pico, orificio_copa(), configuracion.radio_copa_m):
		return DESTINO_COPA
	if _pico_sobre_el_deposito(pico):
		return DESTINO_DEPOSITO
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
		DESTINO_DEPOSITO:
			# Solo lo que entra en la taza cuenta como pintura disponible; lo que no cabe se derrama (y se avisa).
			var entra := _deposito.anadir_mezcla(mezcla_)
			if total - entra > 0.0:
				_vaso.derramado_ml += total - entra
				_poner_aviso(configuracion.texto("deposito_lleno"))
			_deposito.derramado_ml = 0.0
			return _y_nivel_deposito()
		ID_VASO:
			_vaso.anadir_mezcla(mezcla_)
			return nivel_liquido_y()
		ID_RECOGIDA:
			_vaso.derramado_ml += total - _recogida.anadir_mezcla(mezcla_)
			_recogida.derramado_ml = 0.0
			return _agarre.objeto(ID_RECOGIDA).pose.origin.y + _recogida.altura_liquido_m()
	_vaso.derramar(total)
	return _mesa.global_position.y


# --- El depósito de la pistola ---------------------------------------------------------------------

## La boca del depósito (global): su centro y los ejes de la pistola. Colgada, sale del gancho; en la mano, de la telemetría de la pistola
## (la posición de la boquilla y hacia dónde mira, que es lo que la pistola de gun/ cuenta): así sigue a la pistola de verdad, no a una copia.
func pose_boca_deposito() -> Transform3D:
	var c := configuracion
	if pistola_en_mano() and _ultima_muestra != null and _ultima_muestra.direccion.length_squared() > 0.5:
		var z := -_ultima_muestra.direccion.normalized()
		var x := (_ultima_muestra.eje_abanico - z * _ultima_muestra.eje_abanico.dot(z)).normalized()
		var base := Basis(x, z.cross(x), z)
		return Transform3D(base, _ultima_muestra.posicion_boquilla_m + base * c.boca_deposito_desde_boquilla_m)
	var colgada := _punto_pistola.global_transform
	return Transform3D(colgada.basis, colgada * c.boca_deposito_desde_agarre_m)


## El chorro que cae en el depósito: VERTICAL (la vertical del mundo) y DENTRO de su boca aunque la pistola esté inclinada. El pico se acerca en
## horizontal al centro de la boca hasta que el chorro cabe en ella (la puntería se tolera hasta tolerancia_vertido_deposito_m; sin esto, el
## chorro caía por fuera de la taza o se veía «perpendicular» a ella).
func _pico_en_la_boca(pico: Vector3) -> Vector3:
	var boca := _pose_boca_deposito.origin
	var horizontal := Vector2(pico.x - boca.x, pico.z - boca.z)
	var dentro := configuracion.radio_deposito_m * 0.6
	if horizontal.length() > dentro:
		horizontal = horizontal.normalized() * dentro
	return Vector3(boca.x + horizontal.x, pico.y, boca.z + horizontal.y)


## true si el pico de lo que se vierte cae en la boca del depósito: sobre ella (a menos de tolerancia_vertido_deposito_m de su eje, en horizontal)
## y por encima de su borde.
func _pico_sobre_el_deposito(pico: Vector3) -> bool:
	if _deposito.capacidad_ml <= 0.0 and _deposito_previo_ml <= 0.0:
		return false
	var boca := _pose_boca_deposito
	var horizontal := Vector2(pico.x - boca.origin.x, pico.z - boca.origin.z).length()
	return horizontal <= configuracion.tolerancia_vertido_deposito_m and pico.y >= boca.origin.y - configuracion.margen_pico_bajo_borde_m


## La altura (global) a la que llega el chorro dentro de la taza: su nivel.
func _y_nivel_deposito() -> float:
	var h := _deposito.altura_de_ml(deposito_ml())
	var arriba := _pose_boca_deposito.basis.y.normalized()
	return _pose_boca_deposito.origin.y - (configuracion.alto_deposito_m - h) * arriba.y


# --- Medir con la copa -------------------------------------------------------------------------

## El orificio, el hilo y el cronómetro (que va solo: el gatillo no interviene). Devuelve true si ha salido mezcla por el orificio (algo ha
## cambiado).
func _medir(delta: float, entradas: Array) -> bool:
	var tapada := false
	var orificio := orificio_copa()
	for entrada: EntradaMano in entradas:
		if not entrada.activa:
			continue
		# Tapa el orificio una mano libre junto a él.
		if _agarre.llevado_por(entrada.mano) == null and entrada.pose.origin.distance_to(orificio) <= configuracion.distancia_tapar_orificio_m:
			tapada = true
	var copa_ := _copa.contenido
	var viscosidad_copa := ModeloMezcla.viscosidad_s(producto, configuracion, copa_.base_ml, copa_.endurecedor_ml, copa_.diluyente_ml, temperatura_c)
	var habia := _copa.nivel_ml()
	var sale := _copa.actualizar(delta, tapada, viscosidad_copa)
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


# --- Los pulsadores: «Empezar la mezcla de nuevo» y «Cartón nuevo» ------------------------------------

## Se pulsan bajando la mano sobre la seta, apretando el agarre o el gatillo con la mano junto a ella, o con el rayo del mando y el gatillo.
## Una sola vez por gesto (se rearma al alejar la mano).
func _procesar_pulsadores(entradas: Array, flancos: Dictionary) -> void:
	if _pulsar_si_toca(&"mezcla", punto_pulsador(), entradas, flancos):
		reiniciar_mezcla()
	elif _carton != null and _pistola_permitida and _pulsar_si_toca(&"carton", punto_boton_carton(), entradas, flancos):
		carton_nuevo()


## true si alguna mano pulsa en este fotograma la seta que está en `seta` (global). `id` separa el rearme de cada pulsador.
func _pulsar_si_toca(id: StringName, seta: Vector3, entradas: Array, flancos: Dictionary) -> bool:
	var c := configuracion
	for entrada: EntradaMano in entradas:
		if not entrada.activa or _agarre.llevado_por(entrada.mano) != null:
			continue
		var armados: Dictionary = _pulsador_armado.get(id, {})
		if armados.is_empty():
			_pulsador_armado[id] = armados
		var p := entrada.pose.origin
		var horizontal := Vector2(p.x - seta.x, p.z - seta.z).length()
		var encima := p.y - seta.y
		var dedo := horizontal <= c.radio_pulsador_m and encima <= c.distancia_dedo_pulsador_m and encima >= -0.05
		var cerca := p.distance_to(seta) <= c.radio_agarre_m
		var f: Dictionary = flancos.get(entrada.mano, {})
		var con_boton := cerca and (bool(f.get("agarre", false)) or bool(f.get("gatillo", false)))
		var con_rayo := bool(f.get("gatillo", false)) and _rayo_toca(p, -entrada.pose.basis.z, seta)
		var armado: bool = armados.get(entrada.mano, true)
		if (dedo and armado) or con_boton or con_rayo:
			armados[entrada.mano] = false
			_vibrar(entrada.mano, 0.5)
			return true
		if horizontal > c.radio_pulsador_m * 2.0 or encima > c.distancia_dedo_pulsador_m + 0.03:
			armados[entrada.mano] = true
	return false


## true si el rayo (origen y dirección) pasa a menos del radio de la seta (algo más) dentro del alcance.
func _rayo_toca(origen: Vector3, direccion: Vector3, centro: Vector3) -> bool:
	var d := direccion.normalized()
	var t := (centro - origen).dot(d)
	if t <= 0.0 or t > configuracion.alcance_rayo_pulsador_m:
		return false
	return (origen + d * t).distance_to(centro) <= configuracion.radio_pulsador_m * 1.3


# --- Purgar, limpiar y pasar el trapo antiestático ---------------------------------------------------------------------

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
		if _limpieza.boquilla_limpia() and antes_giro < configuracion.giro_limpiar_boquilla_grados and _carton != null:
			# Boquilla limpia: el abanico sale simétrico y el cartón se deja en blanco para repetir la prueba.
			_carton.establecer_asimetria(0.0)
			_carton.en_blanco()
		limpieza_cambiada.emit(_limpieza.frotado_m, _limpieza.giro_grados)


## El trapo antiestático: si una mano lo lleva, limpia los puntos de la pieza por los que pasa (vibra al limpiar algo nuevo).
func _procesar_antiestatico() -> void:
	var trapo := _agarre.objeto(ID_TRAPO_ANTIESTATICO)
	if not trapo.esta_llevado():
		return
	var antes := _antiestatico.hecho()
	if _antiestatico.pasar(trapo.pose * trapo.punto_agarre) > 0:
		_hay_cambio_antiestatico = true
		_hay_cambio_mezcla = true
		_vibrar(trapo.mano, configuracion.vibracion_frotado)
		if _antiestatico.hecho() and not antes:
			_poner_aviso(configuracion.texto("antiestatico_hecho"))


## Emite lo purgado (como mucho cada 0,15 s) y apaga el aviso.
func _procesar_purga(delta: float) -> void:
	_desde_emision_purga_s += delta
	if _hay_cambio_purga and (_desde_emision_purga_s >= 0.15 or not _purga.purgando):
		_hay_cambio_purga = false
		_desde_emision_purga_s = 0.0
		purga_cambiada.emit(_purga.ml, _purga.segundos, _purga.ml_fuera)
	if _aviso_s > 0.0:
		_aviso_s -= delta
		if _aviso_s <= 0.0:
			_texto_aviso.text = ""
			_texto_aviso.visible = false


## Un aviso en el cuadro de la mesa durante unos segundos (3 si no se dice otra cosa).
func _poner_aviso(texto: String, segundos: float = 3.0) -> void:
	_texto_aviso.text = texto
	_texto_aviso.visible = true
	_aviso_s = segundos


## El aviso que se está enseñando (vacío si ninguno): para los tests y el diagnóstico.
func aviso_actual() -> String:
	return _texto_aviso.text if _texto_aviso.visible else ""


func _al_hacer_prueba(distancia_m: float, desviacion: float, torcida: bool) -> void:
	probeta_cambiada.emit(_carton.veces, distancia_m, desviacion, torcida)


func _al_coger(id: StringName, mano: StringName) -> void:
	if id == ID_PISTOLA:
		_giro_basis_anterior.erase(mano)
		_aviso_mano_s = 0.0
		_actualizar_cartel_gancho()
		pistola_cogida.emit(mano)


func _al_soltar(id: StringName, _mano: StringName) -> void:
	if id == ID_PISTOLA:
		# La pistola vuelve sola al gancho: nada se cae al suelo.
		var o := _agarre.objeto(ID_PISTOLA)
		o.volviendo = false
		o.pose = o.sitio
		_actualizar_cartel_gancho()
		pistola_soltada.emit()
	elif id == ID_TRAPO:
		_limpieza.soltar_trapo()
	elif id == ID_TRAPO_ANTIESTATICO and _hay_cambio_antiestatico:
		_avisar_antiestatico()


func _mano_pistola() -> StringName:
	return &"derecha" if _pistola_a_la_derecha else &"izquierda"


# --- Chorro compartido ---------------------------------------------------------------------------

## Pone el cilindro del chorro entre un punto y una altura, del tono de contraste del líquido o del color que se pida (la purga). El color del material
## solo se toca si cambia (rehacer la instancia de dibujo en cada fotograma cuesta).
func _poner_chorro(desde: Vector3, y_destino: float, grosor: float, color: Color = Color(0, 0, 0, 0)) -> void:
	var largo := maxf(desde.y - y_destino, 0.002)
	if not _malla_chorro.visible:
		_malla_chorro.visible = true
	var tono := color if color.a > 0.0 else configuracion.color_liquido
	if not _material_chorro.albedo_color.is_equal_approx(tono):
		_material_chorro.albedo_color = tono
	_malla_chorro.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(grosor, largo, grosor)),
			Vector3(desde.x, desde.y - largo * 0.5, desde.z))


# --- Construcción de la mesa -------------------------------------------------------------------

func _espejo() -> float:
	return 1.0 if _pistola_a_la_derecha else -1.0


func _construir() -> void:
	var c := configuracion
	_material_opaco = MallasSimples.material_opaco()
	var vidrio := MallasSimples.material_color(Color(0.9, 0.93, 0.97, 0.3))
	# El líquido de la rutina (también el chorro) lleva el tono de contraste de data/rutina/, no el color del producto.
	_material_chorro = MallasSimples.material_color(c.color_liquido)
	_material_liquido_vaso = ShaderMaterial.new()
	_material_liquido_vaso.shader = LIQUIDO_VASO
	_material_liquido_vaso.set_shader_parameter(&"color", c.color_liquido)
	# Bolas de las manos y zona de agarre de la pistola: transparencia por tramado (alpha hash), que se dibuja en la pasada opaca (sin ordenar ni
	# mezclar): no cuentan como objetos con transparencia. El color (y su alfa) sale de cada instancia.
	_material_multi = StandardMaterial3D.new()
	_material_multi.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material_multi.vertex_color_use_as_albedo = true
	_material_multi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	_material_multi.cull_mode = BaseMaterial3D.CULL_DISABLED
	_disco_normal = ModelosMesa.disco_de_nivel(c, false)
	_disco_lleno = ModelosMesa.disco_de_nivel(c, true)

	_mesa = Node3D.new()
	_mesa.name = "Mesa"
	add_child(_mesa)
	# Lo que no se mueve (tapa, cuadro, copa con su trípode, cubo, soporte del cartón, disolvente y pulsadores) va en una sola malla que se
	# rehace al cambiar de mano (_construir_decorado).
	_decorado = _anadir_malla(_mesa, "Decorado", null, _material_opaco)

	# Textos del cuadro del termómetro y el cronómetro, de pie al fondo de la mesa.
	var cuadro := Node3D.new()
	cuadro.name = "Cuadro"
	_mesa.add_child(cuadro)
	cuadro.position = Vector3(c.sitio_cuadro_m.x, 0.0, c.sitio_cuadro_m.y)
	var ancho_cuadro := c.tamano_cuadro_m.x
	var alto_cuadro := c.tamano_cuadro_m.y
	# Abajo, el termómetro; arriba, la guía de la rutina: el título del paso y qué hacer (el nivel decide cuánto se enseña).
	_texto_temperatura = _crear_texto(cuadro, "Temperatura", Vector3(0.0, c.altura_cuadro_m - alto_cuadro * 0.38, 0.012),
			TAMANO_LETRA_CUADRO, Color(1.0, 0.85, 0.2))
	# El cronómetro de la copa, GRANDE y de pie sobre la copa: se lee desde donde se trabaja (va solo: arranca al soltar la copa llena).
	_texto_cronometro = _crear_texto(_mesa, "CronometroMesa", Vector3.ZERO, TAMANO_LETRA_CRONOMETRO, Color(0.9, 0.95, 1.0))
	_texto_cronometro.pixel_size = c.alto_letra_cronometro_m / (0.72 * TAMANO_LETRA_CRONOMETRO)
	_texto_cronometro.outline_size = 12
	_guia_titulo = _crear_texto(cuadro, "GuiaTitulo", Vector3(0.0, c.altura_cuadro_m + alto_cuadro * 0.38, 0.012), TAMANO_LETRA_TITULO_GUIA, Color(1.0, 0.85, 0.2))
	_guia_texto = _crear_texto(cuadro, "GuiaTexto", Vector3(0.0, c.altura_cuadro_m + alto_cuadro * 0.06, 0.012), TAMANO_LETRA_TEXTO_GUIA, Color(0.92, 0.96, 1.0))
	_guia_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guia_texto.width = (ancho_cuadro - 0.02) / PIXEL_TEXTO_M
	_guia_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_guia_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto_aviso = _crear_texto(cuadro, "Aviso", Vector3(0.0, c.altura_cuadro_m + c.tamano_cuadro_m.y * 0.75, 0.012), 36, Color(1.0, 0.45, 0.2))
	_texto_aviso.visible = false

	# Gancho de la pistola: el nodo está en el agarre de la pistola colgada (su soporte va en la malla fija de la mesa); de él cuelgan el cartel de
	# la mano y el punto donde se cuelga la pistola (con la taza hacia arriba: así se llena el depósito colgada).
	_gancho = Node3D.new()
	_gancho.name = "Gancho"
	add_child(_gancho)
	# Su soporte es una malla aparte, colgada del gancho (no de la mesa): así sigue al gancho, y la malla fija de la mesa no se ensancha hasta él. Va sobre un
	# poste hasta el suelo (el gancho está a la altura de su sitio sobre el suelo del marco del puesto).
	_anadir_malla(_gancho, "Soporte", MallasSimples.fusionar(ModelosMesa.gancho(c.posicion_gancho_m.y)), _material_opaco)
	_punto_pistola = Marker3D.new()
	_punto_pistola.name = "PuntoPistola"
	_gancho.add_child(_punto_pistola)
	_punto_pistola.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(c.giro_pistola_colgada_grados)), Vector3.ZERO)
	_cartel_gancho = _crear_texto(_gancho, "CartelGancho", c.sitio_cartel_gancho_m, 64, Color(1.0, 0.95, 0.3))
	_cartel_gancho.pixel_size = c.alto_letra_cartel_m / (0.72 * 64.0)
	_cartel_gancho.outline_size = 10
	_cartel_gancho.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cartel_gancho.width = c.ancho_cartel_m / _cartel_gancho.pixel_size
	_cartel_gancho.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Vaso de mezcla (se coge): vidrio, líquido, escalas impresas y la columna iluminada de Fácil. Sigue a su pose.
	_nodo_vaso = Node3D.new()
	_nodo_vaso.name = "Vaso"
	add_child(_nodo_vaso)
	_nodo_vaso.top_level = true
	# La forma (vidrio, líquido, escalas) la pone el vaso del producto al abrir (_poner_vaso).
	_malla_vidrio = _anadir_malla(_nodo_vaso, "Vidrio", null, vidrio)
	_malla_liquido = _anadir_malla(_nodo_vaso, "Liquido", null, _material_liquido_vaso)
	_malla_anillo_vaso = _anadir_malla(_nodo_vaso, "AnilloNivel", ModelosMesa.anillo_de_nivel_vaso(c), _material_opaco)
	_malla_anillo_vaso.visible = false
	_malla_escalas = _anadir_malla(_nodo_vaso, "Escalas", null, ModelosMesa.material_impreso())
	_texto_cifras = _crear_texto(_nodo_vaso, "Cifras", Vector3.ZERO, 40, VERDE_AYUDA)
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
	var etiqueta_carton := ModelosMesa.etiqueta(c.texto("boton_carton"), c.alto_letra_etiquetas_m * 0.85, ModelosMesa.ANCHO_CARTEL_M * 0.92)
	etiqueta_carton.name = "EtiquetaBotonCarton"
	_mesa.add_child(etiqueta_carton)
	var recogida := _anadir_malla(self, String(ID_RECOGIDA), _malla_recogida(0), _material_opaco)
	_mallas_objeto[ID_RECOGIDA] = recogida
	# Nivel de la copa: un disco de líquido (tono de contraste) con su anillo, a la altura del líquido y del radio que toque. El del vaso de recogida va
	# en la propia malla del vaso (una por escalón de nivel).
	_liquido_copa = _anadir_malla(_mesa, "LiquidoCopa", _disco_normal, _material_opaco)
	_liquido_copa.visible = false
	_liquido_copa.scale = Vector3(c.radio_copa_m, 1.0, c.radio_copa_m)
	# Lo que avisa la copa: el orificio iluminado al taparlo y, llena, el exceso que rebosa (dos mallas ya hechas que se cambian).
	_avisos_copa_mallas = [ModelosMesa.avisos_copa(c, false), ModelosMesa.avisos_copa(c, true)]
	_malla_avisos_copa = _anadir_malla(_mesa, "AvisosCopa", _avisos_copa_mallas[0], _material_opaco)
	_malla_avisos_copa.visible = false
	# Las bolas de las manos con la zona de agarre de la pistola (el nivel del depósito lo dibuja gun/: su barra de nivel).
	_multi_manos = MultiMeshInstance3D.new()
	_multi_manos.name = "ManosYZonaDeAgarre"
	_multi_manos.top_level = true
	_multi_manos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 6
	esfera.rings = 3
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = esfera
	multi.instance_count = 3
	_multi_manos.multimesh = multi
	_multi_manos.material_override = _material_multi
	add_child(_multi_manos)
	_multi_manos.visible = false

	# El cartón de pruebas (lo pinta paint/ mientras la mesa está abierta) y la barra de «limpio» (Fácil).
	_carton = CartonPruebas.new(c)
	_mesa.add_child(_carton)
	_carton.prueba_hecha.connect(_al_hacer_prueba)
	# La barra usa el material con color de vértice de la mesa (sin material nuevo); su estado lo dice el color del texto.
	_barra_limpio = _anadir_malla(_mesa, "BarraLimpio", MallasSimples.fusionar([MallasSimples.parte(
			MallasSimples.caja(Vector3(1.0, 0.02, 0.02)), Transform3D.IDENTITY, Color(0.3, 1.0, 0.45))]), _material_opaco)
	_barra_limpio.visible = false
	_texto_barra = _crear_texto(_mesa, "TextoLimpio", Vector3.ZERO, 30, Color(0.9, 0.95, 1.0))
	_texto_barra.visible = false

	# El chorro: un solo cilindro de 1 m de largo que se escala.
	_malla_chorro = _anadir_malla(self, "Chorro", MallasSimples.cilindro(0.5, 0.5, 1.0, 8, false, false), _material_chorro)
	_malla_chorro.visible = false
	_malla_chorro.top_level = true

	var trapo := [MallasSimples.parte(MallasSimples.caja(Vector3(0.1, 0.018, 0.08)), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.009, 0.0)),
			Color(0.45, 0.65, 0.9)), MallasSimples.parte(MallasSimples.caja(Vector3(0.06, 0.012, 0.05)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.022, 0.0)), Color(0.55, 0.75, 0.95))]
	_mallas_objeto[ID_TRAPO] = _anadir_malla(self, "Trapo", MallasSimples.fusionar(trapo), _material_opaco)
	# El trapo antiestático (atrapapolvo amarillo, plegado), distinto del trapo con disolvente.
	var atrapapolvo := [MallasSimples.parte(MallasSimples.caja(Vector3(0.11, 0.02, 0.08)), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.01, 0.0)),
			Color(0.95, 0.82, 0.15))]
	_mallas_objeto[ID_TRAPO_ANTIESTATICO] = _anadir_malla(self, "TrapoAntiestatico", MallasSimples.fusionar(atrapapolvo), _material_opaco)

	for id: StringName in IDS_VERTER + [ID_TRAPO, ID_TRAPO_ANTIESTATICO]:
		(_mallas_objeto[id] as Node3D).top_level = true
		_agarre.registrar(id, Transform3D.IDENTITY, _punto_agarre(id))
	# La pistola colgada: no tiene malla propia (la dibuja gun/); solo se coge con la mano de la pistola.
	_agarre.registrar(ID_PISTOLA, Transform3D.IDENTITY, Vector3.ZERO)
	_construir_decorado()


## Punto de agarre de cada objeto (en su sistema): los botes por el cuerpo, los vasos por el lado de cara al alumno, el trapo por encima.
func _punto_agarre(id: StringName) -> Vector3:
	var forma := forma_recipiente(id)
	match id:
		ID_TRAPO, ID_TRAPO_ANTIESTATICO:
			return Vector3(0.0, 0.015, 0.0)
		ID_LATA_DILUYENTE:
			return Vector3(0.0, configuracion.tamano_botella_m.y * 0.5, 0.0)
		ID_VASO, ID_RECOGIDA:
			return Vector3(0.0, minf(forma.y * 0.5, configuracion.altura_agarre_vasos_m), forma.x)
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
	# Cuadro del termómetro y el cronómetro.
	var cuadro := Vector3(c.sitio_cuadro_m.x * e, 0.0, c.sitio_cuadro_m.y)
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(c.tamano_cuadro_m.x, c.tamano_cuadro_m.y, 0.015)),
			Transform3D(Basis.IDENTITY, cuadro + Vector3(0.0, c.altura_cuadro_m, 0.0)), Color(0.1, 0.11, 0.13)))
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(0.03, c.altura_cuadro_m - c.tamano_cuadro_m.y * 0.5, 0.03)),
			Transform3D(Basis.IDENTITY, cuadro + Vector3(0.0, (c.altura_cuadro_m - c.tamano_cuadro_m.y * 0.5) * 0.5, -0.01)), metal))
	# Cubo de purga (boca abierta: un disco oscuro arriba) y soporte del cartón de pruebas.
	var cubo := Vector3(c.sitio_cubo_m.x * e, 0.0, c.sitio_cubo_m.y)
	partes.append(MallasSimples.parte(MallasSimples.cilindro(c.radio_cubo_m, c.radio_cubo_m * 0.85, c.alto_cubo_m, 12, false, false),
			Transform3D(Basis.IDENTITY, cubo + Vector3(0.0, c.alto_cubo_m * 0.5, 0.0)), Color(0.5, 0.52, 0.56)))
	partes.append(MallasSimples.parte(MallasSimples.cilindro(c.radio_cubo_m * 0.98, c.radio_cubo_m * 0.98, 0.002, 12, true, false),
			Transform3D(Basis.IDENTITY, cubo + Vector3(0.0, c.alto_cubo_m - 0.01, 0.0)), Color(0.05, 0.05, 0.06)))
	var soporte := Vector3(c.sitio_carton_m.x * e, 0.0, c.sitio_carton_m.y)
	var tamano_carton := _carton.tamano()
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(tamano_carton.x * 0.5, 0.02, 0.1)),
			Transform3D(Basis.IDENTITY, soporte + Vector3(0.0, 0.01, 0.0)), metal))
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(0.025, c.altura_carton_m + tamano_carton.y * 0.5, 0.015)),
			Transform3D(Basis.IDENTITY, soporte + Vector3(0.0, (c.altura_carton_m + tamano_carton.y * 0.5) * 0.5, -0.012)), metal))
	# Copa con su trípode y bandeja, disolvente de limpieza y pulsador.
	for parte: Dictionary in ModelosMesa.copa(c, c.texto("copa")):
		parte["pose"] = Transform3D(Basis.IDENTITY, Vector3(c.sitio_copa_m.x * e, 0.0, c.sitio_copa_m.y)) * parte["pose"]
		partes.append(parte)
	for parte: Dictionary in ModelosMesa.botella(c, ModelosMesa.VERDE_BOTELLA):
		parte["pose"] = Transform3D(Basis.IDENTITY, Vector3(c.sitio_disolvente_m.x * e, 0.0, c.sitio_disolvente_m.y)) * parte["pose"]
		partes.append(parte)
	for parte: Dictionary in ModelosMesa.pulsador(c, c.texto("pulsador")):
		parte["pose"] = Transform3D(Basis.IDENTITY, Vector3(c.sitio_pulsador_m.x * e, 0.0, c.sitio_pulsador_m.y)) * parte["pose"]
		partes.append(parte)
	for parte: Dictionary in ModelosMesa.pulsador_sencillo(c):
		parte["pose"] = Transform3D(Basis.IDENTITY, Vector3(c.sitio_boton_carton_m.x * e, 0.0, c.sitio_boton_carton_m.y)) * parte["pose"]
		partes.append(parte)
	_decorado.mesh = MallasSimples.fusionar(partes)


## Lo que depende del producto (al abrir): la etiqueta del bote de pintura (con su nombre y la muestra de su color, solo si cambia). El vaso medidor ya
## lo ha puesto abrir() (_poner_vaso). El líquido NO cambia de color con el producto (tono de contraste de data/rutina/).
func _preparar_producto() -> void:
	var c := configuracion
	var nombre := producto.nombre if producto != null else ""
	var clave := "%s|%s" % [nombre, producto.color.to_html() if producto != null else ""]
	if clave != _producto_etiqueta:
		_producto_etiqueta = clave
		(_mallas_objeto[ID_LATA_BASE] as MeshInstance3D).mesh = MallasSimples.fusionar(ModelosMesa.lata(c.radio_lata_m, c.alto_lata_m,
				c.texto("lata_base", c.nombre_etiqueta(producto)), c.alto_letra_etiquetas_m, ModelosMesa.PAPEL,
				producto.color if producto != null else Color(0, 0, 0, 0)))
	_poner_escalas({})


## Pone el vaso medidor de esa ficha (solo si cambia): su forma para el nivel, el vidrio, el líquido, el punto de agarre y sus escalas (las mallas
## de las escalas se hacen al hacer falta y se guardan por resalte).
func _poner_vaso(vaso: FichaVasoMedidor) -> void:
	if vaso == _ficha_vaso and _malla_vidrio.mesh != null:
		return
	_ficha_vaso = vaso
	_vaso = VasoMezcla.medidor(configuracion, vaso)
	_malla_vidrio.mesh = MallasSimples.fusionar(ModelosMesa.vidrio_vaso(vaso))
	_malla_liquido.mesh = MallasSimples.cilindro(vaso.radio_fondo_m, vaso.radio_fondo_m, 1.0, 16, true, false)
	_malla_anillo_vaso.scale = Vector3(vaso.radio_fondo_m, 1.0, vaso.radio_fondo_m)
	_texto_cifras.position = Vector3(0.0, vaso.alto_m + 0.07, 0.0)
	_agarre.objeto(ID_VASO).punto_agarre = _punto_agarre(ID_VASO)
	_mallas_escalas.clear()
	_arrays_escalas = MallasSimples.fusionar(ModelosMesa.escalas_vaso(configuracion, vaso, _vaso)).surface_get_arrays(0)
	_escalas_dibujadas = "-"
	_altura_vaso_dibujada = -1.0


## Las escalas del vaso con ese resalte de Fácil ({} = sin resalte; ver EscalasVaso.disposicion): lo impreso (hecho al poner el vaso) y, encima, una segunda
## superficie pequeña con las líneas coloreadas. La malla de cada resalte se hace la primera vez y se guarda.
func _poner_escalas(resalte: Dictionary) -> void:
	var clave := "" if resalte.is_empty() else "%d|%s|%s" % [int(resalte["tanda"]), str(resalte["pct"]), (resalte["color"] as Color).to_html()]
	if clave == _escalas_dibujadas:
		return
	if not _mallas_escalas.has(clave):
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays_escalas)
		var lineas := ModelosMesa.resalte_vaso(configuracion, _ficha_vaso, _vaso, resalte)
		if not lineas.is_empty():
			malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, MallasSimples.fusionar(lineas).surface_get_arrays(0))
		_mallas_escalas[clave] = malla
	_escalas_dibujadas = clave
	_malla_escalas.mesh = _mallas_escalas[clave]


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
		ID_TRAPO_ANTIESTATICO: c.sitio_trapo_antiestatico_m,
	}
	var espejo := _espejo()
	for id: StringName in sitios:
		var sitio: Vector2 = sitios[id]
		var o := _agarre.objeto(id)
		var altura := 0.006 if id == ID_RECOGIDA else 0.0
		o.sitio = _mesa.global_transform * Transform3D(Basis.IDENTITY, Vector3(sitio.x * espejo, altura, sitio.y))
		if not o.esta_llevado() and not o.volviendo:
			o.pose = o.sitio
	# La pistola: cuelga del gancho y solo la coge la mano de la pistola (con un radio de agarre generoso).
	var pistola := _agarre.objeto(ID_PISTOLA)
	pistola.sitio = _punto_pistola.global_transform
	pistola.solo_mano = _mano_pistola()
	pistola.radio_agarre = c.radio_agarre_pistola_m
	if not pistola.esta_llevado():
		pistola.pose = pistola.sitio
	_barra_limpio.position = Vector3(c.sitio_cubo_m.x * espejo, c.alto_cubo_m + 0.09, c.sitio_cubo_m.y)
	_carton.position = Vector3(c.sitio_carton_m.x * espejo, c.altura_carton_m + _carton.tamano().y * 0.5, c.sitio_carton_m.y)
	_texto_cronometro.position = Vector3(c.sitio_copa_m.x * espejo, 0.0, c.sitio_copa_m.y) + c.cronometro_sobre_copa_m
	(_mesa.get_node("Cuadro") as Node3D).position = Vector3(c.sitio_cuadro_m.x * espejo, 0.0, c.sitio_cuadro_m.y)
	(_mesa.get_node("EtiquetaDisolvente") as Node3D).transform = Transform3D(Basis.IDENTITY,
			Vector3(c.sitio_disolvente_m.x * espejo, 0.0, c.sitio_disolvente_m.y)) * ModelosMesa.pose_texto_botella(c)
	(_mesa.get_node("EtiquetaPulsador") as Node3D).transform = Transform3D(Basis.IDENTITY,
			Vector3(c.sitio_pulsador_m.x * espejo, 0.0, c.sitio_pulsador_m.y)) * ModelosMesa.pose_texto_pulsador(c)
	(_mesa.get_node("EtiquetaBotonCarton") as Node3D).transform = Transform3D(Basis.IDENTITY,
			Vector3(c.sitio_boton_carton_m.x * espejo, 0.0, c.sitio_boton_carton_m.y)) * ModelosMesa.pose_texto_pulsador(c)
	for id: StringName in _mallas_objeto:
		(_mallas_objeto[id] as Node3D).global_transform = _agarre.objeto(id).pose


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
	if _multi_manos != null:
		_multi_manos.visible = si


# --- Lo que se ve ---------------------------------------------------------------------------

## Lo que se está dibujando de lo que avisa la mesa (para los tests y el diagnóstico): si la copa está llena (el anillo verde), la zona del orificio
## iluminada, el exceso rebosado en el canal, el anillo del vaso, el depósito de la pistola lleno, el resalte de las escalas del vaso ("" sin resalte), el
## paso de la guía, el color de las bolas de las manos y de la zona de agarre de la pistola (alfa 0 = no se dibuja) y el texto del cartel del gancho.
func estado_visual() -> Dictionary:
	var oculta := func(i: int) -> bool: return (_poses_multi[i] as Transform3D).basis.get_scale().is_zero_approx()
	return {
		"copa_llena": _copa_llena_dibujada,
		"orificio_iluminado": _aviso_copa_dibujado > 0,
		"rebose": _aviso_copa_dibujado == 2,
		"anillo_vaso": _malla_anillo_vaso.visible,
		"deposito_lleno": deposito_lleno(),
		"escalas": _escalas_dibujadas,
		"paso_guia": _paso_guia,
		"bola_derecha": Color(0, 0, 0, 0) if oculta.call(BOLA_DERECHA) else _colores_multi[BOLA_DERECHA],
		"bola_izquierda": Color(0, 0, 0, 0) if oculta.call(BOLA_IZQUIERDA) else _colores_multi[BOLA_IZQUIERDA],
		"halo": Color(0, 0, 0, 0) if oculta.call(HALO_PISTOLA) else _colores_multi[HALO_PISTOLA],
		"cartel": _cartel_gancho.text,
	}


## Lo que se mueve en cada fotograma: las mallas de los objetos (solo si se han movido) y los niveles (solo si cambian).
func _actualizar_visuales() -> void:
	if not abierta or configuracion == null:
		return
	for id: StringName in _mallas_objeto:
		var nodo := _mallas_objeto[id] as Node3D
		var pose := _agarre.objeto(id).pose
		if nodo.global_transform != pose:
			nodo.global_transform = pose
	var c := configuracion
	var altura := _vaso.altura_liquido_m()
	if altura != _altura_vaso_dibujada:
		_altura_vaso_dibujada = altura
		var hay := altura > 0.0005
		_malla_liquido.visible = hay
		_malla_liquido.scale = Vector3(1.0, maxf(altura, 0.0001), 1.0)
		_malla_liquido.position = Vector3(0.0, altura * 0.5, 0.0)
		_malla_liquido.set_instance_shader_parameter(&"ensanche", _vaso.radio_a(altura) / _ficha_vaso.radio_fondo_m - 1.0)
		# El anillo de nivel: una banda de radio 1 que se ajusta al radio del líquido a esa altura (un poco por dentro del vidrio).
		_malla_anillo_vaso.visible = hay
		var r_anillo := _vaso.radio_a(altura) + 0.0003
		_malla_anillo_vaso.scale = Vector3(r_anillo, 1.0, r_anillo)
		_malla_anillo_vaso.position = Vector3(0.0, altura, 0.0)
	var paso_recogida := clampi(roundi(_recogida.total_ml() / _recogida.capacidad_ml * c.pasos_nivel_recogida), 0, c.pasos_nivel_recogida) \
			if _recogida.total_ml() > 0.5 else 0
	if paso_recogida != _nivel_recogida_dibujado:
		_nivel_recogida_dibujado = paso_recogida
		(_mallas_objeto[ID_RECOGIDA] as MeshInstance3D).mesh = _malla_recogida(paso_recogida)
	var copa_ := _copa.contenido
	_liquido_copa.visible = copa_.total_ml() > 0.3
	if _liquido_copa.visible:
		var h := copa_.altura_liquido_m()
		var r := copa_.radio_a(h) / (1.0 + c.ancho_anillo_relativo)
		var t := Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), _mesa.global_transform.affine_inverse() * orificio_copa() + Vector3(0.0, h, 0.0))
		if _liquido_copa.transform != t:
			_liquido_copa.transform = t
	_actualizar_estado_copa()
	_actualizar_manos_visual()
	_actualizar_purga_visual()


## La malla del vaso de recogida con su líquido a ese escalón de nivel (se hace la primera vez y se guarda).
func _malla_recogida(paso: int) -> ArrayMesh:
	if not _mallas_recogida.has(paso):
		_mallas_recogida[paso] = ModelosMesa.recogida_con_nivel(configuracion, _recogida, paso * _recogida.capacidad_ml / configuracion.pasos_nivel_recogida)
	return _mallas_recogida[paso]


## La copa: el anillo de su nivel cambia de color al estar llena; la zona del orificio se ilumina mientras se tapa; y, llena, se ve el exceso en
## el canal y el hilo que cae a la bandeja. Solo se cambia de malla al cambiar de estado.
func _actualizar_estado_copa() -> void:
	var llena := _copa.esta_llena()
	if llena != _copa_llena_dibujada:
		_copa_llena_dibujada = llena
		_liquido_copa.mesh = _disco_lleno if llena else _disco_normal
	var estado := (2 if llena else 1) if (_copa.tapada or llena) else 0
	if estado != _aviso_copa_dibujado:
		_aviso_copa_dibujado = estado
		_malla_avisos_copa.visible = estado > 0
		if estado > 0:
			_malla_avisos_copa.mesh = _avisos_copa_mallas[estado - 1]
	var orificio_local := _mesa.global_transform.affine_inverse() * orificio_copa()
	var posicion := Vector3(orificio_local.x, 0.0, orificio_local.z)
	if _malla_avisos_copa.position != posicion:
		_malla_avisos_copa.position = posicion


## Las bolas de las manos (punto de agarre de cada mando) y la zona de agarre de la pistola colgada: tres instancias de una esfera, un solo dibujo.
## Solo se escribe lo que cambia.
func _actualizar_manos_visual() -> void:
	var c := configuracion
	var ocultas := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	var poses := [ocultas, ocultas, ocultas]
	var colores: Array = [c.color_bola_mano, c.color_bola_mano, c.color_halo_pistola]
	for entrada: EntradaMano in _ultimas_entradas:
		var indice := BOLA_DERECHA if entrada.mano == &"derecha" else BOLA_IZQUIERDA
		if not entrada.activa or not entrada.con_marca or _agarre.llevado_por(entrada.mano) != null:
			continue
		poses[indice] = Transform3D(Basis.from_scale(Vector3.ONE * c.radio_bola_mano_m * 2.0), entrada.pose.origin)
		colores[indice] = c.color_bola_alcance if bool(_alcance_anterior.get(entrada.mano, false)) else c.color_bola_mano
	var pistola := _agarre.objeto(ID_PISTOLA)
	if not _modo_escritorio and _pistola_permitida and not pistola.esta_llevado():
		poses[HALO_PISTOLA] = Transform3D(Basis.from_scale(Vector3.ONE * c.radio_agarre_pistola_m * 2.0), pistola.punto_agarre_global())
		colores[HALO_PISTOLA] = c.color_halo_alcance if _pistola_al_alcance(_mano_pistola()) else c.color_halo_pistola
	var multi := _multi_manos.multimesh
	for i in 3:
		if poses[i] != _poses_multi[i]:
			_poses_multi[i] = poses[i]
			multi.set_instance_transform(i, poses[i])
		if colores[i] != _colores_multi[i]:
			_colores_multi[i] = colores[i]
			multi.set_instance_color(i, colores[i])


## true si la mano de la pistola está dentro del radio de agarre de la pistola colgada (en el último fotograma).
func _pistola_al_alcance(mano: StringName) -> bool:
	var pistola := _agarre.objeto(ID_PISTOLA)
	if pistola.esta_llevado() or not pistola.disponible:
		return false
	for entrada: EntradaMano in _ultimas_entradas:
		if entrada.mano == mano and entrada.activa:
			return entrada.pose.origin.distance_to(pistola.punto_agarre_global()) <= pistola.radio_efectivo(configuracion.radio_agarre_m)
	return false


## Los textos 3D y los colores de las ayudas: como mucho periodo_avisos_mesa_s y solo si cambian.
func _actualizar_textos() -> void:
	_desde_textos_s = 0.0
	if configuracion == null:
		return
	_poner_texto(_texto_temperatura, "TALLER  %s °C" % String.num(temperatura_c, 0))
	_actualizar_cronometro()
	_actualizar_ayuda()
	_actualizar_barra_limpio()
	_actualizar_guia()
	_actualizar_cartel_gancho()


## El chorro de la purga (de la boquilla al cubo, gris el disolvente y del color del producto cuando sale limpia). Es el único líquido que lleva el color
## del producto (no se queda en un recipiente: no hay que leer ningún nivel).
func _actualizar_purga_visual() -> void:
	_chorro_purga_activo = _purga.purgando and _ultima_muestra != null
	if _chorro_purga_activo:
		var limpio := producto.color if producto != null else Color(0.8, 0.8, 0.3)
		_poner_chorro(_ultima_muestra.posicion_boquilla_m, centro_boca().y, 0.006, Color(0.6, 0.65, 0.7).lerp(limpio, 1.0 - residuo_actual()))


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
	# En marcha, amarillo (se para solo al vaciarse la copa); parado, blanco (o, con la ayuda de Fácil, verde dentro de la ficha).
	var color := AMARILLO_AYUDA if _copa.cronometro_corriendo else Color(0.9, 0.95, 1.0)
	if ayuda_visual and producto != null and producto.viscosidad_min_ford4_s > 0.0 and not _copa.cronometro_corriendo \
			and segundos > 0.0:
		# Zona verde: lo que mide es lo que dura de verdad el hilo (la ficha pide un rango).
		var dentro := segundos >= producto.viscosidad_min_ford4_s and segundos <= producto.viscosidad_max_ford4_s
		color = VERDE_AYUDA if dentro else Color(1.0, 0.55, 0.2)
	_poner_color(_texto_cronometro, color)


## Ayuda visual de Fácil: en el vaso, las líneas de la tanda que se está echando (la de la línea de pintura más cercana por encima de lo echado; con el
## endurecedor ya echado, la más cercana) se colorean (amarillo; verde al llegar el nivel a la que toca, con la tolerancia del vaso), con la marca
## de diluyente de la ficha si está en su regla; las cifras de cada componente (lo mezclado: vaso + depósito); tras medir, el tiempo real y lo
## que hay que añadir; y lo que sobra en el vaso cuando ya hay pintura en el depósito. En Medio, Difícil y examen, nada: solo lo impreso.
func _actualizar_ayuda() -> void:
	var con_ayuda := ayuda_visual and producto != null and _ficha_vaso != null
	_texto_cifras.visible = con_ayuda
	if not con_ayuda:
		_poner_escalas({})
		return
	var c := configuracion
	var mezclado := mezcla()
	var base: float = mezclado["base"]
	var endurecedor: float = mezclado["endurecedor"]
	var diluyente: float = mezclado["diluyente"]
	var lineas := PackedStringArray()
	var resalte := {}
	var objetivo := ModeloMezcla.objetivo_ayuda(_ficha_vaso, producto, c, base, endurecedor, diluyente)
	if _ficha_vaso.graduado():
		lineas.append("Base %d / %d ml" % [roundi(base), roundi(float(objetivo["pintura_ml"]))])
		if float(objetivo["diluyente_ml"]) > 0.0:
			lineas.append("Diluyente %d / %d ml" % [roundi(diluyente), roundi(float(objetivo["diluyente_ml"]))])
	elif int(objetivo["tanda"]) > 0:
		var tanda := int(objetivo["tanda"])
		lineas.append("Tanda %d: pintura %d / %d ml" % [tanda, roundi(base), roundi(float(objetivo["pintura_ml"]))])
		lineas.append("Endurecedor %d / %d ml" % [roundi(endurecedor), roundi(float(objetivo["endurecedor_ml"]))])
		if float(objetivo["diluyente_ml"]) > 0.0:
			lineas.append("Diluyente %s %%: %d / %d ml" % [EstadoRutina._razon(float(objetivo["pct"])), roundi(diluyente),
					roundi(float(objetivo["diluyente_ml"]))])
		var total := base + endurecedor + diluyente
		var nivel := float(objetivo["nivel_ml"])
		var acertado := absf(total - nivel) <= _ficha_vaso.tolerancia_ml(nivel)
		resalte = {"tanda": tanda, "pct": float(objetivo["pct"]) if bool(objetivo["en_regla"]) else -1.0, "color": VERDE_AYUDA if acertado else AMARILLO_AYUDA}
	if not _ultima_medida.is_empty():
		var por_anadir := ModeloMezcla.diluyente_a_anadir_ml(producto, c, _vaso.base_ml, _vaso.endurecedor_ml, _vaso.diluyente_ml, temperatura_c)
		lineas.append("Real %s s%s" % [String.num(float(_ultima_medida["real_s"]), 1).replace(".", ","),
				" · añade unos %d ml de diluyente" % roundi(por_anadir) if por_anadir >= 1.0 else ""])
	if _deposito.total_ml() > 0.0 and _vaso.total_ml() >= 1.0:
		lineas.append(c.texto("sobrante").replace("{ml}", str(roundi(_vaso.total_ml()))))
	_poner_texto(_texto_cifras, "\n".join(lineas))
	_poner_escalas(resalte)


## La guía del cuadro de la mesa: título y qué hacer del paso en que está el alumno (según el nivel: Fácil, los dos; Medio, solo el título; Difícil y examen,
## nada). El paso se deduce de lo que ya se ha hecho: no bloquea ni obliga a un orden.
func _actualizar_guia() -> void:
	var modo := modo_guia
	if modo == ConfiguracionRutina.GUIA_NINGUNA or producto == null:
		_guia_titulo.visible = false
		_guia_texto.visible = false
		_paso_guia = &""
		return
	_paso_guia = GuiaRutina.paso_actual(configuracion, producto, _hechos_guia())
	var textos := GuiaRutina.textos(configuracion, _paso_guia, modo)
	_poner_texto(_guia_titulo, String(textos["titulo"]))
	_poner_texto(_guia_texto, String(textos["texto"]))
	_guia_titulo.visible = true
	_guia_texto.visible = modo == ConfiguracionRutina.GUIA_COMPLETA


## El paso de la guía en que está el alumno ahora (vacío si en este nivel no hay guía).
func paso_guia() -> StringName:
	return _paso_guia


## Lo que el simulador ve hecho (para GuiaRutina).
func _hechos_guia() -> Dictionary:
	var m := mezcla()
	return {"base_ml": m["base"], "endurecedor_ml": m["endurecedor"], "diluyente_ml": m["diluyente"],
			"medida_valida": bool(_ultima_medida.get("valida", false)), "medida_real_s": float(_ultima_medida.get("real_s", 0.0)),
			"viscosidad_s": _viscosidad_s, "deposito_ml": deposito_ml(), "con_pistola": _pistola_permitida,
			"purga_buena": residuo_actual() <= configuracion.residuo_bueno,
			"probeta_veces": _carton.veces if _carton != null else 0, "probeta_torcida": _carton != null and _carton.torcida,
			"antiestatico_hecho": _antiestatico.hecho(),
			"boquilla_limpia": _limpieza.boquilla_limpia()}


## El cartel del gancho: con la pistola colgada dice con qué mano se coge (y «G» sin gafas); con la pistola en la mano, cómo colgarla; tras intentar
## cogerla con la otra mano, dice cuál toca. Solo se reescribe si cambia.
func _actualizar_cartel_gancho() -> void:
	if _cartel_gancho == null or configuracion == null:
		return
	var c := configuracion
	var mano := c.texto("mano_derecha" if _pistola_a_la_derecha else "mano_izquierda")
	var texto := ""
	var color := Color(1.0, 0.95, 0.3)
	if _aviso_mano_s > 0.0:
		texto = c.texto("cartel_mano_equivocada").replace("{mano}", mano)
		color = Color(1.0, 0.45, 0.2)
	elif _agarre != null and _agarre.objeto(ID_PISTOLA).esta_llevado():
		texto = c.texto("pistola_en_mano_escritorio" if _modo_escritorio else "pistola_en_mano").replace("{mano}", mano)
		color = Color(0.6, 1.0, 0.7)
	else:
		texto = c.texto("cartel_gancho_escritorio" if _modo_escritorio else "cartel_gancho").replace("{mano}", mano)
	_poner_texto(_cartel_gancho, texto)
	_poner_color(_cartel_gancho, color)



