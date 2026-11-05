class_name Titulo3D
extends Node3D
## Título de la portada en 3D: logotipo, nombre del simulador con su distintivo ("VR"),
## franja de seguridad, centro y lema.
##
## Aparece con una animación que es una función del progreso (0 → 1), sin Tweens: así se
## puede saltar (establecer_progreso(1.0)), repetir y comprobar en los tests.
##   1. El logotipo se revela con un barrido circular.
##   2. Una pasada de aerógrafo cruza el nombre de izquierda a derecha y cada letra
##      aparece "recién pintada" (amarilla y algo más grande) al paso del abanico.
##   3. La franja de seguridad sigue a la pasada; salta la caja del distintivo.
##   4. Suben el centro y el lema.
## Las medidas internas van en "unidades de letra" (1 = alto de las mayúsculas del
## nombre); quien lo coloca lo escala con ajustar_ancho().
## El texto mira hacia +Z local.

signal aparicion_terminada

const TAM_FUENTE := 128
## Alto de las mayúsculas respecto al tamaño de la fuente (Barlow Condensed).
const PROPORCION_MAYUSCULAS := 0.7
const FUENTE_TITULO := "barlow-condensed-latin-700-normal.woff2"
const FUENTE_TEXTO := "barlow-condensed-latin-600-normal.woff2"
const LADO_LOGO := 3.3
const HUECO_LOGO := 0.55
const ALTO_CENTRO := 0.42
const ALTO_LEMA := 0.27
const Y_NOMBRE := 0.95
const Y_FRANJA := 0.16
const ALTO_FRANJA := 0.13
const Y_CENTRO := -0.42
const Y_LEMA := -1.02

# Tramos de la animación (fracciones del progreso).
const LOGO := Vector2(0.0, 0.34)
const PASADA := Vector2(0.12, 0.56)
const DURACION_LETRA := 0.1
const DISTINTIVO := Vector2(0.55, 0.68)
const CENTRO := Vector2(0.6, 0.8)
const LEMA := Vector2(0.7, 0.92)

## Progreso de la aparición (0 = nada, 1 = entero).
var progreso: float = 0.0
## Medidas del conjunto en unidades de letra.
var ancho_total: float = 0.0
var alto_total: float = LADO_LOGO

var _letras: Array[Dictionary] = []
var _logo: MeshInstance3D = null
var _material_logo: ShaderMaterial = null
var _franja: MeshInstance3D = null
var _material_franja: ShaderMaterial = null
var _distintivo: Node3D = null
var _material_distintivo: StandardMaterial3D = null
var _texto_distintivo: Label3D = null
var _centro: Label3D = null
var _lema: Label3D = null
var _pulverizado: CPUParticles3D = null
var _x_inicio_nombre: float = 0.0
var _ancho_nombre: float = 0.0
var _terminado_avisado: bool = false

static var _fuentes: Dictionary = {}


