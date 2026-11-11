class_name PantallaPintando
extends VBoxContainer
## Mientras se pinta: tiempo, botón de terminar y, en aprendizaje, las ayudas
## en directo (distancia, velocidad y ángulo con colores de semáforo) y el panel de
## cobertura (PanelCobertura: espesor frente al objetivo y defectos que aparecen).
## (Si la práctica se pausa, el aviso lo pone MenuSesion encima de la pantalla.)
## Con un sistema de pintado: la capa y la mano actuales, «Mano terminada» (empieza el reloj
## de oreo, que se ve aquí) y «Terminar capa».

## Las ayudas se refrescan como mucho estas veces por segundo: el ojo no lee más
## deprisa y así el panel no se redibuja entero en cada frame.
const REFRESCOS_POR_SEGUNDO := 15.0

var reloj: Label = null
## Sistema de pintado: «Capa 2 de 3 · … · mano 1 de 2» y el reloj de oreo (null sin sistema).
var etiqueta_capa: Label = null
var etiqueta_oreo: Label = null
var boton_mano: Button = null
var boton_terminar: Button = null
var _desde_oreo_s: float = 0.0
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
	if GestorSesion.sistema_en_marcha():
		etiqueta_capa = ComponentesUI.etiqueta("", "Subtitulo")
		etiqueta_capa.add_theme_color_override("font_color", TemaIndustrial.ACENTO)
		titulos.add_child(etiqueta_capa)
		etiqueta_oreo = ComponentesUI.etiqueta("", "Secundario")
		titulos.add_child(etiqueta_oreo)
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
	if GestorSesion.sistema_en_marcha():
		boton_mano = ComponentesUI.boton("Mano terminada", "", 96.0)
		boton_mano.custom_minimum_size.x = 300.0
		boton_mano.pressed.connect(func() -> void: GestorSesion.terminar_mano())
		pie.add_child(boton_mano)
		pie.add_child(ComponentesUI.separador_vertical(10.0))
	var terminar := ComponentesUI.boton("Terminar capa" if GestorSesion.sistema_en_marcha() else "Terminar", "BotonPrimario", 96.0)
	terminar.custom_minimum_size.x = 380.0
	terminar.pressed.connect(func() -> void: GestorSesion.terminar_sesion(GestorSesion.MOTIVO_COMPLETADA))
	pie.add_child(terminar)
	boton_terminar = terminar
	add_child(pie)
	if etiqueta_capa != null:
		GestorSesion.sistema_cambiado.connect(_refrescar_capa)
		_refrescar_capa()


func _exit_tree() -> void:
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
	if etiqueta_oreo != null:
		_desde_oreo_s += delta
		if _desde_oreo_s >= 0.25:
			_desde_oreo_s = 0.0
			_refrescar_oreo()
	_desde_refresco_s += delta
	if monitor != null and _desde_refresco_s >= 1.0 / REFRESCOS_POR_SEGUNDO:
		_desde_refresco_s = 0.0
		_refrescar_indicadores()



## Capa y mano actuales (cambian con GestorSesion.sistema_cambiado).
func _refrescar_capa() -> void:
	if etiqueta_capa == null:
		return
	etiqueta_capa.text = GestorSesion.texto_capa_y_mano()
	var practica := GestorSesion.practica_sistema
	boton_mano.disabled = practica == null or practica.oreando() or practica.manos_dadas(practica.indice_actual) == 0
	_refrescar_oreo()


## Reloj de oreo de la mano terminada: lo que falta para poder dar la siguiente.
func _refrescar_oreo() -> void:
	var espera := GestorSesion.espera_sistema()
	if str(espera.get("tipo", "")) != "oreo":
		etiqueta_oreo.text = ""
		return
	var restante := float(espera["restante_s"])
	etiqueta_oreo.text = ("Oreo: faltan %s para la mano siguiente%s" % [FormatoUI.reloj(restante),
		" (reloj ×%s)" % FormatoUI.decimal(GestorSesion.factor_reloj(), 0) if GestorSesion.factor_reloj() > 1.0 else ""]) \
		if restante > 0.0 else "Oreo cumplido: ya puedes dar la mano siguiente."
	etiqueta_oreo.add_theme_color_override("font_color", TemaIndustrial.AVISO if restante > 0.0 else TemaIndustrial.BIEN)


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
