class_name PantallaResultados
extends MarcoMenu
## Resultados en VR: nota, métricas clave con semáforo, recomendaciones, defectos
## y el mapa de espesor sobre la propia pieza (alternando con el acabado).
## Interfaz pública prevista en ui/README.md: mostrar(resultado).
##
## Repetición (replay/): si la escena tiene un nodo Repeticion, el botón
## "Repetición" y cada defecto la abren (el defecto, en el momento en que se
## produjo) y mientras está abierta esta pantalla enseña sus controles.
##
## Navegación (MarcoMenu): Atrás cierra la repetición si hay una abierta; si no, vuelve
## a la preparación (pieza, producto y equipo siguen elegidos). Aceptar: Siguiente alumno.
## Con la preparación en la mesa (un producto suelto), «Repetir» son dos botones: «Repetir con la misma mezcla» y «Rehacer la mezcla»
## (GestorSesion.ofrece_misma_mezcla()); junto a la rutina, el aviso de lo que pasará con la pistola (o por qué no se puede).
## Arriba a la derecha, qué se ve en la pieza (Acabado / Espesor) y la Repetición.

const MAX_RECOMENDACIONES := 3
## Descuentos de la nota que se enseñan (los mayores; todos van en el informe).
const MAX_DESCUENTOS := 5
## Defectos que se enseñan como botón (los primeros; todos van en el informe).
const MAX_DEFECTOS := 4
## Colores de la leyenda: los del mapa de calor que pinta evaluation/ sobre la
## pieza (evaluation/mapa_calor.gd): azul = falta, gris claro = bien, rojo = sobra.
## tests/test_monitor_y_recomendaciones.gd comprueba que siguen coincidiendo.
const COLOR_LEYENDA_FALTA := Color("#2a78d6")
const COLOR_LEYENDA_BIEN := Color("#e9e8e3")
const COLOR_LEYENDA_SOBRA := Color("#e34948")

var nota: Label = null
var boton_acabado: Button = null
var boton_espesor: Button = null
var boton_repetir: Button = null
## Con la mesa: «Repetir con la misma mezcla» y «Rehacer la mezcla» (en lugar de «Repetir»), y el aviso de la misma mezcla.
var boton_misma_mezcla: Button = null
var boton_rehacer_mezcla: Button = null
var etiqueta_misma_mezcla: Label = null
## «Siguiente alumno»: lo más habitual en clase. Con práctica rápida el siguiente
## solo escribe su nombre (misma pieza, producto y modo).
var boton_siguiente_alumno: Button = null
var recomendaciones: PackedStringArray = PackedStringArray()
## Abre la repetición de la práctica desde el principio (oculto si no hay repetición).
var boton_repeticion: Button = null
## Un botón por defecto del resultado (mismo orden y número que el informe): lleva al
## momento de la repetición en que se produjo.
var botones_defecto: Array[Button] = []
## Controles de la repetición, en lugar de los resultados mientras hay una abierta.
var panel_repeticion: PanelRepeticion = null

## Línea del resumen de ahorro frente a pintar de verdad (null si no hay resultado).
var etiqueta_ahorro: Label = null
## «Limpiar la pistola» (lo que se hace en el taller al terminar) y su aviso, si se pidió la rutina física.
var boton_limpiar_pistola: Button = null
var etiqueta_pistola: Label = null
## «Antes de pintar»: una línea por paso de la rutina de preparación (null si no se pidió la rutina).
var etiqueta_rutina: Label = null
## Los descuentos mayores de la nota con su motivo.
var etiqueta_descuentos: Label = null

var _menu: MenuSesion = null
var _cuerpo: Control = null
var _rotulo_vista: Label = null
## Lo que falta por construir de la pantalla (un trozo por frame; ver mostrar()).
var _construccion: TrabajoRepartido = null
var _pendientes: Array[Callable] = []
var _repeticion: Repeticion = null
var _resultado: ResultadoEvaluacion = null


func _init(menu: MenuSesion = null) -> void:
	super("Resultados")
	_menu = menu
	_repeticion = Repeticion.buscar(Engine.get_main_loop() as SceneTree)
	_cuerpo = VBoxContainer.new()
	_cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(_cuerpo)
	if _repeticion != null:
		panel_repeticion = PanelRepeticion.new(_repeticion, "Volver a resultados")
		panel_repeticion.visible = false
		contenido.add_child(panel_repeticion)
		_repeticion.abierta.connect(_al_abrir_repeticion)
		_repeticion.cerrada.connect(_al_cerrar_repeticion)
	_crear_pie()
	GestorSesion.vista_pieza_cambiada.connect(_al_cambiar_vista)
	mostrar(GestorSesion.ultimo_resultado)
	if _repeticion != null and _repeticion.esta_abierta():
		_al_abrir_repeticion(_repeticion.grabacion)