## Monta el título. particulas: gotas de la pasada de aerógrafo (0 = sin gotas).
func construir(titulo: String, distintivo: String, centro: String, lema: String, particulas: int) -> void:
	for hijo: Node in get_children():
		remove_child(hijo)
		hijo.queue_free()
	_letras.clear()
	var fuente := fuente_3d(FUENTE_TITULO)
	var tamano_pixel := 1.0 / (TAM_FUENTE * PROPORCION_MAYUSCULAS)
	var nombre := titulo.strip_edges().to_upper()
	_x_inicio_nombre = LADO_LOGO + HUECO_LOGO
	_ancho_nombre = fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_FUENTE).x * tamano_pixel

	# Logotipo.
	_material_logo = ShaderMaterial.new()
	_material_logo.shader = preload("res://portada/titulo/revelado_logotipo.gdshader")
	_material_logo.set_shader_parameter(&"logotipo", preload("res://portada/logotipo/logotipo.svg"))
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(LADO_LOGO, LADO_LOGO)
	_logo = MeshInstance3D.new()
	_logo.name = "Logotipo"
	_logo.mesh = cuadro
	_logo.material_override = _material_logo
	_logo.position = Vector3(LADO_LOGO * 0.5, (Y_NOMBRE + 0.5 + Y_LEMA - ALTO_LEMA * 0.5) * 0.5, 0.0)
	add_child(_logo)

	# Letras del nombre, cada una en su sitio (respetando el ajuste entre letras de la fuente).
	for i in nombre.length():
		var letra := nombre[i]
		if letra == " ":
			continue
		var antes := fuente.get_string_size(nombre.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_FUENTE).x
		var hasta := fuente.get_string_size(nombre.substr(0, i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_FUENTE).x
		var x := _x_inicio_nombre + (antes + hasta) * 0.5 * tamano_pixel
		var etiqueta := _etiqueta(letra, fuente, TAM_FUENTE, tamano_pixel, TemaIndustrial.TEXTO)
		etiqueta.name = "Letra%02d" % i
		var y := Y_NOMBRE + _correccion_vertical(fuente, TAM_FUENTE, tamano_pixel)
		add_child(etiqueta)
		var inicio := PASADA.x + (x - _x_inicio_nombre) / maxf(_ancho_nombre, 0.01) * (PASADA.y - PASADA.x) - 0.03
		_letras.append({"nodo": etiqueta, "x": x, "y": y, "inicio": inicio})

	# Distintivo ("VR") en una caja amarilla.
	var x_fin := _x_inicio_nombre + _ancho_nombre
	_distintivo = null
	if not distintivo.strip_edges().is_empty():
		var texto := distintivo.strip_edges().to_upper()
		var alto_texto := 0.84
		var pixel_distintivo := alto_texto / (TAM_FUENTE * PROPORCION_MAYUSCULAS)
		var ancho_texto := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_FUENTE).x * pixel_distintivo
		var caja := Vector2(ancho_texto + 0.55, 1.34)
		_distintivo = Node3D.new()
		_distintivo.name = "Distintivo"
		_distintivo.position = Vector3(x_fin + 0.32 + caja.x * 0.5, Y_NOMBRE, 0.0)
		add_child(_distintivo)
		_material_distintivo = StandardMaterial3D.new()
		_material_distintivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material_distintivo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material_distintivo.albedo_color = TemaIndustrial.ACENTO
		var fondo := MeshInstance3D.new()
		fondo.name = "Caja"
		var malla := QuadMesh.new()
		malla.size = caja
		fondo.mesh = malla
		fondo.material_override = _material_distintivo
		_distintivo.add_child(fondo)
		_texto_distintivo = _etiqueta(texto, fuente, TAM_FUENTE, pixel_distintivo, TemaIndustrial.SOBRE_ACENTO)
		_texto_distintivo.outline_size = 0
		_texto_distintivo.position = Vector3(0.0, _correccion_vertical(fuente, TAM_FUENTE, pixel_distintivo), 0.004)
		_distintivo.add_child(_texto_distintivo)
		x_fin = _distintivo.position.x + caja.x * 0.5

	# Franja de seguridad bajo el nombre.
	var largo_franja := x_fin - _x_inicio_nombre
	_material_franja = ShaderMaterial.new()
	_material_franja.shader = preload("res://portada/titulo/franja_seguridad.gdshader")
	_material_franja.set_shader_parameter(&"tamano", Vector2(largo_franja, ALTO_FRANJA))
	_material_franja.set_shader_parameter(&"banda", ALTO_FRANJA)
	var malla_franja := QuadMesh.new()
	malla_franja.size = Vector2(largo_franja, ALTO_FRANJA)
	_franja = MeshInstance3D.new()
	_franja.name = "Franja"
	_franja.mesh = malla_franja
	_franja.material_override = _material_franja
	_franja.position = Vector3(_x_inicio_nombre + largo_franja * 0.5, Y_FRANJA, 0.0)
	add_child(_franja)

	# Centro (amarillo, espaciado) y lema.
	var fuente_texto := fuente_3d(FUENTE_TEXTO, 8)
	var pixel_centro := ALTO_CENTRO / (TAM_FUENTE * PROPORCION_MAYUSCULAS)
	_centro = _etiqueta(centro.strip_edges().to_upper(), fuente_texto, TAM_FUENTE, pixel_centro, TemaIndustrial.ACENTO)
	_centro.name = "Centro"
	_centro.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(_centro)
	var pixel_lema := ALTO_LEMA / (TAM_FUENTE * PROPORCION_MAYUSCULAS)
	_lema = _etiqueta(lema.strip_edges().to_upper(), fuente_texto, TAM_FUENTE, pixel_lema, TemaIndustrial.TEXTO_SECUNDARIO)
	_lema.name = "Lema"
	_lema.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(_lema)
	for etiqueta: Label3D in [_centro, _lema]:
		var ancho := fuente_texto.get_string_size(etiqueta.text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_FUENTE).x * etiqueta.pixel_size
		etiqueta.set_meta(&"x", _x_inicio_nombre + ancho * 0.5)
		etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x_fin = maxf(x_fin, _x_inicio_nombre + ancho)
	_centro.set_meta(&"y", Y_CENTRO + _correccion_vertical(fuente_texto, TAM_FUENTE, pixel_centro))
	_lema.set_meta(&"y", Y_LEMA + _correccion_vertical(fuente_texto, TAM_FUENTE, pixel_lema))

	ancho_total = x_fin
	# Todo centrado en el origen del nodo.
	var desplazamiento := Vector3(-ancho_total * 0.5, -(Y_NOMBRE + 0.5 + Y_LEMA - ALTO_LEMA * 0.5) * 0.5, 0.0)
	for hijo: Node in get_children():
		(hijo as Node3D).position += desplazamiento
	for letra: Dictionary in _letras:
		letra["x"] = float(letra["x"]) + desplazamiento.x
		letra["y"] = float(letra["y"]) + desplazamiento.y
	for etiqueta: Label3D in [_centro, _lema]:
		etiqueta.set_meta(&"x", float(etiqueta.get_meta(&"x")) + desplazamiento.x)
		etiqueta.set_meta(&"y", float(etiqueta.get_meta(&"y")) + desplazamiento.y)
	_x_inicio_nombre += desplazamiento.x
	_crear_pulverizado(particulas, desplazamiento.y)
	_terminado_avisado = false
	establecer_progreso(progreso)


