class_name MotorPinturaCPU
extends MotorPintura
## Motor de pintura en CPU: implementación de referencia.
##
## Hace exactamente lo mismo que MotorPinturaGPU pero texel a texel en GDScript,
## así que solo sirve para mapas pequeños (AjustesPintura.resolucion_maxima_cpu).
## Se usa en los tests en headless (no hay GPU) y como último recurso si el
## renderer no tiene RenderingDevice (Compatibility).

## Espesor húmedo (µm): la fuente de verdad.
var _espesor := PackedFloat32Array()
## Instante del último depósito apreciable (aspecto húmedo y manos).
var _ultimo_deposito := PackedFloat32Array()
## Película fluida (ver PeliculaHumeda): F (µm), tF (s), L (m) y Emax (µm).
var _fluido := PackedFloat32Array()
var _fluido_t := PackedFloat32Array()
var _longitud := PackedFloat32Array()
var _exceso_max := PackedFloat32Array()
## Aplicación: pulverizado seco (µm), película fluida previa (µm) y manos.
var _seco := PackedFloat32Array()
var _previo := PackedFloat32Array()
var _manos := PackedFloat32Array()
## Motas que han salido en cada texel (0 o 1) y sitios posibles (u de cada texel; vacío = no hay): ver MotorPintura.establecer_sitios_motas.
var _motas := PackedFloat32Array()
var _sitios := PackedFloat32Array()
var _espesor_mota_um: float = 0.0
var _carga_motas: float = 0.0
## Factor de bordes y cantos (fijo).
var _factor := PackedFloat32Array()
var _visual := PackedFloat32Array()
var _acabado := PackedFloat32Array()
var _aplicacion := PackedFloat32Array()
## Texels con geometría (para no recorrer los vacíos) y sus datos.
var _indices := PackedInt32Array()
var _posiciones := PackedVector3Array()
var _normales := PackedVector3Array()
var _areas := PackedFloat32Array()
var _lados := PackedFloat32Array()
var _pendientes := PackedFloat32Array()
var _oclusion: OclusionBoquilla

var _imagen_acabado: Image
var _textura_acabado: ImageTexture
var _textura_espesor: ImageTexture
var _textura_aplicacion: ImageTexture
var _espesor_cambiado := false


func preparar(geometria_: MapaGeometria, modelo_: ModeloPulverizacion, configuracion_: ConfiguracionMotor) -> bool:
	geometria = geometria_
	modelo = modelo_
	configuracion = configuracion_
	var n := geometria.ancho * geometria.alto
	for capa: PackedFloat32Array in [_espesor, _ultimo_deposito, _fluido, _fluido_t, _longitud, _exceso_max,
			_seco, _previo, _manos, _motas, _visual, _aplicacion]:
		capa.resize(n)
	_acabado.resize(n * 4)
	_indices.clear()
	_posiciones.clear()
	_normales.clear()
	_areas.clear()
	_lados.clear()
	_pendientes.clear()
	var lado_medio := geometria.lado_medio_m()
	for i in n:
		if geometria.tiene_geometria(i):
			_indices.append(i)
			_posiciones.append(geometria.posicion(i))
			_normales.append(geometria.normal(i))
			_areas.append(geometria.area_m2(i))
			_lados.append(OclusionBoquilla.lado_texel(geometria.area_m2(i), lado_medio))
			_pendientes.append(PeliculaHumeda.pendiente(geometria.normal(i), configuracion.gravedad,
					configuracion.pendiente_minima_descuelgue))
	_factor = FactorGeometria.calcular(geometria, configuracion)
	_oclusion = null
	if configuracion.resolucion_oclusion > 0:
		_oclusion = OclusionBoquilla.new()
		_oclusion.preparar(geometria, configuracion)
	reiniciar()
	return true


