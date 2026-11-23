class_name MotorPinturaGPU
extends MotorPintura
## Motor de pintura en GPU (compute shaders sobre el RenderingDevice principal).
##
## Texturas por pieza (todas del tamaño del mapa):
##   geo_posicion  RGBA32F  punto de la pieza (m) y área del texel (m²)   (fija)
##   geo_normal    RGBA32F  normal y "tiene geometría"                  (fija)
##   factor        R32F     factor de bordes y cantos                   (fija, shaders/bordes.glsl)
##   espesor       R32F     espesor húmedo acumulado (µm): fuente de verdad
##   ultimo        R32F     instante del último depósito (s): aspecto húmedo y manos
##   fluido        RG32F    película fluida (µm) y su instante (s)
##   descuelgue    RG32F    lo que ha caído el descuelgue (m) y el mayor exceso (µm)
##   aplicacion    RGBA32F  pulverizado seco (µm), película fluida previa (µm), manos, motas
##   visual        R32F     espesor con descuelgues (intermedia; también se usa de
##                          trabajo al preparar los bordes y al leer las capas)
##   acabado       RGBA16F  lo que lee el material (ver MotorPintura.textura_acabado)
##   aplic_visual  RGBA16F  fracción de pulverizado seco para el material
## Buffers: subpasos, parámetros de la muestra y mapa de profundidad desde la boquilla.
##
## Por muestra: shaders/oclusion.glsl (si hay oclusión) y shaders/deposito.glsl.
## A la frecuencia de acabado: shaders/pelicula.glsl + descuelgue.glsl + acabado.glsl.
##
## El volumen depositado se suma en la GPU y se lee de forma asíncrona
## (buffer_get_data_async) para no frenar el render: llega 2–3 frames después.
##
## Se llama al RenderingDevice desde el hilo principal: vale con el modelo de
## hilos de render por defecto de Godot ("Safe"). No usar el modelo "Separate".

const RUTA_SHADER_DEPOSITO := "res://paint/shaders/deposito.glsl"
const RUTA_SHADER_OCLUSION := "res://paint/shaders/oclusion.glsl"
const RUTA_SHADER_PELICULA := "res://paint/shaders/pelicula.glsl"
const RUTA_SHADER_DESCUELGUE := "res://paint/shaders/descuelgue.glsl"
const RUTA_SHADER_ACABADO := "res://paint/shaders/acabado.glsl"
const RUTA_SHADER_BORDES := "res://paint/shaders/bordes.glsl"
## El contador de volumen cuenta en unidades de 1e-10 ml.
const UNIDADES_POR_ML := 1e10
const BYTES_SUBPASO := ModeloPulverizacion.FLOATS_POR_SUBPASO * 4
## vec4 del buffer de parámetros (ver shaders/deposito.glsl).
const VEC4_PARAMETROS := 12
const TAMANO_GRUPO := 8

## Shaders de cálculo y sus pipelines: se compilan una sola vez para todo el programa
## (compartidos por todas las piezas) y se pueden compilar por adelantado con
## precalentar(), uno por frame mientras se está en el menú. Antes se compilaban los 6
## al empezar cada práctica, en el hilo principal (parte del tirón de «preparar pieza»).
const SHADERS := [["deposito", RUTA_SHADER_DEPOSITO], ["oclusion", RUTA_SHADER_OCLUSION],
		["pelicula", RUTA_SHADER_PELICULA], ["descuelgue", RUTA_SHADER_DESCUELGUE],
		["acabado", RUTA_SHADER_ACABADO], ["bordes", RUTA_SHADER_BORDES]]
static var _shaders_compartidos := {}
static var _pipelines_compartidos := {}
## Piezas que usan los shaders compartidos (al llegar a 0 se pueden liberar).
static var _usuarios := 0

var _rd: RenderingDevice
var _shaders := {}
var _pipelines := {}
var _usa_compartidos := false

var _tex_geo_posicion: RID
var _tex_geo_normal: RID
var _tex_factor: RID
var _tex_espesor: RID
var _tex_ultimo: RID
var _tex_fluido: RID
var _tex_descuelgue: RID
var _tex_aplicacion: RID
var _tex_visual: RID
var _tex_acabado: RID
var _tex_aplicacion_visual: RID
## `u` de los sitios de motas de cada texel (R32F; 2,0 = sin sitio): lo lee el depósito solo si hay carga de suciedad.
var _tex_sitios: RID
var _buffer_subpasos: RID
var _buffer_parametros: RID
var _buffer_profundidad: RID

