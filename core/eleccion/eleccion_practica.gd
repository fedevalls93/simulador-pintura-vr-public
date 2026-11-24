class_name EleccionPractica
extends RefCounted
## Lo que el alumno va eligiendo en el asistente de la práctica (ui/asistente/), pantalla a pantalla: nombre,
## dificultad y modo, pieza, sistema de pintura con el color de cada capa, el producto de cada capa, el equipo
## (pistola, boquilla y presión) y cómo se prepara la pintura (en la mesa o ya preparada). Atrás y adelante no pierden nada: todo vive aquí hasta «Empezar», que lo pasa a
## GestorSesion y a la pistola (aplicar(), aplicar_a_pistola()).
##
## Cada cambio deja la elección coherente (normalizar()): si con la pieza nueva ya no vale el sistema, se quita;
## si un color se queda sin contraste con lo de debajo, se quita; si un producto no admite el color de su capa, se
## quita; si una capa solo tiene un producto posible, se elige solo. Qué vale lo dice OpcionesPintura.
##
## a_diccionario() / desde_diccionario(): lo que se recuerda de cada alumno (ListaJugadores) para preseleccionarlo
## la próxima vez. La pieza, la pintura, los productos y el equipo recordados se vuelven a comprobar con las fichas
## de hoy (si alguna ya no existe o no vale, se queda sin elegir).

## Cómo se prepara la pintura (paso «Preparación»): en la mesa con las manos o ya preparada (GestorSesion.PREPARACION_*).
const PREPARACION_MESA := "mesa"
const PREPARACION_YA_PREPARADA := "preparada"
const PREPARACIONES: PackedStringArray = ["mesa", "preparada"]

var nombre: String = ""
var dificultad: String = ""
var modo: StringName = &"aprendizaje"
var pieza_id: String = ""
var sistema_id: String = ""
## Índice de data/colores/ de cada capa (-1 = sin elegir o la capa no lleva color).
var colores: PackedInt32Array = PackedInt32Array()
## Producto de cada capa ("" = sin elegir).
var productos: PackedStringArray = PackedStringArray()
var pistola_id: String = ""
var boquilla_mm: float = 0.0
var presion_bar: float = 0.0
var preparacion: String = PREPARACION_MESA

## El nombre para el que se ha preparado la elección (preparar_para()): si el alumno cambia de nombre, se vuelve a
## preparar con lo suyo.
var nombre_preparado: String = ""

## Sistemas que ofrece el asistente (data/asistente/), paleta de colores y regla de contraste.
var sistemas_ofrecidos: PackedStringArray = PackedStringArray()
var paleta: PaletaColores = null
var contraste: ConfiguracionContraste = null


## Lo de partida para un alumno sin nada recordado (dificultad, modo y equipo; formato de a_diccionario()).
var _de_partida: Dictionary = {}


func _init(ofrecidos: PackedStringArray = PackedStringArray(), paleta_: PaletaColores = null,
		contraste_: ConfiguracionContraste = null) -> void:
	sistemas_ofrecidos = ofrecidos
	paleta = paleta_ if paleta_ != null else PaletaColores.por_defecto()
	contraste = contraste_ if contraste_ != null else ConfiguracionContraste.por_defecto()


## La elección de partida de la práctica: la dificultad por defecto (data/sesion/), aprendizaje y la pistola de la
## sesión con su boquilla de serie y la presión de partida (data/ajustes_pintura/). Son los valores razonables que
## salen ya elegidos; pieza, pintura y productos no.
static func para_practica(ficha: FichaAsistente, gestor: Node) -> EleccionPractica:
	var e := EleccionPractica.new(ficha.sistemas_pintura if ficha != null else PackedStringArray())
	var id_pistola: String = gestor.pistola_id()
	var ficha_pistola := Fichas.pistola(id_pistola) if ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PISTOLAS, id_pistola)) else null
	var ajustes := AjustesPintura.por_defecto()
	e.de_partida({"dificultad": gestor.configuracion.dificultad_por_defecto, "modo": "aprendizaje", "pistola_id": id_pistola,
		"boquilla_mm": ficha_pistola.diametro_boquilla_mm if ficha_pistola != null else 0.0,
		"presion_bar": ajustes.presion_admitida(ajustes.presion_aire_bar),
		"preparacion": ficha.preparacion_por_defecto if ficha != null else PREPARACION_MESA})
	return e