func depositar(subpasos: PackedFloat32Array, tiempo_s: float, condiciones: CondicionesPulverizacion,
		al_terminar: Callable) -> void:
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
	if _oclusion != null and n_sub > 0:
		_oclusion.calcular(OclusionBoquilla.marco_de(subpasos, modelo.distancia_ref_m,
				configuracion.margen_oclusion, _oclusion.resolucion))
	var volumen_ml := 0.0
	for k in _indices.size():
		var punto := _posiciones[k]
		var normal := _normales[k]
		var incremento := 0.0
		var seco := 0.0
		var fluido := 0.0
		for s in n_sub:
			var tramo := modelo.tasa_um_s(punto, normal, boquillas[s], ejes[s], ejes_mayores[s], caudales[s],
					semiejes[s], aspectos[s], condiciones.factor_eficiencia) * dts[s]
			if tramo > 0.0:
				var z := (punto - boquillas[s]).dot(ejes[s])
				incremento += tramo
				seco += tramo * condiciones.fraccion_seca(z)
				fluido += tramo * condiciones.humedad_llegada(z)
		if incremento <= 0.0:
			continue
		var i := _indices[k]
		var f := _factor[i]
		if _oclusion != null:
			f *= _oclusion.visibilidad(punto, normal, _lados[k])
		if f <= 0.0:
			continue
		incremento *= f
		_avanzar(i, k, tiempo_s)
		if incremento > configuracion.incremento_minimo_humedo_um:
			if tiempo_s - _ultimo_deposito[i] > configuracion.separacion_manos_s:
				# Empieza otra mano en este texel: se apunta lo que seguía fluido.
				_manos[i] += 1.0
				_previo[i] = maxf(_previo[i], _fluido[i])
			_ultimo_deposito[i] = tiempo_s
		_fluido[i] += fluido * f
		if configuracion.umbral_descuelgue_um > 0.0:
			_exceso_max[i] = maxf(_exceso_max[i], _fluido[i] - configuracion.umbral_descuelgue_um)
		# Motas (ver SitiosDefectos): a un sitio con u < s al que llega pintura le sale una mota, una sola vez. Igual en deposito.glsl.
		var mota_um := 0.0
		if _carga_motas > 0.0 and not _sitios.is_empty() and incremento > configuracion.incremento_minimo_humedo_um \
				and _motas[i] < 0.5 and _sitios[i] < _carga_motas:
			_motas[i] = 1.0
			mota_um = _espesor_mota_um
		_espesor[i] += incremento + mota_um
		_seco[i] += seco * f
		# µm × m² = ml
		volumen_ml += incremento * _areas[k]
	_espesor_cambiado = true
	al_terminar.call(volumen_ml)


func establecer_sitios_motas(u_por_texel: PackedFloat32Array, espesor_mota_um: float) -> void:
	_sitios = u_por_texel.duplicate() if u_por_texel.size() == _espesor.size() else PackedFloat32Array()
	_espesor_mota_um = espesor_mota_um


func establecer_carga_motas(s: float) -> void:
	_carga_motas = s


func actualizar_acabado(tiempo_s: float) -> void:
	for k in _indices.size():
		_avanzar(_indices[k], k, tiempo_s)
	_calcular_descuelgues()
	_calcular_acabado(tiempo_s)
	_imagen_acabado.set_data(geometria.ancho, geometria.alto, false, Image.FORMAT_RGBAF, _acabado.to_byte_array())
	_textura_acabado.update(_imagen_acabado)
	_textura_aplicacion.update(_imagen_rf(_aplicacion))
	if _espesor_cambiado:
		_textura_espesor.update(_imagen_rf(_espesor))
		_espesor_cambiado = false


func leer_espesor() -> PackedFloat32Array:
	return _espesor.duplicate()


func leer_capas() -> Dictionary:
	return _capas_de(_seco, _previo, _manos, _motas, _exceso_max, _longitud, _fluido, _indices, _pendientes, configuracion)


## Copia el estado ahora (unos ms en el hilo principal); lo que cuesta, calcular la
## caída final de cada descuelgue, va en `leer`, en otro hilo.
func pedir_datos_mapa(al_terminar: Callable, _ligera: bool = false) -> void:
	al_terminar.call(_trabajo_datos_mapa(_espesor.duplicate(), _seco.duplicate(), _previo.duplicate(),
			_manos.duplicate(), _motas.duplicate(), _exceso_max.duplicate(), _longitud.duplicate(), _fluido.duplicate(),
			_indices.duplicate(), _pendientes.duplicate(), configuracion))


