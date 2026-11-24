class_name ResumenPracticaRapida
extends VBoxContainer
## Lo que va debajo de las líneas del resumen en la PRÁCTICA RÁPIDA (data/asistente/practica_rapida.tres; AsistentePasos lo pone con
## contexto "extra_resumen"): la práctica del alumno anterior que se repite (pieza, pintura, modo, dificultad y equipo), la altura de la
## pieza (cada alumno tiene la suya) y los botones «Cambiar pieza» (al asistente completo) y «Tutorial». Los textos, en data/asistente/.

var boton_cambiar: Button = null
var boton_tutorial: Button = null
var etiqueta_altura: Label = null

var _menu: MenuSesion = null
var _ficha: FichaAsistente = null
var _eleccion: EleccionPractica = null


func _init(menu: MenuSesion, ficha: FichaAsistente, eleccion: EleccionPractica) -> void:
	_menu = menu
	_ficha = ficha
	_eleccion = eleccion
	name = "ResumenPracticaRapida"
	add_theme_constant_override("separation", 10)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	var datos := VBoxContainer.new()
	datos.add_theme_constant_override("separation", 4)
	datos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rellenar(datos)
	var tarjeta := ComponentesUI.tarjeta(datos)
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(tarjeta)
	var lado := VBoxContainer.new()
	lado.add_theme_constant_override("separation", 10)
	lado.custom_minimum_size.x = 360.0
	lado.add_child(_controles_altura())
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 10)
	boton_cambiar = ComponentesUI.boton(_ficha.texto("cambiar_pieza"), "", TemaIndustrial.ALTO_MIN_BOTON)
	boton_cambiar.name = "CambiarPieza"
	boton_cambiar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton_cambiar.pressed.connect(_cambiar)
	botones.add_child(boton_cambiar)
	boton_tutorial = ComponentesUI.boton(_ficha.texto("tutorial"), "", TemaIndustrial.ALTO_MIN_BOTON)
	boton_tutorial.name = "Tutorial"
	boton_tutorial.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton_tutorial.pressed.connect(_abrir_tutorial)
	botones.add_child(boton_tutorial)
	lado.add_child(botones)
	fila.add_child(lado)
	add_child(fila)
	GestorSesion.altura_soporte_cambiada.connect(_al_cambiar_altura)
	_al_cambiar_altura(GestorSesion.altura_soporte_m)


func _ready() -> void:
	boton_tutorial.visible = _menu != null and _menu.tutorial_disponible()


func _exit_tree() -> void:
	if GestorSesion.altura_soporte_cambiada.is_connected(_al_cambiar_altura):
		GestorSesion.altura_soporte_cambiada.disconnect(_al_cambiar_altura)


func _rellenar(datos: VBoxContainer) -> void:
	datos.add_child(ComponentesUI.etiqueta(_ficha.texto("misma_practica"), "Rotulo"))
	var pieza := GestorSesion.pieza
	var producto := GestorSesion.producto
	var detalle := producto.nombre if producto != null else "—"
	if GestorSesion.sistema_efectivo() != null:
		var sistema := GestorSesion.sistema_efectivo()
		detalle = "%s · %s" % [sistema.nombre, _ficha.texto("en_total") % FormatoUI.micras(sistema.espesor_total_objetivo())]
	elif pieza != null and producto != null:
		detalle += " · " + _ficha.texto("seco") % FormatoUI.micras(pieza.objetivo_seco_um(producto))
	var perfil := GestorSesion.perfil_dificultad()
	datos.add_child(ComponentesUI.etiqueta("%s · %s" % [pieza.nombre if pieza != null else "—", detalle], "Secundario", true))
	datos.add_child(ComponentesUI.etiqueta("%s · %s" % [perfil.nombre if perfil != null else "—",
			_ficha.texto("modo_%s" % GestorSesion.modo) if GestorSesion.modo != GestorSesion.MODO_TUTORIAL else String(GestorSesion.modo)],
			"Secundario", true))
	var pistola: Object = _menu.pistola if _menu != null else null
	if pistola != null:
		datos.add_child(ComponentesUI.etiqueta(_ficha.texto("equipo_rapida") % [FormatoUI.decimal(float(pistola.call(&"obtener_boquilla_mm")), 1),
				FormatoUI.decimal(float(pistola.call(&"obtener_presion_bar")), 1),
				FormatoUI.porcentaje(float(pistola.call(&"obtener_regulacion_abanico")) * 100.0)], "Secundario", true))


func _controles_altura() -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	var bajar := ComponentesUI.boton("−", "", TemaIndustrial.ALTO_MIN_BOTON)
	bajar.name = "AlturaMenos"
	bajar.custom_minimum_size.x = 76.0
	bajar.pressed.connect(func() -> void: GestorSesion.ajustar_altura_soporte(-1))
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 0)
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rotulo := ComponentesUI.etiqueta(_ficha.texto("altura_pieza"), "Rotulo")
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_altura = ComponentesUI.etiqueta("—", "Dato")
	etiqueta_altura.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(rotulo)
	columna.add_child(etiqueta_altura)
	var subir := ComponentesUI.boton("+", "", TemaIndustrial.ALTO_MIN_BOTON)
	subir.name = "AlturaMas"
	subir.custom_minimum_size.x = 76.0
	subir.pressed.connect(func() -> void: GestorSesion.ajustar_altura_soporte(1))
	fila.add_child(bajar)
	fila.add_child(columna)
	fila.add_child(subir)
	return fila


func _al_cambiar_altura(altura_m: float) -> void:
	etiqueta_altura.text = "%s m" % FormatoUI.decimal(altura_m, 2)


## «Cambiar pieza»: deja la práctica rápida y va al asistente completo (a la pieza, con este alumno).
func _cambiar() -> void:
	var con_nombre := _eleccion != null and _eleccion.nombre_listo() and GestorSesion.establecer_alumno(_eleccion.nombre)
	GestorSesion.salir_de_practica_rapida()
	_menu.ir_a_paso(MenuSesion.PASO_PIEZA if con_nombre else MenuSesion.PASO_ALUMNO)


## El tutorial elige su propia pieza: se deja la práctica rápida.
func _abrir_tutorial() -> void:
	if _eleccion == null or not _eleccion.nombre_listo():
		return
	GestorSesion.salir_de_practica_rapida()
	_menu.abrir_tutorial(_eleccion.nombre)
