class_name NieblaOverspray
extends Decal
## Niebla de overspray: la pintura que no llega a la pieza se posa como una
## niebla sobre el caballete y lo que hay alrededor. Solo visual.
##
## Es un Decal (Godot proyecta su textura sobre todo lo que hay dentro de su caja)
## que SuperficiePintable crea detrás de la pieza, con la textura mirando hacia el
## alumno. La pieza se pone en su propia capa de render (CAPA_PIEZA) y el decal no
## proyecta en esa capa: la pintura de la pieza sale solo del mapa de espesor.
##
## Cuánta niebla hay en cada punto se acumula en una rejilla sobre un plano detrás
## de la pieza (más o menos donde está el caballete), en µm húmedos:
##   - Pintura que pasa de largo (el abanico se sale de la pieza): cae alrededor de
##     donde el eje de la pistola corta el plano, con el ancho del abanico a esa
##     distancia.
##   - Rebote (la parte que la eficiencia de transferencia no deja pegarse): una
##     nube ancha (niebla_sigma_rebote_m) alrededor de donde se pinta.
## Solo se posa niebla_fraccion_que_se_posa del overspray (el resto se lo lleva la
## extracción). Para no gastar CPU, las muestras se juntan y se reparten en la
## rejilla al actualizar la textura (frecuencia_niebla_hz).

## Capa de render (1–20) en la que se pone la malla de la pieza mientras hay niebla.
const CAPA_PIEZA := 20
## La niebla se reparte hasta esta distancia del centro, en sigmas.
const SIGMAS_REPARTO := 3.0

var ajustes: AjustesPintura
var modelo: ModeloPulverizacion
## Sólidos en volumen / 100: el espesor seco de la niebla decide su opacidad.
var fraccion_solidos: float = 1.0

var _lado: int = 0
var _celda_m := Vector2.ONE
## µm húmedos de niebla por celda (fila a fila, fila 0 = arriba).
var _rejilla := PackedFloat32Array()
## Plano de la rejilla: origen (centro) y ejes X (derecha) y Z (abajo) del decal.
var _origen := Vector3.ZERO
var _normal := Vector3.BACK
var _eje_x := Vector3.RIGHT
var _eje_z := Vector3.DOWN
var _imagen: Image
var _textura: ImageTexture
var _color := Color.WHITE
var _periodo_s := 0.2
var _desde_s := 0.0
## Muestras pendientes de repartir: [volumen_ml, Σ volumen × centro (Vector2), sigma máxima].
var _pendiente_fallado := [0.0, Vector2.ZERO, 0.0]
var _pendiente_rebote := [0.0, Vector2.ZERO, 0.0]
var _cambiada := false


## Coloca la niebla detrás de la pieza (geometría horneada) y la deja vacía.
func configurar(ajustes_: AjustesPintura, modelo_: ModeloPulverizacion, geometria: MapaGeometria,
		calidad: CalidadPintura, producto: FichaProducto) -> void:
	ajustes = ajustes_
	modelo = modelo_
	fraccion_solidos = producto.solidos_volumen_pct / 100.0
	_color = producto.color
	_lado = calidad.resolucion_niebla
	_periodo_s = 1.0 / calidad.frecuencia_niebla_hz
	_celda_m = ajustes.niebla_tamano_m / _lado
	_normal = geometria.normal_media()
	_eje_x = Vector3.UP.cross(_normal)
	if _eje_x.length_squared() < 1e-6:
		_eje_x = Vector3.RIGHT
	_eje_x = _eje_x.normalized()
	_eje_z = _eje_x.cross(_normal).normalized()
	var centro := geometria.centro_m()
	var caja := geometria.caja_m()
	# Cara delantera de la pieza (lo más adelantado hacia el alumno) y caja del decal
	# desde ahí hacia atrás.
	var frente := -INF
	for k in 8:
		frente = maxf(frente, (caja.get_endpoint(k) - centro).dot(_normal))
	var delante := centro + _normal * frente
	_origen = delante - _normal * ajustes.niebla_distancia_plano_m
	size = Vector3(ajustes.niebla_tamano_m.x, ajustes.niebla_fondo_m, ajustes.niebla_tamano_m.y)
	global_transform = Transform3D(Basis(_eje_x, _normal, _eje_z), delante - _normal * (ajustes.niebla_fondo_m * 0.5))
	cull_mask = ((1 << 20) - 1) & ~(1 << (CAPA_PIEZA - 1))
	albedo_mix = 1.0
	normal_fade = 0.0
	upper_fade = 0.0
	lower_fade = 0.3
	_rejilla.resize(_lado * _lado)
	_imagen = Image.create_empty(_lado, _lado, false, Image.FORMAT_RGBA8)
	_textura = ImageTexture.create_from_image(_imagen)
	texture_albedo = _textura
	limpiar()


func _process(delta: float) -> void:
	_desde_s += delta
	if _desde_s >= _periodo_s:
		actualizar_ahora()


## Quita toda la niebla.
func limpiar() -> void:
	_rejilla.fill(0.0)
	_pendiente_fallado = [0.0, Vector2.ZERO, 0.0]
	_pendiente_rebote = [0.0, Vector2.ZERO, 0.0]
	_cambiada = true
	actualizar_ahora()


