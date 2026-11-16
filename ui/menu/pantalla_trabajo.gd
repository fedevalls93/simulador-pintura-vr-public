class_name PantallaTrabajo
extends MarcoMenu
## Paso 3: «¿Qué trabajo vas a hacer?». El alumno elige un TRABAJO DE TALLER (data/trabajos/):
## fondos (Anclaje, Imprimación epoxi, Aparejo) a la izquierda y acabados (Acabado monocapa,
## Bicapa, Tricapa, Sistema aeronáutico completo) a la derecha. Cada trabajo es un producto suelto
## o un sistema de capas (data/sistemas/): al elegirlo se le dice a GestorSesion qué es.
##
## Solo salen los trabajos que admite la pieza (Fichas.trabajos_de_pieza) y el que pide la pieza va
## el primero de su columna, marcado. Debajo, en una franja pequeña, el modo (aprendizaje / examen)
## y la dificultad (data/dificultad/): las tolerancias con que se evalúa.
## Atrás: a la pieza. Aceptar («Siguiente: equipo»): a la preparación del equipo (PantallaEquipo).
##
## Ningún valor técnico va aquí: los espesores salen de la ficha del producto, de la pieza o del
## sistema; los nombres, grupos y orden, de data/trabajos/.

const TEXTO_PIDE_LA_PIEZA := "Lo que pide la pieza"

var boton_siguiente: Button = null
## Id del trabajo (data/trabajos/) -> botón.
var botones_trabajo: Dictionary = {}
var botones_modo: Dictionary = {}
## Id del nivel (data/dificultad/) -> botón.
var botones_dificultad: Dictionary = {}
## Los trabajos que ofrece esta pieza, en el orden del menú (el que pide la pieza, primero).
var trabajos: Array[FichaTrabajo] = []
var _menu: MenuSesion = null
var _aviso: Label = null
var _descripcion_modo: Label = null
var _descripcion_nivel: Label = null
var _grupo_trabajo := ButtonGroup.new()
var _grupo_modo := ButtonGroup.new()
var _grupo_dificultad := ButtonGroup.new()


func _init(menu: MenuSesion) -> void:
	super("¿Qué trabajo vas a hacer?")
	_menu = menu
	var pieza := GestorSesion.pieza
	trabajos = Fichas.trabajos_de_pieza(pieza)

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 28)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(cuerpo)
	_crear_columna(cuerpo, "FONDOS", FichaTrabajo.GRUPO_FONDO, pieza)
	_crear_columna(cuerpo, "ACABADOS", FichaTrabajo.GRUPO_ACABADO, pieza)

	_crear_franja()

	_aviso = ComponentesUI.etiqueta("", "Secundario", true)
	_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pie_centro.add_child(_aviso)
	poner_atras(_menu.ir_a_paso.bind(MenuSesion.PASO_PIEZA))
	poner_aceptar(_menu.ir_a_paso.bind(MenuSesion.PASO_EQUIPO), "Siguiente: equipo")
	boton_siguiente = boton_aceptar
	boton_siguiente.custom_minimum_size.x = 320.0

	_marcar_trabajo_actual()
	if botones_modo.has(GestorSesion.modo):
		(botones_modo[GestorSesion.modo] as Button).button_pressed = true
	if botones_dificultad.has(GestorSesion.dificultad):
		(botones_dificultad[GestorSesion.dificultad] as Button).button_pressed = true
	_actualizar()


## El trabajo elegido ahora (null si ninguno de los que ofrece la pieza).
func trabajo_elegido() -> FichaTrabajo:
	for ficha in trabajos:
		if _coincide(ficha):
			return ficha
	return null


func _crear_columna(cuerpo: HBoxContainer, rotulo: String, grupo: String, pieza: FichaPieza) -> void:
	var delgrupo: Array[FichaTrabajo] = []
	for ficha in trabajos:
		if ficha.grupo == grupo:
			delgrupo.append(ficha)
	if delgrupo.is_empty():
		return
	var columna := VBoxContainer.new()
	columna.name = "Columna" + grupo.capitalize()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.add_theme_constant_override("separation", 12)
	columna.add_child(ComponentesUI.etiqueta(rotulo, "Rotulo"))
	for ficha in delgrupo:
		var b := ComponentesUI.opcion(ficha.nombre, _detalle(pieza, ficha), _grupo_trabajo)
		b.pressed.connect(_elegir_trabajo.bind(ficha.id))
		botones_trabajo[ficha.id] = b
		columna.add_child(b)
	cuerpo.add_child(columna)


## Franja de abajo: modo y dificultad, cada uno con la descripción de lo elegido.
func _crear_franja() -> void:
	var linea := ColorRect.new()
	linea.color = TemaIndustrial.LINEA
	linea.custom_minimum_size = Vector2(0.0, 3.0)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenido.add_child(linea)

	var franja := HBoxContainer.new()
	franja.name = "Franja"
	franja.add_theme_constant_override("separation", 28)
	contenido.add_child(franja)

	var modos := VBoxContainer.new()
	modos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modos.add_theme_constant_override("separation", 6)
	var fila_modo := _fila_con_rotulo("MODO")
	for datos: Array in [[GestorSesion.MODO_APRENDIZAJE, "Aprendizaje"], [GestorSesion.MODO_EXAMEN, "Examen"]]:
		var b := _boton_segmentado(datos[1], _grupo_modo)
		b.pressed.connect(_elegir_modo.bind(datos[0]))
		botones_modo[datos[0]] = b
		fila_modo.add_child(b)
	modos.add_child(fila_modo)
	_descripcion_modo = ComponentesUI.etiqueta("", "Secundario", true)
	modos.add_child(_descripcion_modo)
	franja.add_child(modos)

	var niveles := VBoxContainer.new()
	niveles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	niveles.add_theme_constant_override("separation", 6)
	var fila_nivel := _fila_con_rotulo("DIFICULTAD")
	for perfil in Fichas.dificultades():
		var b := _boton_segmentado(perfil.nombre, _grupo_dificultad)
		b.pressed.connect(_elegir_dificultad.bind(perfil.id))
		botones_dificultad[perfil.id] = b
		fila_nivel.add_child(b)
	niveles.add_child(fila_nivel)
	_descripcion_nivel = ComponentesUI.etiqueta("", "Secundario", true)
	niveles.add_child(_descripcion_nivel)
	franja.add_child(niveles)