## Rellena la pantalla con un resultado (null = no hubo evaluación).
## Para no parar las gafas al salir la nota, la pantalla se construye en trozos, uno
## por frame: primero la nota y los botones; en los frames siguientes las cifras y los
## consejos y defectos (completar_construccion() lo acaba ya, p. ej. en los tests).
func mostrar(resultado: ResultadoEvaluacion) -> void:
	if _construccion != null:
		_construccion.cancelar()
		_construccion = null
	_pendientes.clear()
	for hijo in _cuerpo.get_children():
		_cuerpo.remove_child(hijo)
		hijo.queue_free()
	_resultado = resultado
	botones_defecto.clear()
	boton_repeticion.disabled = _repeticion == null or not _repeticion.hay_grabacion_de(resultado)
	_actualizar_botones_repetir()
	if resultado == null:
		_mostrar_sin_resultado()
	else:
		_mostrar_resultado(resultado)
	_al_cambiar_vista(GestorSesion.vista_pieza)
	if not _pendientes.is_empty():
		_construccion = TrabajoRepartido.new("menú: resultados (por partes)", _pendientes.size(),
				func(i: int) -> void: _pendientes[i].call(), 1000.0)
		_construccion.maximo_pasos_por_frame = 1
		_construccion.terminado.connect(func() -> void: _construccion = null)
		_construccion.iniciar()


## Termina ya lo que falte por construir (tests y capturas).
func completar_construccion() -> void:
	if _construccion != null:
		_construccion.completar_ya()


## true mientras quedan trozos de la pantalla por construir.
func construyendo() -> bool:
	return _construccion != null and not _construccion.esta_terminado()


func _exit_tree() -> void:
	if _construccion != null:
		_construccion.cancelar()
		_construccion = null
	if GestorSesion.rutina_cambiada.is_connected(_refrescar_limpiar_pistola):
		GestorSesion.rutina_cambiada.disconnect(_refrescar_limpiar_pistola)


func _mostrar_sin_resultado() -> void:
	nota = null
	_cuerpo.add_child(ComponentesUI.etiqueta("RESULTADOS", "Rotulo"))
	_cuerpo.add_child(ComponentesUI.etiqueta("No hay nota para este intento", "Titulo"))
	_cuerpo.add_child(ComponentesUI.etiqueta(
		"El módulo de evaluación no ha respondido a tiempo. El intento queda en el historial sin nota. Puedes repetir o volver al menú.",
		"Subtitulo", true))
	boton_espesor.disabled = true


