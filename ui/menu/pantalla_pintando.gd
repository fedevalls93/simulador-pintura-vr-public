class_name PantallaPintando
extends VBoxContainer
## Mientras se pinta: tiempo, botón de terminar y, en aprendizaje, las ayudas
## en directo (distancia, velocidad y ángulo con colores de semáforo) y el panel de
## cobertura (PanelCobertura: espesor frente al objetivo y defectos que aparecen).
## (Si la práctica se pausa, el aviso lo pone MenuSesion encima de la pantalla.)
## «Dejar secar» (también con un producto suelto): abre aquí mismo la lista de tiempos
## (PanelDejarSecar) en lugar de las ayudas; al confirmar, el tiempo salta y se vuelve a pintar.
## Con un sistema de pintado, además, la capa y la mano actuales y «Terminar capa».
## Ayuda de oreo (solo en aprendizaje): mientras la mano anterior siga húmeda, una línea avisa «espera X min
## antes de repasar» con el oreo del producto (GestorSesion.aviso_oreo()), en el pie, entre «Cancelar» y
## «Dejar secar» (el sitio que sobra: el panel no tiene alto de sobra y la línea no lo hace crecer).

## «10 min», «45 s», «2 h»: el hueco entre el número y su unidad.
static var _NUMERO_Y_UNIDAD := RegEx.create_from_string("(\\d) (s|min|h|días?) ")

## Las ayudas se refrescan como mucho estas veces por segundo: el ojo no lee más
## deprisa y así el panel no se redibuja entero en cada frame.
const REFRESCOS_POR_SEGUNDO := 15.0

var reloj: Label = null
## Sistema de pintado: «Capa 2 de 3 · … · mano 1 de 2» (null sin sistema).
var etiqueta_capa: Label = null
## «Rellenar» (solo si este intento pide la rutina): abre la mesa con el reloj en marcha para mezclar más pintura; al cerrarla, la mezcla
## nueva pasa al depósito de la pistola.
var boton_rellenar: Button = null
## Aviso mientras «Rellenar» tiene la mesa abierta: hay que ir al puesto de preparación (texto «aviso_relleno» de data/rutina/). Ocupa el sitio de
## la línea de oreo; null si este intento no pide la rutina.
var aviso_relleno: Label = null
## «Dejar secar»: abre o cierra el panel con la lista de tiempos.
var boton_secar: Button = null
var panel_secado: PanelDejarSecar = null
var boton_terminar: Button = null
## Ayuda de oreo (null en examen). Solo se ve mientras la mano anterior sigue húmeda.
var aviso_oreo: Label = null
## Lo que se ve mientras no se está eligiendo cuánto dejar secar (ayudas o aviso de examen).
var _vista_pintar: Array[Control] = []
var _tarjeta_secado: Control = null
var monitor: MonitorEnVivo = null
var _desde_refresco_s: float = 0.0
var _distancia: ComponentesUI.Indicador = null
var _velocidad: ComponentesUI.Indicador = null
var _angulo: ComponentesUI.Indicador = null
## Panel de cobertura en directo (null en examen o si está apagado en data/sesion/).
var cobertura: PanelCobertura = null