static func _trabajo_datos_mapa(espesor: PackedFloat32Array, seco: PackedFloat32Array,
		previo: PackedFloat32Array, manos: PackedFloat32Array, motas: PackedFloat32Array, exceso_max: PackedFloat32Array,
		longitud: PackedFloat32Array, fluido: PackedFloat32Array, indices: PackedInt32Array,
		pendientes: PackedFloat32Array, configuracion_: ConfiguracionMotor) -> Callable:
	return func() -> Dictionary:
		return {
			"espesor": espesor,
			"capas": _capas_de(seco, previo, manos, motas, exceso_max, longitud, fluido, indices, pendientes, configuracion_),
		}


## Las capas de leer_capas() a partir del estado de la película. Solo datos (también
## en otro hilo): descuelgue_m es lo que habrá caído cuando la película oree.
static func _capas_de(seco: PackedFloat32Array, previo: PackedFloat32Array, manos: PackedFloat32Array,
		motas: PackedFloat32Array, exceso_max: PackedFloat32Array, longitud: PackedFloat32Array, fluido: PackedFloat32Array,
		indices: PackedInt32Array, pendientes: PackedFloat32Array, configuracion_: ConfiguracionMotor) -> Dictionary:
	var final := longitud.duplicate()
	for k in indices.size():
		var i := indices[k]
		final[i] = PeliculaHumeda.longitud_tras(fluido[i], longitud[i], exceso_max[i], -NUNCA_S,
				pendientes[k], configuracion_)
	return {
		"pulverizado_seco_um": seco.duplicate(),
		"fluido_previo_um": previo.duplicate(),
		"manos": manos.duplicate(),
		"motas": motas.duplicate(),
		"exceso_fluido_max_um": exceso_max.duplicate(),
		"descuelgue_m": final,
	}


func leer_factor_geometria() -> PackedFloat32Array:
	return _factor.duplicate()


func escribir_espesor(datos: PackedFloat32Array, capas: Dictionary = {}) -> void:
	_espesor = datos.duplicate()
	_ultimo_deposito.fill(NUNCA_S)
	_fluido.fill(0.0)
	_fluido_t.fill(NUNCA_S)
	var vacias := capas_vacias(_espesor.size())
	var leer := func(clave: String) -> PackedFloat32Array:
		var valores: Variant = capas.get(clave)
		if valores is PackedFloat32Array and valores.size() == _espesor.size():
			return (valores as PackedFloat32Array).duplicate()
		return vacias[clave]
	_seco = leer.call("pulverizado_seco_um")
	_previo = leer.call("fluido_previo_um")
	_manos = leer.call("manos")
	_motas = leer.call("motas")
	_exceso_max = leer.call("exceso_fluido_max_um")
	_longitud = leer.call("descuelgue_m")
	_espesor_cambiado = true


func reiniciar() -> void:
	for capa: PackedFloat32Array in [_espesor, _longitud, _exceso_max, _fluido, _seco, _previo, _manos, _motas,
			_visual, _aplicacion, _acabado]:
		capa.fill(0.0)
	_ultimo_deposito.fill(NUNCA_S)
	_fluido_t.fill(NUNCA_S)
	_imagen_acabado = Image.create_from_data(geometria.ancho, geometria.alto, false, Image.FORMAT_RGBAF, _acabado.to_byte_array())
	if _textura_acabado == null:
		_textura_acabado = ImageTexture.create_from_image(_imagen_acabado)
		_textura_espesor = ImageTexture.create_from_image(_imagen_rf(_espesor))
		_textura_aplicacion = ImageTexture.create_from_image(_imagen_rf(_aplicacion))
	else:
		_textura_acabado.update(_imagen_acabado)
		_textura_espesor.update(_imagen_rf(_espesor))
		_textura_aplicacion.update(_imagen_rf(_aplicacion))
	_espesor_cambiado = false


func textura_acabado() -> Texture2D:
	return _textura_acabado