func _mostrar_resultado(r: ResultadoEvaluacion) -> void:
	var pieza := GestorSesion.pieza
	var producto := GestorSesion.producto
	# Los criterios con las tolerancias del nivel de dificultad de la práctica.
	var criterios := GestorSesion.criterios_practica(pieza) if pieza != null else null
	var completo := r as ResultadoEvaluacionCompleto
	if criterios != null and completo != null and completo.velocidad_correcta_m_s > 0.0:
		# La velocidad correcta con el equipo con que se pintó (no el que haya ahora en la pistola).
		criterios = criterios.duplicate(true) as CriteriosEvaluacion
		criterios.velocidad_correcta_m_s = completo.velocidad_correcta_m_s
		criterios.velocidad_tolerancia_pct = completo.velocidad_tolerancia_pct
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cuerpo.add_child(fila)

	# Columna 1: nota y apartados.
	var columna_nota := VBoxContainer.new()
	columna_nota.custom_minimum_size.x = 250.0
	columna_nota.add_theme_constant_override("separation", 4)
	var dificultad := completo.dificultad_nombre if completo != null else ""
	var capa_fina := completo != null and completo.tipo_mano == CriteriosEvaluacion.MANO_CAPA_FINA
	columna_nota.add_child(ComponentesUI.etiqueta("NOTA · %s%s%s" % [String(GestorSesion.modo).to_upper(),
			" · " + dificultad.to_upper() if not dificultad.is_empty() else "", " · CAPA FINA" if capa_fina else ""], "Rotulo"))
	var fila_nota := HBoxContainer.new()
	fila_nota.add_theme_constant_override("separation", 6)
	var fraccion := r.nota / r.nota_maxima if r.nota_maxima > 0.0 else 0.0
	nota = ComponentesUI.etiqueta(FormatoUI.decimal(r.nota, 1), "Enorme")
	nota.add_theme_font_size_override("font_size", 112)
	nota.add_theme_color_override("font_color", color_nota(fraccion))
	fila_nota.add_child(nota)
	var maximo := ComponentesUI.etiqueta("/ %s" % FormatoUI.decimal(r.nota_maxima, 0), "Subtitulo")
	maximo.size_flags_vertical = Control.SIZE_SHRINK_END
	maximo.add_theme_color_override("font_color", TemaIndustrial.TEXTO_SECUNDARIO)
	fila_nota.add_child(maximo)
	columna_nota.add_child(fila_nota)
	for clave in ["espesor", "uniformidad", "tecnica", "eficiencia", "defectos"]:
		var barra := ComponentesUI.BarraParcial.new(_nombre_apartado(clave))
		var valor := float(r.puntuaciones_parciales.get(clave, 0.0))
		barra.mostrar(valor, color_nota(valor))
		columna_nota.add_child(barra)
	columna_nota.add_child(ComponentesUI.expansor())
	columna_nota.add_child(ComponentesUI.etiqueta("ESPESOR EN LA PIEZA", "Rotulo"))
	var leyenda := HBoxContainer.new()
	leyenda.add_theme_constant_override("separation", 8)
	for par in [[COLOR_LEYENDA_FALTA, "falta"], [COLOR_LEYENDA_BIEN, "bien"], [COLOR_LEYENDA_SOBRA, "sobra"]]:
		leyenda.add_child(ComponentesUI.muestra_color(par[0], 18.0))
		leyenda.add_child(ComponentesUI.etiqueta(par[1], "Secundario"))
	columna_nota.add_child(leyenda)
	var tarjeta_nota := ComponentesUI.tarjeta(columna_nota)
	tarjeta_nota.theme_type_variation = "TarjetaCompacta"
	fila.add_child(tarjeta_nota)

	# Columna 2: métricas clave, leyenda del mapa y consejos.
	var derecha := VBoxContainer.new()
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	derecha.add_theme_constant_override("separation", 10)
	fila.add_child(derecha)
	# Debajo de las cifras, dos columnas: consejos | dónde se perdieron los puntos y defectos.
	# Con el panel ancho todo se ve a la vez, sin desplazar.
	var abajo := HBoxContainer.new()
	abajo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	abajo.add_theme_constant_override("separation", 14)
	derecha.add_child(abajo)
	var consejos_col := VBoxContainer.new()
	consejos_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abajo.add_child(consejos_col)
	var perdidas_col := VBoxContainer.new()
	perdidas_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abajo.add_child(perdidas_col)
	boton_espesor.disabled = r.mapa_calor == null
	_pendientes.append(func() -> void: _construir_cifras(derecha, r, criterios, pieza, producto))
	_pendientes.append(func() -> void: _construir_consejos(consejos_col, r, criterios, pieza, producto))
	_pendientes.append(func() -> void: _construir_perdidas(perdidas_col, r))


## El aviso «pistola sin limpiar» y el botón «Limpiar la pistola»: al terminar, el alumno limpia la pistola (no cambia la nota ni el informe).
func _anadir_limpiar_pistola(contenedor: VBoxContainer) -> void:
	etiqueta_pistola = ComponentesUI.etiqueta("", "Secundario", true)
	etiqueta_pistola.name = "AvisoPistola"
	contenedor.add_child(etiqueta_pistola)
	boton_limpiar_pistola = ComponentesUI.boton("Limpiar la pistola", "Opcion", 64.0)
	boton_limpiar_pistola.name = "LimpiarPistola"
	boton_limpiar_pistola.pressed.connect(func() -> void: GestorSesion.limpiar_pistola_al_terminar())
	contenedor.add_child(boton_limpiar_pistola)
	if not GestorSesion.rutina_cambiada.is_connected(_refrescar_limpiar_pistola):
		GestorSesion.rutina_cambiada.connect(_refrescar_limpiar_pistola)
	_refrescar_limpiar_pistola()


## «Repetir» o, con la mesa, «Repetir con la misma mezcla» (desactivado si no hay mezcla o ha caducado) y «Rehacer la mezcla».
func _actualizar_botones_repetir() -> void:
	var dos := GestorSesion.ofrece_misma_mezcla()
	boton_repetir.visible = not dos
	boton_misma_mezcla.visible = dos
	boton_rehacer_mezcla.visible = dos
	boton_misma_mezcla.disabled = not GestorSesion.puede_repetir_misma_mezcla()
	if etiqueta_misma_mezcla != null and is_instance_valid(etiqueta_misma_mezcla):
		etiqueta_misma_mezcla.text = GestorSesion.aviso_misma_mezcla()
		etiqueta_misma_mezcla.visible = dos and not etiqueta_misma_mezcla.text.is_empty()
		var aviso := not GestorSesion.puede_repetir_misma_mezcla() or not GestorSesion.estado_rutina_actual().falta_en_pistola().is_empty() \
				if dos else false
		etiqueta_misma_mezcla.add_theme_color_override("font_color", TemaIndustrial.AVISO if aviso else TemaIndustrial.TEXTO_SECUNDARIO)