func _init() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cabecera := HBoxContainer.new()
	var titulos := VBoxContainer.new()
	titulos.add_theme_constant_override("separation", 0)
	titulos.add_child(ComponentesUI.etiqueta("%s · %s" % [GestorSesion.alumno.to_upper(), GestorSesion.pieza.nombre.to_upper()], "Rotulo"))
	# «Pintando» y, a su lado, la capa y la mano actuales (si hay un sistema): en una sola línea
	# para que el panel no crezca.
	var linea_titulo := HBoxContainer.new()
	linea_titulo.add_theme_constant_override("separation", 20)
	linea_titulo.add_child(ComponentesUI.etiqueta("Pintando", "Titulo"))
	if GestorSesion.sistema_en_marcha():
		etiqueta_capa = ComponentesUI.etiqueta("", "Subtitulo")
		etiqueta_capa.add_theme_color_override("font_color", TemaIndustrial.ACENTO)
		etiqueta_capa.size_flags_vertical = Control.SIZE_SHRINK_END
		linea_titulo.add_child(etiqueta_capa)
	titulos.add_child(linea_titulo)
	cabecera.add_child(titulos)
	cabecera.add_child(ComponentesUI.expansor())
	var modo := ComponentesUI.chip(String(GestorSesion.modo), TemaIndustrial.ACENTO if GestorSesion.ayudas_visuales_activas() else TemaIndustrial.INFO)
	modo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecera.add_child(modo)
	reloj = ComponentesUI.etiqueta("00:00", "Enorme")
	reloj.add_theme_font_size_override("font_size", 80)
	cabecera.add_child(reloj)
	add_child(cabecera)

	if GestorSesion.ayudas_visuales_activas():
		var pieza := GestorSesion.pieza
		monitor = MonitorEnVivo.new(GestorSesion.criterios_practica(pieza) if pieza != null else null)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 16)
		_distancia = ComponentesUI.Indicador.new("Distancia", 56, true)
		_velocidad = ComponentesUI.Indicador.new("Velocidad", 56, true)
		_angulo = ComponentesUI.Indicador.new("Ángulo", 56, true)
		for indicador in [_distancia, _velocidad, _angulo]:
			indicador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fila.add_child(indicador)
		add_child(fila)
		_vista_pintar.append(fila)
		if PanelCobertura.se_muestra():
			cobertura = PanelCobertura.new()
			var tarjeta := ComponentesUI.tarjeta(cobertura)
			tarjeta.theme_type_variation = "TarjetaCompacta"
			tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
			add_child(tarjeta)
			_vista_pintar.append(tarjeta)
		aviso_oreo = ComponentesUI.etiqueta("", "Secundario", true)
		aviso_oreo.name = "AvisoOreo"
		aviso_oreo.add_theme_color_override("font_color", TemaIndustrial.AVISO)
		aviso_oreo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aviso_oreo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		aviso_oreo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		aviso_oreo.custom_minimum_size.x = 0.0
		EventBus.telemetria_pistola_actualizada.connect(monitor.registrar_telemetria)
		EventBus.gatillo_cambiado.connect(monitor.registrar_gatillo)
		_refrescar_indicadores()
	else:
		var texto := ComponentesUI.etiqueta("Modo examen: sin ayudas. Pulsa TERMINAR cuando acabes.", "Subtitulo", true)
		texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
		texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(texto)
		_vista_pintar.append(texto)

	panel_secado = PanelDejarSecar.new()
	panel_secado.secado_hecho.connect(func(_s: float) -> void: mostrar_secado(false))
	_tarjeta_secado = ComponentesUI.tarjeta(panel_secado)
	_tarjeta_secado.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tarjeta_secado.visible = false
	add_child(_tarjeta_secado)

	var pie := HBoxContainer.new()
	var cancelar := ComponentesUI.boton("Cancelar intento", "BotonPeligro")
	# Con «Rellenar» en el pie, los botones se estrechan un poco para que la línea de oreo siga cabiendo en dos líneas.
	cancelar.custom_minimum_size.x = 250.0 if GestorSesion.puede_rellenar() else 300.0
	cancelar.pressed.connect(func() -> void: GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA))
	pie.add_child(cancelar)
	var zona_aviso := HBoxContainer.new()
	zona_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if aviso_oreo != null:
		zona_aviso.add_child(aviso_oreo)
	else:
		zona_aviso.add_child(ComponentesUI.expansor())
	pie.add_child(zona_aviso)
	if GestorSesion.puede_rellenar():
		aviso_relleno = ComponentesUI.etiqueta(GestorSesion.configuracion_rutina.texto("aviso_relleno"), "Secundario", true)
		aviso_relleno.name = "AvisoRelleno"
		aviso_relleno.add_theme_color_override("font_color", TemaIndustrial.AVISO)
		aviso_relleno.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aviso_relleno.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		aviso_relleno.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		aviso_relleno.custom_minimum_size.x = 0.0
		aviso_relleno.visible = false
		zona_aviso.add_child(aviso_relleno)
		boton_rellenar = ComponentesUI.boton("Rellenar", "", 96.0)
		boton_rellenar.custom_minimum_size.x = 170.0
		if GestorSesion.relleno_con_mesa():
			boton_rellenar.toggle_mode = true
			boton_rellenar.toggled.connect(_al_alternar_relleno)
		else:
			# Pintura ya preparada: «Rellenar» repone el depósito lleno al momento (sin ir a la mesa).
			boton_rellenar.pressed.connect(func() -> void: GestorSesion.reponer_deposito())
		pie.add_child(boton_rellenar)
	boton_secar = ComponentesUI.boton("Dejar secar", "", 96.0)
	boton_secar.custom_minimum_size.x = 220.0 if boton_rellenar != null else 280.0
	boton_secar.toggle_mode = true
	boton_secar.toggled.connect(mostrar_secado)
	pie.add_child(boton_secar)
	pie.add_child(ComponentesUI.separador_vertical(10.0))
	var terminar := ComponentesUI.boton("Terminar capa" if GestorSesion.sistema_en_marcha() else "Terminar", "BotonPrimario", 96.0)
	terminar.custom_minimum_size.x = 270.0 if boton_rellenar != null else 330.0
	terminar.pressed.connect(func() -> void: GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA))
	pie.add_child(terminar)
	boton_terminar = terminar
	add_child(pie)
	GestorSesion.sistema_cambiado.connect(_refrescar_capa)
	_refrescar_capa()
	_refrescar_aviso_oreo()


