class_name ControladorRutina
extends Node3D
## La mesa de preparación y los gestos de la rutina física (fase 3d, PR 3d-1: «Mezclar» y «Medir la viscosidad
## con la copa»). Dibuja la mesa con sus objetos (tres latas, el vaso graduado, la copa de viscosidad, el cuadro con
## el termómetro y el cronómetro y el gancho de la pistola) y, cada fotograma, lee las manos y decide:
##
##   - qué objeto se coge y se suelta (AgarreObjetos: agarre por encima de un umbral, sin física);
##   - cuánto cae al inclinar una lata sobre el vaso (Vertido: depende del ángulo y del tiempo) y cuánto se derrama;
##   - si la copa se llena, cuánto dura su chorro y qué mide el cronómetro (CopaViscosidad).
##
## No decide qué pasa con la pintura: cuenta lo que ha hecho el alumno (ml de cada componente y la medida) por señales
## y GestorSesion (core/) lo convierte en viscosidad, depósito y defectos. Tampoco sabe de gafas ni de ratón: recibe
## las manos como EntradaMano (core/tipos/) de quien se las dé (el rig de xr/, que las fabrica con los mandos o con
## el ratón), así que el mismo código decide el resultado con los dos manejos.
##
## Presupuesto de dibujo (Pico): mallas sencillas con colores en los vértices (MallasSimples), 3 materiales sin
## sombreado, sin texturas, luces ni sombras, sin partículas ni fluidos (los niveles son cilindros escalados y el
## chorro es un solo cilindro compartido). Mientras se pinta no se dibuja nada: la mesa se oculta (abierta = false).
##
## PR 3d-2: purgar y limpiar la pistola y la prueba de abanico. La pistola cuelga de su gancho y se COGE con la mano de la pistola (agarre):
## apuntada al cubo de purga y con el gatillo apretado, la pintura que sale baja el residuo de la pistola (PurgaPistola); con la boquilla
## en el cubo, girar la muñeca la limpia (LimpiezaPistola); con el trapo con disolvente se frota la boquilla (LimpiezaPistola); y una
## pasada o un disparo sobre la probeta enseña la forma del abanico (ProbetaAbanico, 64 × 32 celdas, una textura de 8 KB). La pistola
## llega por `procesar_pistola(muestra)` (la telemetría de gun/, que conecta core/principal): rutina/ no toca nodos de gun/.
##
## Interfaz pública: abrir() / cerrar(), establecer_fuente_manos(), procesar() (los tests lo llaman con gestos
## sintéticos), procesar_pistola(), hay_objeto_al_alcance(), punto_gancho(), mezcla(), señales de abajo. Ver rutina/README.md.

## Ha cambiado lo que hay en el vaso (ml de cada componente que han llegado y ml derramados).
signal mezcla_cambiada(base_ml: float, endurecedor_ml: float, diluyente_ml: float, derramado_ml: float)
## Se ha hecho una medida con la copa (ver CopaViscosidad.medida_hecha).
signal medida_hecha(medido_s: float, real_s: float, valida: bool, motivo: String)
## La mesa se ha abierto (true) o cerrado (false).
signal abierta_cambiada(abierta: bool)
## Hay que hacer vibrar el mando de esa mano con esa amplitud (0–1).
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
const ID_COPA := &"copa"
const ID_TRAPO := &"trapo"
const ID_PISTOLA := &"pistola"
const IDS_LATAS: Array[StringName] = [ID_LATA_BASE, ID_LATA_ENDURECEDOR, ID_LATA_DILUYENTE]
const COMPONENTE_DE_LATA := {
	ID_LATA_BASE: ModeloMezcla.BASE,
	ID_LATA_ENDURECEDOR: ModeloMezcla.ENDURECEDOR,
	ID_LATA_DILUYENTE: ModeloMezcla.DILUYENTE,
}
const COLORES_LATA := {
	ID_LATA_BASE: Color(0.78, 0.8, 0.35),
	ID_LATA_ENDURECEDOR: Color(0.62, 0.64, 0.7),
	ID_LATA_DILUYENTE: Color(0.3, 0.55, 0.85),
}

## Cuadro de números de las ayudas y del termómetro: tamaño de letra y píxel.
const TAMANO_LETRA := 48
const PIXEL_TEXTO_M := 0.0006

@export var configuracion: ConfiguracionRutina

## true mientras la mesa está a la vista (la rutina se hace).
var abierta: bool = false
## Producto que se mezcla y temperatura del taller del intento.
var producto: FichaProducto = null
var temperatura_c: float = 20.0
## Con la ayuda visual de Fácil.
var ayuda_visual: bool = false