## Overspray de una muestra: emitido − depositado (ml). factor_eficiencia: el de
## la presión de aire de la muestra (separa el rebote de lo que pasa de largo).
func anadir(telemetria: TelemetriaPistola, emitido_ml: float, depositado_ml: float, factor_eficiencia: float) -> void:
	var overspray := maxf(emitido_ml - depositado_ml, 0.0) * ajustes.niebla_fraccion_que_se_posa
	if overspray <= 0.0 or _lado <= 0:
		return
	var direccion := telemetria.direccion.normalized()
	var hacia_plano := -direccion.dot(_normal)
	var t_plano := (telemetria.posicion_boquilla_m - _origen).dot(_normal) / hacia_plano if hacia_plano > 1e-3 else -1.0
	if t_plano <= 0.0 and not telemetria.apunta_a_pieza:
		return  # pistola apuntando a otro sitio: la niebla no cae aquí.
	var z := telemetria.distancia_superficie_m if telemetria.apunta_a_pieza else modelo.distancia_ref_m
	var emitido_posa := emitido_ml * ajustes.niebla_fraccion_que_se_posa
	var rebote := minf(emitido_posa * (1.0 - modelo.eficiencia_a(z, factor_eficiencia)), overspray)
	var fallado := overspray - rebote
	var punto_rebote := telemetria.punto_impacto_m if telemetria.apunta_a_pieza \
			else telemetria.posicion_boquilla_m + direccion * t_plano
	_acumular(_pendiente_rebote, _local(punto_rebote), ajustes.niebla_sigma_rebote_m, rebote)
	if fallado > 0.0 and t_plano > 0.0:
		var abanico := modelo.abanico_de(telemetria)
		var sigmas := modelo.sigmas_m(t_plano, abanico.x, abanico.y)
		_acumular(_pendiente_fallado, _local(telemetria.posicion_boquilla_m + direccion * t_plano),
				sqrt(sigmas.x * sigmas.y), fallado)


## Reparte lo pendiente y actualiza la textura.
func actualizar_ahora() -> void:
	_desde_s = 0.0
	for pendiente: Array in [_pendiente_fallado, _pendiente_rebote]:
		var volumen: float = pendiente[0]
		if volumen > 0.0:
			_repartir(pendiente[1] / volumen, pendiente[2], volumen)
			_cambiada = true
		pendiente[0] = 0.0
		pendiente[1] = Vector2.ZERO
		pendiente[2] = 0.0
	if not _cambiada or _imagen == null:
		return
	_cambiada = false
	for j in _lado:
		for i in _lado:
			var seco := _rejilla[j * _lado + i] * fraccion_solidos
			var opacidad := ajustes.niebla_opacidad_maxima * (1.0 - exp(-seco / ajustes.niebla_espesor_cubricion_um))
			_imagen.set_pixel(i, j, Color(_color.r, _color.g, _color.b, opacidad))
	_textura.update(_imagen)


## Volumen de niebla que hay en la rejilla (ml), sin lo pendiente de repartir.
func volumen_ml() -> float:
	var total := 0.0
	for valor in _rejilla:
		total += valor
	return total * _celda_m.x * _celda_m.y


## Espesor húmedo de niebla (µm) en el punto del plano más cercano a `punto`.
func espesor_um(punto: Vector3) -> float:
	var local := _local(punto)
	var i := floori(local.x / _celda_m.x + _lado * 0.5)
	var j := floori(local.y / _celda_m.y + _lado * 0.5)
	if i < 0 or j < 0 or i >= _lado or j >= _lado:
		return 0.0
	return _rejilla[j * _lado + i]


## Opacidad (0–1) de la textura en el punto del plano más cercano a `punto`.
func opacidad_en(punto: Vector3) -> float:
	var local := _local(punto)
	var i := floori(local.x / _celda_m.x + _lado * 0.5)
	var j := floori(local.y / _celda_m.y + _lado * 0.5)
	if i < 0 or j < 0 or i >= _lado or j >= _lado:
		return 0.0
	return _imagen.get_pixel(i, j).a


## Coordenadas (m) de un punto en el plano de la niebla: (hacia la derecha, hacia abajo).
func _local(punto: Vector3) -> Vector2:
	var r := punto - _origen
	return Vector2(r.dot(_eje_x), r.dot(_eje_z))


static func _acumular(pendiente: Array, centro: Vector2, sigma: float, volumen_ml: float) -> void:
	if volumen_ml <= 0.0:
		return
	pendiente[0] = float(pendiente[0]) + volumen_ml
	pendiente[1] = (pendiente[1] as Vector2) + centro * volumen_ml
	pendiente[2] = maxf(float(pendiente[2]), sigma)


## Reparte volumen_ml con una gaussiana de esa sigma (m) alrededor del centro (m).
## Lo que cae fuera de la rejilla se pierde.
func _repartir(centro: Vector2, sigma: float, volumen_ml: float) -> void:
	var s := maxf(sigma, maxf(_celda_m.x, _celda_m.y))
	var radio := SIGMAS_REPARTO * s
	var mitad := _lado * 0.5
	var i0 := maxi(floori((centro.x - radio) / _celda_m.x + mitad), 0)
	var i1 := mini(floori((centro.x + radio) / _celda_m.x + mitad), _lado - 1)
	var j0 := maxi(floori((centro.y - radio) / _celda_m.y + mitad), 0)
	var j1 := mini(floori((centro.y + radio) / _celda_m.y + mitad), _lado - 1)
	# µm = ml / m²: volumen × densidad gaussiana (1/m²).
	var escala := volumen_ml / (TAU * s * s)
	for j in range(j0, j1 + 1):
		var dy := (j + 0.5 - mitad) * _celda_m.y - centro.y
		for i in range(i0, i1 + 1):
			var dx := (i + 0.5 - mitad) * _celda_m.x - centro.x
			_rejilla[j * _lado + i] += escala * exp(-(dx * dx + dy * dy) / (2.0 * s * s))