static func _fila_con_rotulo(texto: String) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	var rotulo := ComponentesUI.etiqueta(texto, "Rotulo")
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(rotulo)
	return fila


static func _boton_segmentado(texto: String, grupo: ButtonGroup) -> Button:
	var b := ComponentesUI.boton(texto, "", 64.0)
	b.toggle_mode = true
	b.button_group = grupo
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## Pone como elegido el trabajo que corresponde a lo que hay en GestorSesion. Si lo que hay no es
## ninguno de los que ofrece la pieza (un sistema que esta pieza no admite, el sistema de 2 capas…),
## se elige el primero, que es el que pide la pieza.
func _marcar_trabajo_actual() -> void:
	var actual := trabajo_elegido()
	if actual == null and not trabajos.is_empty():
		actual = trabajos[0]
		_aplicar_trabajo(actual)
	if actual != null:
		(botones_trabajo[actual.id] as Button).button_pressed = true


func _coincide(ficha: FichaTrabajo) -> bool:
	if GestorSesion.sistema != null:
		return ficha.es_sistema() and ficha.sistema_id == GestorSesion.sistema.id
	return not ficha.es_sistema() and GestorSesion.producto != null and ficha.producto_id == GestorSesion.producto.id


func _elegir_trabajo(id: String) -> void:
	for ficha in trabajos:
		if ficha.id == id:
			_aplicar_trabajo(ficha)
	_actualizar()


func _aplicar_trabajo(ficha: FichaTrabajo) -> void:
	if ficha.es_sistema():
		GestorSesion.seleccionar_sistema(ficha.sistema_id)
	else:
		GestorSesion.seleccionar_producto(ficha.producto_id)


func _elegir_modo(modo: StringName) -> void:
	GestorSesion.establecer_modo(modo)
	_actualizar()


func _elegir_dificultad(id: String) -> void:
	GestorSesion.establecer_dificultad(id)
	_actualizar()


func _actualizar() -> void:
	var pendientes := GestorSesion.requisitos_pendientes()
	if trabajos.is_empty():
		pendientes.append("Esta pieza no admite ningún trabajo: hay que revisar sus productos permitidos.")
	elif trabajo_elegido() == null:
		pendientes.append("Elige el trabajo.")
	boton_siguiente.disabled = not pendientes.is_empty()
	if pendientes.is_empty():
		_aviso.text = "%s · %s" % [GestorSesion.alumno, GestorSesion.pieza.nombre]
		_aviso.add_theme_color_override("font_color", TemaIndustrial.TEXTO_SECUNDARIO)
	else:
		_aviso.text = " ".join(pendientes)
		_aviso.add_theme_color_override("font_color", TemaIndustrial.AVISO)
	_descripcion_modo.text = _texto_modo(GestorSesion.modo)
	var perfil: PerfilDificultad = null
	if ResourceLoader.exists(Fichas.ruta(Fichas.CARPETA_DIFICULTAD, GestorSesion.dificultad)):
		perfil = Fichas.dificultad(GestorSesion.dificultad)
	_descripcion_nivel.text = "%s: %s" % [perfil.nombre, perfil.descripcion] if perfil != null else ""


static func _texto_modo(modo: StringName) -> String:
	if modo == GestorSesion.MODO_EXAMEN:
		return "Examen: sin ayudas visuales. El resultado queda en el historial del profesor."
	return "Aprendizaje: con ayudas, zonas críticas marcadas y distancia, velocidad y ángulo en directo."


## Segunda línea del botón: el espesor seco con su tolerancia; en un sistema, el número de capas, el espesor
## total y las capas en pocas palabras. El que pide la pieza lo dice delante.
static func _detalle(pieza: FichaPieza, ficha: FichaTrabajo) -> String:
	var texto := ""
	if ficha.es_sistema():
		var sistema := ficha.sistema()
		if sistema != null:
			texto = "%d capas · %s: %s" % [sistema.numero_capas(), _micras(sistema.espesor_total_objetivo()), ficha.resumen]
	else:
		texto = _espesor_de_producto(pieza, ficha.producto())
	if ficha.es_el_que_pide(pieza):
		texto = "%s · %s" % [TEXTO_PIDE_LA_PIEZA, texto]
	return texto


## «20 µm seco (15–23 µm)», con el espesor de la pieza si ella fija uno propio.
static func _espesor_de_producto(pieza: FichaPieza, producto: FichaProducto) -> String:
	if producto == null:
		return ""
	if pieza == null:
		return "%s seco" % _micras(producto.espesor_seco_objetivo_um)
	return "%s seco (%s–%s)" % [_micras(pieza.objetivo_seco_um(producto)),
			_numero(pieza.minimo_seco_um(producto)), _micras(pieza.maximo_seco_um(producto))]


## «60 µm» o «17,5 µm»: con decimal solo si hace falta (FormatoUI.micras redondea a enteros y 72,5 saldría 72).
static func _micras(valor_um: float) -> String:
	return "%s µm" % _numero(valor_um)


static func _numero(valor: float) -> String:
	return FormatoUI.decimal(valor, 0 if is_equal_approx(valor, roundf(valor)) else 1)