var _vaso: VasoMezcla = null
var _agarre: AgarreObjetos = null
var _copa: CopaViscosidad = null
var _latas: Dictionary = {}
var _fuente: Object = null
var _pistola_a_la_derecha: bool = true
var _ultimas_entradas: Array = []
var _gatillo_anterior: Dictionary = {}
var _ultima_medida: Dictionary = {}
var _viscosidad_s: float = 0.0
var _gotas_reloj: float = 0.0
var _chorro_de_lata_activo: bool = false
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

# Nodos.
var _mesa: Node3D = null
var _malla_vaso: MeshInstance3D = null
var _malla_liquido: MeshInstance3D = null
var _malla_marca: MeshInstance3D = null
var _malla_chorro: MeshInstance3D = null
var _mallas_objeto: Dictionary = {}
var _texto_temperatura: Label3D = null
var _texto_cronometro: Label3D = null
var _texto_cifras: Label3D = null
var _texto_escala: Label3D = null
var _gancho: Node3D = null
var _punto_pistola: Marker3D = null
var _material_liquido: StandardMaterial3D = null
var _material_marca: StandardMaterial3D = null
var _material_chorro_purga: StandardMaterial3D = null
var _material_papel: StandardMaterial3D = null
var _textura_probeta: ImageTexture = null
var _malla_cubo: MeshInstance3D = null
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


## Coloca la mesa y el gancho respecto al caballete: puesto es el transform del caballete (origen en el suelo bajo la
## pieza, +Z hacia el alumno); la mesa va en el lado de la mano libre (la contraria a la pistola) y el gancho en el de
## la pistola. Hay que llamarlo antes de abrir (y al cambiar de mano).
func colocar(puesto: Transform3D, pistola_a_la_derecha: bool) -> void:
	_pistola_a_la_derecha = pistola_a_la_derecha
	var lado := -1.0 if pistola_a_la_derecha else 1.0
	var c := configuracion
	if c == null:
		return
	_mesa.global_transform = puesto * Transform3D(Basis.IDENTITY, Vector3(lado * c.lado_mesa_m, c.altura_mesa_m, c.delante_mesa_m))
	_gancho.global_transform = puesto * Transform3D(Basis.IDENTITY,
			Vector3(-lado * c.posicion_gancho_m.x, c.posicion_gancho_m.y, c.posicion_gancho_m.z))
	_colocar_objetos()
	_colocar_probeta()


## Abre la mesa para mezclar ese producto con esa temperatura del taller. Las latas están llenas y el vaso, vacío (cada intento y
## cada relleno empiezan de cero), salvo que se pase lo que ya se había mezclado en este intento (previa: base, endurecedor,
## diluyente y derramado en ml).
func abrir(producto_: FichaProducto, temperatura: float, con_ayuda: bool, previa: Dictionary = {}) -> void:
	if configuracion == null or producto_ == null:
		return
	producto = producto_
	temperatura_c = temperatura
	ayuda_visual = con_ayuda
	_vaso.vaciar()
	_copa.reiniciar()
	_ultima_medida = {}
	_gatillo_anterior.clear()
	for id: StringName in IDS_LATAS:
		_latas[id] = configuracion.volumen_lata_ml
	# Si ya se había mezclado algo en este intento (se vuelve a «Antes de pintar»), el vaso y las latas siguen como estaban.
	if not previa.is_empty():
		_vaso.base_ml = float(previa.get("base", 0.0))
		_vaso.endurecedor_ml = float(previa.get("endurecedor", 0.0))
		_vaso.diluyente_ml = float(previa.get("diluyente", 0.0))
		_vaso.derramado_ml = float(previa.get("derramado", 0.0))
		_latas[ID_LATA_BASE] = maxf(configuracion.volumen_lata_ml - _vaso.base_ml, 0.0)
		_latas[ID_LATA_ENDURECEDOR] = maxf(configuracion.volumen_lata_ml - _vaso.endurecedor_ml, 0.0)
		_latas[ID_LATA_DILUYENTE] = maxf(configuracion.volumen_lata_ml - _vaso.diluyente_ml, 0.0)
	_agarre.reiniciar()
	_restaurar_pistola(previa.get("pistola", {}))
	_colocar_objetos()
	abierta = true
	_poner_visible(true)
	set_physics_process(true)
	_actualizar_visuales()
	abierta_cambiada.emit(true)


## Lo que ya se había hecho con la pistola en este intento (EstadoRutina.previa_pistola): purga, limpieza y prueba. Papel nuevo en la probeta.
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


## Cierra la mesa: nada se dibuja. Lo que llevaban las manos vuelve a su sitio.
func cerrar() -> void:
	if not abierta:
		return
	abierta = false
	_agarre.soltar_todo()
	_agarre.reiniciar()
	_poner_visible(false)
	set_physics_process(false)
	abierta_cambiada.emit(false)