var _set_deposito: RID
var _set_oclusion: RID
var _set_pelicula: RID
var _set_descuelgue: RID
var _set_acabado: RID
var _set_bordes: RID
## Contadores de volumen libres y el conjunto de uniforms de cada uno.
var _contadores_libres: Array[RID] = []
var _sets_contador := {}

var _textura_acabado: Texture2DRD
var _textura_aplicacion: Texture2DRD
var _textura_espesor: Texture2DRD
var _grupos_x := 1
var _grupos_y := 1
var _lado_medio_m := 0.0
## Carga de suciedad y espesor de cada mota (µm) que van al shader de depósito en las constantes (0 = se salta las motas).
var _carga_motas := 0.0
var _espesor_mota_um := 0.0
var _pendientes := 0
## Cambia en cada reinicio: los volúmenes de depósitos anteriores se descartan.
var _generacion := 0
var _liberado := false
## Lecturas asíncronas del mapa en marcha (pedir_datos_mapa). Mientras dura alguna, el
## acabado no hace avanzar la película: todas las texturas se leen como estaban al pedirlo.
var _lecturas_mapa := 0


## true si el renderer actual tiene RenderingDevice (Forward+ o Mobile).
static func disponible() -> bool:
	return RenderingServer.get_rendering_device() != null