func _refrescar_limpiar_pistola() -> void:
	if boton_limpiar_pistola == null or not is_instance_valid(boton_limpiar_pistola):
		return
	var limpiada := GestorSesion.pistola_limpiada_al_terminar()
	boton_limpiar_pistola.disabled = not GestorSesion.puede_limpiar_pistola()
	etiqueta_pistola.text = "✓ Pistola limpiada." if limpiada \
			else "Pistola sin limpiar: en el taller, la siguiente pintura saldría con motas (no resta nota)."
	etiqueta_pistola.add_theme_color_override("font_color", TemaIndustrial.BIEN if limpiada else TemaIndustrial.AVISO)


func _construir_cifras(derecha: VBoxContainer, r: ResultadoEvaluacion, criterios: CriteriosEvaluacion,
		pieza: FichaPieza, producto: FichaProducto) -> void:
	var rejilla := GridContainer.new()
	rejilla.columns = 4
	rejilla.add_theme_constant_override("h_separation", 12)
	rejilla.add_theme_constant_override("v_separation", 10)
	for indicador in _indicadores(r, criterios, pieza, producto):
		indicador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rejilla.add_child(indicador)
	derecha.add_child(rejilla)
	derecha.move_child(rejilla, 0)


## Tercera columna: dónde se han perdido los puntos, los defectos y el ahorro.
func _construir_perdidas(columna: VBoxContainer, r: ResultadoEvaluacion) -> void:
	var consejos := VBoxContainer.new()
	consejos.add_theme_constant_override("separation", 8)
	var completo := r as ResultadoEvaluacionCompleto
	if completo != null and not completo.descuentos.is_empty():
		consejos.add_child(ComponentesUI.etiqueta("DÓNDE SE HAN PERDIDO LOS PUNTOS", "Rotulo"))
		etiqueta_descuentos = ComponentesUI.etiqueta(texto_descuentos(completo.descuentos, MAX_DESCUENTOS), "Secundario", true)
		consejos.add_child(etiqueta_descuentos)
	_anadir_defectos(consejos, r)
	if completo != null and not completo.rutina_lineas.is_empty():
		consejos.add_child(ComponentesUI.etiqueta("ANTES DE PINTAR", "Rotulo"))
		etiqueta_rutina = ComponentesUI.etiqueta("\n".join(completo.rutina_lineas), "Secundario", true)
		consejos.add_child(etiqueta_rutina)
		_anadir_limpiar_pistola(consejos)
		etiqueta_misma_mezcla = ComponentesUI.etiqueta("", "Secundario", true)
		etiqueta_misma_mezcla.name = "AvisoMismaMezcla"
		consejos.add_child(etiqueta_misma_mezcla)
		_actualizar_botones_repetir()
	if completo != null and not completo.ahorro.is_empty():
		consejos.add_child(ComponentesUI.etiqueta("AHORRO FRENTE A PINTAR DE VERDAD", "Rotulo"))
		etiqueta_ahorro = ComponentesUI.etiqueta(texto_ahorro(completo.ahorro), "Secundario", true)
		etiqueta_ahorro.add_theme_color_override("font_color", TemaIndustrial.BIEN)
		consejos.add_child(etiqueta_ahorro)
	if consejos.get_child_count() == 0:
		consejos.add_child(ComponentesUI.etiqueta("SIN DEFECTOS NI DESCUENTOS", "Rotulo"))
		consejos.add_child(ComponentesUI.etiqueta("Nada que corregir en esta práctica.", "Secundario", true))
	var desplazable := ListaCompleta.new()
	consejos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazable.add_child(consejos)
	var tarjeta := ComponentesUI.tarjeta(desplazable)
	tarjeta.theme_type_variation = "TarjetaCompacta"
	tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(tarjeta)