## Lo que hay ahora en el vaso: {"base": ml, "endurecedor": ml, "diluyente": ml, "derramado": ml}.
func mezcla() -> Dictionary:
	return {"base": _vaso.base_ml, "endurecedor": _vaso.endurecedor_ml, "diluyente": _vaso.diluyente_ml,
			"derramado": _vaso.derramado_ml}


## Lo que queda en una lata (ml).
func restante_ml(id: StringName) -> float:
	return float(_latas.get(id, 0.0))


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


## Pose global de un objeto de la mesa (latas, copa): la que tiene ahora, con lo que lleve cada mano.
func pose_objeto(id: StringName) -> Transform3D:
	return _agarre.objeto(id).pose


## El objeto de agarre (para quien necesite saber si lo lleva alguien: tests y xr/).
func objeto(id: StringName) -> AgarreObjetos.Objeto:
	return _agarre.objeto(id)


## Centro del fondo del vaso (global).
func centro_vaso() -> Vector3:
	return _mesa.global_transform * Vector3(configuracion.sitio_vaso_m.x * _espejo(), 0.0, configuracion.sitio_vaso_m.y)


## Altura (global) de la superficie del líquido del vaso.
func nivel_liquido_y() -> float:
	return centro_vaso().y + _vaso.altura_liquido_m()


## Viscosidad (s) que tiene ahora la mezcla del vaso con la temperatura del taller.
func viscosidad_actual_s() -> float:
	return _viscosidad_s


## Fase de la copa y su cronómetro (para el cuadro y los tests).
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
		vibracion_pedida.emit(_mano_pistola(), configuracion.vibracion_purga)
	if _probeta != null:
		_probeta.procesar(delta, muestra)


## Un fotograma con las manos de este fotograma (la llama _physics_process; los tests, con gestos sintéticos).
func procesar(delta: float, entradas: Array) -> void:
	if not abierta or configuracion == null:
		return
	_ultimas_entradas = entradas
	_agarre.actualizar(entradas, delta)
	var cambio := _verter(delta)
	_viscosidad_s = ModeloMezcla.viscosidad_s(producto, configuracion, _vaso.base_ml, _vaso.endurecedor_ml,
			_vaso.diluyente_ml, temperatura_c)
	_medir(delta, entradas)
	if cambio:
		mezcla_cambiada.emit(_vaso.base_ml, _vaso.endurecedor_ml, _vaso.diluyente_ml, _vaso.derramado_ml)
	_procesar_limpieza(delta, entradas)
	_procesar_purga_y_probeta(delta)
	_actualizar_visuales()


# --- Verter -----------------------------------------------------------------------------------

## Cada lata en la mano que esté inclinada deja caer lo que toque. Devuelve true si ha cambiado el vaso.
func _verter(delta: float) -> bool:
	var cambio := false
	var mayor_caudal := 0.0
	var pico_chorro := Vector3.ZERO
	var dentro_chorro := false
	for id: StringName in IDS_LATAS:
		var o := _agarre.objeto(id)
		var restante := float(_latas[id])
		if not o.esta_llevado() or restante <= 0.0:
			continue
		var inclinacion := Vertido.inclinacion_grados(o.pose.basis.y)
		var caudal := Vertido.caudal_ml_s(configuracion, inclinacion, restante / configuracion.volumen_lata_ml)
		if caudal <= 0.0:
			continue
		var ml := minf(caudal * delta, restante)
		_latas[id] = restante - ml
		var pico := Vertido.punto_pico(o.pose, configuracion.radio_lata_m, configuracion.alto_lata_m)
		var dentro := _vaso.recibe(pico, centro_vaso())
		if dentro:
			_vaso.anadir(COMPONENTE_DE_LATA[id], ml)
		else:
			_vaso.derramar(ml)
		cambio = true
		vibracion_pedida.emit(o.mano, configuracion.vibracion_vertido * caudal / configuracion.caudal_vertido_max_ml_s)
		if caudal > mayor_caudal:
			mayor_caudal = caudal
			pico_chorro = pico
			dentro_chorro = dentro
	_chorro_de_lata(mayor_caudal, pico_chorro, dentro_chorro)
	return cambio


# --- Medir con la copa -------------------------------------------------------------------------

func _medir(delta: float, entradas: Array) -> void:
	var o := _agarre.objeto(ID_COPA)
	var gatillo := false
	for entrada: EntradaMano in entradas:
		var apretado := entrada.activa and entrada.gatillo >= configuracion.umbral_gatillo_cronometro
		var antes: bool = _gatillo_anterior.get(entrada.mano, false)
		_gatillo_anterior[entrada.mano] = apretado
		# El cronómetro es el gatillo de la mano que NO lleva la copa.
		# (El gatillo de la mano que lleva la pistola dispara la pistola: no es el cronómetro.)
		if apretado and not antes and o.mano != entrada.mano and _agarre.objeto(ID_PISTOLA).mano != entrada.mano:
			gatillo = true
	_copa.actualizar(delta, o.pose.origin, o.pose.basis.y, centro_vaso(), nivel_liquido_y(), _viscosidad_s, gatillo)
	if _copa.chorro_visible or _copa.gotas_visibles:
		_chorro_de_copa(o.pose.origin)
	elif _malla_chorro.visible and not _chorro_de_lata_activo and not _chorro_purga_activo:
		_malla_chorro.visible = false