func preparar(geometria_: MapaGeometria, modelo_: ModeloPulverizacion, configuracion_: ConfiguracionMotor) -> bool:
	geometria = geometria_
	modelo = modelo_
	configuracion = configuracion_
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return false
	while not precalentar():
		pass
	for par: Array in SHADERS:
		if not _shaders_compartidos.has(par[0]):
			liberar()
			return false
	_shaders = _shaders_compartidos
	_pipelines = _pipelines_compartidos
	_usa_compartidos = true
	_usuarios += 1

	var ancho := geometria.ancho
	var alto := geometria.alto
	@warning_ignore("integer_division")
	_grupos_x = (ancho + TAMANO_GRUPO - 1) / TAMANO_GRUPO
	@warning_ignore("integer_division")
	_grupos_y = (alto + TAMANO_GRUPO - 1) / TAMANO_GRUPO
	_lado_medio_m = geometria.lado_medio_m()
	var uso_estado := RenderingDevice.TEXTURE_USAGE_STORAGE_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var muestreable := uso_estado | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	_tex_geo_posicion = _crear_textura(RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT,
			RenderingDevice.TEXTURE_USAGE_STORAGE_BIT, geometria.posicion_area.to_byte_array())
	_tex_geo_normal = _crear_textura(RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT,
			RenderingDevice.TEXTURE_USAGE_STORAGE_BIT, geometria.normal_valido.to_byte_array())
	_tex_factor = _crear_textura(RenderingDevice.DATA_FORMAT_R32_SFLOAT, uso_estado)
	_tex_espesor = _crear_textura(RenderingDevice.DATA_FORMAT_R32_SFLOAT, muestreable)
	_tex_ultimo = _crear_textura(RenderingDevice.DATA_FORMAT_R32_SFLOAT, uso_estado)
	_tex_fluido = _crear_textura(RenderingDevice.DATA_FORMAT_R32G32_SFLOAT, uso_estado)
	_tex_descuelgue = _crear_textura(RenderingDevice.DATA_FORMAT_R32G32_SFLOAT, uso_estado)
	_tex_aplicacion = _crear_textura(RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT, uso_estado)
	_tex_visual = _crear_textura(RenderingDevice.DATA_FORMAT_R32_SFLOAT, uso_estado)
	_tex_acabado = _crear_textura(RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, muestreable)
	_tex_aplicacion_visual = _crear_textura(RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, muestreable)
	_tex_sitios = _crear_textura(RenderingDevice.DATA_FORMAT_R32_SFLOAT, uso_estado)
	_buffer_subpasos = _rd.storage_buffer_create(SUBPASOS_MAXIMOS_GPU * BYTES_SUBPASO)
	_buffer_parametros = _rd.storage_buffer_create(VEC4_PARAMETROS * 16)
	var celdas := configuracion.resolucion_oclusion * configuracion.resolucion_oclusion
	# Sin oclusión el buffer no se usa, pero el shader de depósito necesita uno enlazado.
	_buffer_profundidad = _rd.storage_buffer_create(maxi(celdas, 4) * 4)
	for rid: RID in [_tex_geo_posicion, _tex_geo_normal, _tex_factor, _tex_espesor, _tex_ultimo, _tex_fluido,
			_tex_descuelgue, _tex_aplicacion, _tex_visual, _tex_acabado, _tex_aplicacion_visual, _tex_sitios,
			_buffer_subpasos, _buffer_parametros, _buffer_profundidad]:
		if not rid.is_valid():
			push_error("MotorPinturaGPU: no se pudieron crear las texturas del mapa de espesor.")
			liberar()
			return false

	_set_deposito = _rd.uniform_set_create([
		_uniform_imagen(0, _tex_geo_posicion),
		_uniform_imagen(1, _tex_geo_normal),
		_uniform_imagen(2, _tex_factor),
		_uniform_imagen(3, _tex_espesor),
		_uniform_imagen(4, _tex_ultimo),
		_uniform_imagen(5, _tex_fluido),
		_uniform_imagen(6, _tex_descuelgue),
		_uniform_imagen(7, _tex_aplicacion),
		_uniform_buffer(8, _buffer_subpasos),
		_uniform_buffer(9, _buffer_parametros),
		_uniform_buffer(10, _buffer_profundidad),
		_uniform_imagen(11, _tex_sitios),
	], _shaders["deposito"], 0)
	_set_oclusion = _rd.uniform_set_create([
		_uniform_imagen(0, _tex_geo_posicion),
		_uniform_buffer(1, _buffer_profundidad),
		_uniform_buffer(2, _buffer_parametros),
	], _shaders["oclusion"], 0)
	_set_pelicula = _rd.uniform_set_create([
		_uniform_imagen(0, _tex_geo_normal),
		_uniform_imagen(1, _tex_fluido),
		_uniform_imagen(2, _tex_descuelgue),
		_uniform_imagen(3, _tex_visual),
	], _shaders["pelicula"], 0)
	_set_descuelgue = _rd.uniform_set_create([
		_uniform_imagen(0, _tex_geo_posicion),
		_uniform_imagen(1, _tex_geo_normal),
		_uniform_imagen(2, _tex_espesor),
		_uniform_imagen(3, _tex_descuelgue),
		_uniform_imagen(4, _tex_visual),
	], _shaders["descuelgue"], 0)
	_set_acabado = _rd.uniform_set_create([
		_uniform_imagen(0, _tex_geo_normal),
		_uniform_imagen(1, _tex_visual),
		_uniform_imagen(2, _tex_ultimo),
		_uniform_imagen(3, _tex_espesor),
		_uniform_imagen(4, _tex_aplicacion),
		_uniform_imagen(5, _tex_acabado),
		_uniform_imagen(6, _tex_aplicacion_visual),
	], _shaders["acabado"], 0)
	_set_bordes = _rd.uniform_set_create([
		_uniform_imagen(0, _tex_geo_posicion),
		_uniform_imagen(1, _tex_geo_normal),
		_uniform_imagen(2, _tex_visual),
		_uniform_imagen(3, _tex_factor),
	], _shaders["bordes"], 0)

	_textura_acabado = Texture2DRD.new()
	_textura_acabado.texture_rd_rid = _tex_acabado
	_textura_aplicacion = Texture2DRD.new()
	_textura_aplicacion.texture_rd_rid = _tex_aplicacion_visual
	_textura_espesor = Texture2DRD.new()
	_textura_espesor.texture_rd_rid = _tex_espesor
	_calcular_factor_geometria()
	reiniciar()
	# Sin sitios de motas (u = 2): nada puede salir aunque haya carga de suciedad.
	_rd.texture_clear(_tex_sitios, Color(2.0, 0, 0, 0), 0, 1, 0, 1)
	return true


