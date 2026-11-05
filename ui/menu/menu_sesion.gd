class_name MenuSesion
extends Control
## Interfaz 2D del panel principal: cabecera fija y la pantalla de cada fase.
##
## Se dibuja dentro de un PanelMenu3D (VR y escritorio). Sigue al autoload
## GestorSesion: en el menú enseña los pasos alumno → pieza → producto y modo;
## después cuenta atrás, pintando, evaluando y resultados.

const PASO_ALUMNO := 0
const PASO_PIEZA := 1
const PASO_PRODUCTO := 2
const NOMBRES_PASOS := ["Alumno", "Pieza", "Producto y modo"]

var paso: int = PASO_ALUMNO
var pantalla_actual: Control = null

var _contenedor: MarginContainer = null
var _pasos: HBoxContainer = null


func _ready() -> void:
	theme = TemaIndustrial.tema()
	var fondo := Panel.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	columna.add_theme_constant_override("separation", 0)
	add_child(columna)
	columna.add_child(ComponentesUI.FranjaSeguridad.new(10.0))
	columna.add_child(_crear_cabecera())
	_contenedor = MarginContainer.new()
	_contenedor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right"]:
		_contenedor.add_theme_constant_override("margin_" + lado, 40)
	_contenedor.add_theme_constant_override("margin_top", 20)
	_contenedor.add_theme_constant_override("margin_bottom", 22)
	columna.add_child(_contenedor)

	GestorSesion.estado_cambiado.connect(_al_cambiar_estado)
	paso = PASO_ALUMNO if GestorSesion.alumno.is_empty() else PASO_PIEZA
	_al_cambiar_estado(GestorSesion.estado)


## Cambia de paso dentro del menú (alumno, pieza, producto y modo).
func ir_a_paso(nuevo_paso: int) -> void:
	paso = clampi(nuevo_paso, PASO_ALUMNO, PASO_PRODUCTO)
	if GestorSesion.estado == GestorSesion.ESTADO_MENU:
		_al_cambiar_estado(GestorSesion.estado)


## true si la escena tiene el tutorial para principiantes (tutorial/).
func tutorial_disponible() -> bool:
	return is_inside_tree() and ControladorTutorial.buscar(get_tree()) != null


## Entra en el tutorial con este alumno. Devuelve false si no se puede.
func abrir_tutorial(nombre_alumno: String) -> bool:
	var tutorial: ControladorTutorial = ControladorTutorial.buscar(get_tree()) if is_inside_tree() else null
	if tutorial == null or not GestorSesion.establecer_alumno(nombre_alumno) or not tutorial.entrar():
		return false
	_al_cambiar_estado(GestorSesion.estado)
	return true


func _al_cambiar_estado(estado: StringName) -> void:
	# En el tutorial, sus pantallas sustituyen a las del menú, pintando y resultados.
	var pantalla_tutorial := PantallasTutorial.para_estado(estado, self)
	if pantalla_tutorial != null:
		_poner(pantalla_tutorial)
		_pasos.visible = false
		return
	match estado:
		GestorSesion.ESTADO_CUENTA_ATRAS:
			_poner(PantallaCuentaAtras.new())
		GestorSesion.ESTADO_PINTANDO:
			_poner(PantallaPintando.new())
		GestorSesion.ESTADO_EVALUANDO:
			_poner(PantallaEvaluando.new())
		GestorSesion.ESTADO_RESULTADOS:
			_poner(PantallaResultados.new(self))
		_:
			if GestorSesion.alumno.is_empty():
				paso = PASO_ALUMNO
			_mostrar_menu()
	_pasos.visible = estado == GestorSesion.ESTADO_MENU


func _mostrar_menu() -> void:
	match paso:
		PASO_ALUMNO:
			_poner(PantallaAlumno.new(self))
		PASO_PIEZA:
			_poner(PantallaPieza.new(self))
		_:
			_poner(PantallaProductoModo.new(self))
	_actualizar_pasos()


func _poner(pantalla: Control) -> void:
	if pantalla_actual != null:
		_contenedor.remove_child(pantalla_actual)
		pantalla_actual.queue_free()
	pantalla_actual = pantalla
	_contenedor.add_child(pantalla)


func _crear_cabecera() -> Control:
	var barra := PanelContainer.new()
	barra.theme_type_variation = "Barra"
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	barra.add_child(fila)
	var marca := ColorRect.new()
	marca.color = TemaIndustrial.ACENTO
	marca.custom_minimum_size = Vector2(14.0, 44.0)
	marca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(marca)
	var titulos := VBoxContainer.new()
	titulos.add_theme_constant_override("separation", -4)
	var titulo := ComponentesUI.etiqueta("CABINA DE PINTURA", "Subtitulo")
	titulo.add_theme_font_override("font", TemaIndustrial.fuente_titulo())
	titulos.add_child(titulo)
	titulos.add_child(ComponentesUI.etiqueta("SIMULADOR · FP AERONÁUTICA · IES VALL D'ALBA", "Rotulo"))
	fila.add_child(titulos)
	fila.add_child(ComponentesUI.expansor())
	_pasos = HBoxContainer.new()
	_pasos.add_theme_constant_override("separation", 26)
	fila.add_child(_pasos)
	return barra


func _actualizar_pasos() -> void:
	for hijo in _pasos.get_children():
		hijo.queue_free()
	for k in NOMBRES_PASOS.size():
		var activo := k == paso
		var hecho := k < paso
		var caja := VBoxContainer.new()
		caja.add_theme_constant_override("separation", 4)
		var texto := ComponentesUI.etiqueta("%d  %s" % [k + 1, String(NOMBRES_PASOS[k]).to_upper()], "Rotulo")
		var color := TemaIndustrial.TEXTO if activo else (TemaIndustrial.TEXTO_SECUNDARIO if hecho else TemaIndustrial.TEXTO_APAGADO)
		texto.add_theme_color_override("font_color", color)
		caja.add_child(texto)
		var subrayado := ColorRect.new()
		subrayado.custom_minimum_size = Vector2(0.0, 4.0)
		subrayado.color = TemaIndustrial.ACENTO if activo else (TemaIndustrial.LINEA if not hecho else TemaIndustrial.TEXTO_APAGADO)
		caja.add_child(subrayado)
		_pasos.add_child(caja)