## Guarda y pone lo de partida (formato de a_diccionario(); sin pieza ni pintura).
func de_partida(datos: Dictionary) -> void:
	_de_partida = datos.duplicate(true)
	_poner_de_partida()


## Empieza la elección de un alumno: lo de partida y, encima, lo que eligió la última vez (recuerdo, de
## ListaJugadores; vacío si es nuevo).
func preparar_para(nombre_: String, recuerdo: Dictionary) -> void:
	_poner_de_partida()
	nombre = nombre_.strip_edges()
	nombre_preparado = nombre
	if not recuerdo.is_empty():
		desde_diccionario(recuerdo)


func _poner_de_partida() -> void:
	dificultad = str(_de_partida.get("dificultad", ""))
	modo = &"examen" if str(_de_partida.get("modo", "")) == "examen" else &"aprendizaje"
	pieza_id = ""
	sistema_id = ""
	colores = PackedInt32Array()
	productos = PackedStringArray()
	pistola_id = str(_de_partida.get("pistola_id", ""))
	boquilla_mm = float(_de_partida.get("boquilla_mm", 0.0))
	presion_bar = float(_de_partida.get("presion_bar", 0.0))
	preparacion = _preparacion_valida(str(_de_partida.get("preparacion", PREPARACION_MESA)), PREPARACION_MESA)


# --- Lecturas ------------------------------------------------------------------------------

func pieza() -> FichaPieza:
	if pieza_id.is_empty() or not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PIEZAS, pieza_id)):
		return null
	return Fichas.pieza(pieza_id)


## El sistema elegido tal como está en data/ (sin los productos elegidos).
func sistema() -> SistemaPintado:
	if sistema_id.is_empty() or not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_SISTEMAS, sistema_id)):
		return null
	return Fichas.sistema(sistema_id)


func numero_capas() -> int:
	var s := sistema()
	return s.numero_capas() if s != null else 0


func pistola() -> FichaPistola:
	if pistola_id.is_empty() or not ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PISTOLAS, pistola_id)):
		return null
	return Fichas.pistola(pistola_id)


func sistemas_disponibles() -> Array[SistemaPintado]:
	return OpcionesPintura.sistemas_para(pieza(), sistemas_ofrecidos)


func lleva_color(k: int) -> bool:
	return OpcionesPintura.capa_lleva_color(pieza(), sistema(), k, contraste)


func colores_de_capa(k: int) -> PackedInt32Array:
	return OpcionesPintura.colores_de_capa(pieza(), sistema(), k, paleta, contraste)


func estado_color(k: int, indice: int) -> Dictionary:
	return OpcionesPintura.estado_color(pieza(), sistema(), k, indice, colores, productos, paleta, contraste)


func productos_de_capa(k: int) -> Array[FichaProducto]:
	return OpcionesPintura.productos_de_capa(pieza(), sistema(), k)


func estado_producto(k: int, producto: FichaProducto) -> Dictionary:
	return OpcionesPintura.estado_producto(sistema(), k, producto, colores, paleta, contraste)


func color_de(k: int) -> int:
	return colores[k] if k >= 0 and k < colores.size() else -1


func producto_de(k: int) -> String:
	return productos[k] if k >= 0 and k < productos.size() else ""


# --- ¿Está completo cada paso? -------------------------------------------------------------

func nombre_listo() -> bool:
	return not nombre.strip_edges().is_empty()


func dificultad_lista() -> bool:
	return not dificultad.is_empty() and ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_DIFICULTAD, dificultad))


func pieza_lista() -> bool:
	return pieza() != null


## Sistema elegido y color en cada capa que lo lleva.
func pintura_lista() -> bool:
	if sistema() == null:
		return false
	for k in numero_capas():
		if lleva_color(k) and color_de(k) < 0:
			return false
	return true


func productos_listos() -> bool:
	if sistema() == null:
		return false
	for k in numero_capas():
		if producto_de(k).is_empty():
			return false
	return true


## Siempre hay una preparación elegida (sale la de partida o la recordada).
func preparacion_lista() -> bool:
	return PREPARACIONES.has(preparacion)


func equipo_listo() -> bool:
	var ficha := pistola()
	return ficha != null and _tiene_boquilla(ficha, boquilla_mm)