func depositar(subpasos: PackedFloat32Array, tiempo_s: float, condiciones: CondicionesPulverizacion,
		al_terminar: Callable) -> void:
	var total := ModeloPulverizacion.numero_subpasos(subpasos)
	if total == 0 or _liberado:
		al_terminar.call(0.0)
		return
	var contador := _tomar_contador()
	_rd.buffer_clear(contador, 0, 16)
	var parametros := _parametros_deposito(subpasos, condiciones).to_byte_array()
	_rd.buffer_update(_buffer_parametros, 0, parametros.size(), parametros)
	if configuracion.resolucion_oclusion > 0:
		_rd.buffer_clear(_buffer_profundidad, 0, configuracion.resolucion_oclusion * configuracion.resolucion_oclusion * 4)
		_despachar("oclusion", _set_oclusion, PackedByteArray())
	# Si hay más subpasos que sitio en el buffer, se hacen varias pasadas que
	# suman en el mismo contador (no pasa con subpasos_maximos válidos).
	var inicio := 0
	while inicio < total:
		var n := mini(total - inicio, SUBPASOS_MAXIMOS_GPU)
		var trozo := subpasos.slice(inicio * ModeloPulverizacion.FLOATS_POR_SUBPASO,
				(inicio + n) * ModeloPulverizacion.FLOATS_POR_SUBPASO).to_byte_array()
		_rd.buffer_update(_buffer_subpasos, 0, trozo.size(), trozo)
		var constantes := PackedFloat32Array([float(n), tiempo_s, _carga_motas, _espesor_mota_um]).to_byte_array()
		var lista := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(lista, _pipelines["deposito"])
		_rd.compute_list_bind_uniform_set(lista, _set_deposito, 0)
		_rd.compute_list_bind_uniform_set(lista, _sets_contador[contador], 1)
		_rd.compute_list_set_push_constant(lista, constantes, constantes.size())
		_rd.compute_list_dispatch(lista, _grupos_x, _grupos_y, 1)
		_rd.compute_list_end()
		inicio += n
	_pendientes += 1
	_rd.buffer_get_data_async(contador, _al_leer_contador.bind(contador, _generacion, al_terminar), 0, 8)


func establecer_sitios_motas(u_por_texel: PackedFloat32Array, espesor_mota_um: float) -> void:
	if _liberado:
		return
	_espesor_mota_um = espesor_mota_um
	if u_por_texel.size() == geometria.ancho * geometria.alto:
		_rd.texture_update(_tex_sitios, 0, u_por_texel.to_byte_array())


func establecer_carga_motas(s: float) -> void:
	_carga_motas = s


func actualizar_acabado(tiempo_s: float) -> void:
	if _liberado or _lecturas_mapa > 0:
		return
	_despachar("pelicula", _set_pelicula, _constantes_pelicula(tiempo_s, false))
	var c := configuracion
	_despachar("descuelgue", _set_descuelgue, PackedFloat32Array([
		c.longitud_maxima_descuelgue_m, float(c.muestras_descuelgue), c.pendiente_minima_descuelgue,
		c.abultamiento_labio_descuelgue,
		c.gravedad.x, c.gravedad.y, c.gravedad.z, 1.0 if c.umbral_descuelgue_um > 0.0 else 0.0,
	]).to_byte_array())
	_despachar("acabado", _set_acabado, PackedFloat32Array([tiempo_s, c.constante_fluidez_s, 0.0, 0.0]).to_byte_array())


func leer_espesor() -> PackedFloat32Array:
	if _liberado:
		return PackedFloat32Array()
	return _rd.texture_get_data(_tex_espesor, 0).to_float32_array()


func leer_capas() -> Dictionary:
	if _liberado:
		return {}
	# Lo que habrá caído cada descuelgue, en la textura de trabajo (visual): se
	# vuelve a calcular en el siguiente acabado.
	_despachar("pelicula", _set_pelicula, _constantes_pelicula(0.0, true))
	return _capas_de_texturas(_rd.texture_get_data(_tex_aplicacion, 0),
			_rd.texture_get_data(_tex_descuelgue, 0), _rd.texture_get_data(_tex_visual, 0))


## Las mismas lecturas que leer_espesor() y leer_capas(), pero con
## texture_get_data_async: la tarjeta copia las texturas cuando le toca y no se
## espera a nadie. Se piden de una en una, una por frame: las cuatro juntas pasan de
## 100 MB con un mapa de 2048 y llenarían el búfer de descargas de Godot, que entonces
## sí espera a la tarjeta. Mientras tanto la película no avanza (actualizar_acabado no
## hace nada), así que se leen como estaban al pedirlas, igual que con leer_capas().
## Con ligera = true solo se leen el espesor y la caída de las chorreras (2 texturas de
## 4, la mitad de bytes y de frames): para las lecturas en vivo mientras se pinta.
func pedir_datos_mapa(al_terminar: Callable, ligera: bool = false) -> void:
	if _liberado:
		al_terminar.call(func() -> Dictionary: return {"espesor": PackedFloat32Array(), "capas": {}})
		return
	_despachar("pelicula", _set_pelicula, _constantes_pelicula(0.0, true))
	_lecturas_mapa += 1
	if ligera:
		_descargar_mapa([["espesor", _tex_espesor], ["visual", _tex_visual]], 0, {}, al_terminar)
		return
	_descargar_mapa([["espesor", _tex_espesor], ["aplicacion", _tex_aplicacion],
			["descuelgue", _tex_descuelgue], ["visual", _tex_visual]], 0, {}, al_terminar)


