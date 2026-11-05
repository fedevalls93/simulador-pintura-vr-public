class_name MotorPinturaCPU
extends MotorPintura
## Motor de pintura en CPU: implementación de referencia.
##
## Hace exactamente lo mismo que MotorPinturaGPU pero texel a texel en GDScript,
## así que solo sirve para mapas pequeños (AjustesPintura.resolucion_maxima_cpu).
## Se usa en los tests en headless (no hay GPU) y como último recurso si el
## renderer no tiene RenderingDevice (Compatibility).

## "Nunca": valor inicial del instante del último depósito de cada texel.
const NUNCA_S := -1e30

var _espesor := PackedFloat32Array()
var _ultimo_deposito := PackedFloat32Array()
var _visual := PackedFloat32Array()
var _acabado := PackedFloat32Array()
## Texels con geometría (para no recorrer los vacíos) y sus datos.
var _indices := PackedInt32Array()
var _posiciones := PackedVector3Array()
var _normales := PackedVector3Array()
var _areas := PackedFloat32Array()

var _imagen_acabado: Image
var _textura_acabado: ImageTexture
var _textura_espesor: ImageTexture
var _espesor_cambiado := false


func preparar(geometria_: MapaGeometria, modelo_: ModeloPulverizacion) -> bool:
	geometria = geometria_
	modelo = modelo_
	var n := geometria.ancho * geometria.alto
	_espesor.resize(n)
	_ultimo_deposito.resize(n)
	_visual.resize(n)
	_acabado.resize(n * 4)
	_indices.clear()
	_posiciones.clear()
	_normales.clear()
	_areas.clear()
	for i in n:
		if geometria.tiene_geometria(i):
			_indices.append(i)
			_posiciones.append(geometria.posicion(i))
			_normales.append(geometria.normal(i))
			_areas.append(geometria.area_m2(i))
	reiniciar()
	return true


func depositar(subpasos: PackedFloat32Array, tiempo_s: float, al_terminar: Callable) -> void:
	var n_sub := ModeloPulverizacion.numero_subpasos(subpasos)
	var boquillas := PackedVector3Array()
	var ejes := PackedVector3Array()
	var ejes_mayores := PackedVector3Array()
	var semiejes := PackedFloat32Array()
	var aspectos := PackedFloat32Array()
	var caudales := PackedFloat32Array()
	var dts := PackedFloat32Array()
	for s in n_sub:
		var b := s * ModeloPulverizacion.FLOATS_POR_SUBPASO
		boquillas.append(Vector3(subpasos[b], subpasos[b + 1], subpasos[b + 2]))
		dts.append(subpasos[b + 3])
		ejes.append(Vector3(subpasos[b + 4], subpasos[b + 5], subpasos[b + 6]))
		caudales.append(subpasos[b + 7])
		# Eje mayor × semieje de referencia (ver ModeloPulverizacion.FLOATS_POR_SUBPASO).
		var eje_mayor := Vector3(subpasos[b + 8], subpasos[b + 9], subpasos[b + 10])
		semiejes.append(eje_mayor.length())
		ejes_mayores.append(eje_mayor.normalized())
		aspectos.append(subpasos[b + 11])
	var volumen_ml := 0.0
	for k in _indices.size():
		var incremento := 0.0
		for s in n_sub:
			incremento += modelo.tasa_um_s(_posiciones[k], _normales[k], boquillas[s], ejes[s],
					ejes_mayores[s], caudales[s], semiejes[s], aspectos[s]) * dts[s]
		if incremento > 0.0:
			var i := _indices[k]
			_espesor[i] += incremento
			if incremento > incremento_minimo_humedo_um:
				_ultimo_deposito[i] = tiempo_s
			# µm × m² = ml
			volumen_ml += incremento * _areas[k]
	_espesor_cambiado = true
	al_terminar.call(volumen_ml)


func actualizar_acabado(tiempo_s: float) -> void:
	_calcular_descuelgues()
	_calcular_acabado(tiempo_s)
	_imagen_acabado.set_data(geometria.ancho, geometria.alto, false, Image.FORMAT_RGBAF, _acabado.to_byte_array())
	_textura_acabado.update(_imagen_acabado)
	if _espesor_cambiado:
		_textura_espesor.update(_imagen_espesor())
		_espesor_cambiado = false


func leer_espesor() -> PackedFloat32Array:
	return _espesor.duplicate()


func escribir_espesor(datos: PackedFloat32Array) -> void:
	_espesor = datos.duplicate()
	_ultimo_deposito.fill(NUNCA_S)
	_espesor_cambiado = true


func reiniciar() -> void:
	_espesor.fill(0.0)
	_ultimo_deposito.fill(NUNCA_S)
	_visual.fill(0.0)
	_acabado.fill(0.0)
	_imagen_acabado = Image.create_from_data(geometria.ancho, geometria.alto, false, Image.FORMAT_RGBAF, _acabado.to_byte_array())
	if _textura_acabado == null:
		_textura_acabado = ImageTexture.create_from_image(_imagen_acabado)
		_textura_espesor = ImageTexture.create_from_image(_imagen_espesor())
	else:
		_textura_acabado.update(_imagen_acabado)
		_textura_espesor.update(_imagen_espesor())
	_espesor_cambiado = false


