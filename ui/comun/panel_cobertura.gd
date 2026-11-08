class_name PanelCobertura
extends HBoxContainer
## Panel de cobertura en directo (VR, mientras se pinta, en aprendizaje): un mapa de
## calor pequeño de la pieza, el espesor seco medio frente al objetivo, cuánto está en
## tolerancia, sin cubrir o con exceso, y los defectos que van apareciendo (chorreras,
## riesgo de descuelgue). Nunca en examen.
##
## Coste acotado (docs/rendimiento.md): cada intervalo_s (data/sesion/) pide un mapa
## reducido (lado_mapa texels; EventBus.lectura_mapa_pedida, que paint/ lee de la tarjeta
## sin parar la imagen) y lo calcula en otro hilo (CoberturaEnVivo). En el hilo
## principal solo se ponen los textos y se actualiza una textura pequeña.

## Se ha recibido y calculado una lectura nueva.
signal actualizado(lectura: Dictionary)

var intervalo_s: float = 1.5
var lado_mapa: int = 48
## Última lectura calculada (ver CoberturaEnVivo.calcular). Vacía hasta la primera.
var lectura: Dictionary = {}

var mapa_calor: TextureRect = null
var etiqueta_espesor: Label = null
var etiqueta_reparto: Label = null
var etiqueta_avisos: Label = null

var _desde_s: float = 0.0
var _textura: ImageTexture = null
var _tarea: TareaSegundoPlano = null


func _init() -> void:
	add_theme_constant_override("separation", 16)
	var configuracion := GestorSesion.configuracion
	if configuracion != null:
		intervalo_s = configuracion.intervalo_panel_cobertura_s
		lado_mapa = configuracion.lado_mapa_panel_cobertura
	_desde_s = intervalo_s
	mapa_calor = TextureRect.new()
	mapa_calor.custom_minimum_size = Vector2(150.0, 150.0)
	mapa_calor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mapa_calor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mapa_calor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(mapa_calor)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 2)
	textos.add_child(ComponentesUI.etiqueta("COBERTURA EN DIRECTO", "Rotulo"))
	etiqueta_espesor = ComponentesUI.etiqueta("Esperando a la primera lectura…", "Subtitulo", true)
	textos.add_child(etiqueta_espesor)
	etiqueta_reparto = ComponentesUI.etiqueta("", "Secundario", true)
	textos.add_child(etiqueta_reparto)
	etiqueta_avisos = ComponentesUI.etiqueta("", "Secundario", true)
	etiqueta_avisos.add_theme_color_override("font_color", TemaIndustrial.MAL)
	textos.add_child(etiqueta_avisos)
	add_child(textos)


## true si en esta práctica se enseña el panel (aprendizaje y activado en data/sesion/).
static func se_muestra() -> bool:
	var configuracion := GestorSesion.configuracion
	return GestorSesion.modo == GestorSesion.MODO_APRENDIZAJE and configuracion != null \
			and configuracion.panel_cobertura


func _ready() -> void:
	EventBus.lectura_mapa_lista.connect(_al_recibir_lectura)


func _exit_tree() -> void:
	if EventBus.lectura_mapa_lista.is_connected(_al_recibir_lectura):
		EventBus.lectura_mapa_lista.disconnect(_al_recibir_lectura)


func _process(delta: float) -> void:
	if GestorSesion.estado != GestorSesion.ESTADO_PINTANDO or GestorSesion.en_pausa():
		return
	_desde_s += delta
	if _desde_s >= intervalo_s and _tarea == null:
		_desde_s = 0.0
		EventBus.lectura_mapa_pedida.emit(lado_mapa)


func _al_recibir_lectura(mapa: MapaEspesor) -> void:
	if mapa == null or _tarea != null or not is_inside_tree():
		return
	var pieza := GestorSesion.pieza
	_tarea = TareaSegundoPlano.lanzar(_trabajo(mapa, pieza, GestorSesion.producto,
			GestorSesion.criterios_practica(pieza) if pieza != null else null), "cobertura en directo")
	_tarea.terminada.connect(_al_calcular)


static func _trabajo(mapa: MapaEspesor, pieza: FichaPieza, producto: FichaProducto,
		criterios: CriteriosEvaluacion) -> Callable:
	return func() -> Dictionary:
		return CoberturaEnVivo.calcular(mapa, pieza, producto, criterios)


func _al_calcular(resultado: Variant) -> void:
	_tarea = null
	if not resultado is Dictionary or (resultado as Dictionary).is_empty() or not is_inside_tree():
		return
	mostrar(resultado)


## Pone una lectura (la llaman la lectura en vivo y los tests).
func mostrar(nueva: Dictionary) -> void:
	lectura = nueva
	var medio := float(nueva["medio_um"])
	var objetivo := float(nueva["objetivo_um"])
	etiqueta_espesor.text = "Espesor seco medio %s de %s (%s)" % [FormatoUI.micras(medio), FormatoUI.micras(objetivo),
			FormatoUI.rango(float(nueva["minimo_um"]), float(nueva["maximo_um"]), 0, "µm")]
	var color := TemaIndustrial.BIEN
	if medio < float(nueva["minimo_um"]):
		color = TemaIndustrial.INFO
	elif medio > float(nueva["maximo_um"]):
		color = TemaIndustrial.MAL
	etiqueta_espesor.add_theme_color_override("font_color", color)
	etiqueta_reparto.text = "En tolerancia %s · sin cubrir %s · exceso %s" % [
		FormatoUI.porcentaje(float(nueva["en_tolerancia_pct"])), FormatoUI.porcentaje(float(nueva["sin_cubrir_pct"])),
		FormatoUI.porcentaje(float(nueva["exceso_pct"]), 1)]
	var avisos: PackedStringArray = nueva.get("avisos", PackedStringArray())
	etiqueta_avisos.text = "\n".join(avisos)
	var imagen: Image = nueva.get("imagen")
	if imagen != null:
		if _textura == null or Vector2i(_textura.get_size()) != imagen.get_size():
			_textura = ImageTexture.create_from_image(imagen)
			mapa_calor.texture = _textura
		else:
			_textura.update(imagen)
	actualizado.emit(nueva)
