class_name PanelDejarSecar
extends VBoxContainer
## «Dejar secar»: el alumno elige cuánto deja secar la pintura de una lista de tiempos fijos
## (data/secado/; sin teclear números) y lo confirma. El tiempo salta de golpe
## (GestorSesion.dejar_secar) y la pintura seca lo que toca. No hay esperas reales.
##
## La ayuda depende del nivel (GestorSesion.ayuda_secado): en Fácil, la ventana recomendada
## del producto; en Medio, un botón para abrir su hoja técnica (sin decir qué elegir); en
## Difícil y en examen, nada. Lo usan PantallaPintando y PantallaEntreCapas (el menú de mano
## tiene su propia fila, que se maneja con el joystick).

## Se ha dejado secar (segundos).
signal secado_hecho(segundos: float)

var etiqueta_estado: Label = null
var etiqueta_ayuda: Label = null
var etiqueta_hoja: Label = null
var boton_hoja: Button = null
var boton_secar: Button = null
## Un botón por tiempo de la lista (mismo orden que GestorSesion.tiempos_secado()).
var botones_tiempo: Array[Button] = []
## Tiempo elegido (índice de la lista; −1 = ninguno).
var eleccion: int = -1

var _grupo := ButtonGroup.new()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	add_child(ComponentesUI.etiqueta("DEJAR SECAR", "Rotulo"))
	etiqueta_estado = ComponentesUI.etiqueta("", "Secundario", true)
	add_child(etiqueta_estado)
	etiqueta_ayuda = ComponentesUI.etiqueta("", "Subtitulo", true)
	etiqueta_ayuda.add_theme_color_override("font_color", TemaIndustrial.INFO)
	add_child(etiqueta_ayuda)
	boton_hoja = ComponentesUI.boton("Hoja técnica", "", 56.0)
	boton_hoja.toggle_mode = true
	boton_hoja.toggled.connect(func(abierta: bool) -> void: etiqueta_hoja.visible = abierta)
	add_child(boton_hoja)
	etiqueta_hoja = ComponentesUI.etiqueta("", "Secundario", true)
	etiqueta_hoja.visible = false
	add_child(etiqueta_hoja)
	var tiempos := HFlowContainer.new()
	tiempos.add_theme_constant_override("h_separation", 8)
	tiempos.add_theme_constant_override("v_separation", 8)
	var lista := GestorSesion.tiempos_secado()
	for k in lista.size():
		var b := ComponentesUI.boton(VentanaRepintado.texto_tiempo(lista[k]), "Opcion", 56.0)
		b.toggle_mode = true
		b.button_group = _grupo
		b.custom_minimum_size.x = 120.0
		b.pressed.connect(elegir.bind(k))
		botones_tiempo.append(b)
		tiempos.add_child(b)
	add_child(tiempos)
	boton_secar = ComponentesUI.boton("Dejar secar", "BotonPrimario", 64.0)
	boton_secar.pressed.connect(confirmar)
	add_child(boton_secar)
	GestorSesion.sistema_cambiado.connect(refrescar)
	refrescar()


func _exit_tree() -> void:
	if GestorSesion.sistema_cambiado.is_connected(refrescar):
		GestorSesion.sistema_cambiado.disconnect(refrescar)


## Elige el tiempo número k de la lista.
func elegir(k: int) -> void:
	if k < 0 or k >= botones_tiempo.size():
		return
	eleccion = k
	botones_tiempo[k].set_pressed_no_signal(true)
	refrescar()


## Deja secar el tiempo elegido. Devuelve false si no se puede (nada elegido o nada que secar).
func confirmar() -> bool:
	var lista := GestorSesion.tiempos_secado()
	if eleccion < 0 or eleccion >= lista.size():
		return false
	var segundos := lista[eleccion]
	if not GestorSesion.dejar_secar(segundos):
		return false
	secado_hecho.emit(segundos)
	return true


## Qué se seca, la ayuda del nivel y si se puede confirmar.
func refrescar() -> void:
	var info := GestorSesion.secado_actual()
	var producto: FichaProducto = info["producto"]
	if producto == null:
		etiqueta_estado.text = "Pinta primero: no hay nada que secar."
	else:
		etiqueta_estado.text = "Secando «%s» (%s) · llevas %s." % [producto.nombre,
			"entre manos" if info["entre"] == VentanaRepintado.ENTRE_MANOS else "antes de pintar encima",
			VentanaRepintado.texto_tiempo(float(info["secado_s"]))]
	var ayuda := GestorSesion.ayuda_secado()
	etiqueta_ayuda.text = GestorSesion.texto_ayuda_secado() if ayuda == ConfiguracionSecado.AYUDA_VENTANA else ""
	etiqueta_ayuda.visible = not etiqueta_ayuda.text.is_empty()
	var hoja := GestorSesion.hoja_tecnica_secado()
	boton_hoja.visible = ayuda == ConfiguracionSecado.AYUDA_HOJA_TECNICA and not hoja.is_empty()
	etiqueta_hoja.text = hoja
	etiqueta_hoja.visible = boton_hoja.visible and boton_hoja.button_pressed
	var puede := GestorSesion.puede_dejar_secar()
	for b in botones_tiempo:
		b.disabled = not puede
	boton_secar.disabled = not puede or eleccion < 0
	var lista := GestorSesion.tiempos_secado()
	boton_secar.text = ("Dejar secar %s" % VentanaRepintado.texto_tiempo(lista[eleccion])).to_upper() \
			if eleccion >= 0 and eleccion < lista.size() else "ELIGE CUÁNTO"