func textura_acabado() -> Texture2D:
	return _textura_acabado


func textura_espesor() -> Texture2D:
	return _textura_espesor


## Espesor visual (µm, con descuelgues) de la última actualización del acabado. Para tests.
func espesor_visual() -> PackedFloat32Array:
	return _visual.duplicate()


## Datos RGBA de la textura de acabado (4 floats por texel). Para tests.
func datos_acabado() -> PackedFloat32Array:
	return _acabado.duplicate()


func _imagen_espesor() -> Image:
	return Image.create_from_data(geometria.ancho, geometria.alto, false, Image.FORMAT_RF, _espesor.to_byte_array())


## Misma lógica que shaders/descuelgue.glsl.
func _calcular_descuelgues() -> void:
	var ancho := geometria.ancho
	var alto := geometria.alto
	var muestras := maxi(muestras_descuelgue, 1)
	for y in alto:
		for x in ancho:
			var i := y * ancho + x
			if not geometria.tiene_geometria(i):
				_visual[i] = 0.0
				continue
			var h := _espesor[i]
			var visual := h
			if umbral_descuelgue_um > 0.0:
				var n := geometria.normal(i)
				var tangente := gravedad - n * n.dot(gravedad)
				var pendiente := tangente.length()
				if pendiente > pendiente_minima_descuelgue:
					tangente /= pendiente
					var abajo := _abajo_en_texels_por_metro(x, y, tangente)
					if abajo != Vector2.ZERO:
						for k in range(1, muestras + 1):
							var s := longitud_maxima_descuelgue_m * k / muestras
							var origen := Vector2(x + 0.5, y + 0.5) - abajo * s
							var xs := floori(origen.x)
							var ys := floori(origen.y)
							if xs < 0 or ys < 0 or xs >= ancho or ys >= alto:
								continue
							var j := ys * ancho + xs
							if not geometria.tiene_geometria(j):
								continue
							var h_origen := _espesor[j]
							var exceso := h_origen - umbral_descuelgue_um
							if exceso <= 0.0:
								continue
							var longitud := minf(exceso * metros_por_micra_exceso, longitud_maxima_descuelgue_m)
							if s >= longitud:
								continue
							var r := s / longitud
							visual = maxf(visual, h_origen * (1.0 + abultamiento_labio_descuelgue * r * r) * (1.0 - pow(r, 8.0)))
			_visual[i] = visual


## Desplazamiento en el mapa (texels por metro) que corresponde a bajar por la
## superficie en la dirección `tangente` (unitaria). Vector cero si no se puede calcular.
func _abajo_en_texels_por_metro(x: int, y: int, tangente: Vector3) -> Vector2:
	var pu := geometria.derivada(x, y, 1, 0)
	var pv := geometria.derivada(x, y, 0, 1)
	var e := pu.dot(pu)
	var f := pu.dot(pv)
	var g := pv.dot(pv)
	var det := e * g - f * f
	if det <= 1e-20:
		return Vector2.ZERO
	var ru := pu.dot(tangente)
	var rv := pv.dot(tangente)
	return Vector2(g * ru - f * rv, e * rv - f * ru) / det


## Misma lógica que shaders/acabado.glsl.
func _calcular_acabado(tiempo_s: float) -> void:
	var ancho := geometria.ancho
	var alto := geometria.alto
	for y in alto:
		for x in ancho:
			var i := y * ancho + x
			var b := i * 4
			if not geometria.tiene_geometria(i):
				_acabado[b] = 0.0
				_acabado[b + 1] = 0.0
				_acabado[b + 2] = 0.0
				_acabado[b + 3] = 0.0
				continue
			_acabado[b] = _visual[i]
			_acabado[b + 1] = exp(-maxf(tiempo_s - _ultimo_deposito[i], 0.0) / tiempo_oreo_s)
			_acabado[b + 2] = _gradiente_visual(x, y, 1, 0)
			_acabado[b + 3] = _gradiente_visual(x, y, 0, 1)


func _gradiente_visual(x: int, y: int, dx: int, dy: int) -> float:
	var hay_mas := _valido_en(x + dx, y + dy)
	var hay_menos := _valido_en(x - dx, y - dy)
	var ancho := geometria.ancho
	var i := y * ancho + x
	if hay_mas and hay_menos:
		return (_visual[i + dy * ancho + dx] - _visual[i - dy * ancho - dx]) * 0.5
	if hay_mas:
		return _visual[i + dy * ancho + dx] - _visual[i]
	if hay_menos:
		return _visual[i] - _visual[i - dy * ancho - dx]
	return 0.0


func _valido_en(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < geometria.ancho and y < geometria.alto \
			and geometria.tiene_geometria(y * geometria.ancho + x)