func _al_medir(medido_s: float, real_s: float, valida: bool, motivo: String) -> void:
	_ultima_medida = {"medido_s": medido_s, "real_s": real_s, "valida": valida, "motivo": motivo}
	medida_hecha.emit(medido_s, real_s, valida, motivo)


# --- Purgar, limpiar y probeta ---------------------------------------------------------------------

## El trapo con disolvente frota la boquilla; la mano de la pistola gira la muñeca con la boquilla en el cubo.
func _procesar_limpieza(delta: float, entradas: Array) -> void:
	var antes_frotado := _limpieza.frotado_m
	var antes_giro := _limpieza.giro_grados
	var boquilla := _ultima_muestra.posicion_boquilla_m if _ultima_muestra != null else _punto_pistola.global_position
	var trapo := _agarre.objeto(ID_TRAPO)
	if trapo.esta_llevado():
		if _limpieza.frotar(delta, trapo.pose * trapo.punto_agarre, boquilla) > 0.0:
			vibracion_pedida.emit(trapo.mano, configuracion.vibracion_frotado)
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

func _chorro_de_lata(caudal: float, pico: Vector3, dentro: bool) -> void:
	_chorro_de_lata_activo = caudal > 0.0
	if not _chorro_de_lata_activo:
		return
	var grosor := configuracion.grosor_chorro_m * clampf(caudal / configuracion.caudal_vertido_max_ml_s, 0.25, 1.0)
	var y_destino := nivel_liquido_y() if dentro else _mesa.global_position.y
	_poner_chorro(pico, y_destino, grosor)


func _chorro_de_copa(fondo: Vector3) -> void:
	if _chorro_de_lata_activo:
		return
	var y_destino := nivel_liquido_y()
	var horizontal := Vector2(fondo.x - centro_vaso().x, fondo.z - centro_vaso().z).length()
	if horizontal > configuracion.tolerancia_vertido_m:
		y_destino = _mesa.global_position.y
	if _copa.chorro_visible:
		_poner_chorro(fondo, y_destino, configuracion.grosor_chorro_m)
	else:
		# Gotas: el hilo se corta y cae a golpes cortos.
		_gotas_reloj += get_physics_process_delta_time()
		var vuelta := fmod(_gotas_reloj * configuracion.gotas_por_segundo, 1.0)
		if vuelta < 0.5:
			var alto := minf(fondo.y - y_destino, 0.04)
			_poner_chorro(fondo, fondo.y - alto, configuracion.grosor_chorro_m * 1.3)
		else:
			_malla_chorro.visible = false


## Pone el cilindro del chorro entre un punto y una altura.
func _poner_chorro(desde: Vector3, y_destino: float, grosor: float, material: Material = null) -> void:
	var largo := maxf(desde.y - y_destino, 0.002)
	_malla_chorro.visible = true
	_malla_chorro.material_override = material if material != null else _material_liquido
	_malla_chorro.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(grosor, largo, grosor)),
			Vector3(desde.x, desde.y - largo * 0.5, desde.z))


# --- Construcción de la mesa -------------------------------------------------------------------

func _espejo() -> float:
	return 1.0 if _pistola_a_la_derecha else -1.0