## Escala el título para que mida "ancho_m" metros de ancho.
func ajustar_ancho(ancho_m: float) -> void:
	if ancho_total > 0.0:
		scale = Vector3.ONE * (ancho_m / ancho_total)


## Ancho y alto actuales en metros (con la escala).
func tamano_m() -> Vector2:
	return Vector2(ancho_total, alto_total) * scale.x


## Pone cada elemento como está en ese momento de la aparición (0–1).
func establecer_progreso(p: float) -> void:
	progreso = clampf(p, 0.0, 1.0)
	if _logo == null:
		return
	var logo := _tramo(progreso, LOGO)
	_material_logo.set_shader_parameter(&"progreso", logo)
	_material_logo.set_shader_parameter(&"opacidad", smoothstep(0.0, 0.25, logo))
	_logo.scale = Vector3.ONE * lerpf(0.86, 1.0, _salida_cubica(logo))

	for letra: Dictionary in _letras:
		var etiqueta: Label3D = letra["nodo"]
		var a := clampf((progreso - float(letra["inicio"])) / DURACION_LETRA, 0.0, 1.0)
		etiqueta.visible = a > 0.0
		var color := TemaIndustrial.ACENTO.lerp(TemaIndustrial.TEXTO, smoothstep(0.35, 1.0, a))
		color.a = smoothstep(0.0, 0.45, a)
		etiqueta.modulate = color
		etiqueta.outline_modulate = Color(0.0, 0.0, 0.0, 0.5 * color.a)
		etiqueta.position = Vector3(float(letra["x"]), float(letra["y"]) - 0.3 * (1.0 - _salida_cubica(a)), 0.0)
		etiqueta.scale = Vector3.ONE * lerpf(1.22, 1.0, _salida_cubica(a))

	var pasada := _tramo(progreso, PASADA)
	_material_franja.set_shader_parameter(&"progreso", pasada)
	if _distintivo != null:
		var d := _tramo(progreso, DISTINTIVO)
		_distintivo.visible = d > 0.0
		_distintivo.scale = Vector3.ONE * maxf(0.001, _salida_rebote(d))
		_material_distintivo.albedo_color.a = smoothstep(0.0, 0.3, d)
		_texto_distintivo.modulate.a = smoothstep(0.2, 0.6, d)
	for datos: Array in [[_centro, CENTRO], [_lema, LEMA]]:
		var etiqueta: Label3D = datos[0]
		var t := _tramo(progreso, datos[1])
		etiqueta.visible = t > 0.0
		etiqueta.modulate.a = smoothstep(0.0, 1.0, t)
		etiqueta.position = Vector3(float(etiqueta.get_meta(&"x")), float(etiqueta.get_meta(&"y")) - 0.25 * (1.0 - _salida_cubica(t)), 0.0)

	if _pulverizado != null:
		var pulverizando := progreso > PASADA.x and progreso < PASADA.y
		if _pulverizado.emitting != pulverizando:
			_pulverizado.emitting = pulverizando
		_pulverizado.position.x = _x_inicio_nombre - 0.2 + (_ancho_nombre + 0.4) * pasada

	if progreso >= 1.0 and not _terminado_avisado:
		_terminado_avisado = true
		aparicion_terminada.emit()