static func _tiene_boquilla(ficha: FichaPistola, diametro: float) -> bool:
	for d in ficha.boquillas():
		if absf(d - diametro) < 0.001:
			return true
	return false


# --- Cambios -------------------------------------------------------------------------------

func elegir_nombre(texto: String) -> void:
	nombre = texto.strip_edges()


func elegir_dificultad(id: String) -> void:
	dificultad = id


func elegir_modo(nuevo: StringName) -> void:
	modo = nuevo


func elegir_pieza(id: String) -> void:
	pieza_id = id
	normalizar()


func elegir_sistema(id: String) -> void:
	if id != sistema_id:
		sistema_id = id
		colores = PackedInt32Array()
		productos = PackedStringArray()
	normalizar()


## Devuelve false si ese color no se puede elegir (sin contraste o no es de la capa).
func elegir_color(k: int, indice: int) -> bool:
	if k < 0 or k >= numero_capas() or not colores_de_capa(k).has(indice) or not bool(estado_color(k, indice)["elegible"]):
		return false
	_ajustar_tamano()
	colores[k] = indice
	normalizar()
	return true


## Devuelve false si ese producto no se puede elegir para la capa.
func elegir_producto(k: int, id: String) -> bool:
	if k < 0 or k >= numero_capas():
		return false
	for p in productos_de_capa(k):
		if p.id == id and bool(estado_producto(k, p)["elegible"]):
			_ajustar_tamano()
			productos[k] = id
			normalizar()
			return true
	return false


## Otra pistola: la boquilla pasa a la de serie de la nueva si la elegida no se le puede montar.
func elegir_pistola(id: String) -> void:
	pistola_id = id
	var ficha := pistola()
	if ficha != null and not _tiene_boquilla(ficha, boquilla_mm):
		boquilla_mm = ficha.diametro_boquilla_mm


func elegir_boquilla(diametro_mm: float) -> void:
	boquilla_mm = diametro_mm


func elegir_presion(bar: float) -> void:
	presion_bar = bar


## «mesa» o «preparada» (otra cosa no cambia nada).
func elegir_preparacion(nueva: String) -> void:
	preparacion = _preparacion_valida(nueva, preparacion)


static func _preparacion_valida(valor: String, si_no: String) -> String:
	return valor if PREPARACIONES.has(valor) else si_no


## Deja la elección coherente (ver arriba).
func normalizar() -> void:
	if pieza() == null:
		# Sin pieza no hay pintura: qué sistemas y productos valen depende de ella.
		pieza_id = ""
		sistema_id = ""
	var disponibles := sistemas_disponibles().map(func(s: SistemaPintado) -> String: return s.id)
	if not sistema_id.is_empty() and not disponibles.has(sistema_id):
		sistema_id = ""
	if sistema() == null:
		colores = PackedInt32Array()
		productos = PackedStringArray()
		return
	_ajustar_tamano()
	for k in numero_capas():
		var indice := colores[k]
		if indice >= 0 and (not lleva_color(k) or not colores_de_capa(k).has(indice) or not bool(estado_color(k, indice)["elegible"])):
			colores[k] = -1
		var posibles := productos_de_capa(k)
		var id := productos[k]
		if not id.is_empty():
			var sigue := false
			for p in posibles:
				if p.id == id and bool(estado_producto(k, p)["elegible"]):
					sigue = true
			if not sigue:
				productos[k] = ""
		if productos[k].is_empty() and posibles.size() == 1 and bool(estado_producto(k, posibles[0])["elegible"]):
			productos[k] = posibles[0].id


func _ajustar_tamano() -> void:
	var n := numero_capas()
	var antes := colores.size()
	colores.resize(n)
	for k in range(antes, n):
		colores[k] = -1
	productos.resize(n)


# --- Al empezar --------------------------------------------------------------------------

