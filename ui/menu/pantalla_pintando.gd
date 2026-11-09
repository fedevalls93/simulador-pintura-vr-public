class_name PantallaPintando
extends VBoxContainer
## Mientras se pinta: tiempo, botón de terminar y, en aprendizaje, las ayudas
## en directo (distancia, velocidad y ángulo con colores de semáforo) y el panel de
## cobertura (PanelCobertura: espesor frente al objetivo y defectos que aparecen).
## (Si la práctica se pausa, el aviso lo pone MenuSesion encima de la pantalla.)

## Las ayudas se refrescan como mucho estas veces por segundo: el ojo no lee más
## deprisa y así el panel no se redibuja entero en cada frame.
const REFRESCOS_POR_SEGUNDO := 15.0

var reloj: Label = null
var monitor: MonitorEnVivo = null
var _desde_refresco_s: float = 0.0
var _distancia: ComponentesUI.Indicador = null
var _velocidad: ComponentesUI.Indicador = null
var _angulo: ComponentesUI.Indicador = null
## Panel de cobertura en directo (null en examen o si está apagado en data/sesion/).
var cobertura: PanelCobertura = null


func _init() -> void:
	add_theme_constant_override("separation", 18)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cabecera := HBoxContainer.new()
	var titulos := VBoxContainer.new()
	titulos.add_theme_constant_override("separation", 0)
	titulos.add_child(ComponentesUI.etiqueta("%s · %s" % [GestorSesion.alumno.to_upper(), GestorSesion.pieza.nombre.to_upper()], "Rotulo"))
	titulos.add_child(ComponentesUI.etiqueta("Pintando", "Titulo"))
	cabecera.add_child(titulos)
	cabecera.add_child(ComponentesUI.expansor())
	var modo := ComponentesUI.chip(String(GestorSesion.modo), TemaIndustrial.ACENTO if GestorSesion.ayudas_visuales_activas() else TemaIndustrial.INFO)
	modo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecera.add_child(modo)
	reloj = ComponentesUI.etiqueta("00:00", "Enorme")
	reloj.add_theme_font_size_override("font_size", 96)
	cabecera.add_child(reloj)
	add_child(cabecera)

	if GestorSesion.ayudas_visuales_activas():
		var pieza := GestorSesion.pieza
		monitor = MonitorEnVivo.new(GestorSesion.criterios_practica(pieza) if pieza != null else null)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 16)
		fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_distancia = ComponentesUI.Indicador.new("Distancia", 76)
		_velocidad = ComponentesUI.Indicador.new("Velocidad", 76)
		_angulo = ComponentesUI.Indicador.new("Ángulo", 76)
		for indicador in [_distancia, _velocidad, _angulo]:
			indicador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fila.add_child(indicador)
		add_child(fila)
		if PanelCobertura.se_muestra():
			cobertura = PanelCobertura.new()
			add_child(ComponentesUI.tarjeta(cobertura))
		EventBus.telemetria_pistola_actualizada.connect(monitor.registrar_telemetria)
		EventBus.gatillo_cambiado.connect(monitor.registrar_gatillo)
		_refrescar_indicadores()
	else:
		var texto := ComponentesUI.etiqueta("Modo examen: sin ayudas. Pulsa TERMINAR cuando acabes.", "Subtitulo", true)
		texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
		texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(texto)

	var pie := HBoxContainer.new()
	var cancelar := ComponentesUI.boton("Cancelar intento", "BotonPeligro")
	cancelar.custom_minimum_size.x = 300.0
	cancelar.pressed.connect(func() -> void: GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA))
	pie.add_child(cancelar)
	pie.add_child(ComponentesUI.expansor())
	var terminar := ComponentesUI.boton("Terminar", "BotonPrimario", 96.0)
	terminar.custom_minimum_size.x = 380.0
	terminar.pressed.connect(func() -> void: GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA))
	pie.add_child(terminar)
	add_child(pie)


func _exit_tree() -> void:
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
			"máximo %s" % FormatoUI.grados(c.angulo_maximo_grados) if c != null else "")
	else:
		_distancia.mostrar("—", MonitorEnVivo.SIN_DATO, "no apuntas a la pieza")
		_angulo.mostrar("—", MonitorEnVivo.SIN_DATO)
	_velocidad.mostrar(FormatoUI.velocidad(monitor.velocidad_m_s), monitor.estado_velocidad(),
		"buena %s · óptimo %s" % [FormatoUI.velocidad(c.velocidad_correcta_m_s),
			FormatoUI.rango_velocidad(c.velocidad_optima_min_m_s, c.velocidad_optima_max_m_s)] \
			if c != null and c.velocidad_correcta_m_s > 0.0 else "")