func _construir_consejos(derecha: VBoxContainer, r: ResultadoEvaluacion, criterios: CriteriosEvaluacion,
		pieza: FichaPieza, producto: FichaProducto) -> void:
	var consejos := VBoxContainer.new()
	consejos.add_theme_constant_override("separation", 8)
	if not r.motivo_tope_nota.is_empty():
		# Por qué la nota es más baja de lo que dicen los apartados (zona crítica sin cubrir).
		consejos.add_child(ComponentesUI.etiqueta("NOTA LIMITADA", "Rotulo"))
		var tope := ComponentesUI.etiqueta(r.motivo_tope_nota, "Secundario", true)
		tope.add_theme_color_override("font_color", TemaIndustrial.AVISO)
		consejos.add_child(tope)
	var completo := r as ResultadoEvaluacionCompleto
	if completo != null and int(completo.chorreras.get("numero", 0)) > 0:
		var chorreras := ComponentesUI.etiqueta(texto_chorreras(completo.chorreras), "Secundario", true)
		chorreras.add_theme_color_override("font_color", TemaIndustrial.MAL)
		consejos.add_child(chorreras)
	if completo != null:
		var equipo := texto_equipo(completo.equipo)
		if not equipo.is_empty():
			var aviso := ComponentesUI.etiqueta(equipo, "Secundario", true)
			aviso.add_theme_color_override("font_color", TemaIndustrial.AVISO)
			consejos.add_child(aviso)
		if not completo.aviso_tipo_mano.is_empty():
			var aviso_mano := ComponentesUI.etiqueta(completo.aviso_tipo_mano, "Secundario", true)
			aviso_mano.add_theme_color_override("font_color", TemaIndustrial.AVISO)
			consejos.add_child(aviso_mano)
	consejos.add_child(ComponentesUI.etiqueta("PARA MEJORAR", "Rotulo"))
	# Los consejos los decide evaluation/ (los fallos que más nota han costado); si
	# el resultado no los trae, se sacan de sus métricas.
	if not r.recomendaciones.is_empty():
		recomendaciones = r.recomendaciones.slice(0, MAX_RECOMENDACIONES)
	else:
		recomendaciones = Recomendaciones.principales(r, criterios, pieza, producto, MAX_RECOMENDACIONES)
	for k in recomendaciones.size():
		var linea := HBoxContainer.new()
		linea.add_theme_constant_override("separation", 12)
		var numero := ComponentesUI.etiqueta(str(k + 1), "Subtitulo")
		numero.add_theme_color_override("font_color", TemaIndustrial.ACENTO)
		numero.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		linea.add_child(numero)
		var texto := ComponentesUI.etiqueta(recomendaciones[k], "Secundario", true)
		texto.add_theme_color_override("font_color", TemaIndustrial.TEXTO)
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linea.add_child(texto)
		consejos.add_child(linea)
	# Con desplazamiento: un consejo muy largo no empuja los botones fuera del panel.
	var desplazable := ListaCompleta.new()
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	consejos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazable.add_child(consejos)
	var tarjeta := ComponentesUI.tarjeta(desplazable)
	tarjeta.theme_type_variation = "TarjetaCompacta"
	tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	derecha.add_child(tarjeta)


## Defectos con el número del informe. Si hay repetición, cada uno lleva al momento
## en que se produjo (si se sabe).
func _anadir_defectos(contenedor: VBoxContainer, r: ResultadoEvaluacion) -> void:
	if r.defectos.is_empty():
		return
	var hay_repeticion := not boton_repeticion.disabled
	contenedor.add_child(ComponentesUI.etiqueta(
		"DEFECTOS · PULSA UNO PARA VERLO EN LA REPETICIÓN" if hay_repeticion else "DEFECTOS", "Rotulo"))
	for k in mini(r.defectos.size(), MAX_DEFECTOS):
		var defecto: Dictionary = r.defectos[k]
		var tipo := str(defecto.get("tipo", ""))
		var momento := float(defecto.get("momento_s", -1.0))
		var titulo := "%d · %s" % [k + 1, DetectorDefectos.NOMBRES.get(tipo, tipo.capitalize())]
		if momento >= 0.0:
			titulo += " · %s" % FormatoUI.reloj(momento)
		var boton := ComponentesUI.opcion(titulo, str(defecto.get("descripcion", defecto.get("causa", ""))))
		boton.toggle_mode = false
		boton.name = "Defecto%d" % (k + 1)
		boton.disabled = not hay_repeticion or momento < 0.0
		boton.pressed.connect(_ir_a_defecto.bind(k))
		botones_defecto.append(boton)
		contenedor.add_child(boton)
	if r.defectos.size() > MAX_DEFECTOS:
		contenedor.add_child(ComponentesUI.etiqueta("y %d más, con su causa, en el informe." % (r.defectos.size() - MAX_DEFECTOS), "Secundario", true))