func _construir() -> void:
	var c := configuracion
	var opaco := MallasSimples.material_opaco()
	var vidrio := MallasSimples.material_color(Color(0.8, 0.9, 1.0, 0.22))
	_material_liquido = MallasSimples.material_color(Color(0.78, 0.8, 0.35))
	_material_marca = MallasSimples.material_color(Color(1.0, 0.8, 0.1))

	_mesa = Node3D.new()
	_mesa.name = "Mesa"
	add_child(_mesa)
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
	_anadir_malla(_mesa, "Tapa", MallasSimples.fusionar(partes), opaco)

	# Cuadro del termómetro y el cronómetro, de pie al fondo de la mesa.
	var cuadro := Node3D.new()
	cuadro.name = "Cuadro"
	_mesa.add_child(cuadro)
	cuadro.position = Vector3(c.sitio_cuadro_m.x, 0.0, c.sitio_cuadro_m.y)
	var tablero := [MallasSimples.parte(MallasSimples.caja(Vector3(c.tamano_cuadro_m.x, c.tamano_cuadro_m.y, 0.015)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, c.altura_cuadro_m, 0.0)), Color(0.1, 0.11, 0.13)),
			MallasSimples.parte(MallasSimples.caja(Vector3(0.03, c.altura_cuadro_m - c.tamano_cuadro_m.y * 0.5, 0.03)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, (c.altura_cuadro_m - c.tamano_cuadro_m.y * 0.5) * 0.5, -0.01)), metal)]
	_anadir_malla(cuadro, "Tablero", MallasSimples.fusionar(tablero), opaco)
	_texto_temperatura = _crear_texto(cuadro, "Temperatura", Vector3(0.0, c.altura_cuadro_m + c.tamano_cuadro_m.y * 0.22, 0.012),
			TAMANO_LETRA, Color(1.0, 0.85, 0.2))
	_texto_cronometro = _crear_texto(cuadro, "CronometroMesa", Vector3(0.0, c.altura_cuadro_m - c.tamano_cuadro_m.y * 0.22, 0.012),
			TAMANO_LETRA, Color(0.9, 0.95, 1.0))

	# Gancho de la pistola.
	_gancho = Node3D.new()
	_gancho.name = "Gancho"
	add_child(_gancho)
	var gancho := [MallasSimples.parte(MallasSimples.caja(Vector3(0.06, 0.5, 0.03)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, -0.1, -0.02)), metal),
			MallasSimples.parte(MallasSimples.caja(Vector3(0.02, 0.02, 0.1)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.03)), Color(0.8, 0.7, 0.1))]
	_anadir_malla(_gancho, "Soporte", MallasSimples.fusionar(gancho), opaco)
	_punto_pistola = Marker3D.new()
	_punto_pistola.name = "PuntoPistola"
	_gancho.add_child(_punto_pistola)
	_punto_pistola.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.02, 0.08))

	# Vaso de mezcla: vidrio, líquido y marcas. Cuelgan de la mesa (no se cogen).
	var vaso := Node3D.new()
	vaso.name = "Vaso"
	_mesa.add_child(vaso)
	_malla_vaso = _anadir_malla(vaso, "Vidrio", MallasSimples.fusionar([MallasSimples.parte(
			MallasSimples.cilindro(c.radio_vaso_m * 1.06, c.radio_vaso_m * 1.06, c.alto_vaso_m),
			Transform3D(Basis.IDENTITY, Vector3(0.0, c.alto_vaso_m * 0.5, 0.0)), Color.WHITE)]), vidrio)
	_malla_liquido = _anadir_malla(vaso, "Liquido", MallasSimples.cilindro(c.radio_vaso_m, c.radio_vaso_m, 1.0), _material_liquido)
	_anadir_malla(vaso, "Marcas", _malla_de_marcas(), opaco)
	_malla_marca = _anadir_malla(vaso, "MarcaObjetivo", MallasSimples.cilindro(c.radio_vaso_m * 1.14, c.radio_vaso_m * 1.14, 0.004, 20),
			_material_marca)
	_malla_marca.visible = false
	_texto_escala = _crear_texto(vaso, "Escala", Vector3(c.radio_vaso_m * 1.5, c.alto_vaso_m * 0.5, 0.0), 30, Color(0.95, 0.95, 0.95))
	_texto_escala.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_texto_escala.text = _texto_de_la_escala()
	_texto_cifras = _crear_texto(vaso, "Cifras", Vector3(0.0, c.alto_vaso_m + 0.07, 0.0), 40, Color(0.3, 1.0, 0.45))
	_texto_cifras.visible = false

	# Objetos que se cogen: tres latas y la copa. Cada uno es una malla con su propia pose global.
	for id: StringName in IDS_LATAS:
		var lata := [MallasSimples.parte(MallasSimples.cilindro(c.radio_lata_m, c.radio_lata_m, c.alto_lata_m),
				Transform3D(Basis.IDENTITY, Vector3(0.0, c.alto_lata_m * 0.5, 0.0)), COLORES_LATA[id]),
				MallasSimples.parte(MallasSimples.cilindro(c.radio_lata_m * 1.03, c.radio_lata_m * 1.03, 0.012),
				Transform3D(Basis.IDENTITY, Vector3(0.0, c.alto_lata_m, 0.0)), Color(0.2, 0.2, 0.22))]
		_mallas_objeto[id] = _anadir_malla(self, String(id), MallasSimples.fusionar(lata), opaco)
	var copa := [MallasSimples.parte(MallasSimples.cilindro(c.radio_copa_m, c.radio_copa_m * 0.55, c.alto_copa_m),
			Transform3D(Basis.IDENTITY, Vector3(0.0, c.alto_copa_m * 0.5, 0.0)), Color(0.75, 0.77, 0.8)),
			MallasSimples.parte(MallasSimples.caja(Vector3(0.012, 0.012, 0.07)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, c.alto_copa_m, c.radio_copa_m + 0.03)), Color(0.9, 0.5, 0.1))]
	_mallas_objeto[ID_COPA] = _anadir_malla(self, "Copa", MallasSimples.fusionar(copa), opaco)

	# Cubo de purga (boca abierta: un disco oscuro arriba), probeta (papel con su soporte y su textura de 64 × 32) y barra de «limpio» (Fácil).
	var cubo := [MallasSimples.parte(MallasSimples.cilindro(c.radio_cubo_m, c.radio_cubo_m * 0.85, c.alto_cubo_m),
			Transform3D.IDENTITY, Color(0.5, 0.52, 0.56)),
			MallasSimples.parte(MallasSimples.cilindro(c.radio_cubo_m * 0.9, c.radio_cubo_m * 0.9, 0.004),
			Transform3D(Basis.IDENTITY, Vector3(0.0, c.alto_cubo_m * 0.5 + 0.001, 0.0)), Color(0.05, 0.05, 0.06))]
	_malla_cubo = _anadir_malla(_mesa, "CuboPurga", MallasSimples.fusionar(cubo), opaco)
	var soporte := Node3D.new()
	soporte.name = "Soporte"
	_mesa.add_child(soporte)
	var parte_soporte := [MallasSimples.parte(MallasSimples.caja(Vector3(c.tamano_probeta_m.x * 0.5, 0.02, 0.1)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.01, 0.0)), metal),
			MallasSimples.parte(MallasSimples.caja(Vector3(0.025, c.altura_probeta_m + c.tamano_probeta_m.y * 0.5, 0.015)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, (c.altura_probeta_m + c.tamano_probeta_m.y * 0.5) * 0.5, -0.012)), metal)]
	_anadir_malla(soporte, "Patas", MallasSimples.fusionar(parte_soporte), opaco)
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
			MallasSimples.caja(Vector3(1.0, 0.02, 0.02)), Transform3D.IDENTITY, Color(0.3, 1.0, 0.45))]), opaco)
	_barra_limpio.visible = false
	_texto_barra = _crear_texto(_mesa, "TextoLimpio", Vector3.ZERO, 30, Color(0.9, 0.95, 1.0))
	_texto_barra.visible = false
	_texto_aviso = _crear_texto(cuadro, "Aviso", Vector3(0.0, c.altura_cuadro_m + c.tamano_cuadro_m.y * 0.75, 0.012), 36, Color(1.0, 0.45, 0.2))
	_texto_aviso.visible = false
	_material_chorro_purga = MallasSimples.material_color(Color(0.6, 0.65, 0.7))

	# El chorro: un solo cilindro de 1 m de largo que se escala.
	_malla_chorro = _anadir_malla(self, "Chorro", MallasSimples.cilindro(0.5, 0.5, 1.0, 8), _material_liquido)
	_malla_chorro.visible = false
	_malla_chorro.top_level = true

	var trapo := [MallasSimples.parte(MallasSimples.caja(Vector3(0.1, 0.018, 0.08)), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.009, 0.0)),
			Color(0.45, 0.65, 0.9)), MallasSimples.parte(MallasSimples.caja(Vector3(0.06, 0.012, 0.05)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.022, 0.0)), Color(0.55, 0.75, 0.95))]
	_mallas_objeto[ID_TRAPO] = _anadir_malla(self, "Trapo", MallasSimples.fusionar(trapo), opaco)

	for id: StringName in IDS_LATAS + [ID_COPA, ID_TRAPO]:
		(_mallas_objeto[id] as MeshInstance3D).top_level = true
		var punto := Vector3(0.0, c.alto_lata_m * 0.5, 0.0)
		if id == ID_COPA:
			punto = Vector3(0.0, c.alto_copa_m * 0.5, 0.0)
		elif id == ID_TRAPO:
			punto = Vector3(0.0, 0.015, 0.0)
		_agarre.registrar(id, Transform3D.IDENTITY, punto)
	# La pistola colgada: no tiene malla propia (la dibuja gun/); solo se coge con la mano de la pistola.
	_agarre.registrar(ID_PISTOLA, Transform3D.IDENTITY, Vector3.ZERO)
	_malla_liquido.top_level = false


