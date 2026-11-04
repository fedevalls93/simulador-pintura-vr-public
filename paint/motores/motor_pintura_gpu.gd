class_name MotorPinturaGPU
extends MotorPintura
## Motor de pintura en GPU (compute shaders sobre el RenderingDevice principal).
##
## Texturas por pieza (todas del tamaño del mapa):
##   geo_posicion  RGBA32F  punto de la pieza (m) y área del texel (m²)   (fija)
##   geo_normal    RGBA32F  normal y "tiene geometría"                  (fija)
##   espesor       R32F     espesor húmedo acumulado (µm): fuente de verdad
##   ultimo        R32F     instante del último depósito (s), para el aspecto húmedo
##   visual        R32F     espesor con descuelgues (intermedia)
##   acabado       RGBA16F  lo que lee el material (ver MotorPintura.textura_acabado)
##
## Por frame: shaders/deposito.glsl (si sale pintura) y, a la frecuencia de
## acabado, shaders/descuelgue.glsl + shaders/acabado.glsl.
##
## El volumen depositado se suma en la GPU y se lee de forma asíncrona
## (buffer_get_data_async) para no frenar el render: llega 2–3 frames después.
##
## Se llama al RenderingDevice desde el hilo principal: vale con el modelo de
## hilos de render por defecto de Godot ("Safe"). No usar el modelo "Separate".

const RUTA_SHADER_DEPOSITO := "res://paint/shaders/deposito.glsl"
const RUTA_SHADER_DESCUELGUE := "res://paint/shaders/descuelgue.glsl"
const RUTA_SHADER_ACABADO := "res://paint/shaders/acabado.glsl"
## El contador de volumen cuenta en unidades de 1e-10 ml.
const UNIDADES_POR_ML := 1e10
const BYTES_SUBPASO := ModeloPulverizacion.FLOATS_POR_SUBPASO * 4
const TAMANO_GRUPO := 8

var _rd: RenderingDevice
var _shaders: Array[RID] = []
var _pipeline_deposito: RID
var _pipeline_descuelgue: RID
var _pipeline_acabado: RID
var _shader_deposito: RID
var _shader_descuelgue: RID
var _shader_acabado: RID

var _tex_geo_posicion: RID
var _tex_geo_normal: RID
var _tex_espesor: RID
var _tex_ultimo: RID
var _tex_visual: RID
var _tex_acabado: RID
var _buffer_subpasos: RID

var _set_deposito: RID
var _set_descuelgue: RID
var _set_acabado: RID
## Contadores de volumen libres y el conjunto de uniforms de cada uno.
var _contadores_libres: Array[RID] = []
var _sets_contador := {}

var _textura_acabado: Texture2DRD
var _textura_espesor: Texture2DRD
var _grupos_x := 1
var _grupos_y := 1
var _pendientes := 0
## Cambia en cada reinicio: los volúmenes de depósitos anteriores se descartan.
var _generacion := 0
var _liberado := false


## true si el renderer actual tiene RenderingDevice (Forward+ o Mobile).
static func disponible() -> bool:
	return RenderingServer.get_rendering_device() != null