func _indicadores(r: ResultadoEvaluacion, c: CriteriosEvaluacion, pieza: FichaPieza, producto: FichaProducto) -> Array[ComponentesUI.Indicador]:
	var lista: Array[ComponentesUI.Indicador] = []
	var espesor := ComponentesUI.Indicador.new("Espesor medio", 30, true)
	var completo := r as ResultadoEvaluacionCompleto
	if completo != null and completo.espesor_tolerancia_max_um > 0.0:
		# La tolerancia con la que se ha evaluado (la del nivel de dificultad).
		var minimo := completo.espesor_tolerancia_min_um
		var maximo := completo.espesor_tolerancia_max_um
		espesor.mostrar("%s µm" % FormatoUI.decimal(r.espesor_medio_um, 1),
			MonitorEnVivo.clasificar(r.espesor_medio_um, minimo, maximo, minimo, maximo),
			FormatoUI.rango(minimo, maximo, 0, "µm"))
	elif pieza != null and producto != null:
		var minimo := pieza.minimo_seco_um(producto)
		var maximo := pieza.maximo_seco_um(producto)
		espesor.mostrar("%s µm" % FormatoUI.decimal(r.espesor_medio_um, 1),
			MonitorEnVivo.clasificar(r.espesor_medio_um, minimo, maximo, minimo, maximo),
			FormatoUI.rango(minimo, maximo, 0, "µm"))
	else:
		espesor.mostrar(FormatoUI.micras(r.espesor_medio_um))
	lista.append(espesor)
	var tolerancia := ComponentesUI.Indicador.new("En tolerancia", 30, true)
	tolerancia.mostrar(FormatoUI.porcentaje(r.porcentaje_en_tolerancia), MonitorEnVivo.SIN_DATO,
		"± %s" % FormatoUI.micras(r.espesor_desviacion_um))
	lista.append(tolerancia)
	var cobertura := ComponentesUI.Indicador.new("Falta de cubrición", 30, true)
	cobertura.mostrar(FormatoUI.porcentaje(r.porcentaje_sin_cubrir, 1), MonitorEnVivo.SIN_DATO,
		"exceso %s" % FormatoUI.porcentaje(r.porcentaje_sobrecargado, 1))
	lista.append(cobertura)
	var distancia := ComponentesUI.Indicador.new("Distancia media", 30, true)
	var velocidad := ComponentesUI.Indicador.new("Velocidad media", 30, true)
	var angulo := ComponentesUI.Indicador.new("Ángulo medio", 30, true)
	if c != null:
		distancia.mostrar(FormatoUI.centimetros(r.distancia_media_m),
			MonitorEnVivo.clasificar(r.distancia_media_m, c.distancia_optima_min_m, c.distancia_optima_max_m, c.distancia_aceptable_min_m, c.distancia_aceptable_max_m),
			"± %s" % FormatoUI.centimetros(r.distancia_desviacion_m))
		velocidad.mostrar(FormatoUI.velocidad(r.velocidad_media_m_s),
			MonitorEnVivo.clasificar(r.velocidad_media_m_s, c.velocidad_optima_min_m_s, c.velocidad_optima_max_m_s, c.velocidad_optima_min_m_s, c.velocidad_optima_max_m_s),
			"buena %s · óptimo %s" % [FormatoUI.velocidad(c.velocidad_correcta_m_s),
				FormatoUI.rango_velocidad(c.velocidad_optima_min_m_s, c.velocidad_optima_max_m_s)])
		angulo.mostrar(FormatoUI.grados(r.angulo_medio_grados),
			MonitorEnVivo.clasificar(r.angulo_medio_grados, 0.0, c.angulo_maximo_grados, 0.0, c.angulo_maximo_grados),
			"máximo %s" % FormatoUI.grados(c.angulo_maximo_grados))
	else:
		distancia.mostrar(FormatoUI.centimetros(r.distancia_media_m))
		velocidad.mostrar(FormatoUI.velocidad(r.velocidad_media_m_s))
		angulo.mostrar(FormatoUI.grados(r.angulo_medio_grados))
	lista.append_array([distancia, velocidad, angulo])
	var eficiencia := ComponentesUI.Indicador.new("Eficiencia", 30, true)
	eficiencia.mostrar(FormatoUI.porcentaje(r.eficiencia_transferencia * 100.0), MonitorEnVivo.SIN_DATO,
		"gastado %s" % FormatoUI.mililitros(r.pintura_emitida_ml))
	lista.append(eficiencia)
	var gatillo := ComponentesUI.Indicador.new("Gatillo en pieza", 30, true)
	var veces := r.arranques_sobre_pieza + r.paradas_sobre_pieza
	gatillo.mostrar(str(veces), MonitorEnVivo.OPTIMO if veces == 0 else MonitorEnVivo.FUERA,
		"%d inicio · %d final" % [r.arranques_sobre_pieza, r.paradas_sobre_pieza])
	lista.append(gatillo)
	return lista