func _anadir_malla(padre: Node, nombre: String, malla: Mesh, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nombre
	m.mesh = malla
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(m)
	return m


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
	t.text = ""
	padre.add_child(t)
	return t


## Una sola malla con todas las marcas del vaso: una corta cada marca_vaso_ml y una larga cada marca_larga_vaso_ml.
func _malla_de_marcas() -> ArrayMesh:
	var c := configuracion
	var partes: Array = []
	var ml := c.marca_vaso_ml
	while ml <= c.capacidad_vaso_ml + 0.001:
		var larga := fmod(ml, c.marca_larga_vaso_ml) < 0.001 or c.marca_larga_vaso_ml - fmod(ml, c.marca_larga_vaso_ml) < 0.001
		var largo := 0.5 if larga else 0.28
		var h := _vaso.altura_de_ml(ml)
		partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(c.radio_vaso_m * 2.0 * largo, 0.0025, 0.002)),
				Transform3D(Basis.IDENTITY, Vector3(0.0, h, c.radio_vaso_m * 1.08)), Color(0.05, 0.05, 0.05)))
		ml += c.marca_vaso_ml
	return MallasSimples.fusionar(partes)


## Los números de la escala, uno por marca larga, de arriba abajo (una sola etiqueta con saltos de línea).
func _texto_de_la_escala() -> String:
	var c := configuracion
	var lineas := PackedStringArray()
	var ml := floorf(c.capacidad_vaso_ml / c.marca_larga_vaso_ml) * c.marca_larga_vaso_ml
	while ml >= c.marca_larga_vaso_ml - 0.001:
		lineas.append("%d" % roundi(ml))
		ml -= c.marca_larga_vaso_ml
	var etiqueta := _texto_escala
	var paso_m := _vaso.altura_de_ml(c.marca_larga_vaso_ml)
	var fuente := ThemeDB.fallback_font
	if etiqueta != null and fuente != null:
		etiqueta.line_spacing = paso_m / PIXEL_TEXTO_M - fuente.get_height(etiqueta.font_size)
		var arriba := _vaso.altura_de_ml(floorf(c.capacidad_vaso_ml / c.marca_larga_vaso_ml) * c.marca_larga_vaso_ml)
		etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		etiqueta.position = Vector3(c.radio_vaso_m * 1.5, arriba + paso_m * 0.0 + fuente.get_height(etiqueta.font_size) * PIXEL_TEXTO_M * 0.5, 0.0)
	return "\n".join(lineas)


