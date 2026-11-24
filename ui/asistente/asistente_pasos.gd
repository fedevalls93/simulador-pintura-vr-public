class_name AsistentePasos
extends MarcoMenu
## Asistente por pasos: una decisión por pantalla, en el orden de su ficha (data/asistente/<modo>.tres). Lo usan la
## práctica (practica.tres) y la práctica rápida (practica_rapida.tres: nombre → preparación → resumen), los dos desde
## MenuSesion; está hecho para que otros modos lo reutilicen con otra ficha.
##
##   ┌──────────────────────────────────────────────────────────────┐
##   │ [‹ MENÚ PRINCIPAL]  Título del paso        PASO 3 DE 7 ●●●○○○○ │
##   │  (el paso: PasoAsistente)                                      │
##   │ [‹ ATRÁS]          (lo que falta)                  [SIGUIENTE] │
##   └──────────────────────────────────────────────────────────────┘
##
## - Atrás (no en el primer paso) vuelve al anterior sin perder nada: lo elegido vive en EleccionPractica.
## - Siguiente (amarillo; en el último, «Empezar») está apagado hasta que el paso está listo.
## - «Menú principal» (arriba a la izquierda) pide confirmación: el primer toque pregunta y avisa de que se pierde
##   lo elegido; el segundo («Sí, salir») sale. Atrás («Seguir aquí») vuelve al paso.
## - Desde el resumen, tocar una línea lleva a su paso; Siguiente y Atrás vuelven al resumen (o al primer paso
##   que se haya quedado sin completar por el cambio).

## Se ha pulsado «Empezar» en el último paso con todo listo.
signal terminado
## Se ha confirmado la salida al menú principal.
signal salida_pedida
## Se ha pasado a otro paso (id de data/asistente/).
signal paso_cambiado(id: String)

var ficha: FichaAsistente = null
var eleccion: EleccionPractica = null
## Lo que necesitan algunos pasos además de la elección (p. ej. "pistola": el nodo de gun/; "extra_resumen": un Callable que da
## un Control para poner debajo de las líneas del resumen, como la práctica de la práctica rápida).
var contexto: Dictionary = {}
var indice: int = -1
var paso_actual: PasoAsistente = null
## El paso se ha abierto desde el resumen: Siguiente y Atrás vuelven a él.
var desde_resumen: bool = false
var confirmando_salida: bool = false
var boton_salir: Button = null
var etiqueta_progreso: Label = null
var puntos: HBoxContainer = null
var pista: Label = null

var _caja_salida: VBoxContainer = null
var _pie_propio: Control = null


func _init(ficha_: FichaAsistente, eleccion_: EleccionPractica, contexto_: Dictionary = {}, indice_inicial: int = 0) -> void:
	super(" ")
	ficha = ficha_
	eleccion = eleccion_
	contexto = contexto_
	name = "Asistente_%s" % ficha.id

	boton_salir = ComponentesUI.boton("‹  " + ficha.texto("salir"), "", 64.0)
	boton_salir.name = "Salir"
	boton_salir.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boton_salir.pressed.connect(pedir_salida)
	barra_titulo.add_child(boton_salir)
	barra_titulo.move_child(boton_salir, 0)
	var progreso := VBoxContainer.new()
	progreso.add_theme_constant_override("separation", 6)
	progreso.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	etiqueta_progreso = ComponentesUI.etiqueta("", "Rotulo")
	etiqueta_progreso.name = "Progreso"
	etiqueta_progreso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progreso.add_child(etiqueta_progreso)
	puntos = HBoxContainer.new()
	puntos.name = "Puntos"
	puntos.alignment = BoxContainer.ALIGNMENT_END
	puntos.add_theme_constant_override("separation", 8)
	for k in ficha.numero_pasos():
		var punto := ColorRect.new()
		punto.custom_minimum_size = Vector2(26.0, 8.0)
		punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		puntos.add_child(punto)
	progreso.add_child(puntos)
	barra_titulo.add_child(progreso)

	pista = ComponentesUI.etiqueta("", "Secundario", true)
	pista.name = "Pista"
	pista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pista.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pista.add_theme_color_override("font_color", TemaIndustrial.AVISO)
	pie_centro.add_child(pista)
	boton_aceptar.custom_minimum_size.x = 280.0
	ir_a(indice_inicial)


func id_actual() -> String:
	var p := ficha.paso(indice)
	return p.id if p != null else ""


## Enseña el paso k (desde 0).
func ir_a(k: int, abierto_desde_resumen: bool = false) -> void:
	k = clampi(k, 0, ficha.numero_pasos() - 1)
	desde_resumen = abierto_desde_resumen
	_quitar_confirmacion()
	if paso_actual != null:
		contenido.remove_child(paso_actual)
		paso_actual.queue_free()
		paso_actual = null
	if _pie_propio != null:
		pie_centro.remove_child(_pie_propio)
		_pie_propio.queue_free()
		_pie_propio = null
	indice = k
	var datos := ficha.paso(k)
	paso_actual = RegistroPasosAsistente.crear(datos.id)
	paso_actual.preparar(self, datos)
	paso_actual.cambiado.connect(refrescar)
	contenido.add_child(paso_actual)
	_pie_propio = paso_actual.controles_pie()
	if _pie_propio != null:
		pie_centro.add_child(_pie_propio)
	poner_titulo(datos.titulo)
	_poner_pie()
	_actualizar_progreso()
	refrescar()
	paso_cambiado.emit(datos.id)