func _exit_tree() -> void:
	# Si el panel se va con el relleno abierto (fin del intento), la mesa se cierra sola (GestorSesion).
	if GestorSesion.sistema_cambiado.is_connected(_refrescar_capa):
		GestorSesion.sistema_cambiado.disconnect(_refrescar_capa)
	# El monitor es RefCounted: hay que soltar sus conexiones al EventBus a mano.
	if monitor != null:
		if EventBus.telemetria_pistola_actualizada.is_connected(monitor.registrar_telemetria):
			EventBus.telemetria_pistola_actualizada.disconnect(monitor.registrar_telemetria)
		if EventBus.gatillo_cambiado.is_connected(monitor.registrar_gatillo):
			EventBus.gatillo_cambiado.disconnect(monitor.registrar_gatillo)


func _process(delta: float) -> void:
	reloj.text = FormatoUI.reloj(GestorSesion.tiempo_pintando_s)
	_desde_refresco_s += delta
	if monitor != null and _desde_refresco_s >= 1.0 / REFRESCOS_POR_SEGUNDO:
		_desde_refresco_s = 0.0
		_refrescar_indicadores()
		_refrescar_aviso_oreo()



## «Rellenar» preparando en la mesa: abre la mesa (la pistola cuelga de su gancho, el reloj sigue) o, al cerrar, pasa la mezcla nueva al depósito. Mientras
## está abierta, un aviso dice que hay que ir al puesto de preparación de la pared (en el sitio de la línea de oreo).
func _al_alternar_relleno(abierto: bool) -> void:
	if abierto:
		if not GestorSesion.abrir_relleno():
			boton_rellenar.set_pressed_no_signal(false)
			return
		boton_rellenar.text = "Listo"
	else:
		GestorSesion.cerrar_relleno()
		boton_rellenar.text = "Rellenar"
	aviso_relleno.visible = abierto
	if aviso_oreo != null:
		aviso_oreo.visible = not abierto


## Abre (o cierra) «Dejar secar» en lugar de las ayudas.
func mostrar_secado(visible_: bool) -> void:
	boton_secar.set_pressed_no_signal(visible_)
	_tarjeta_secado.visible = visible_
	for control in _vista_pintar:
		control.visible = not visible_
	panel_secado.refrescar()
	_refrescar_aviso_oreo()


## La línea de la ayuda de oreo: dice algo mientras la mano anterior sigue húmeda.
func _refrescar_aviso_oreo() -> void:
	if aviso_oreo == null:
		return
	# El número y su unidad («10 min») no se parten en dos líneas.
	aviso_oreo.text = _NUMERO_Y_UNIDAD.sub(GestorSesion.aviso_oreo(), "$1\u00a0$2 ", true)


## Capa y mano actuales y si se puede dejar secar (cambian con GestorSesion.sistema_cambiado).
func _refrescar_capa() -> void:
	boton_secar.disabled = not GestorSesion.puede_dejar_secar() and not boton_secar.button_pressed
	if etiqueta_capa != null:
		etiqueta_capa.text = GestorSesion.texto_capa_y_mano()


func _refrescar_indicadores() -> void:
	if not monitor.hay_lectura():
		_distancia.mostrar("—", MonitorEnVivo.SIN_DATO, "esperando a la pistola")
		_velocidad.mostrar("—", MonitorEnVivo.SIN_DATO)
		_angulo.mostrar("—", MonitorEnVivo.SIN_DATO)
		return
	var c := monitor.criterios
	if monitor.apunta_a_pieza:
		_distancia.mostrar(FormatoUI.centimetros(monitor.distancia_m, 0), monitor.estado_distancia(),
			"óptimo %s" % FormatoUI.rango(c.distancia_optima_min_m * 100.0, c.distancia_optima_max_m * 100.0, 0, "cm") if c != null else "")
		_angulo.mostrar(FormatoUI.grados(monitor.angulo_grados), monitor.estado_angulo(),
			"máximo %s" % FormatoUI.grados(monitor.angulo_maximo_vigente_grados()) if c != null else "")
	else:
		_distancia.mostrar("—", MonitorEnVivo.SIN_DATO, "no apuntas a la pieza")
		_angulo.mostrar("—", MonitorEnVivo.SIN_DATO)
	_velocidad.mostrar(FormatoUI.velocidad(monitor.velocidad_m_s), monitor.estado_velocidad(),
		"buena %s · óptimo %s" % [FormatoUI.velocidad(c.velocidad_correcta_m_s),
			FormatoUI.rango_velocidad(c.velocidad_optima_min_m_s, c.velocidad_optima_max_m_s)] \
			if c != null and c.velocidad_correcta_m_s > 0.0 else "")