## Pide la textura k; al llegar, en el frame siguiente, la k + 1. Con todas, llama a
## al_terminar. Las lambdas de un método mantienen vivo el motor hasta que acaban.
func _descargar_mapa(texturas: Array, k: int, recibidos: Dictionary, al_terminar: Callable) -> void:
	if _liberado:
		# Se ha liberado antes de acabar (otra práctica): no hay mapa que dar.
		_lecturas_mapa = 0
		al_terminar.call(func() -> Dictionary: return {"espesor": PackedFloat32Array(), "capas": {}})
		return
	if k == texturas.size():
		_lecturas_mapa -= 1
		al_terminar.call(_trabajo_datos_mapa(recibidos))
		return
	_rd.texture_get_data_async(texturas[k][1], 0, func(datos: PackedByteArray) -> void:
		recibidos[texturas[k][0]] = datos
		# Fuera de la llamada del RenderingDevice (que está repartiendo las descargas).
		(func() -> void: _descargar_mapa(texturas, k + 1, recibidos, al_terminar)).call_deferred())


## El trabajo (para otro hilo) que convierte los bytes de las texturas en el espesor
## y las capas, como leer_espesor() y leer_capas().
static func _trabajo_datos_mapa(recibidos: Dictionary) -> Callable:
	return func() -> Dictionary:
		if not recibidos.has("aplicacion"):
			# Lectura ligera: solo el espesor y la caída de las chorreras.
			return {
				"espesor": (recibidos["espesor"] as PackedByteArray).to_float32_array(),
				"capas": {"descuelgue_m": (recibidos["visual"] as PackedByteArray).to_float32_array()},
			}
		return {
			"espesor": (recibidos["espesor"] as PackedByteArray).to_float32_array(),
			"capas": _capas_de_texturas(recibidos["aplicacion"], recibidos["descuelgue"], recibidos["visual"]),
		}


## Capas por texel (ver MotorPintura.CAPAS) a partir de los bytes de las texturas de
## aplicación (RGBA32F), descuelgue (RG32F) y visual (R32F, con la caída final). Solo
## datos: también en otro hilo.
static func _capas_de_texturas(bytes_aplicacion: PackedByteArray, bytes_descuelgue: PackedByteArray,
		bytes_visual: PackedByteArray) -> Dictionary:
	var aplicacion := bytes_aplicacion.to_float32_array()
	var descuelgue := bytes_descuelgue.to_float32_array()
	@warning_ignore("integer_division")
	var capas := capas_vacias(aplicacion.size() / 4)
	var seco: PackedFloat32Array = capas["pulverizado_seco_um"]
	var previo: PackedFloat32Array = capas["fluido_previo_um"]
	var manos: PackedFloat32Array = capas["manos"]
	var motas: PackedFloat32Array = capas["motas"]
	var exceso: PackedFloat32Array = capas["exceso_fluido_max_um"]
	for i in seco.size():
		seco[i] = aplicacion[i * 4]
		previo[i] = aplicacion[i * 4 + 1]
		manos[i] = aplicacion[i * 4 + 2]
		motas[i] = aplicacion[i * 4 + 3]
		exceso[i] = descuelgue[i * 2 + 1]
	capas["descuelgue_m"] = bytes_visual.to_float32_array()
	return capas


func leer_factor_geometria() -> PackedFloat32Array:
	if _liberado:
		return PackedFloat32Array()
	return _rd.texture_get_data(_tex_factor, 0).to_float32_array()


## Espesor visual (µm, con descuelgues). Lectura síncrona, para tests.
func espesor_visual() -> PackedFloat32Array:
	return _rd.texture_get_data(_tex_visual, 0).to_float32_array()


## Datos RGBA de la textura de acabado (4 floats por texel). Lectura síncrona, para tests.
func datos_acabado() -> PackedFloat32Array:
	return _medios_a_floats(_rd.texture_get_data(_tex_acabado, 0))