func preparar(geometria_: MapaGeometria, modelo_: ModeloPulverizacion) -> bool:
	geometria = geometria_
	modelo = modelo_
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return false
	_shader_deposito = _compilar(RUTA_SHADER_DEPOSITO)
	_shader_descuelgue = _compilar(RUTA_SHADER_DESCUELGUE)
	_shader_acabado = _compilar(RUTA_SHADER_ACABADO)
	if not (_shader_deposito.is_valid() and _shader_descuelgue.is_valid() and _shader_acabado.is_valid()):
		liberar()
		return false
	_pipeline_deposito = _rd.compute_pipeline_create(_shader_deposito)
	_pipeline_descuelgue = _rd.compute_pipeline_create(_shader_descuelgue)
	_pipeline_acabado = _rd.compute_pipeline_create(_shader_acabado)

	var ancho := geometria.ancho
	var alto := geometria.alto
	@warning_ignore("integer_division")
	_grupos_x = (ancho + TAMANO_GRUPO - 1) / TAMANO_GRUPO
	@warning_ignore("integer_division")
	_grupos_y = (alto + TAMANO_GRUPO - 1) / TAMANO_GRUPO
	var uso_estado := RenderingDevice.TEXTURE_USAGE_STORAGE_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	_tex_geo_posicion = _crear_textura(RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT,
			RenderingDevice.TEXTURE_USAGE_STORAGE_BIT, geometria.posicion_area.to_byte_array())
	_tex_geo_normal = _crear_textura(RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT,
			RenderingDevice.TEXTURE_USAGE_STORAGE_BIT, geometria.normal_valido.to_byte_array())
	_tex_espesor = _crear_textura(RenderingDevice.DATA_FORMAT_R32_SFLOAT,
			uso_estado | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT)
	_tex_ultimo = _crear_textura(RenderingDevice.DATA_FORMAT_R32_SFLOAT, uso_estado)
	_tex_visual = _crear_textura(RenderingDevice.DATA_FORMAT_R32_SFLOAT, uso_estado)
	_tex_acabado = _crear_textura(RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,
			uso_estado | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT)
	_buffer_subpasos = _rd.storage_buffer_create(SUBPASOS_MAXIMOS_GPU * BYTES_SUBPASO)
	for rid: RID in [_tex_geo_posicion, _tex_geo_normal, _tex_espesor, _tex_ultimo,
			_tex_visual, _tex_acabado, _buffer_subpasos]:
		if not rid.is_valid():
			push_error("MotorPinturaGPU: no se pudieron crear las texturas del mapa de espesor.")
			liberar()
			return false

	_set_deposito = _rd.uniform_set_create([
		_uniform_imagen(0, _tex_geo_posicion),
		_uniform_imagen(1, _tex_geo_normal),
		_uniform_imagen(2, _tex_espesor),
		_uniform_imagen(3, _tex_ultimo),
		_uniform_buffer(4, _buffer_subpasos),
	], _shader_deposito, 0)
	_set_descuelgue = _rd.uniform_set_create([
		_uniform_imagen(0, _tex_geo_posicion),
		_uniform_imagen(1, _tex_geo_normal),
		_uniform_imagen(2, _tex_espesor),
		_uniform_imagen(3, _tex_visual),
	], _shader_descuelgue, 0)
	_set_acabado = _rd.uniform_set_create([
		_uniform_imagen(0, _tex_geo_normal),
		_uniform_imagen(1, _tex_visual),
		_uniform_imagen(2, _tex_ultimo),
		_uniform_imagen(3, _tex_acabado),
	], _shader_acabado, 0)

	_textura_acabado = Texture2DRD.new()
	_textura_acabado.texture_rd_rid = _tex_acabado
	_textura_espesor = Texture2DRD.new()
	_textura_espesor.texture_rd_rid = _tex_espesor
	reiniciar()
	return true


func depositar(subpasos: PackedFloat32Array, tiempo_s: float, al_terminar: Callable) -> void:
	var total := ModeloPulverizacion.numero_subpasos(subpasos)
	if total == 0 or _liberado:
		al_terminar.call(0.0)
		return
	var contador := _tomar_contador()
	_rd.buffer_clear(contador, 0, 16)
	var parametros := modelo.parametros_gpu()
	parametros[12] = incremento_minimo_humedo_um
	parametros[13] = UNIDADES_POR_ML
	# Si hay más subpasos que sitio en el buffer, se hacen varias pasadas que
	# suman en el mismo contador.
	var inicio := 0
	while inicio < total:
		var n := mini(total - inicio, SUBPASOS_MAXIMOS_GPU)
		var trozo := subpasos.slice(inicio * ModeloPulverizacion.FLOATS_POR_SUBPASO,
				(inicio + n) * ModeloPulverizacion.FLOATS_POR_SUBPASO).to_byte_array()
		_rd.buffer_update(_buffer_subpasos, 0, trozo.size(), trozo)
		parametros[10] = float(n)
		parametros[11] = tiempo_s
		var constantes := parametros.to_byte_array()
		var lista := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(lista, _pipeline_deposito)
		_rd.compute_list_bind_uniform_set(lista, _set_deposito, 0)
		_rd.compute_list_bind_uniform_set(lista, _sets_contador[contador], 1)
		_rd.compute_list_set_push_constant(lista, constantes, constantes.size())
		_rd.compute_list_dispatch(lista, _grupos_x, _grupos_y, 1)
		_rd.compute_list_end()
		inicio += n
	_pendientes += 1
	_rd.buffer_get_data_async(contador, _al_leer_contador.bind(contador, _generacion, al_terminar), 0, 8)