func _crear_pie() -> void:
	var grupo := ButtonGroup.new()
	var alto_vista := 60.0
	var rotulo_vista := ComponentesUI.etiqueta("EN LA PIEZA", "Rotulo")
	rotulo_vista.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra_titulo.add_child(rotulo_vista)
	boton_acabado = ComponentesUI.boton("Acabado", "Opcion", alto_vista)
	boton_acabado.toggle_mode = true
	boton_acabado.button_group = grupo
	boton_acabado.custom_minimum_size.x = 150.0
	boton_acabado.pressed.connect(func() -> void: GestorSesion.establecer_vista_pieza(GestorSesion.VISTA_ACABADO, true))
	boton_espesor = ComponentesUI.boton("Espesor", "Opcion", alto_vista)
	boton_espesor.toggle_mode = true
	boton_espesor.button_group = grupo
	boton_espesor.custom_minimum_size.x = 150.0
	boton_espesor.pressed.connect(func() -> void: GestorSesion.establecer_vista_pieza(GestorSesion.VISTA_ESPESOR, true))
	barra_titulo.add_child(boton_acabado)
	barra_titulo.add_child(boton_espesor)
	boton_repeticion = ComponentesUI.boton("Repetición", "Opcion", alto_vista)
	boton_repeticion.custom_minimum_size.x = 190.0
	boton_repeticion.visible = _repeticion != null
	boton_repeticion.pressed.connect(func() -> void: _repeticion.abrir_resultado(_resultado))
	barra_titulo.add_child(boton_repeticion)
	_rotulo_vista = rotulo_vista

	var cambiar := ComponentesUI.boton("Cambiar pieza", "", MarcoMenu.ALTO_PIE)
	cambiar.custom_minimum_size.x = 230.0
	cambiar.pressed.connect(_cambiar_pieza)
	boton_repetir = ComponentesUI.boton("Repetir", "", MarcoMenu.ALTO_PIE)
	boton_repetir.custom_minimum_size.x = 160.0
	boton_repetir.pressed.connect(func() -> void: GestorSesion.repetir())
	var textos := GestorSesion.configuracion_rutina
	boton_misma_mezcla = ComponentesUI.boton(textos.texto("boton_misma_mezcla") if textos != null else "", "", MarcoMenu.ALTO_PIE)
	boton_misma_mezcla.name = "RepetirMismaMezcla"
	# En dos líneas: con «Cambiar pieza», «Rehacer la mezcla» y «Siguiente alumno», el pie cabe en el panel.
	boton_misma_mezcla.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boton_misma_mezcla.custom_minimum_size.x = 250.0
	boton_misma_mezcla.pressed.connect(func() -> void: GestorSesion.repetir_misma_mezcla())
	boton_rehacer_mezcla = ComponentesUI.boton(textos.texto("boton_rehacer_mezcla") if textos != null else "", "", MarcoMenu.ALTO_PIE)
	boton_rehacer_mezcla.name = "RehacerMezcla"
	boton_rehacer_mezcla.pressed.connect(func() -> void: GestorSesion.repetir())
	pie_centro.add_child(cambiar)
	pie_centro.add_child(boton_repetir)
	pie_centro.add_child(boton_misma_mezcla)
	pie_centro.add_child(boton_rehacer_mezcla)
	poner_atras(_atras)
	poner_aceptar(func() -> void: GestorSesion.siguiente_alumno(), "Siguiente alumno")
	boton_siguiente_alumno = boton_aceptar
	boton_siguiente_alumno.custom_minimum_size.x = 280.0


## Atrás: cierra la repetición o vuelve al resumen del asistente (sin perder lo elegido).
func _atras() -> void:
	if _repeticion != null and _repeticion.esta_abierta():
		_repeticion.cerrar()
		return
	if _menu != null:
		_menu.paso = MenuSesion.PASO_RESUMEN
	GestorSesion.volver_al_menu()


func _cambiar_pieza() -> void:
	if _menu != null:
		_menu.paso = MenuSesion.PASO_PIEZA
	GestorSesion.volver_al_menu()


func _ir_a_defecto(k: int) -> void:
	if _repeticion != null:
		_repeticion.abrir_resultado(_resultado, k)