func _colocar_objetos() -> void:
	if _agarre == null or configuracion == null:
		return
	var c := configuracion
	var sitios := {
		ID_LATA_BASE: c.sitio_lata_base_m,
		ID_LATA_ENDURECEDOR: c.sitio_lata_endurecedor_m,
		ID_LATA_DILUYENTE: c.sitio_lata_diluyente_m,
		ID_COPA: c.sitio_copa_m,
		ID_TRAPO: c.sitio_trapo_m,
	}
	var espejo := _espejo()
	for id: StringName in sitios:
		var sitio: Vector2 = sitios[id]
		var o := _agarre.objeto(id)
		o.sitio = _mesa.global_transform * Transform3D(Basis.IDENTITY, Vector3(sitio.x * espejo, 0.0, sitio.y))
		if not o.esta_llevado() and not o.volviendo:
			o.pose = o.sitio
	# La pistola: cuelga del gancho y solo la coge la mano de la pistola.
	var pistola := _agarre.objeto(ID_PISTOLA)
	pistola.sitio = _punto_pistola.global_transform
	pistola.solo_mano = _mano_pistola()
	if not pistola.esta_llevado():
		pistola.pose = pistola.sitio
	_malla_cubo.position = Vector3(c.sitio_cubo_m.x * espejo, c.alto_cubo_m * 0.5, c.sitio_cubo_m.y)
	_barra_limpio.position = Vector3(c.sitio_cubo_m.x * espejo, c.alto_cubo_m + 0.09, c.sitio_cubo_m.y)
	_malla_papel.position = Vector3(c.sitio_probeta_m.x * espejo, c.altura_probeta_m + c.tamano_probeta_m.y * 0.5, c.sitio_probeta_m.y)
	(_mesa.get_node("Soporte") as Node3D).position = Vector3(c.sitio_probeta_m.x * espejo, 0.0, c.sitio_probeta_m.y)
	var vaso := _mesa.get_node("Vaso") as Node3D
	vaso.position = Vector3(c.sitio_vaso_m.x * espejo, 0.0, c.sitio_vaso_m.y)
	(_mesa.get_node("Cuadro") as Node3D).position = Vector3(c.sitio_cuadro_m.x * espejo, 0.0, c.sitio_cuadro_m.y)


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
		(_mallas_objeto[id] as MeshInstance3D).visible = si
	if _malla_chorro != null:
		_malla_chorro.visible = false
	if _mesa != null:
		_mesa.visible = si
	if _gancho != null:
		_gancho.visible = si


# --- Lo que se ve ---------------------------------------------------------------------------

func _actualizar_visuales() -> void:
	if not abierta or configuracion == null:
		return
	for id: StringName in _mallas_objeto:
		var o := _agarre.objeto(id)
		(_mallas_objeto[id] as MeshInstance3D).global_transform = o.pose
	var altura := _vaso.altura_liquido_m()
	_malla_liquido.visible = altura > 0.0005
	_malla_liquido.scale = Vector3(1.0, maxf(altura, 0.0001), 1.0)
	_malla_liquido.position = Vector3(0.0, altura * 0.5, 0.0)
	_material_liquido.albedo_color = producto.color if producto != null else Color(0.8, 0.8, 0.3)
	_texto_temperatura.text = "TALLER  %s °C" % String.num(temperatura_c, 0)
	_actualizar_cronometro()
	_actualizar_ayuda()
	_actualizar_purga_visual()