## Fracción de pulverizado seco de la textura de aplicación (1 float por texel). Para tests.
func datos_aplicacion() -> PackedFloat32Array:
	var rgba := _medios_a_floats(_rd.texture_get_data(_tex_aplicacion_visual, 0))
	var resultado := PackedFloat32Array()
	@warning_ignore("integer_division")
	resultado.resize(rgba.size() / 4)
	for i in resultado.size():
		resultado[i] = rgba[i * 4]
	return resultado


## Estado de la película de cada texel: "fluido_um", "fluido_t_s", "longitud_m". Para tests.
func estado_pelicula() -> Dictionary:
	var fluido := _rd.texture_get_data(_tex_fluido, 0).to_float32_array()
	var descuelgue := _rd.texture_get_data(_tex_descuelgue, 0).to_float32_array()
	var n := geometria.ancho * geometria.alto
	var f := PackedFloat32Array()
	var t := PackedFloat32Array()
	var l := PackedFloat32Array()
	f.resize(n)
	t.resize(n)
	l.resize(n)
	for i in n:
		f[i] = fluido[i * 2]
		t[i] = fluido[i * 2 + 1]
		l[i] = descuelgue[i * 2]
	return {"fluido_um": f, "fluido_t_s": t, "longitud_m": l}


func escribir_espesor(datos: PackedFloat32Array, capas: Dictionary = {}) -> void:
	if _liberado:
		return
	var n := geometria.ancho * geometria.alto
	var vacias := capas_vacias(n)
	var leer := func(clave: String) -> PackedFloat32Array:
		var valores: Variant = capas.get(clave)
		return valores if valores is PackedFloat32Array and valores.size() == n else vacias[clave]
	var seco: PackedFloat32Array = leer.call("pulverizado_seco_um")
	var previo: PackedFloat32Array = leer.call("fluido_previo_um")
	var manos: PackedFloat32Array = leer.call("manos")
	var motas: PackedFloat32Array = leer.call("motas")
	var exceso: PackedFloat32Array = leer.call("exceso_fluido_max_um")
	var longitud: PackedFloat32Array = leer.call("descuelgue_m")
	var aplicacion := PackedFloat32Array()
	aplicacion.resize(n * 4)
	var descuelgue := PackedFloat32Array()
	descuelgue.resize(n * 2)
	for i in n:
		aplicacion[i * 4] = seco[i]
		aplicacion[i * 4 + 1] = previo[i]
		aplicacion[i * 4 + 2] = manos[i]
		aplicacion[i * 4 + 3] = motas[i]
		descuelgue[i * 2] = longitud[i]
		descuelgue[i * 2 + 1] = exceso[i]
	_rd.texture_update(_tex_espesor, 0, datos.to_byte_array())
	_rd.texture_update(_tex_aplicacion, 0, aplicacion.to_byte_array())
	_rd.texture_update(_tex_descuelgue, 0, descuelgue.to_byte_array())
	_rd.texture_clear(_tex_ultimo, Color(NUNCA_S, 0, 0, 0), 0, 1, 0, 1)
	_rd.texture_clear(_tex_fluido, Color(0, NUNCA_S, 0, 0), 0, 1, 0, 1)


func reiniciar() -> void:
	if _liberado:
		return
	_generacion += 1
	for textura: RID in [_tex_espesor, _tex_descuelgue, _tex_aplicacion, _tex_visual, _tex_acabado,
			_tex_aplicacion_visual]:
		_rd.texture_clear(textura, Color(0, 0, 0, 0), 0, 1, 0, 1)
	_rd.texture_clear(_tex_ultimo, Color(NUNCA_S, 0, 0, 0), 0, 1, 0, 1)
	_rd.texture_clear(_tex_fluido, Color(0, NUNCA_S, 0, 0), 0, 1, 0, 1)


func textura_acabado() -> Texture2D:
	return _textura_acabado


func textura_aplicacion() -> Texture2D:
	return _textura_aplicacion


func textura_espesor() -> Texture2D:
	return _textura_espesor


func depositos_pendientes() -> int:
	return _pendientes


func es_gpu() -> bool:
	return true