## Letras del nombre (Label3D), en orden.
func letras() -> Array[Label3D]:
	var lista: Array[Label3D] = []
	for letra: Dictionary in _letras:
		lista.append(letra["nodo"])
	return lista


func texto_centro() -> String:
	return _centro.text if _centro != null else ""


## Fuente para texto 3D: la misma Barlow de los menús, con mipmaps (en las gafas el
## texto se ve más pequeño que su textura y sin mipmaps "chisporrotea").
static func fuente_3d(fichero: String, espaciado: int = 0) -> Font:
	var clave := "%s:%d" % [fichero, espaciado]
	if _fuentes.has(clave):
		return _fuentes[clave]
	var base := load(TemaIndustrial.RUTA_FUENTES + fichero) as FontFile
	var fuente: Font
	if base == null:
		fuente = ThemeDB.fallback_font
	else:
		var copia := base.duplicate() as FontFile
		copia.generate_mipmaps = true
		var variacion := FontVariation.new()
		variacion.base_font = copia
		variacion.spacing_glyph = espaciado
		fuente = variacion
	_fuentes[clave] = fuente
	return fuente


func _etiqueta(texto: String, fuente: Font, tamano: int, tamano_pixel: float, color: Color) -> Label3D:
	var etiqueta := Label3D.new()
	etiqueta.text = texto
	etiqueta.font = fuente
	etiqueta.font_size = tamano
	etiqueta.pixel_size = tamano_pixel
	etiqueta.modulate = color
	etiqueta.outline_size = 10
	etiqueta.outline_modulate = Color(0.0, 0.0, 0.0, 0.5)
	etiqueta.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	etiqueta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return etiqueta


## Cuánto hay que bajar una etiqueta centrada (Label3D centra la caja de la línea,
## no las mayúsculas) para que sus mayúsculas queden centradas en su posición.
static func _correccion_vertical(fuente: Font, tamano: int, tamano_pixel: float) -> float:
	var ascenso := fuente.get_ascent(tamano)
	var descenso := fuente.get_descent(tamano)
	var linea_base := (descenso - ascenso) * 0.5
	return -(linea_base + tamano * PROPORCION_MAYUSCULAS * 0.5) * tamano_pixel


func _crear_pulverizado(cantidad: int, y_desplazado: float) -> void:
	_pulverizado = null
	if cantidad <= 0:
		return
	var material := ShaderMaterial.new()
	material.shader = preload("res://portada/escena/neblina_pulverizado.gdshader")
	material.set_shader_parameter(&"luz_ambiente", 1.0)
	material.set_shader_parameter(&"intensidad", 1.6)
	material.set_shader_parameter(&"color_luz", Color(1.0, 0.86, 0.45))
	material.set_shader_parameter(&"distancia_minima_camara", 0.1)
	material.set_shader_parameter(&"dureza", 2.5)
	var cuadro := QuadMesh.new()
	cuadro.material = material
	var particulas := CPUParticles3D.new()
	particulas.name = "Pulverizado"
	particulas.mesh = cuadro
	particulas.amount = cantidad
	particulas.lifetime = 0.7
	particulas.local_coords = true
	particulas.emitting = false
	particulas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particulas.emission_sphere_radius = 0.12
	particulas.direction = Vector3(0.15, -0.35, -1.0)
	particulas.spread = 22.0
	particulas.initial_velocity_min = 1.6
	particulas.initial_velocity_max = 2.6
	particulas.gravity = Vector3.ZERO
	particulas.damping_min = 2.0
	particulas.damping_max = 3.0
	particulas.scale_amount_min = 0.05
	particulas.scale_amount_max = 0.16
	particulas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particulas.position = Vector3(_x_inicio_nombre, Y_NOMBRE + y_desplazado + 0.2, 1.1)
	add_child(particulas)
	_pulverizado = particulas


static func _tramo(p: float, tramo: Vector2) -> float:
	return clampf((p - tramo.x) / maxf(tramo.y - tramo.x, 0.0001), 0.0, 1.0)


static func _salida_cubica(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


static func _salida_rebote(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)