## El chorro de la purga (de la boquilla al cubo, gris el disolvente y del color del producto cuando sale limpia) y, con ayuda visual (Fácil), la
## barra de «limpio» del cubo.
func _actualizar_purga_visual() -> void:
	var residuo := residuo_actual()
	_chorro_purga_activo = _purga.purgando and _ultima_muestra != null
	if _chorro_purga_activo:
		var limpio := producto.color if producto != null else Color(0.8, 0.8, 0.3)
		_material_chorro_purga.albedo_color = Color(0.6, 0.65, 0.7).lerp(limpio, 1.0 - residuo)
		_poner_chorro(_ultima_muestra.posicion_boquilla_m, centro_boca().y, 0.006, _material_chorro_purga)
	var con_barra := ayuda_visual and _pistola_permitida
	_barra_limpio.visible = con_barra
	_texto_barra.visible = con_barra
	if con_barra:
		var llenado := clampf(1.0 - residuo, 0.0, 1.0)
		var ancho := 0.2
		_barra_limpio.scale = Vector3(maxf(ancho * llenado, 0.002), 1.0, 1.0)
		_barra_limpio.position.x = (_malla_cubo.position.x) - ancho * 0.5 * (1.0 - llenado)
		_texto_barra.modulate = Color(0.3, 1.0, 0.45) if residuo <= configuracion.residuo_bueno else Color(1.0, 0.8, 0.1)
		_texto_barra.position = _barra_limpio.position + Vector3(0.0, 0.03, 0.0)
		_texto_barra.text = "LIMPIO %d %%" % roundi(llenado * 100.0)


func _actualizar_cronometro() -> void:
	var segundos := _copa.cronometro_s
	_texto_cronometro.text = "%s s" % String.num(segundos, 1).replace(".", ",")
	var color := Color(0.9, 0.95, 1.0)
	if ayuda_visual and producto != null and producto.viscosidad_min_ford4_s > 0.0 and not _copa.cronometro_corriendo \
			and segundos > 0.0:
		# Zona verde: lo que mide es lo que dura de verdad el chorro (la ficha pide un rango).
		var dentro := segundos >= producto.viscosidad_min_ford4_s and segundos <= producto.viscosidad_max_ford4_s
		color = Color(0.3, 1.0, 0.45) if dentro else Color(1.0, 0.55, 0.2)
	_texto_cronometro.modulate = color


## Ayuda visual de Fácil: la marca del vaso con la relación de la ficha y las cifras de cada componente; tras medir,
## el tiempo real y lo que hay que añadir.
func _actualizar_ayuda() -> void:
	var con_ayuda := ayuda_visual and producto != null
	_texto_cifras.visible = con_ayuda
	_malla_marca.visible = false
	if not con_ayuda:
		return
	var c := configuracion
	var b := c.volumen_mezcla_sugerido_ml / ((1.0 + _razon_endurecedor()) * (1.0 + producto.diluyente_recomendado_pct / 100.0))
	var hecho := c.fraccion_marca_cumplida
	var base_referencia := _vaso.base_ml if _vaso.base_ml >= hecho * b else b
	var objetivos := ModeloMezcla.objetivos_para_base(producto, base_referencia)
	var e: float = objetivos["endurecedor"]
	var d: float = objetivos["diluyente"]
	var nivel_ml := base_referencia
	var siguiente := "base"
	if _vaso.base_ml >= hecho * b:
		siguiente = "endurecedor"
		nivel_ml = base_referencia + e
		if e <= 0.0 or _vaso.endurecedor_ml >= hecho * e:
			siguiente = "diluyente"
			nivel_ml = base_referencia + _vaso.endurecedor_ml + d
			if d <= 0.0 or _vaso.diluyente_ml >= hecho * d:
				siguiente = ""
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
	_texto_cifras.text = "\n".join(lineas)
	if siguiente != "":
		_malla_marca.visible = true
		_malla_marca.position = Vector3(0.0, _vaso.altura_de_ml(nivel_ml), 0.0)
		var acertado := absf(_vaso.total_ml() - nivel_ml) <= c.tolerancia_marca_ml
		_material_marca.albedo_color = Color(0.3, 1.0, 0.45) if acertado else Color(1.0, 0.8, 0.1)
	_texto_cifras.modulate = Color(0.3, 1.0, 0.45)


func _razon_endurecedor() -> float:
	return producto.mezcla_endurecedor / producto.mezcla_base if producto.mezcla_base > 0.0 else 0.0
