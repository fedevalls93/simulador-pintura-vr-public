class_name SuperficiePintable
extends Node
## Componente que hace pintable una pieza. Interfaz pública de paint/.
##
## Se añade como hijo de la MeshInstance3D de la pieza (o se indica la malla en
## `malla`). Al empezar la sesión hornea la geometría en espacio UV, crea el
## mapa de espesor (en GPU si se puede) y pone a la malla el material de acabado.
##
## Escucha en EventBus: sesion_iniciada, telemetria_pistola_actualizada, sesion_terminada.
## Emite en EventBus:
##   pintura_aplicada(telemetria, volumen_emitido_ml, volumen_depositado_ml).
##     En GPU el volumen depositado se conoce 2–3 frames después de la muestra, así
##     que llega con ese retraso (con la telemetría de su muestra).
##   mapa_espesor_listo(id_sesion, mapa) al completarse la práctica: el MapaEspesor
##     a la resolución de evaluación (CriteriosEvaluacion.resolucion_mapa_evaluacion).
##     Se publica en el frame siguiente, para que el menú ya muestre "evaluando".
##
## Uso sin bus (tests, demo):
##     superficie.inicializar(ficha_pieza, producto, pistola)
##     superficie.depositar(telemetria)   # una vez por muestra

## Se emite al conocer el volumen de cada depósito (lo mismo que EventBus.pintura_aplicada).
signal pintura_contabilizada(telemetria: TelemetriaPistola, volumen_emitido_ml: float, volumen_depositado_ml: float)
signal inicializada
signal reiniciada

const VERSION_ESTADO := 1
const FORMATO_ESTADO := "simulador-pintura-vr/estado-pintura"
const SHADER_ACABADO := preload("res://paint/shaders/acabado_pieza.gdshader")
## En CPU el acabado es caro: se recalcula como mucho una vez por segundo.
const PERIODO_MINIMO_ACABADO_CPU_S := 1.0

## MeshInstance3D que se pinta. Por defecto, el nodo padre.
@export var malla: NodePath = ^".."
## Si es true, se configura y pinta solo con las señales de EventBus.
@export var escuchar_bus: bool = true
## Usar el motor de CPU aunque haya GPU (para comparar; muy lento en mapas grandes).
@export var forzar_cpu: bool = false
## Ajustes de paint/. Si se deja vacío, se cargan los de AjustesPintura.RUTA_POR_DEFECTO.
@export var ajustes: AjustesPintura

var ficha_pieza: FichaPieza
var producto: FichaProducto
var pistola: FichaPistola

var _malla_instancia: MeshInstance3D
var _geometria: MapaGeometria
var _modelo: ModeloPulverizacion
var _motor: MotorPintura
var _material: ShaderMaterial
var _activa := false
var _anterior: TelemetriaPistola
var _reloj_s := 0.0
var _ultimo_deposito_s := -INF
var _desde_acabado_s := 0.0
var _acabado_pendiente := false
var _emitida_ml := 0.0
var _depositada_ml := 0.0
var _generacion := 0
var _criterios: CriteriosEvaluacion


func _ready() -> void:
	if ajustes == null:
		ajustes = AjustesPintura.por_defecto()
	if escuchar_bus:
		EventBus.sesion_iniciada.connect(_al_iniciar_sesion)
		EventBus.telemetria_pistola_actualizada.connect(depositar)
		EventBus.sesion_terminada.connect(_al_terminar_sesion)


func _exit_tree() -> void:
	_liberar_motor()


func _process(delta: float) -> void:
	if _motor == null:
		return
	_reloj_s += delta
	_desde_acabado_s += delta
	var periodo := 1.0 / ajustes.frecuencia_acabado_hz
	if not _motor.es_gpu():
		periodo = maxf(periodo, PERIODO_MINIMO_ACABADO_CPU_S)
	if _desde_acabado_s < periodo:
		return
	# Mientras quede pintura húmeda hay que seguir actualizando el oreo.
	var humeda := _reloj_s - _ultimo_deposito_s < 5.0 * _motor.tiempo_oreo_s
	if _acabado_pendiente or (humeda and _motor.es_gpu()):
		actualizar_acabado_ahora()