## Abre el paso de la línea k del resumen; Siguiente y Atrás volverán al resumen.
func ir_desde_resumen(k: int) -> void:
	ir_a(k, true)


func es_ultimo() -> bool:
	return indice == ficha.numero_pasos() - 1


## Siguiente / Empezar (botón amarillo, A del mando, Intro).
func siguiente() -> void:
	if paso_actual == null or not paso_actual.listo():
		return
	paso_actual.confirmar()
	if es_ultimo():
		terminado.emit()
		return
	if desde_resumen:
		var pendiente := primer_paso_sin_completar()
		ir_a(pendiente if pendiente >= 0 else ficha.numero_pasos() - 1, pendiente >= 0 and pendiente != indice)
		return
	ir_a(indice + 1)


## Atrás: al paso anterior (o al resumen si se vino de él). No hay Atrás en el primero.
func anterior() -> void:
	if desde_resumen and primer_paso_sin_completar() < 0:
		ir_a(ficha.numero_pasos() - 1)
		return
	if indice > 0:
		ir_a(indice - 1)


## El primer paso (antes del último) que no está completo con lo elegido; -1 si están todos.
func primer_paso_sin_completar() -> int:
	return primero_sin_completar(ficha, eleccion)


static func primero_sin_completar(ficha_: FichaAsistente, eleccion_: EleccionPractica) -> int:
	for k in ficha_.numero_pasos() - 1:
		if not paso_completo(ficha_.paso(k).id, eleccion_):
			return k
	return -1


## ¿Está completo el paso con lo que hay en la elección? (sin tener que abrirlo).
static func paso_completo(id: String, eleccion: EleccionPractica) -> bool:
	match id:
		"nombre":
			return eleccion.nombre_listo()
		"dificultad":
			return eleccion.dificultad_lista()
		"pieza":
			return eleccion.pieza_lista()
		"pintura":
			return eleccion.pintura_lista()
		"producto":
			return eleccion.productos_listos()
		"equipo":
			return eleccion.equipo_listo()
		"preparacion":
			return eleccion.preparacion_lista()
	return true


## Vuelve a mirar si el paso está listo (Siguiente encendido o apagado) y qué falta.
func refrescar() -> void:
	if confirmando_salida or paso_actual == null:
		return
	var listo := paso_actual.listo()
	boton_aceptar.disabled = not listo
	pista.text = "" if listo else paso_actual.pista()
	pista.visible = _pie_propio == null or not pista.text.is_empty()
	if _pie_propio != null:
		_pie_propio.visible = pista.text.is_empty()


# --- Salir al menú principal (dos pasos) ------------------------------------------------------

## Primer paso: pregunta (y avisa de que se pierde lo elegido).
func pedir_salida() -> void:
	if confirmando_salida:
		return
	confirmando_salida = true
	if paso_actual != null:
		paso_actual.visible = false
	_caja_salida = VBoxContainer.new()
	_caja_salida.name = "ConfirmarSalida"
	_caja_salida.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_caja_salida.alignment = BoxContainer.ALIGNMENT_CENTER
	_caja_salida.add_theme_constant_override("separation", 18)
	var pregunta := ComponentesUI.etiqueta(ficha.texto("salir_pregunta"), "Titulo", true)
	pregunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja_salida.add_child(pregunta)
	var aviso := ComponentesUI.etiqueta(ficha.texto("salir_aviso"), "Subtitulo", true)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_color_override("font_color", TemaIndustrial.AVISO)
	_caja_salida.add_child(aviso)
	contenido.add_child(_caja_salida)
	boton_salir.disabled = true
	if _pie_propio != null:
		_pie_propio.visible = false
	pista.text = ""
	poner_atras(cancelar_salida, ficha.texto("salir_no"))
	poner_aceptar(confirmar_salida, ficha.texto("salir_si"))
	boton_aceptar.disabled = false


## Segundo paso: sale (quien use el asistente decide qué hacer con la señal).
func confirmar_salida() -> void:
	if confirmando_salida:
		salida_pedida.emit()


func cancelar_salida() -> void:
	if not confirmando_salida:
		return
	_quitar_confirmacion()
	if paso_actual != null:
		paso_actual.visible = true
	_poner_pie()
	refrescar()


func _quitar_confirmacion() -> void:
	confirmando_salida = false
	boton_salir.disabled = false
	if _caja_salida != null:
		contenido.remove_child(_caja_salida)
		_caja_salida.queue_free()
		_caja_salida = null


func _poner_pie() -> void:
	if indice == 0 and not desde_resumen:
		quitar_atras()
	else:
		poner_atras(anterior, ficha.texto("atras"))
	var texto := ficha.texto("empezar") if es_ultimo() else (ficha.texto("al_resumen") if desde_resumen else ficha.texto("siguiente"))
	poner_aceptar(siguiente, texto)


func _actualizar_progreso() -> void:
	etiqueta_progreso.text = ficha.texto("progreso") % [indice + 1, ficha.numero_pasos()]
	for k in puntos.get_child_count():
		var punto := puntos.get_child(k) as ColorRect
		punto.color = TemaIndustrial.ACENTO if k == indice else (TemaIndustrial.TEXTO_SECUNDARIO if k < indice else TemaIndustrial.LINEA)
