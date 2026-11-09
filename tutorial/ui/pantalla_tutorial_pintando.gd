class_name PantallaTutorialPintando
extends VBoxContainer
## Mientras se hace un paso del tutorial: qué hay que conseguir, el avance hacia
## el umbral, la respuesta a lo último que ha hecho el alumno y los indicadores
## de distancia, velocidad y ángulo en directo (MonitorEnVivo, de ui/).
## Los pasos 1–3 terminan solos al superarse; el 4 se termina con TERMINAR.

var reloj: Label = null
var avance: Label = null
var barra: ComponentesUI.BarraParcial = null
var aviso: Label = null
var monitor: MonitorEnVivo = null
var boton_terminar: Button = null
var boton_salir: Button = null

var _tutorial: ControladorTutorial = null
var _distancia: ComponentesUI.Indicador = null
var _velocidad: ComponentesUI.Indicador = null
var _angulo: ComponentesUI.Indicador = null


func _init(tutorial: ControladorTutorial) -> void:
	_tutorial = tutorial
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var paso := _tutorial.paso_actual()

	var cabecera := HBoxContainer.new()
	var titulos := VBoxContainer.new()
	titulos.add_theme_constant_override("separation", 0)
	titulos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulos.add_child(ComponentesUI.etiqueta("TUTORIAL · PASO %d DE %d" % [_tutorial.indice_paso + 1, _tutorial.numero_pasos()], "Rotulo"))
	var titulo := ComponentesUI.etiqueta(paso.titulo if paso != null else "", "Titulo")
	titulo.clip_text = true
	titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titulos.add_child(titulo)
	cabecera.add_child(titulos)
	reloj = ComponentesUI.etiqueta("00:00", "Enorme")
	reloj.add_theme_font_size_override("font_size", 80)
	cabecera.add_child(reloj)
	add_child(cabecera)

	var objetivo := ComponentesUI.etiqueta(PantallasTutorial.texto_objetivo(paso), "Subtitulo", true)
	add_child(objetivo)

	var fila_avance := HBoxContainer.new()
	fila_avance.add_theme_constant_override("separation", 20)
	barra = ComponentesUI.BarraParcial.new("Avance")
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila_avance.add_child(barra)
	avance = ComponentesUI.etiqueta("", "Dato")
	avance.add_theme_font_size_override("font_size", 36)
	fila_avance.add_child(avance)
	add_child(fila_avance)

	aviso = ComponentesUI.etiqueta("", "Subtitulo", true)
	aviso.custom_minimum_size.y = 84.0
	add_child(aviso)

	# Los criterios de la práctica (nivel del tutorial y velocidad correcta con el equipo de ahora).
	var criterios: CriteriosEvaluacion = GestorSesion.criterios_practica(GestorSesion.pieza) if GestorSesion.pieza != null else null
	monitor = MonitorEnVivo.new(criterios)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_distancia = ComponentesUI.Indicador.new("Distancia", 56, true)
	_velocidad = ComponentesUI.Indicador.new("Velocidad", 56, true)
	_angulo = ComponentesUI.Indicador.new("Ángulo", 56, true)
	for indicador in [_distancia, _velocidad, _angulo]:
		indicador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(indicador)
	add_child(fila)
	EventBus.telemetria_pistola_actualizada.connect(monitor.registrar_telemetria)
	EventBus.gatillo_cambiado.connect(monitor.registrar_gatillo)

	var pie := HBoxContainer.new()
	boton_salir = ComponentesUI.boton("Salir del paso", "BotonPeligro")
	boton_salir.custom_minimum_size.x = 300.0
	boton_salir.pressed.connect(func() -> void: GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA))
	pie.add_child(boton_salir)
	pie.add_child(ComponentesUI.expansor())
	boton_terminar = ComponentesUI.boton("Terminar", "BotonPrimario", 96.0)
	boton_terminar.custom_minimum_size.x = 380.0
	boton_terminar.pressed.connect(func() -> void: GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA))
	# Los pasos que se superan en directo terminan solos (ver _refrescar()).
	boton_terminar.visible = paso is PasoTutorialPieza
	pie.add_child(boton_terminar)
	add_child(pie)
	_refrescar()


func _exit_tree() -> void:
	# El monitor es RefCounted: hay que soltar sus conexiones al EventBus a mano.
	if EventBus.telemetria_pistola_actualizada.is_connected(monitor.registrar_telemetria):
		EventBus.telemetria_pistola_actualizada.disconnect(monitor.registrar_telemetria)
	if EventBus.gatillo_cambiado.is_connected(monitor.registrar_gatillo):
		EventBus.gatillo_cambiado.disconnect(monitor.registrar_gatillo)


func _process(_delta: float) -> void:
	reloj.text = FormatoUI.reloj(GestorSesion.tiempo_pintando_s)
	_refrescar()


func _refrescar() -> void:
	var comprobador := _tutorial.comprobador
	if comprobador == null:
		barra.mostrar(0.0, TemaIndustrial.ACENTO)
		avance.text = ""
		aviso.text = "Preparando el paso…"
		return
	var superado := comprobador.superado()
	boton_terminar.visible = not comprobador.se_supera_en_directo()
	barra.mostrar(comprobador.progreso(), TemaIndustrial.BIEN if superado else TemaIndustrial.ACENTO)
	avance.text = comprobador.texto_progreso()
	var texto := comprobador.aviso
	if texto.is_empty():
		texto = _primer_aviso()
	if _tutorial.pieza_cubierta and not superado and not comprobador.se_supera_en_directo():
		texto = "Has llegado al final de la pieza: si está toda cubierta, pulsa TERMINAR."
	aviso.text = texto
	var color := TemaIndustrial.TEXTO
	match comprobador.tono_aviso:
		ComprobadorPasoTutorial.TONO_BIEN:
			color = TemaIndustrial.BIEN
		ComprobadorPasoTutorial.TONO_MAL:
			color = TemaIndustrial.MAL
	aviso.add_theme_color_override("font_color", color)
	_refrescar_indicadores()


func _primer_aviso() -> String:
	var paso := _tutorial.paso_actual()
	if paso is PasoTutorialDistancia:
		return "Apunta a la pieza y busca el anillo verde."
	if paso is PasoTutorialPasada:
		return "Aprieta el gatillo fuera de la pieza, sigue la bola azul por la línea y suelta al salir."
	return "Empieza por la línea amarilla, de fuera a fuera de la pieza."


func _refrescar_indicadores() -> void:
	if not monitor.hay_lectura():
		_distancia.mostrar("—", MonitorEnVivo.SIN_DATO, "esperando a la pistola")
		_velocidad.mostrar("—", MonitorEnVivo.SIN_DATO)
		_angulo.mostrar("—", MonitorEnVivo.SIN_DATO)
		return
	if monitor.apunta_a_pieza:
		_distancia.mostrar(FormatoUI.centimetros(monitor.distancia_m, 0), monitor.estado_distancia())
		_angulo.mostrar(FormatoUI.grados(monitor.angulo_grados), monitor.estado_angulo())
	else:
		_distancia.mostrar("—", MonitorEnVivo.SIN_DATO, "no apuntas a la pieza")
		_angulo.mostrar("—", MonitorEnVivo.SIN_DATO)
	var c := monitor.criterios
	_velocidad.mostrar(FormatoUI.velocidad(monitor.velocidad_m_s), monitor.estado_velocidad(),
		"buena %s" % FormatoUI.velocidad(c.velocidad_correcta_m_s) if c != null and c.velocidad_correcta_m_s > 0.0 else "")