## Prepara la pieza para pintar. Devuelve false (y avisa por consola) si no se puede.
## malla_instancia: la malla a pintar; si es null se usa el nodo `malla`.
func inicializar(ficha_pieza_: FichaPieza, producto_: FichaProducto, pistola_: FichaPistola,
		malla_instancia: MeshInstance3D = null) -> bool:
	if ajustes == null:
		ajustes = AjustesPintura.por_defecto()
	_liberar_motor()
	_activa = false
	for par: Array in [[ficha_pieza_, "pieza"], [producto_, "producto"], [pistola_, "pistola"], [ajustes, "ajustes de pintura"]]:
		if par[0] == null:
			push_error("SuperficiePintable: falta la ficha de %s." % par[1])
			return false
		var errores: PackedStringArray = par[0].validar()
		if not errores.is_empty():
			push_error("SuperficiePintable: ficha de %s incorrecta: %s" % [par[1], " ".join(errores)])
			return false
	ficha_pieza = ficha_pieza_
	producto = producto_
	pistola = pistola_
	_criterios = Fichas.criterios(ficha_pieza.criterios_evaluacion_id)
	_malla_instancia = malla_instancia if malla_instancia != null else get_node_or_null(malla) as MeshInstance3D
	if _malla_instancia == null or _malla_instancia.mesh == null:
		push_error("SuperficiePintable: no hay MeshInstance3D con malla que pintar.")
		return false

	var usa_gpu := not forzar_cpu and MotorPinturaGPU.disponible()
	_modelo = ModeloPulverizacion.crear(pistola, ajustes)
	if usa_gpu:
		_motor = _crear_motor(true)
	if _motor == null:
		if usa_gpu:
			push_warning("SuperficiePintable: la GPU no está disponible; se pinta en CPU a baja resolución.")
		_motor = _crear_motor(false)
	if _motor == null:
		return false
	_configurar_motor()
	_crear_material()
	_reiniciar_contabilidad()
	_motor.actualizar_acabado(_reloj_s)
	_activa = true
	inicializada.emit()
	return true


func esta_lista() -> bool:
	return _motor != null


func usa_gpu() -> bool:
	return _motor != null and _motor.es_gpu()


## Tamaño del mapa de espesor (texels).
func resolucion() -> Vector2i:
	return Vector2i(_geometria.ancho, _geometria.alto) if _geometria != null else Vector2i.ZERO


## Suma la pintura de una muestra de telemetría (normalmente desde EventBus).
## El depósito cubre el intervalo entre la muestra anterior y esta.
func depositar(telemetria: TelemetriaPistola) -> void:
	if not _activa or telemetria == null:
		return
	# gun/ puede reutilizar el mismo objeto en cada frame: se guarda una copia.
	var muestra := telemetria.duplicate() as TelemetriaPistola
	var subpasos := _modelo.subpasos(_anterior, muestra)
	_anterior = muestra
	_reloj_s = muestra.tiempo_s
	if subpasos.is_empty():
		return
	var emitido_ml := ModeloPulverizacion.volumen_emitido_ml(subpasos)
	_emitida_ml += emitido_ml
	_ultimo_deposito_s = muestra.tiempo_s
	_acabado_pendiente = true
	_motor.depositar(subpasos, muestra.tiempo_s, _al_contabilizar.bind(muestra, emitido_ml, _generacion))


## Deja la pieza sin pintura y pone a cero la contabilidad.
func reiniciar() -> void:
	if _motor == null:
		return
	_motor.reiniciar()
	_reiniciar_contabilidad()
	_motor.actualizar_acabado(_reloj_s)
	reiniciada.emit()


