class_name CartonPruebas
extends Node3D
## El cartón de pruebas de la mesa (la prueba de abanico, paso 4 de docs/propuesta-fase-3d.md): una pieza plana de data/rutina/ (una
## FichaPieza como las de data/piezas/, ficha_carton) de pie en su soporte, que se pinta con el MISMO sistema de pintura que la pieza
## (paint/, SuperficiePintable, con su modelo de depósito y la asimetría de la boquilla sucia): así se ve el tamaño y la forma real del
## abanico a la distancia a la que se dispara. Es opcional (no bloquea la rutina) y se deja en blanco con su pulsador («Cartón nuevo»).
##
## Sustituye a la probeta de papel de la 3d-2 (una rejilla de 64 × 32 calculada en otro hilo con su propia textura): ahora la mancha
## la pinta paint/ como en la pieza. Solo pinta mientras la mesa está abierta (preparar() / liberar(): pintando la pieza no hay cartón
## que calcular ni dibujar).
##
## Una PRUEBA es un disparo o una pasada separados de la siguiente por `segundos_entre_pruebas_probeta`. Cuenta como hecha si echa
## al menos `ml_minimos_probeta` hacia el cartón a una distancia entre la mínima y la máxima de data/rutina/ y con la pistola a menos del
## ángulo máximo de la perpendicular. La mancha sale «torcida» si la boquilla tuerce el abanico (asimetría ≥ desviacion_mancha_torcida).

## Una prueba cuenta como hecha: distancia media (m), asimetría del abanico con que salió y si sale torcida.
signal prueba_hecha(distancia_m: float, desviacion: float, torcida: bool)

var veces: int = 0
var distancia_m: float = 0.0
var desviacion: float = 0.0
var torcida: bool = false

var ficha: FichaPieza = null
var _cfg: ConfiguracionRutina = null
var _malla: MeshInstance3D = null
var _superficie: SuperficiePintable = null
var _material_carton: StandardMaterial3D = null
var _asimetria: float = 0.0
var _presion_bar: float = 0.0
var _sin_disparar_s: float = 1.0e9
var _prueba_ml: float = 0.0
var _prueba_distancia_ml: float = 0.0
var _prueba_contada: bool = false


func _init(cfg: ConfiguracionRutina) -> void:
	_cfg = cfg
	name = "CartonPruebas"
	ficha = load(cfg.ficha_carton) as FichaPieza if ResourceLoader.exists(cfg.ficha_carton) else null
	_malla = MeshInstance3D.new()
	_malla.name = "Carton"
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malla)
	if ficha == null:
		push_error("CartonPruebas: no existe la ficha del cartón «%s»." % cfg.ficha_carton)
		return
	var generada := CatalogoPiezas.generar(ficha)
	if generada == null:
		return
	_malla.mesh = generada.malla
	# Lo que no se pinta (la trasera y los cantos) y la cara antes de preparar: del color del cartón (data/rutina/).
	_material_carton = StandardMaterial3D.new()
	_material_carton.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material_carton.albedo_color = cfg.color_carton
	for superficie in _malla.mesh.get_surface_count():
		_malla.set_surface_override_material(superficie, _material_carton)


## Medidas del cartón (ancho × alto, m).
func tamano() -> Vector2:
	return Vector2(ficha.dimensiones_m.x, ficha.dimensiones_m.y) if ficha != null else Vector2.ZERO


## true si el cartón está listo para pintar (preparado con el producto y la pistola).
func listo() -> bool:
	return _superficie != null and _superficie.esta_lista()


## La superficie de paint/ que lo pinta (para tests: su contabilidad).
func superficie() -> SuperficiePintable:
	return _superficie


## Prepara el cartón para pintar con ese producto y esa pistola (al abrir la mesa). La asimetría es la de la boquilla (0 = limpia).
## Lo que ya estaba pintado se pierde (cartón en blanco) y las pruebas vuelven a las que se pasan (lo hecho antes en este intento).
func preparar(producto: FichaProducto, pistola: FichaPistola, asimetria: float, veces_previas: int = 0) -> void:
	liberar()
	veces = veces_previas
	_reiniciar_prueba()
	if ficha == null or producto == null or pistola == null or _malla.mesh == null:
		return
	_superficie = SuperficiePintable.new()
	_superficie.name = "SuperficiePintable"
	_superficie.escuchar_bus = false
	# El cartón no echa niebla de overspray (es una prueba sobre la mesa: nada que dibujar detrás).
	var calidad := CalidadPintura.para_preset(_preset_calidad()).duplicate() as CalidadPintura
	calidad.niebla_overspray_activada = false
	_superficie.calidad = calidad
	_malla.add_child(_superficie)
	if not _superficie.inicializar(ficha, producto, pistola, _malla):
		liberar()
		return
	_poner_fondo_carton()
	establecer_asimetria(asimetria)
	if _presion_bar > 0.0:
		_superficie.establecer_presion_aire(_presion_bar)


