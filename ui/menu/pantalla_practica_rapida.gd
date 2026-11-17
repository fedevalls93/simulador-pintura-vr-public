class_name PantallaPracticaRapida
extends MarcoMenu
## Práctica rápida: el siguiente alumno solo escribe su nombre y empieza. La pieza,
## el producto y el modo son los del intento anterior (se pueden cambiar con
## «Cambiar pieza»); la altura se ajusta aquí mismo, porque cada
## alumno tiene la suya.
##
## Si el profesor ya ha escrito el nombre en su ventana, aparece puesto.
## Atrás: a la portada (avisa si hay un nombre escrito sin aceptar). Aceptar: Empezar.

var campo: LineEdit = null
var boton_empezar: Button = null
var boton_cambiar: Button = null
## Abre la preparación del equipo (boquilla, presión, abanico, color).
var boton_equipo: Button = null
## «Practicar la rutina» (fase 3d): abre «Antes de pintar» con la mesa para mezclar y medir con las manos. Opcional: la práctica
## rápida no pide la rutina. Solo se ve si la rutina existe en esta instalación.
var boton_rutina: Button = null
## Entra en el tutorial para principiantes (solo se ve si la escena lo tiene).
var boton_tutorial: Button = null
var _menu: MenuSesion = null
var _resumen: VBoxContainer = null
var _altura: Label = null


func _init(menu: MenuSesion) -> void:
	super("Siguiente alumno: ¿cómo te llamas?")
	_menu = menu

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 28)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(cuerpo)

	var izquierda := VBoxContainer.new()
	izquierda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izquierda.size_flags_stretch_ratio = 2.2
	izquierda.add_theme_constant_override("separation", 16)
	campo = ComponentesUI.campo_texto("Nombre y apellidos")
	campo.max_length = GestorSesion.LONGITUD_MAXIMA_NOMBRE
	campo.text = GestorSesion.alumno
	campo.custom_minimum_size = Vector2(0.0, 74.0)
	campo.text_changed.connect(_al_cambiar_texto)
	campo.text_submitted.connect(func(_t: String) -> void: _empezar())
	izquierda.add_child(campo)
	var teclado := TecladoVirtual.new(campo)
	teclado.texto_cambiado.connect(_al_cambiar_texto)
	izquierda.add_child(teclado)
	cuerpo.add_child(izquierda)

	var derecha := VBoxContainer.new()
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	derecha.add_theme_constant_override("separation", 14)
	_resumen = VBoxContainer.new()
	_resumen.add_theme_constant_override("separation", 6)
	var tarjeta := ComponentesUI.tarjeta(_resumen)
	tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	derecha.add_child(tarjeta)
	derecha.add_child(_controles_altura())
	# «Cambiar», «Equipo» y «Tutorial» en la misma fila; «Empezar» es el Aceptar del pie.
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	boton_cambiar = ComponentesUI.boton("Cambiar pieza", "", 62.0)
	boton_cambiar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton_cambiar.pressed.connect(_cambiar)
	fila.add_child(boton_cambiar)
	boton_equipo = ComponentesUI.boton("Equipo", "", 62.0)
	boton_equipo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton_equipo.pressed.connect(_menu.mostrar_equipo)
	fila.add_child(boton_equipo)
	boton_rutina = ComponentesUI.boton("Rutina", "", 62.0)
	boton_rutina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton_rutina.tooltip_text = "Practicar la rutina: mezclar y medir la viscosidad con las manos"
	boton_rutina.visible = GestorSesion.rutina_activa()
	boton_rutina.pressed.connect(_practicar_rutina)
	fila.add_child(boton_rutina)
	boton_tutorial = ComponentesUI.boton("Tutorial", "", 62.0)
	boton_tutorial.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton_tutorial.pressed.connect(_abrir_tutorial)
	fila.add_child(boton_tutorial)
	derecha.add_child(fila)
	cuerpo.add_child(derecha)
	poner_atras(func() -> void: _menu.salir_a_portada(), "Portada", MenuSesion.hay_portada())
	poner_aceptar(_empezar, "Empezar")
	boton_empezar = boton_aceptar
	vigilar_cambios(func() -> bool:
		var escrito := campo.text.strip_edges()
		return not escrito.is_empty() and escrito != GestorSesion.alumno)

	GestorSesion.configuracion_cambiada.connect(_al_cambiar_configuracion)
	GestorSesion.altura_soporte_cambiada.connect(_al_cambiar_altura)
	_rellenar_resumen()
	_al_cambiar_altura(GestorSesion.altura_soporte_m)
	_al_cambiar_texto(campo.text)


func _ready() -> void:
	super()
	boton_tutorial.visible = _menu.tutorial_disponible()
	campo.grab_focus()