func liberar() -> void:
	if _liberado or _rd == null:
		_liberado = true
		return
	_liberado = true
	for textura: Texture2DRD in [_textura_acabado, _textura_aplicacion, _textura_espesor]:
		if textura != null:
			textura.texture_rd_rid = RID()
	for conjunto: RID in [_set_deposito, _set_oclusion, _set_pelicula, _set_descuelgue, _set_acabado,
			_set_bordes] + _sets_contador.values():
		if conjunto.is_valid() and _rd.uniform_set_is_valid(conjunto):
			_rd.free_rid(conjunto)
	var recursos: Array[RID] = [_tex_geo_posicion, _tex_geo_normal, _tex_factor, _tex_espesor, _tex_ultimo,
			_tex_fluido, _tex_descuelgue, _tex_aplicacion, _tex_visual, _tex_acabado, _tex_aplicacion_visual, _tex_sitios,
			_buffer_subpasos, _buffer_parametros, _buffer_profundidad]
	recursos.append_array(_sets_contador.keys())
	# Los shaders son compartidos (ver precalentar()): no se liberan aquí.
	if _usa_compartidos:
		_usa_compartidos = false
		_usuarios = maxi(_usuarios - 1, 0)
	for rid in recursos:
		if rid.is_valid():
			_rd.free_rid(rid)
	_sets_contador.clear()
	_contadores_libres.clear()
	_shaders = {}
	_pipelines = {}


## Compila el siguiente shader compartido que falte (uno por llamada, para repartirlo
## entre frames). Devuelve true cuando ya están todos (o si no hay GPU o uno falla: se
## avisa y no se vuelve a intentar en cada frame). Hilo principal.
static func precalentar() -> bool:
	var rd := RenderingServer.get_rendering_device()
	if rd == null:
		return true
	for par: Array in SHADERS:
		if _shaders_compartidos.has(par[0]) or _shaders_compartidos.has("_fallo_" + par[0]):
			continue
		var inicio := Time.get_ticks_usec()
		var shader := _compilar_con(rd, par[1])
		if not shader.is_valid():
			_shaders_compartidos["_fallo_" + par[0]] = true
			return true
		_shaders_compartidos[par[0]] = shader
		_pipelines_compartidos[par[0]] = rd.compute_pipeline_create(shader)
		var arbol := Engine.get_main_loop() as SceneTree
		var rendimiento: Node = arbol.root.get_node_or_null(^"Rendimiento") if arbol != null else null
		if rendimiento != null:
			rendimiento.anotar("pintura: compilar shader", inicio)
		return false
	return true


## Libera los shaders compartidos si ninguna pieza los usa (al salir de la escena).
static func liberar_compartidos() -> void:
	var rd := RenderingServer.get_rendering_device()
	if _usuarios > 0 or rd == null:
		return
	# Al liberar un shader se liberan también sus pipelines.
	for clave: String in _shaders_compartidos:
		var valor: Variant = _shaders_compartidos[clave]
		if valor is RID and (valor as RID).is_valid():
			rd.free_rid(valor)
	_shaders_compartidos = {}
	_pipelines_compartidos = {}


## Parámetros de la muestra para shaders/deposito.glsl y oclusion.glsl (12 vec4).
func _parametros_deposito(subpasos: PackedFloat32Array, condiciones: CondicionesPulverizacion) -> PackedFloat32Array:
	var c := configuracion
	var p := modelo.parametros_gpu(condiciones)
	p[3] = c.incremento_minimo_humedo_um
	p[11] = c.separacion_manos_s
	p[18] = UNIDADES_POR_ML
	p.append_array([
		c.umbral_descuelgue_um, c.constante_fluidez_s, c.coeficiente_descuelgue, c.metros_por_micra_exceso,
		c.longitud_maxima_descuelgue_m, c.pendiente_minima_descuelgue, _lado_medio_m,
		1.0 if c.resolucion_oclusion > 0 else 0.0,
		c.gravedad.x, c.gravedad.y, c.gravedad.z, c.exponente_pendiente_descuelgue,
	])
	if c.resolucion_oclusion > 0:
		p.append_array(OclusionBoquilla.marco_de(subpasos, modelo.distancia_ref_m, c.margen_oclusion,
				c.resolucion_oclusion))
	else:
		var vacio := PackedFloat32Array()
		vacio.resize(OclusionBoquilla.FLOATS_MARCO)
		p.append_array(vacio)
	p.append_array([c.sesgo_oclusion_m, c.sesgo_oclusion_pendiente, c.huella_oclusion, 0.0])
	return p