## Pasa lo elegido a GestorSesion (gestor: el autoload; los tests pueden pasar otro). Devuelve false si falta algo
## o GestorSesion no lo acepta. La pieza se monta con EventBus.pieza_seleccionada si no es ya la de la sesión.
func aplicar(gestor: Node) -> bool:
	if not (nombre_listo() and dificultad_lista() and pieza_lista() and pintura_lista() and productos_listos() and equipo_listo()):
		return false
	if not gestor.establecer_alumno(nombre) or not gestor.establecer_dificultad(dificultad) or not gestor.establecer_modo(modo):
		return false
	if not aplicar_preparacion(gestor):
		return false
	var ficha_pieza := pieza()
	if gestor.pieza == null or gestor.pieza.id != ficha_pieza.id:
		EventBus.pieza_seleccionada.emit(ficha_pieza)
	if not gestor.seleccionar_pistola(pistola_id):
		return false
	if numero_capas() == 1:
		# Una sola capa: se pinta como un producto suelto (con capa fina si el producto la admite).
		return gestor.seleccionar_producto(productos[0]) and gestor.establecer_color(colores[0])
	return gestor.seleccionar_sistema(sistema_id, productos) and gestor.establecer_colores_capas(colores)


## Pasa a GestorSesion cómo se prepara la pintura (la práctica rápida solo pasa esto y el nombre).
func aplicar_preparacion(gestor: Node) -> bool:
	return gestor.establecer_preparacion(StringName(preparacion))


## Pone en la pistola (gun/, por su interfaz pública) la ficha, la boquilla y la presión elegidas. null = sin pistola.
func aplicar_a_pistola(pistola_nodo: Object) -> void:
	if pistola_nodo == null:
		return
	var ficha := pistola()
	if ficha != null and pistola_nodo.has_method(&"configurar"):
		pistola_nodo.call(&"configurar", ficha)
	if boquilla_mm > 0.0 and pistola_nodo.has_method(&"establecer_boquilla"):
		pistola_nodo.call(&"establecer_boquilla", boquilla_mm)
	if presion_bar > 0.0 and pistola_nodo.has_method(&"establecer_presion"):
		pistola_nodo.call(&"establecer_presion", presion_bar)


# --- Recordar ------------------------------------------------------------------------------

## Lo que se recuerda del alumno (sin el nombre).
func a_diccionario() -> Dictionary:
	var lista_colores := []
	for c in colores:
		lista_colores.append(paleta.nombres[c] if c >= 0 and c < paleta.cantidad() else "")
	return {"dificultad": dificultad, "modo": String(modo), "pieza_id": pieza_id, "sistema_id": sistema_id,
		"colores": lista_colores, "productos": Array(productos), "pistola_id": pistola_id,
		"boquilla_mm": boquilla_mm, "presion_bar": presion_bar, "preparacion": preparacion}


## Preselecciona lo recordado (lo que ya no vale se queda sin elegir). Los colores se guardan por nombre (si cambia
## el orden de data/colores/, se siguen encontrando).
func desde_diccionario(datos: Dictionary) -> void:
	var nivel := str(datos.get("dificultad", ""))
	if not nivel.is_empty() and ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_DIFICULTAD, nivel)):
		dificultad = nivel
	modo = &"examen" if str(datos.get("modo", "")) == "examen" else &"aprendizaje"
	pieza_id = str(datos.get("pieza_id", ""))
	sistema_id = str(datos.get("sistema_id", ""))
	colores = PackedInt32Array()
	for nombre_color: Variant in datos.get("colores", []):
		colores.append(paleta.nombres.find(str(nombre_color)) if not str(nombre_color).is_empty() else -1)
	productos = PackedStringArray()
	for id: Variant in datos.get("productos", []):
		productos.append(str(id))
	var id_pistola := str(datos.get("pistola_id", ""))
	if not id_pistola.is_empty() and ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_PISTOLAS, id_pistola)):
		pistola_id = id_pistola
		boquilla_mm = float(datos.get("boquilla_mm", boquilla_mm))
		elegir_pistola(pistola_id)
	var presion := float(datos.get("presion_bar", 0.0))
	if presion > 0.0:
		presion_bar = presion
	preparacion = _preparacion_valida(str(datos.get("preparacion", preparacion)), preparacion)
	# Lo recordado se vuelve a comprobar como si se eligiera ahora (sin dejar un color sin contraste).
	var guardados := colores.duplicate()
	var productos_guardados := productos.duplicate()
	colores = PackedInt32Array()
	productos = PackedStringArray()
	normalizar()
	for k in mini(numero_capas(), guardados.size()):
		if guardados[k] >= 0:
			elegir_color(k, guardados[k])
	for k in mini(numero_capas(), productos_guardados.size()):
		if not productos_guardados[k].is_empty():
			elegir_producto(k, productos_guardados[k])