## Recalcula ya la textura de acabado (normalmente se hace sola en _process).
func actualizar_acabado_ahora() -> void:
	if _motor == null:
		return
	_motor.actualizar_acabado(_reloj_s)
	_acabado_pendiente = false
	_desde_acabado_s = 0.0


## Contabilidad de la práctica (ml). En GPU los últimos 2–3 frames pueden no estar
## aún en pintura_depositada_ml (ver depositos_pendientes).
func contabilidad() -> Dictionary:
	return {
		"pintura_emitida_ml": _emitida_ml,
		"pintura_depositada_ml": _depositada_ml,
		"overspray_ml": maxf(_emitida_ml - _depositada_ml, 0.0),
		"eficiencia_transferencia": eficiencia_transferencia(),
		"depositos_pendientes": _motor.depositos_pendientes() if _motor != null else 0,
	}


## Fracción de la pintura emitida que ha llegado a la pieza (0–1).
func eficiencia_transferencia() -> float:
	return clampf(_depositada_ml / _emitida_ml, 0.0, 1.0) if _emitida_ml > 0.0 else 0.0


## Espesor húmedo (µm) de cada texel a resolución completa (Image FORMAT_RF).
## Los texels fuera de la pieza valen 0 (ver obtener_mapa_area). Lectura síncrona.
func obtener_mapa_espesor() -> Image:
	if _motor == null:
		return null
	return Image.create_from_data(_geometria.ancho, _geometria.alto, false, Image.FORMAT_RF,
			_motor.leer_espesor().to_byte_array())


## Superficie de pieza (m²) que representa cada texel (Image FORMAT_RF; 0 = fuera de la pieza).
func obtener_mapa_area() -> Image:
	if _geometria == null:
		return null
	return Image.create_from_data(_geometria.ancho, _geometria.alto, false, Image.FORMAT_RF,
			_geometria.areas().to_byte_array())


## Mapa de espesor de la práctica (MapaEspesor, la única fuente de verdad) agrupado
## en bloques para que su lado no pase de lado_maximo (0 = resolución completa):
## espesor húmedo, área y punto de la pieza de cada texel, y la pintura emitida.
## Lectura síncrona (en GPU espera a la tarjeta): usarla al terminar, no cada frame.
func obtener_mapa(lado_maximo: int = 0) -> MapaEspesor:
	if _motor == null:
		return null
	var mapa := MapaEspesor.desde_texels(_motor.leer_espesor(), _geometria.posicion_area,
			_geometria.ancho, _geometria.alto, lado_maximo, producto.solidos_volumen_pct / 100.0)
	mapa.volumen_emitido_ml = _emitida_ml
	return mapa


## Espesor húmedo (µm) en GPU, textura de un canal de coma flotante (usar filter_nearest).
func obtener_textura_espesor() -> Texture2D:
	return _motor.textura_espesor() if _motor != null else null


## Textura de acabado (ver MotorPintura.textura_acabado), p. ej. para un mapa de calor en vivo.
func obtener_textura_acabado() -> Texture2D:
	return _motor.textura_acabado() if _motor != null else null