func textura_aplicacion() -> Texture2D:
	return _textura_aplicacion


func textura_espesor() -> Texture2D:
	return _textura_espesor


## Espesor visual (µm, con descuelgues) de la última actualización del acabado. Para tests.
func espesor_visual() -> PackedFloat32Array:
	return _visual.duplicate()


## Datos RGBA de la textura de acabado (4 floats por texel). Para tests.
func datos_acabado() -> PackedFloat32Array:
	return _acabado.duplicate()


## Fracción de pulverizado seco de la textura de aplicación (1 float por texel). Para tests.
func datos_aplicacion() -> PackedFloat32Array:
	return _aplicacion.duplicate()


## Estado de la película de cada texel: "fluido_um", "fluido_t_s", "longitud_m". Para tests.
func estado_pelicula() -> Dictionary:
	return {"fluido_um": _fluido.duplicate(), "fluido_t_s": _fluido_t.duplicate(), "longitud_m": _longitud.duplicate()}


func _imagen_rf(datos: PackedFloat32Array) -> Image:
	return Image.create_from_data(geometria.ancho, geometria.alto, false, Image.FORMAT_RF, datos.to_byte_array())


## Lleva la película del texel i (k: su posición en _indices) al instante t.
## Misma lógica que avanzar() en shaders/pelicula.glsl y shaders/deposito.glsl.
func _avanzar(i: int, k: int, t: float) -> void:
	var dt := t - _fluido_t[i]
	if dt <= 0.0:
		return
	_longitud[i] = PeliculaHumeda.longitud_tras(_fluido[i], _longitud[i], _exceso_max[i], dt, _pendientes[k], configuracion)
	_fluido[i] = PeliculaHumeda.fluido_tras(_fluido[i], dt, configuracion.constante_fluidez_s)
	_fluido_t[i] = t


## Misma lógica que shaders/descuelgue.glsl: cada texel mira "hacia arriba" por la
## superficie y toma el mayor de su espesor y el de los descuelgues que le llegan
## (cada uno, hasta donde haya caído ya: _longitud del texel de origen).
func _calcular_descuelgues() -> void:
	var ancho := geometria.ancho
	var alto := geometria.alto
	var c := configuracion
	var muestras := maxi(c.muestras_descuelgue, 1)
	for y in alto:
		for x in ancho:
			var i := y * ancho + x
			if not geometria.tiene_geometria(i):
				_visual[i] = 0.0
				continue
			var visual := _espesor[i]
			if c.umbral_descuelgue_um > 0.0:
				var n := geometria.normal(i)
				var tangente := c.gravedad - n * n.dot(c.gravedad)
				var pendiente := tangente.length()
				if pendiente > c.pendiente_minima_descuelgue:
					tangente /= pendiente
					var abajo := _abajo_en_texels_por_metro(x, y, tangente)
					if abajo != Vector2.ZERO:
						for k in range(1, muestras + 1):
							var s := c.longitud_maxima_descuelgue_m * k / muestras
							var origen := Vector2(x + 0.5, y + 0.5) - abajo * s
							var xs := floori(origen.x)
							var ys := floori(origen.y)
							if xs < 0 or ys < 0 or xs >= ancho or ys >= alto:
								continue
							var j := ys * ancho + xs
							if not geometria.tiene_geometria(j):
								continue
							var longitud := _longitud[j]
							if s >= longitud:
								continue
							var r := s / longitud
							visual = maxf(visual, _espesor[j] * (1.0 + c.abultamiento_labio_descuelgue * r * r) * (1.0 - pow(r, 8.0)))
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
				_aplicacion[i] = 0.0
				continue
			_acabado[b] = _visual[i]
			_acabado[b + 1] = exp(-maxf(tiempo_s - _ultimo_deposito[i], 0.0) / configuracion.constante_fluidez_s)
			_acabado[b + 2] = _gradiente_visual(x, y, 1, 0)
			_acabado[b + 3] = _gradiente_visual(x, y, 0, 1)
			_aplicacion[i] = clampf(_seco[i] / _espesor[i], 0.0, 1.0) if _espesor[i] > 0.0 else 0.0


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