func actualizar_acabado(tiempo_s: float) -> void:
	if _liberado:
		return
	var constantes := PackedFloat32Array([
		umbral_descuelgue_um, metros_por_micra_exceso, longitud_maxima_descuelgue_m, float(muestras_descuelgue),
		gravedad.x, gravedad.y, gravedad.z, pendiente_minima_descuelgue,
		abultamiento_labio_descuelgue, 0.0, 0.0, 0.0,
	]).to_byte_array()
	var lista := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(lista, _pipeline_descuelgue)
	_rd.compute_list_bind_uniform_set(lista, _set_descuelgue, 0)
	_rd.compute_list_set_push_constant(lista, constantes, constantes.size())
	_rd.compute_list_dispatch(lista, _grupos_x, _grupos_y, 1)
	_rd.compute_list_end()

	constantes = PackedFloat32Array([tiempo_s, tiempo_oreo_s, 0.0, 0.0]).to_byte_array()
	lista = _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(lista, _pipeline_acabado)
	_rd.compute_list_bind_uniform_set(lista, _set_acabado, 0)
	_rd.compute_list_set_push_constant(lista, constantes, constantes.size())
	_rd.compute_list_dispatch(lista, _grupos_x, _grupos_y, 1)
	_rd.compute_list_end()


func leer_espesor() -> PackedFloat32Array:
	if _liberado:
		return PackedFloat32Array()
	return _rd.texture_get_data(_tex_espesor, 0).to_float32_array()


## Espesor visual (µm, con descuelgues). Lectura síncrona, para tests.
func espesor_visual() -> PackedFloat32Array:
	return _rd.texture_get_data(_tex_visual, 0).to_float32_array()


## Datos RGBA de la textura de acabado (4 floats por texel). Lectura síncrona, para tests.
func datos_acabado() -> PackedFloat32Array:
	var datos := _rd.texture_get_data(_tex_acabado, 0)
	var resultado := PackedFloat32Array()
	@warning_ignore("integer_division")
	resultado.resize(datos.size() / 2)
	for i in resultado.size():
		resultado[i] = datos.decode_half(i * 2)
	return resultado


func escribir_espesor(datos: PackedFloat32Array) -> void:
	if _liberado:
		return
	_rd.texture_update(_tex_espesor, 0, datos.to_byte_array())
	_rd.texture_clear(_tex_ultimo, Color(MotorPinturaCPU.NUNCA_S, 0, 0, 0), 0, 1, 0, 1)


func reiniciar() -> void:
	if _liberado:
		return
	_generacion += 1
	_rd.texture_clear(_tex_espesor, Color(0, 0, 0, 0), 0, 1, 0, 1)
	_rd.texture_clear(_tex_ultimo, Color(MotorPinturaCPU.NUNCA_S, 0, 0, 0), 0, 1, 0, 1)
	_rd.texture_clear(_tex_visual, Color(0, 0, 0, 0), 0, 1, 0, 1)
	_rd.texture_clear(_tex_acabado, Color(0, 0, 0, 0), 0, 1, 0, 1)


func textura_acabado() -> Texture2D:
	return _textura_acabado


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
	if _textura_acabado != null:
		_textura_acabado.texture_rd_rid = RID()
	if _textura_espesor != null:
		_textura_espesor.texture_rd_rid = RID()
	for conjunto: RID in [_set_deposito, _set_descuelgue, _set_acabado] + _sets_contador.values():
		if conjunto.is_valid() and _rd.uniform_set_is_valid(conjunto):
			_rd.free_rid(conjunto)
	var recursos: Array[RID] = [_tex_geo_posicion, _tex_geo_normal, _tex_espesor, _tex_ultimo,
			_tex_visual, _tex_acabado, _buffer_subpasos]
	recursos.append_array(_sets_contador.keys())
	# Al liberar un shader se liberan también sus pipelines.
	recursos.append_array([_shader_deposito, _shader_descuelgue, _shader_acabado])
	for rid in recursos:
		if rid.is_valid():
			_rd.free_rid(rid)
	_sets_contador.clear()
	_contadores_libres.clear()


func _compilar(ruta: String) -> RID:
	var archivo := load(ruta) as RDShaderFile
	if archivo == null:
		push_error("MotorPinturaGPU: no se encuentra el shader '%s'." % ruta)
		return RID()
	var spirv := archivo.get_spirv()
	if not spirv.compile_error_compute.is_empty():
		push_error("MotorPinturaGPU: error al compilar '%s':\n%s" % [ruta, spirv.compile_error_compute])
		return RID()
	return _rd.shader_create_from_spirv(spirv)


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
	_sets_contador[contador] = _rd.uniform_set_create([_uniform_buffer(0, contador)], _shader_deposito, 1)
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