## Guarda el mapa de espesor y la contabilidad en un fichero (p. ej. "user://practica.pintura").
func guardar_estado(ruta: String) -> Error:
	if _motor == null:
		return ERR_UNCONFIGURED
	var fichero := FileAccess.open_compressed(ruta, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if fichero == null:
		return FileAccess.get_open_error()
	fichero.store_var({
		"formato": FORMATO_ESTADO,
		"version": VERSION_ESTADO,
		"pieza_id": ficha_pieza.id,
		"producto_id": producto.id,
		"pistola_id": pistola.id,
		"ancho": _geometria.ancho,
		"alto": _geometria.alto,
		"espesor_humedo_um": _motor.leer_espesor(),
		"pintura_emitida_ml": _emitida_ml,
	})
	fichero.close()
	return OK


## Carga un estado guardado con guardar_estado(). La pieza y la resolución deben coincidir.
## La pintura cargada se considera seca; la pintura depositada se recalcula del mapa.
func cargar_estado(ruta: String) -> Error:
	if _motor == null:
		return ERR_UNCONFIGURED
	var fichero := FileAccess.open_compressed(ruta, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if fichero == null:
		return FileAccess.get_open_error()
	var datos: Variant = fichero.get_var()
	fichero.close()
	if not (datos is Dictionary) or datos.get("formato", "") != FORMATO_ESTADO:
		push_error("SuperficiePintable: '%s' no es un estado de pintura." % ruta)
		return ERR_FILE_UNRECOGNIZED
	if int(datos.get("version", 0)) != VERSION_ESTADO:
		push_error("SuperficiePintable: versión de estado no soportada en '%s'." % ruta)
		return ERR_FILE_UNRECOGNIZED
	if datos.get("pieza_id", "") != ficha_pieza.id:
		push_error("SuperficiePintable: el estado es de la pieza '%s', no de '%s'." % [datos.get("pieza_id", ""), ficha_pieza.id])
		return ERR_INVALID_DATA
	var espesor: Variant = datos.get("espesor_humedo_um")
	if int(datos.get("ancho", 0)) != _geometria.ancho or int(datos.get("alto", 0)) != _geometria.alto \
			or not (espesor is PackedFloat32Array) or espesor.size() != _geometria.ancho * _geometria.alto:
		push_error("SuperficiePintable: el estado tiene otra resolución de mapa (¿guardado en otra plataforma?).")
		return ERR_INVALID_DATA
	_generacion += 1
	_motor.reiniciar()
	_motor.escribir_espesor(espesor)
	_anterior = null
	_emitida_ml = float(datos.get("pintura_emitida_ml", 0.0))
	_depositada_ml = 0.0
	var areas := _geometria.areas()
	for i in areas.size():
		_depositada_ml += espesor[i] * areas[i]
	_ultimo_deposito_s = -INF
	actualizar_acabado_ahora()
	return OK


func _al_iniciar_sesion(_id_sesion: String, ficha_pieza_: FichaPieza, producto_: FichaProducto,
		pistola_: FichaPistola) -> void:
	_reloj_s = 0.0
	inicializar(ficha_pieza_, producto_, pistola_)


func _al_terminar_sesion(id_sesion: String, motivo: StringName) -> void:
	_activa = false
	_anterior = null
	if motivo == &"completada" and _motor != null:
		_publicar_mapa(id_sesion)


## Lee el mapa en el frame siguiente (el menú ya enseña "evaluando") y lo publica.
func _publicar_mapa(id_sesion: String) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if _motor == null or not is_inside_tree():
		return
	var lado := _criterios.resolucion_mapa_evaluacion if _criterios != null else 0
	EventBus.mapa_espesor_listo.emit(id_sesion, obtener_mapa(lado))


func _al_contabilizar(depositado_ml: float, telemetria: TelemetriaPistola, emitido_ml: float, generacion: int) -> void:
	if generacion != _generacion:
		return
	_depositada_ml += depositado_ml
	pintura_contabilizada.emit(telemetria, emitido_ml, depositado_ml)
	EventBus.pintura_aplicada.emit(telemetria, emitido_ml, depositado_ml)


func _crear_motor(gpu: bool) -> MotorPintura:
	var lado := ajustes.resolucion_mapa(ficha_pieza, gpu, _maximo_plataforma())
	_geometria = MapaGeometria.new()
	if not _geometria.hornear(_malla_instancia.mesh, _malla_instancia.global_transform,
			lado, lado, ajustes.canal_uv, ajustes.margen_texels):
		push_error("SuperficiePintable: la malla de '%s' no tiene superficie pintable (¿faltan UV?)." % ficha_pieza.id)
		_geometria = null
		return null
	var motor: MotorPintura = MotorPinturaGPU.new() if gpu else MotorPinturaCPU.new()
	if not motor.preparar(_geometria, _modelo):
		motor.liberar()
		return null
	return motor


func _configurar_motor() -> void:
	if _criterios != null:
		var humedo_objetivo := producto.seco_a_humedo_um(ficha_pieza.objetivo_seco_um(producto))
		_motor.umbral_descuelgue_um = _criterios.factor_descuelgue * humedo_objetivo
	else:
		push_warning("SuperficiePintable: sin criterios de evaluación no se dibujan descuelgues.")
		_motor.umbral_descuelgue_um = 0.0
	_motor.metros_por_micra_exceso = ajustes.metros_por_micra_exceso
	_motor.longitud_maxima_descuelgue_m = ajustes.longitud_maxima_descuelgue_m
	_motor.muestras_descuelgue = ajustes.muestras_descuelgue
	_motor.pendiente_minima_descuelgue = ajustes.pendiente_minima_descuelgue
	_motor.abultamiento_labio_descuelgue = ajustes.abultamiento_labio_descuelgue
	_motor.tiempo_oreo_s = ajustes.tiempo_oreo_s(producto)
	_motor.incremento_minimo_humedo_um = ajustes.incremento_minimo_humedo_um


func _crear_material() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER_ACABADO
	var parametros := {
		"textura_acabado": _motor.textura_acabado(),
		"usar_uv2": ajustes.canal_uv == 1,
		"color_pintura": producto.color,
		"color_metal": ajustes.color_metal,
		"rugosidad_metal": ajustes.rugosidad_metal,
		"fraccion_solidos": producto.solidos_volumen_pct / 100.0,
		"espesor_seco_objetivo_um": ficha_pieza.objetivo_seco_um(producto),
		"espesor_cubricion_um": ajustes.espesor_cubricion_um(producto),
		"rugosidad_seca": ajustes.rugosidad_seca(producto),
		"rugosidad_humeda": ajustes.rugosidad_humeda,
		"rugosidad_poco_espesor": ajustes.rugosidad_poco_espesor,
		"ratio_mate": ajustes.ratio_mate,
		"ratio_brillo": ajustes.ratio_brillo,
		"porosidad_maxima": ajustes.porosidad_maxima,
		"oscurecimiento_humedo": ajustes.oscurecimiento_humedo,
		"exageracion_relieve": ajustes.exageracion_relieve,
		"piel_naranja_amplitud_um": ajustes.piel_naranja_amplitud_um,
		"piel_naranja_longitud_onda_m": ajustes.piel_naranja_longitud_onda_m,
		"piel_naranja_ganancia_gradiente": ajustes.piel_naranja_ganancia_gradiente,
		"piel_naranja_factor_humedo": ajustes.piel_naranja_factor_humedo,
		"clearcoat_seco": ajustes.clearcoat_seco(producto),
		"clearcoat_rugosidad": ajustes.clearcoat_rugosidad,
	}
	for nombre: String in parametros:
		_material.set_shader_parameter(nombre, parametros[nombre])
	# Solo en las superficies con UV pintables: el resto (trasera y cantos de las
	# piezas de pieces/) conserva su material.
	for superficie: int in _geometria.superficies_pintables:
		_malla_instancia.set_surface_override_material(superficie, _material)


## Tope de resolución del preset de calidad de la plataforma (autoload Calidad de core/).
func _maximo_plataforma() -> int:
	var calidad := get_node_or_null(^"/root/Calidad")
	if calidad != null and calidad.has_method(&"resolucion_mapa_pintura"):
		return int(calidad.call(&"resolucion_mapa_pintura", ficha_pieza))
	return ficha_pieza.resolucion_mapa_espesor


func _reiniciar_contabilidad() -> void:
	_generacion += 1
	_emitida_ml = 0.0
	_depositada_ml = 0.0
	_anterior = null
	_ultimo_deposito_s = -INF
	_acabado_pendiente = false


func _liberar_motor() -> void:
	if _motor != null:
		_motor.liberar()
		_motor = null