## Deja de pintar y libera la pintura del cartón (al cerrar la mesa).
func liberar() -> void:
	if _superficie != null:
		_malla.remove_child(_superficie)
		_superficie.queue_free()
		_superficie = null
	if _malla.mesh != null:
		for superficie in _malla.mesh.get_surface_count():
			_malla.set_surface_override_material(superficie, _material_carton)


## «Cartón nuevo»: en blanco otra vez (no cambia cuántas pruebas se han hecho).
func en_blanco() -> void:
	if _superficie != null:
		_superficie.reiniciar()
	_reiniciar_prueba()


## La asimetría del abanico de la boquilla de este intento (0 = limpia): la mancha sale torcida como en la pieza.
func establecer_asimetria(asimetria: float) -> void:
	_asimetria = asimetria
	if _superficie == null:
		return
	var rutina := EstadoRutina.new()
	rutina.pedida = true
	rutina.boquilla_sucia = asimetria > 0.0
	rutina.boquilla_asimetria = asimetria
	_superficie.aplicar_rutina(rutina)


## La presión de entrada (bar): cambia el ancho del abanico como al pintar.
func establecer_presion(presion_bar: float) -> void:
	_presion_bar = presion_bar
	if _superficie != null and presion_bar > 0.0:
		_superficie.establecer_presion_aire(presion_bar)


## Un fotograma de la pistola: lo pinta paint/ y aquí se cuenta si es una prueba de abanico.
func procesar(delta: float, muestra: TelemetriaPistola) -> void:
	if muestra == null or _superficie == null:
		return
	_superficie.depositar(muestra)
	if delta <= 0.0:
		return
	var dispara := muestra.gatillo_pulsado and muestra.caudal_ml_min > 0.0 and not muestra.sin_pintura
	if not dispara:
		_sin_disparar_s += delta
		if _sin_disparar_s > _cfg.segundos_entre_pruebas_probeta:
			_reiniciar_prueba()
		return
	if _sin_disparar_s > _cfg.segundos_entre_pruebas_probeta:
		_reiniciar_prueba()
	_sin_disparar_s = 0.0
	var base := global_transform.basis.orthonormalized()
	var normal := base.z
	var direccion := muestra.direccion.normalized()
	var denominador := direccion.dot(normal)
	if denominador >= -1e-4:
		return
	var t := (global_position - muestra.posicion_boquilla_m).dot(normal) / denominador
	if t <= 0.0:
		return
	var local := base.inverse() * (muestra.posicion_boquilla_m + direccion * t - global_position)
	var mitad := tamano() * 0.5
	if absf(local.x) > mitad.x or absf(local.y) > mitad.y:
		return
	var angulo := rad_to_deg(acos(clampf(-denominador, 0.0, 1.0)))
	if t < _cfg.distancia_minima_probeta_m or t > _cfg.distancia_maxima_probeta_m or angulo > _cfg.angulo_maximo_probeta_grados:
		return
	var sale_ml := muestra.caudal_ml_min / 60.0 * delta
	_prueba_ml += sale_ml
	_prueba_distancia_ml += sale_ml * t
	if not _prueba_contada and _prueba_ml >= _cfg.ml_minimos_probeta:
		_prueba_contada = true
		veces += 1
		distancia_m = _prueba_distancia_ml / _prueba_ml
		desviacion = _asimetria
		torcida = _asimetria >= _cfg.desviacion_mancha_torcida
		prueba_hecha.emit(distancia_m, desviacion, torcida)


func _reiniciar_prueba() -> void:
	_sin_disparar_s = 1.0e9
	_prueba_ml = 0.0
	_prueba_distancia_ml = 0.0
	_prueba_contada = false


## Debajo de la pintura no hay aluminio sino cartón: el fondo del material de paint/ (en NUESTRA malla) pasa al color del cartón, mate.
func _poner_fondo_carton() -> void:
	for superficie in _malla.mesh.get_surface_count():
		var material := _malla.get_surface_override_material(superficie) as ShaderMaterial
		if material == null:
			continue
		material.set_shader_parameter(&"color_fondo", _cfg.color_carton)
		material.set_shader_parameter(&"metalico_fondo", 0.0)
		material.set_shader_parameter(&"rugosidad_fondo", 1.0)


func _preset_calidad() -> String:
	var autoload := get_node_or_null(^"/root/Calidad") if is_inside_tree() else null
	if autoload == null:
		return ""
	var preset: Variant = autoload.get(&"preset_actual")
	return String(preset.get(&"id")) if preset is Resource else ""