func _constantes_pelicula(tiempo_s: float, proyectar: bool) -> PackedByteArray:
	var c := configuracion
	return PackedFloat32Array([
		c.umbral_descuelgue_um, c.constante_fluidez_s, c.coeficiente_descuelgue, c.metros_por_micra_exceso,
		c.longitud_maxima_descuelgue_m, c.pendiente_minima_descuelgue, tiempo_s, 1.0 if proyectar else 0.0,
		c.gravedad.x, c.gravedad.y, c.gravedad.z, c.exponente_pendiente_descuelgue,
	]).to_byte_array()


## Factor de bordes y cantos (shaders/bordes.glsl): una vez, al preparar la pieza.
## La máscara de bordes libres usa la textura visual como textura de trabajo.
func _calcular_factor_geometria() -> void:
	var c := configuracion
	if not c.efectos_bordes:
		_rd.texture_clear(_tex_factor, Color(1, 0, 0, 0), 0, 1, 0, 1)
		return
	var base := PackedFloat32Array([
		0.0, float(FactorGeometria.radio_busqueda_texels(c, _lado_medio_m)), _lado_medio_m, c.espesor_arista_viva,
		c.radio_referencia_arista_m, c.acumulacion_rincon_maxima, c.acumulacion_borde_libre, c.anchura_labio_borde_m,
		c.adelgazamiento_canto, c.anchura_adelgazamiento_canto_m, 1.0 / c.radio_minimo_arista_m, 0.0,
	])
	for fase in 2:
		base[0] = float(fase)
		_despachar("bordes", _set_bordes, base.to_byte_array())


## Un compute shader sobre todo el mapa, con sus constantes (vacías = ninguna).
func _despachar(nombre: String, conjunto: RID, constantes: PackedByteArray) -> void:
	var lista := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(lista, _pipelines[nombre])
	_rd.compute_list_bind_uniform_set(lista, conjunto, 0)
	if not constantes.is_empty():
		_rd.compute_list_set_push_constant(lista, constantes, constantes.size())
	_rd.compute_list_dispatch(lista, _grupos_x, _grupos_y, 1)
	_rd.compute_list_end()


static func _medios_a_floats(datos: PackedByteArray) -> PackedFloat32Array:
	var resultado := PackedFloat32Array()
	@warning_ignore("integer_division")
	resultado.resize(datos.size() / 2)
	for i in resultado.size():
		resultado[i] = datos.decode_half(i * 2)
	return resultado


static func _compilar_con(rd: RenderingDevice, ruta: String) -> RID:
	var archivo := load(ruta) as RDShaderFile
	if archivo == null:
		push_error("MotorPinturaGPU: no se encuentra el shader '%s'." % ruta)
		return RID()
	var spirv := archivo.get_spirv()
	if not spirv.compile_error_compute.is_empty():
		push_error("MotorPinturaGPU: error al compilar '%s':\n%s" % [ruta, spirv.compile_error_compute])
		return RID()
	return rd.shader_create_from_spirv(spirv)


func _crear_textura(formato: RenderingDevice.DataFormat, uso: int,
		datos: PackedByteArray = PackedByteArray()) -> RID:
	var fmt := RDTextureFormat.new()
	fmt.width = geometria.ancho
	fmt.height = geometria.alto
	fmt.texture_type = RenderingDevice.TEXTURE_TYPE_2D
	fmt.format = formato
	fmt.usage_bits = uso
	var capas: Array[PackedByteArray] = []
	if not datos.is_empty():
		capas.append(datos)
	return _rd.texture_create(fmt, RDTextureView.new(), capas)


static func _uniform_imagen(binding: int, textura: RID) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	u.binding = binding
	u.add_id(textura)
	return u


static func _uniform_buffer(binding: int, buffer: RID) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	u.binding = binding
	u.add_id(buffer)
	return u


func _tomar_contador() -> RID:
	if not _contadores_libres.is_empty():
		return _contadores_libres.pop_back()
	var contador := _rd.storage_buffer_create(16)
	_sets_contador[contador] = _rd.uniform_set_create([_uniform_buffer(0, contador)], _shaders["deposito"], 1)
	return contador


func _al_leer_contador(datos: PackedByteArray, contador: RID, generacion: int, al_terminar: Callable) -> void:
	if _liberado:
		return
	_pendientes -= 1
	_contadores_libres.append(contador)
	if generacion != _generacion or datos.size() < 8:
		return
	var unidades := float(datos.decode_u32(0)) + float(datos.decode_u32(4)) * 4294967296.0
	al_terminar.call(unidades / UNIDADES_POR_ML)