## Mientras hay una repetición abierta, sus controles ocupan el sitio de los resultados.
func _al_abrir_repeticion(_grabacion: GrabacionRepeticion) -> void:
	_cuerpo.visible = false
	panel_repeticion.visible = true
	for control: Control in [boton_acabado, boton_espesor, boton_repeticion, _rotulo_vista]:
		control.visible = false


func _al_cerrar_repeticion() -> void:
	_cuerpo.visible = true
	panel_repeticion.visible = false
	for control: Control in [boton_acabado, boton_espesor, _rotulo_vista]:
		control.visible = true
	boton_repeticion.visible = _repeticion != null


func _al_cambiar_vista(vista: StringName) -> void:
	boton_acabado.set_pressed_no_signal(vista == GestorSesion.VISTA_ACABADO)
	boton_espesor.set_pressed_no_signal(vista == GestorSesion.VISTA_ESPESOR)


## "2 chorreras (la más larga, 1,8 cm): −0,9 puntos".
## «−1,2 técnica (velocidad): solo el 40 % del tiempo…», una línea por descuento (los
## "maximo" mayores; ResultadoEvaluacionCompleto.descuentos ya viene ordenado).
static func texto_descuentos(descuentos: Array[Dictionary], maximo: int) -> String:
	var lineas := PackedStringArray()
	for d: Dictionary in descuentos.slice(0, maximo):
		var que := str(ExportadorInforme.NOMBRES_APARTADOS.get(str(d["apartado"]), str(d["apartado"])))
		var parte := str(d.get("parte", ""))
		if not parte.is_empty():
			que += " (%s)" % str(ExportadorInforme.NOMBRES_APARTADOS.get(parte, DetectorDefectos.NOMBRES.get(parte, parte))).to_lower()
		lineas.append("−%s %s: %s" % [FormatoUI.decimal(float(d["puntos"]), 1), que, str(d["motivo"])])
	return "\n".join(lineas)


static func texto_chorreras(chorreras: Dictionary) -> String:
	var n := int(chorreras.get("numero", 0))
	if n <= 0:
		return ""
	return "%d %s (%scae %s cm): −%s puntos" % [n, "descuelgue con caída" if n == 1 else "descuelgues con caída",
			"" if n == 1 else "el más largo ", FormatoUI.decimal(float(chorreras.get("longitud_maxima_m", 0.0)) * 100.0, 1),
			FormatoUI.decimal(float(chorreras.get("puntos", 0.0)), 1)]


## Avisos del equipo (boquilla o presión que no son las del producto); vacío si estaba bien.
static func texto_equipo(equipo: Dictionary) -> String:
	var partes := PackedStringArray()
	if not bool(equipo.get("boquilla_adecuada", true)):
		partes.append("Boquilla de %s mm: este producto pide %s." % [
				FormatoUI.decimal(float(equipo.get("boquilla_mm", 0.0)), 1), equipo.get("boquillas_producto", "")])
	if not bool(equipo.get("presion_en_rango", true)):
		partes.append("Presión media %s bar: este producto pide %s–%s bar." % [
				FormatoUI.decimal(float(equipo.get("presion_media_bar", 0.0)), 1),
				FormatoUI.decimal(float(equipo.get("presion_minima_producto_bar", 0.0)), 1),
				FormatoUI.decimal(float(equipo.get("presion_maxima_producto_bar", 0.0)), 1)])
	return " ".join(partes)


## "Tiempo 27 min · pintura 150 ml · 11,40 € · 136 g de COV".
static func texto_ahorro(ahorro: Dictionary) -> String:
	return "Tiempo %s min · pintura %s · %s € · %s g de COV (pintura %s ml gastada aquí)%s" % [
		FormatoUI.decimal(float(ahorro.get("tiempo_real_min", 0.0)), 0),
		FormatoUI.mililitros(float(ahorro.get("pintura_real_ml", 0.0))),
		FormatoUI.decimal(float(ahorro.get("coste_eur", 0.0)), 2),
		FormatoUI.decimal(float(ahorro.get("cov_g", 0.0)), 0),
		FormatoUI.decimal(float(ahorro.get("pintura_gastada_ml", 0.0)), 0),
		ResumenAhorro.texto_tirada(ahorro)]


## Color de la nota según la fracción conseguida (0–1).
static func color_nota(fraccion: float) -> Color:
	if fraccion >= 0.7:
		return TemaIndustrial.BIEN
	if fraccion >= 0.5:
		return TemaIndustrial.AVISO
	return TemaIndustrial.MAL


static func _nombre_apartado(clave: String) -> String:
	match clave:
		"tecnica":
			return "Técnica"
		"eficiencia":
			return "Eficiencia"
		_:
			return clave.capitalize()