func _rellenar_resumen() -> void:
	for hijo in _resumen.get_children():
		_resumen.remove_child(hijo)
		hijo.queue_free()
	_resumen.add_child(ComponentesUI.etiqueta("MISMA PRÁCTICA QUE EL ANTERIOR", "Rotulo"))
	var pieza := GestorSesion.pieza
	var producto := GestorSesion.producto
	var nombre_pieza := ComponentesUI.etiqueta(pieza.nombre if pieza != null else "—", "Subtitulo", true)
	_resumen.add_child(nombre_pieza)
	var detalle := producto.nombre if producto != null else "—"
	if GestorSesion.sistema_efectivo() != null:
		# Sistema de pintado: sus capas y el espesor total.
		var sistema := GestorSesion.sistema_efectivo()
		detalle = "%s · %s en total" % [sistema.nombre, FormatoUI.micras(sistema.espesor_total_objetivo())]
	elif pieza != null and producto != null:
		detalle += " · %s seco" % FormatoUI.micras(pieza.objetivo_seco_um(producto))
	_resumen.add_child(ComponentesUI.etiqueta(detalle, "Secundario", true))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	var modo := ComponentesUI.chip(String(GestorSesion.modo),
			TemaIndustrial.ACENTO if GestorSesion.ayudas_visuales_activas() else TemaIndustrial.INFO)
	chips.add_child(modo)
	var perfil := GestorSesion.perfil_dificultad()
	if perfil != null:
		chips.add_child(ComponentesUI.chip(perfil.nombre, TemaIndustrial.TEXTO_SECUNDARIO))
	_resumen.add_child(chips)
	_resumen.add_child(ComponentesUI.etiqueta(texto_equipo(_menu.pistola if is_instance_valid(_menu) else null),
			"Secundario", true))


## "Equipo: boquilla 1,3 mm · 2,0 bar · abanico 100 %" (lo que tiene la pistola ahora).
static func texto_equipo(pistola: Object) -> String:
	if pistola == null:
		return ""
	return "Equipo: boquilla %s mm · %s bar · abanico %s" % [
		FormatoUI.decimal(float(pistola.call(&"obtener_boquilla_mm")), 1),
		FormatoUI.decimal(float(pistola.call(&"obtener_presion_bar")), 1),
		FormatoUI.porcentaje(float(pistola.call(&"obtener_regulacion_abanico")) * 100.0)]


func _controles_altura() -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	var bajar := ComponentesUI.boton("−", "", 62.0)
	bajar.custom_minimum_size.x = 76.0
	bajar.pressed.connect(func() -> void: GestorSesion.ajustar_altura_soporte(-1))
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 0)
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rotulo := ComponentesUI.etiqueta("ALTURA PIEZA", "Rotulo")
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_altura = ComponentesUI.etiqueta("—", "Dato")
	_altura.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(rotulo)
	columna.add_child(_altura)
	var subir := ComponentesUI.boton("+", "", 62.0)
	subir.custom_minimum_size.x = 76.0
	subir.pressed.connect(func() -> void: GestorSesion.ajustar_altura_soporte(1))
	fila.add_child(bajar)
	fila.add_child(columna)
	fila.add_child(subir)
	return fila


func _al_cambiar_texto(texto: String) -> void:
	boton_empezar.disabled = texto.strip_edges().is_empty()
	if boton_tutorial != null:
		boton_tutorial.disabled = boton_empezar.disabled


## El profesor puede haber escrito el nombre en su ventana.
func _al_cambiar_configuracion() -> void:
	if not GestorSesion.alumno.is_empty() and campo.text.strip_edges().is_empty():
		campo.text = GestorSesion.alumno
		_al_cambiar_texto(campo.text)
	_rellenar_resumen()


func _al_cambiar_altura(altura_m: float) -> void:
	_altura.text = "%s m" % FormatoUI.decimal(altura_m, 2)


func _empezar() -> void:
	if GestorSesion.establecer_alumno(campo.text):
		GestorSesion.iniciar_sesion()


## «Practicar la rutina»: este intento sí pide mezclar y medir, con las reglas del nivel elegido.
func _practicar_rutina() -> void:
	if campo.text.strip_edges().is_empty() and GestorSesion.alumno.is_empty():
		return
	GestorSesion.establecer_alumno(campo.text if not campo.text.strip_edges().is_empty() else GestorSesion.alumno)
	GestorSesion.practicar_rutina(true)
	_menu.mostrar_equipo()


func _cambiar() -> void:
	var con_nombre := GestorSesion.establecer_alumno(campo.text)
	GestorSesion.salir_de_practica_rapida()
	_menu.ir_a_paso(MenuSesion.PASO_PIEZA if con_nombre else MenuSesion.PASO_ALUMNO)


## El tutorial elige su propia pieza: se deja la práctica rápida.
func _abrir_tutorial() -> void:
	if campo.text.strip_edges().is_empty():
		return
	GestorSesion.salir_de_practica_rapida()
	_menu.abrir_tutorial(campo.text)
