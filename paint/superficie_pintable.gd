class_name SuperficiePintable
extends Node
## Componente que hace pintable una pieza. Interfaz pública de paint/.
##
## Se añade como hijo de la MeshInstance3D de la pieza (o se indica la malla en
## `malla`). Al empezar la sesión crea el mapa de espesor (en GPU si se puede) con
## la geometría de la pieza horneada en espacio UV y pone a la malla el material
## de acabado.
##
## Horneado por adelantado: si se sabe qué pieza es (ficha_prevista, la pone pieces/
## al montarla), la geometría se hornea en otro hilo (HorneadoPieza) en cuanto la
## pieza está en su sitio, y otra vez si se mueve (altura del caballete). Al empezar
## a pintar ya está hecha y no se para la imagen. Si se repite la misma pieza, se
## reutiliza.
##
## Escucha en EventBus: sesion_iniciada, telemetria_pistola_actualizada, sesion_terminada.
## Emite en EventBus:
##   preparacion_pintura(id, preparando) mientras hornea por adelantado (GestorSesion
##     no empieza a pintar hasta que acaba: la cuenta atrás espera).
##   pintura_aplicada(telemetria, volumen_emitido_ml, volumen_depositado_ml).
##     En GPU el volumen depositado se conoce 2–3 frames después de la muestra, así
##     que llega con ese retraso (con la telemetría de su muestra).
##   mapa_espesor_listo(id_sesion, mapa) al completarse la práctica: el MapaEspesor
##     a la resolución de evaluación (CriteriosEvaluacion.resolucion_mapa_evaluacion),
##     con las capas de la aplicación como metadato (ver CapasPintura).
##     Llega unos frames después, sin parar la imagen: la tarjeta se lee de forma
##     asíncrona y el mapa se agrupa en otro hilo (obtener_mapa_async).
##
## Presión de aire: la de AjustesPintura.presion_aire_bar al empezar; se cambia con
## establecer_presion_aire() (p. ej. desde un regulador de gun/ o ui/).
##
## Lo que se activa en cada plataforma (oclusión, bordes, niebla de overspray) sale
## de CalidadPintura: data/ajustes_pintura/calidad/<id del preset de Calidad>.tres.
##
## Uso sin bus (tests, demo):
##     superficie.inicializar(ficha_pieza, producto, pistola)
##     superficie.depositar(telemetria)   # una vez por muestra

## Se emite al conocer el volumen de cada depósito (lo mismo que EventBus.pintura_aplicada).
signal pintura_contabilizada(telemetria: TelemetriaPistola, volumen_emitido_ml: float, volumen_depositado_ml: float)
signal inicializada
signal reiniciada

## 2: guarda también las capas de la aplicación (pulverizado seco, manos, descuelgues).
const VERSION_ESTADO := 2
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
## Qué efectos se calculan en esta plataforma. Si se deja vacío, el que corresponde
## al preset del autoload Calidad (o el de PC si no hay autoload).
@export var calidad: CalidadPintura

## Pieza que se va a pintar, si se sabe antes de empezar (la pone pieces/ al montar
## la pieza). Con ella y escuchar_bus, la geometría se hornea por adelantado.
var ficha_prevista: FichaPieza

var ficha_pieza: FichaPieza
var producto: FichaProducto
var pistola: FichaPistola

var _malla_instancia: MeshInstance3D
var _geometria: MapaGeometria
var _modelo: ModeloPulverizacion
var _motor: MotorPintura
var _material: ShaderMaterial
var _activa := false
## Dónde estaba la malla cuando se horneó su geometría (ver _a_pieza_horneada()).
var _transform_horneado := Transform3D.IDENTITY
var _anterior: TelemetriaPistola
var _reloj_s := 0.0
var _ultimo_deposito_s := -INF
## Segundos de secado adelantados (EventBus.secado_adelantado: «Dejar secar», el tiempo salta de
## golpe). Se suman al instante de cada muestra: la película ha oreado ese tiempo de más.
var _adelanto_s := 0.0
var _desde_acabado_s := 0.0
var _acabado_pendiente := false
var _emitida_ml := 0.0
var _depositada_ml := 0.0
var _generacion := 0
var _criterios: CriteriosEvaluacion
var _configuracion: ConfiguracionMotor
var _niebla: NieblaOverspray
## La rutina de preparación del intento (EstadoRutina; la manda EventBus.rutina_aplicada antes de empezar) y los sitios de motas que
## reparte para esta pieza. Sin rutina pedida no hay motas y el depósito no lee los sitios (coste 0).
var _rutina: EstadoRutina = null
var _sitios_motas: SitiosDefectos = null
## Capas de render de la malla antes de ponerla en la capa propia (niebla).
var _capas_render_originales := -1
## Presión de aire actual (bar) y las condiciones de pulverizado que le corresponden.
var _presion_bar := 0.0
## Boquilla montada (mm; 0 = la de la ficha) y umbral de descuelgue sin el efecto de la boquilla.
var _boquilla_mm := 0.0
var _umbral_descuelgue_base_um := 0.0
var _condiciones: CondicionesPulverizacion
## Presión media y máxima mientras salía pintura (para la evaluación).
var _presion_por_ml := 0.0
var _presion_maxima_bar := 0.0
var _inicio_us := 0
## Horneado por adelantado: la última geometría hecha y los datos con que se hizo
## (ver _datos_de_horneado), el horneado en marcha y los suyos, y los de uno fallido
## (para no repetirlo en cada frame).
var _geometria_preparada: MapaGeometria
var _datos_preparada: Array = []
var _horneado: HorneadoPieza
var _serie_horneado := 0
var _datos_horneado: Array = []
var _datos_fallidos: Array = []
var _avisado_preparando := false
## Hay una lectura en vivo del mapa en marcha (EventBus.lectura_mapa_pedida).
var _lectura_en_marcha := false


func _ready() -> void:
	if ajustes == null:
		ajustes = AjustesPintura.por_defecto()
	if escuchar_bus:
		EventBus.sesion_iniciada.connect(_al_iniciar_sesion)
		EventBus.rutina_aplicada.connect(aplicar_rutina)
		EventBus.telemetria_pistola_actualizada.connect(depositar)
		EventBus.sesion_terminada.connect(_al_terminar_sesion)
		EventBus.presion_aire_cambiada.connect(establecer_presion_aire)
		EventBus.boquilla_cambiada.connect(establecer_boquilla)
		EventBus.lectura_mapa_pedida.connect(_al_pedir_lectura)
		EventBus.secado_adelantado.connect(adelantar_secado)
		if ficha_prevista != null:
			# La pieza aún no está en su sitio (pieces/ la coloca después de añadirla):
			# el horneado empieza en el primer _process.
			_avisar_preparando(true)


func _exit_tree() -> void:
	_avisar_preparando(false)
	_liberar_motor()
	# Si ya no queda ninguna pieza que los use (vuelta a la portada), fuera los shaders.
	if escuchar_bus:
		MotorPinturaGPU.liberar_compartidos()


func _process(delta: float) -> void:
	if escuchar_bus and ficha_prevista != null and not _activa:
		_preparar_por_adelantado()
		# Con la pieza en el menú, los shaders de la pintura se compilan por adelantado
		# (uno por frame): al empezar a pintar ya están.
		if not forzar_cpu and MotorPinturaGPU.disponible():
			MotorPinturaGPU.precalentar()
	if _motor == null:
		return
	_reloj_s += delta
	_desde_acabado_s += delta
	var periodo := 1.0 / calidad.frecuencia_acabado_hz
	if not _motor.es_gpu():
		periodo = maxf(periodo, PERIODO_MINIMO_ACABADO_CPU_S)
	if _desde_acabado_s < periodo:
		return
	# Mientras quede pintura húmeda hay que seguir actualizando el oreo y los
	# descuelgues, que siguen cayendo hasta que la película orea.
	var vida := 5.0 * _configuracion.constante_fluidez_s
	var humeda := _reloj_s - _ultimo_deposito_s < vida
	if _acabado_pendiente or (humeda and _motor.es_gpu()):
		actualizar_acabado_ahora()


## Prepara la pieza para pintar. Devuelve false (y avisa por consola) si no se puede.
## malla_instancia: la malla a pintar; si es null se usa el nodo `malla`.
func inicializar(ficha_pieza_: FichaPieza, producto_: FichaProducto, pistola_: FichaPistola,
		malla_instancia: MeshInstance3D = null) -> bool:
	if ajustes == null:
		ajustes = AjustesPintura.por_defecto()
	if calidad == null:
		calidad = CalidadPintura.para_preset(_id_preset_calidad())
	_inicio_us = Time.get_ticks_usec()
	_liberar_motor()
	_activa = false
	_lectura_en_marcha = false
	for par: Array in [[ficha_pieza_, "pieza"], [producto_, "producto"], [pistola_, "pistola"],
			[ajustes, "ajustes de pintura"], [calidad, "calidad de pintura"]]:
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
	if producto.presion_recomendada_bar > 0.0:
		# Los efectos de la presión (piel de naranja, pulverizado seco…) se miden respecto
		# a la que pide la hoja técnica del producto.
		_modelo.presion_recomendada_bar = producto.presion_recomendada_bar
	_configuracion = ConfiguracionMotor.crear(ajustes, calidad, producto, ficha_pieza, _criterios)
	_umbral_descuelgue_base_um = _configuracion.umbral_descuelgue_um
	_aplicar_boquilla()
	if _criterios == null:
		push_warning("SuperficiePintable: sin criterios de evaluación no se dibujan descuelgues.")
	_presion_bar = ajustes.presion_admitida(ajustes.presion_aire_bar)
	_condiciones = _condiciones_con_viscosidad(_presion_bar)
	if usa_gpu:
		_motor = _crear_motor(true)
	if _motor == null:
		if usa_gpu:
			push_warning("SuperficiePintable: la GPU no está disponible; se pinta en CPU a baja resolución.")
		_motor = _crear_motor(false)
	if _motor == null:
		return false
	_crear_material()
	_crear_niebla()
	_reiniciar_contabilidad()
	_motor.actualizar_acabado(_reloj_s)
	_configurar_rutina()
	# La geometría horneada está en coordenadas del mundo con la pieza así colocada.
	_transform_horneado = _malla_instancia.global_transform
	_activa = true
	_anotar("pintura: preparar pieza", _inicio_us)
	inicializada.emit()
	return true


func esta_lista() -> bool:
	return _motor != null


func usa_gpu() -> bool:
	return _motor != null and _motor.es_gpu()


## true si la geometría de la pieza, tal como está colocada ahora, ya está horneada
## por adelantado (ver ficha_prevista): al empezar a pintar no habrá que esperar.
func geometria_preparada() -> bool:
	if ficha_prevista == null or _horneado != null or not is_inside_tree():
		return false
	var datos := _datos_previstos(get_node_or_null(malla) as MeshInstance3D)
	return not datos.is_empty() and datos == _datos_preparada


## Tamaño del mapa de espesor (texels).
func resolucion() -> Vector2i:
	return Vector2i(_geometria.ancho, _geometria.alto) if _geometria != null else Vector2i.ZERO


## Cambia la presión de aire de la pistola (bar; se recorta al rango de AjustesPintura).
## Afecta a la eficiencia, la anchura del abanico, el pulverizado seco, la humedad
## con que llega la pintura y la piel de naranja. Al empezar cada práctica vuelve a
## la de AjustesPintura.presion_aire_bar.
func establecer_presion_aire(presion_bar: float) -> void:
	if ajustes == null:
		ajustes = AjustesPintura.por_defecto()
	_presion_bar = ajustes.presion_admitida(presion_bar)
	if _modelo != null:
		_condiciones = _condiciones_con_viscosidad(_presion_bar)
		if _material != null:
			_material.set_shader_parameter("factor_piel_naranja_presion", _condiciones.factor_piel_naranja)


## Las condiciones de la presión con la piel de naranja de la viscosidad de la mezcla del producto: una viscosidad por encima
## del máximo de la ficha atomiza mal y multiplica la piel de naranja (AjustesPintura.factor_viscosidad_piel_naranja; con una
## viscosidad dentro del rango vale 1). Es el mismo uniforme del material que ya usa la presión baja: no hay modelo nuevo.
func _condiciones_con_viscosidad(presion_bar: float) -> CondicionesPulverizacion:
	var condiciones := _modelo.condiciones(presion_bar)
	condiciones.factor_piel_naranja *= ajustes.factor_viscosidad_piel_naranja(producto)
	return condiciones


## Boquilla montada en la pistola (mm; EventBus.boquilla_cambiada). Si no es de las del
## producto, la película descuelga antes (AjustesPintura.factor_descuelgue_boquilla_inadecuada).
## El caudal ya llega cambiado en la telemetría.
func establecer_boquilla(diametro_mm: float) -> void:
	_boquilla_mm = diametro_mm
	_aplicar_boquilla()


func boquilla_mm() -> float:
	return _boquilla_mm


func _aplicar_boquilla() -> void:
	if _configuracion == null or producto == null:
		return
	var factor := 1.0
	if _boquilla_mm > 0.0 and not producto.boquilla_adecuada(_boquilla_mm):
		factor = ajustes.factor_descuelgue_boquilla_inadecuada
	_configuracion.umbral_descuelgue_um = _umbral_descuelgue_base_um * factor


## Presión de aire actual (bar).
func presion_aire_bar() -> float:
	return _presion_bar


## Condiciones de pulverizado con la presión actual (eficiencia, abanico, pulverizado seco…).
func condiciones_pulverizado() -> CondicionesPulverizacion:
	return _condiciones


## Niebla de overspray (null si la plataforma no la tiene activada).
func obtener_niebla() -> NieblaOverspray:
	return _niebla


## Suma la pintura de una muestra de telemetría (normalmente desde EventBus).
## El depósito cubre el intervalo entre la muestra anterior y esta.
func depositar(telemetria: TelemetriaPistola) -> void:
	if not _activa or telemetria == null:
		return
	# gun/ crea una muestra nueva en cada frame y no la vuelve a tocar: solo se copia
	# si hay que corregirla (pieza girada desde que se horneó). Copiar en cada frame
	# (Resource.duplicate) costaba en el hilo principal sin hacer falta.
	var muestra := _a_pieza_horneada(telemetria)
	var condiciones := _condiciones
	var subpasos := _modelo.subpasos(_anterior, muestra, condiciones.factor_abanico)
	_anterior = muestra
	var instante_s := muestra.tiempo_s + _adelanto_s
	_reloj_s = instante_s
	if subpasos.is_empty():
		return
	var emitido_ml := ModeloPulverizacion.volumen_emitido_ml(subpasos)
	_emitida_ml += emitido_ml
	if _sitios_motas != null:
		# La pistola sigue purgándose con la pintura que gasta: la carga de suciedad baja con los ml que han salido antes de esta muestra.
		_motor.establecer_carga_motas(_rutina.carga_suciedad(_emitida_ml - emitido_ml))
	_presion_por_ml += condiciones.presion_bar * emitido_ml
	_presion_maxima_bar = maxf(_presion_maxima_bar, condiciones.presion_bar)
	_ultimo_deposito_s = instante_s
	_acabado_pendiente = true
	_motor.depositar(subpasos, instante_s, condiciones,
			_al_contabilizar.bind(muestra, emitido_ml, condiciones.factor_eficiencia, _generacion))


## La rutina de preparación del intento que empieza (EventBus.rutina_aplicada llega antes que sesion_iniciada): la boquilla sucia tuerce
## el abanico y la pistola mal purgada tiene una carga de suciedad que saca motas. Se puede llamar antes o después de inicializar().
func aplicar_rutina(estado: EstadoRutina) -> void:
	_rutina = estado
	# Con una práctica en marcha se aplica ya; si no, inicializar() lo hace al terminar de preparar la pieza (no se reparten sitios dos veces).
	if _activa:
		_configurar_rutina()


## Los sitios de motas de este intento (null si no hay): para tests.
func sitios_motas() -> SitiosDefectos:
	return _sitios_motas


func _configurar_rutina() -> void:
	_sitios_motas = null
	if _motor == null or _modelo == null:
		return
	var pedida := _rutina != null and _rutina.pedida
	_modelo.asimetria_abanico = _rutina.asimetria_abanico() if pedida else 0.0
	_motor.establecer_carga_motas(0.0)
	if pedida and _rutina.hay_motas_posibles():
		_sitios_motas = SitiosDefectos.generar(_geometria, _rutina.motas_densidad_dm2, _rutina.motas_semilla, _rutina.motas_rejilla)
		_motor.establecer_sitios_motas(_sitios_motas.u_por_texel, _rutina.motas_espesor_um)
	else:
		_motor.establecer_sitios_motas(PackedFloat32Array(), 0.0)


## Si la pieza se ha movido desde que se horneó (p. ej. el alumno gira la sección de
## fuselaje en el soporte giratorio), pasa la muestra a donde estaba la pieza al
## hornearla: pintar la pieza girada es lo mismo que pintarla sin girar con la pistola
## girada al revés. Así no hay que volver a hornear (sería un tirón).
## Devuelve la muestra corregida (una copia) o la misma si no hace falta corregirla.
func _a_pieza_horneada(original: TelemetriaPistola) -> TelemetriaPistola:
	if _malla_instancia == null or not is_instance_valid(_malla_instancia) or not _malla_instancia.is_inside_tree():
		return original
	var actual := _malla_instancia.global_transform
	if actual.is_equal_approx(_transform_horneado):
		return original
	var muestra := original.duplicate() as TelemetriaPistola
	var correccion := _transform_horneado * actual.affine_inverse()
	muestra.posicion_boquilla_m = correccion * muestra.posicion_boquilla_m
	muestra.direccion = (correccion.basis * muestra.direccion).normalized()
	muestra.eje_abanico = (correccion.basis * muestra.eje_abanico).normalized()
	muestra.velocidad_m_s = correccion.basis * muestra.velocidad_m_s
	muestra.punto_impacto_m = correccion * muestra.punto_impacto_m
	muestra.normal_superficie = correccion.basis * muestra.normal_superficie
	return muestra


## Deja la pieza sin pintura y pone a cero la contabilidad.
func reiniciar() -> void:
	if _motor == null:
		return
	_motor.reiniciar()
	_reiniciar_contabilidad()
	if _niebla != null:
		_niebla.limpiar()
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
## Lleva como metadato las capas de la aplicación (CapasPintura.META).
## Lectura síncrona (en GPU espera a la tarjeta y el agrupado se hace aquí): para
## tests y herramientas. Al terminar una práctica, obtener_mapa_async().
func obtener_mapa(lado_maximo: int = 0) -> MapaEspesor:
	if _motor == null:
		return null
	return _componer_mapa(_motor.leer_espesor(), _motor.leer_capas(), _geometria, lado_maximo,
			producto.solidos_volumen_pct / 100.0, _emitida_ml, _datos_practica())


## Lo mismo que obtener_mapa(), sin parar la imagen: el motor lee la tarjeta de forma
## asíncrona y el agrupado se hace en otro hilo. Unos frames después llama, en el
## hilo principal, a al_terminar(mapa: MapaEspesor) (mapa null si no hay pieza
## preparada). Lo que se pinte después de pedirlo no sale en el mapa.
## Con ligera = true el mapa solo trae, de las capas, la caída de las chorreras
## (lecturas en vivo: menú de mano y panel de cobertura).
func obtener_mapa_async(lado_maximo: int, al_terminar: Callable, ligera: bool = false) -> void:
	if _motor == null:
		al_terminar.call(null)
		return
	_motor.pedir_datos_mapa(_al_tener_datos_mapa(_geometria, lado_maximo, producto.solidos_volumen_pct / 100.0,
			_emitida_ml, _datos_practica(), al_terminar), ligera)


## Capas de la aplicación a resolución completa (ver MotorPintura.CAPAS).
## Lectura síncrona: usarla al terminar, no cada frame.
func obtener_capas() -> Dictionary:
	return _motor.leer_capas() if _motor != null else {}


## Espesor húmedo (µm) en GPU, textura de un canal de coma flotante (usar filter_nearest).
func obtener_textura_espesor() -> Texture2D:
	return _motor.textura_espesor() if _motor != null else null


## Textura de acabado (ver MotorPintura.textura_acabado), p. ej. para un mapa de calor en vivo.
func obtener_textura_acabado() -> Texture2D:
	return _motor.textura_acabado() if _motor != null else null


## Textura de la aplicación (ver MotorPintura.textura_aplicacion): pulverizado seco.
func obtener_textura_aplicacion() -> Texture2D:
	return _motor.textura_aplicacion() if _motor != null else null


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
		"capas": _motor.leer_capas(),
		"pintura_emitida_ml": _emitida_ml,
	})
	fichero.close()
	return OK


## Carga un estado guardado con guardar_estado(). La pieza y la resolución deben coincidir.
## La pintura cargada se considera seca (los descuelgues quedan como acabaron); la
## pintura depositada se recalcula del mapa. Acepta estados de la versión 1 (sin capas).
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
	if not int(datos.get("version", 0)) in [1, VERSION_ESTADO]:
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
	var capas: Variant = datos.get("capas", {})
	_motor.escribir_espesor(espesor, capas if capas is Dictionary else {})
	_anterior = null
	_emitida_ml = float(datos.get("pintura_emitida_ml", 0.0))
	_depositada_ml = 0.0
	var areas := _geometria.areas()
	for i in areas.size():
		_depositada_ml += espesor[i] * areas[i]
	_ultimo_deposito_s = -INF
	actualizar_acabado_ahora()
	return OK


## La pintura ha secado "segundos" de más («Dejar secar»: el tiempo salta de golpe, sin esperas reales):
## el oreo y los descuelgues avanzan lo mismo. Sin coste por frame: solo suma al reloj.
func adelantar_secado(segundos: float) -> void:
	if _motor == null or segundos <= 0.0:
		return
	# Si aún había película húmeda, una actualización más del acabado (a la frecuencia de
	# siempre) enseña cómo ha oreado; seca, no hace falta redibujar nada.
	if _configuracion != null and _reloj_s - _ultimo_deposito_s < 5.0 * _configuracion.constante_fluidez_s:
		_acabado_pendiente = true
	_adelanto_s += segundos
	_reloj_s += segundos


func _al_iniciar_sesion(_id_sesion: String, ficha_pieza_: FichaPieza, producto_: FichaProducto,
		pistola_: FichaPistola) -> void:
	_reloj_s = 0.0
	_adelanto_s = 0.0
	inicializar(ficha_pieza_, producto_, pistola_)
	_avisar_preparando(false)


func _al_terminar_sesion(id_sesion: String, motivo: StringName) -> void:
	_activa = false
	_anterior = null
	if motivo == &"completada" and _motor != null:
		_publicar_mapa(id_sesion)


## Pide el mapa sin parar la imagen y lo publica cuando llega (unos frames después).
## Lectura en vivo para el menú de mano (EventBus.lectura_mapa_pedida). Solo contesta
## la superficie de la práctica en marcha.
func _al_pedir_lectura(lado_maximo: int) -> void:
	if not _activa or _motor == null:
		return
	# Varios pueden pedir a la vez (menú de mano y panel de cobertura): una sola lectura
	# en marcha; los que piden mientras tanto reciben esa misma.
	if _lectura_en_marcha:
		return
	_lectura_en_marcha = true
	# Con weakref: si la pieza se borra antes de que llegue la lectura, la lambda no la usa.
	var yo: WeakRef = weakref(self)
	obtener_mapa_async(maxi(lado_maximo, 8), func(mapa: MapaEspesor) -> void:
		var superficie := yo.get_ref() as SuperficiePintable
		if superficie != null:
			superficie._lectura_en_marcha = false
		EventBus.lectura_mapa_lista.emit(mapa), true)


func _publicar_mapa(id_sesion: String) -> void:
	if not is_inside_tree():
		return
	var lado := _criterios.resolucion_mapa_evaluacion if _criterios != null else 0
	var inicio := Time.get_ticks_usec()
	obtener_mapa_async(lado, _al_tener_mapa.bind(id_sesion))
	_anotar("pintura: pedir mapa", inicio)


func _al_tener_mapa(mapa: MapaEspesor, id_sesion: String) -> void:
	if mapa == null or not is_inside_tree():
		return
	EventBus.mapa_espesor_listo.emit(id_sesion, mapa)


## Datos de la práctica que acompañan a las capas en el metadato del mapa (ver CapasPintura).
func _datos_practica() -> Dictionary:
	return {
		"version": CapasPintura.VERSION,
		"umbral_fluido_descuelgue_um": _configuracion.umbral_descuelgue_um,
		"espera_entre_manos_s": producto.tiempo_oreo_s,
		"separacion_manos_s": _configuracion.separacion_manos_s,
		"presion_aire_bar": _presion_por_ml / _emitida_ml if _emitida_ml > 0.0 else _presion_bar,
		"presion_aire_maxima_bar": _presion_maxima_bar if _emitida_ml > 0.0 else _presion_bar,
		"presion_recomendada_bar": _modelo.presion_recomendada_bar if _modelo != null else ajustes.presion_recomendada_bar,
		"boquilla_mm": _boquilla_mm if _boquilla_mm > 0.0 else (pistola.diametro_boquilla_mm if pistola != null else 0.0),
		"oclusion": _configuracion.resolucion_oclusion > 0,
		"exponente_pendiente_descuelgue": _configuracion.exponente_pendiente_descuelgue,
		"pendiente_minima_descuelgue": _configuracion.pendiente_minima_descuelgue,
		"gravedad": _configuracion.gravedad,
	}


## El MapaEspesor a partir del espesor y las capas por texel. Solo datos: se puede
## llamar desde otro hilo (la geometría no cambia nunca después de hornearse).
static func _componer_mapa(espesor: PackedFloat32Array, capas_texel: Dictionary, geometria: MapaGeometria,
		lado_maximo: int, fraccion_solidos: float, emitida_ml: float, datos_practica: Dictionary) -> MapaEspesor:
	var mapa := MapaEspesor.desde_texels(espesor, geometria.posicion_area,
			geometria.ancho, geometria.alto, lado_maximo, fraccion_solidos)
	mapa.volumen_emitido_ml = emitida_ml
	# Pendiente de cada texel (0 = no puede descolgar): con ella la evaluación sabe si la
	# película húmeda pasó del umbral de descuelgue de ese sitio (más bajo en vertical).
	if capas_texel.has("exceso_fluido_max_um"):
		capas_texel = capas_texel.duplicate()
		capas_texel["pendiente"] = CapasPintura.pendientes(geometria,
				datos_practica.get("gravedad", Vector3.DOWN), float(datos_practica.get("pendiente_minima_descuelgue", 0.0)))
	var capas := CapasPintura.agrupar(capas_texel, geometria.posicion_area,
			geometria.ancho, geometria.alto, lado_maximo)
	for clave: String in datos_practica:
		capas[clave] = datos_practica[clave]
	mapa.set_meta(CapasPintura.META, capas)
	return mapa


## Lo que hace el motor cuando tiene los datos del mapa (ver MotorPintura.pedir_datos_mapa):
## agrupar en otro hilo y llamar a al_terminar con el mapa. Estática para que siga
## valiendo aunque la superficie se borre antes de que llegue.
static func _al_tener_datos_mapa(geometria: MapaGeometria, lado_maximo: int, fraccion_solidos: float,
		emitida_ml: float, datos_practica: Dictionary, al_terminar: Callable) -> Callable:
	return func(leer: Callable) -> void:
		var trabajo := func() -> Dictionary:
			var inicio := Time.get_ticks_usec()
			var datos: Dictionary = leer.call()
			var espesor: PackedFloat32Array = datos["espesor"]
			var mapa: MapaEspesor = null
			# Vacío si el motor se liberó antes de poder leerlo (empezó otra práctica).
			if espesor.size() == geometria.ancho * geometria.alto:
				mapa = _componer_mapa(espesor, datos["capas"], geometria, lado_maximo,
						fraccion_solidos, emitida_ml, datos_practica)
			return {"mapa": mapa, "ms": (Time.get_ticks_usec() - inicio) / 1000.0}
		var tarea := TareaSegundoPlano.lanzar(trabajo, "mapa de espesor")
		tarea.terminada.connect(func(resultado: Variant) -> void:
			var mapa: MapaEspesor = null
			if resultado is Dictionary:
				mapa = resultado["mapa"]
				var arbol := Engine.get_main_loop() as SceneTree
				var rendimiento: Node = arbol.root.get_node_or_null(^"Rendimiento") if arbol != null else null
				if rendimiento != null:
					rendimiento.anotar_ms("pintura: mapa (hilo)", resultado["ms"], false)
			if al_terminar.is_valid():
				al_terminar.call(mapa))


func _al_contabilizar(depositado_ml: float, telemetria: TelemetriaPistola, emitido_ml: float,
		factor_eficiencia: float, generacion: int) -> void:
	if generacion != _generacion:
		return
	_depositada_ml += depositado_ml
	if _niebla != null:
		_niebla.anadir(telemetria, emitido_ml, depositado_ml, factor_eficiencia)
	pintura_contabilizada.emit(telemetria, emitido_ml, depositado_ml)
	EventBus.pintura_aplicada.emit(telemetria, emitido_ml, depositado_ml)


func _crear_motor(gpu: bool) -> MotorPintura:
	var lado := ajustes.resolucion_mapa(ficha_pieza, gpu, _maximo_plataforma(ficha_pieza))
	_geometria = _geometria_para(_malla_instancia, lado)
	if _geometria == null:
		push_error("SuperficiePintable: la malla de '%s' no tiene superficie pintable (¿faltan UV?)." % ficha_pieza.id)
		return null
	var motor: MotorPintura = MotorPinturaGPU.new() if gpu else MotorPinturaCPU.new()
	if not motor.preparar(_geometria, _modelo, _configuracion):
		motor.liberar()
		return null
	return motor


func _crear_material() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER_ACABADO
	var parametros := parametros_material(ajustes, producto, ficha_pieza)
	parametros.merge({
		"textura_acabado": _motor.textura_acabado(),
		"textura_aplicacion": _motor.textura_aplicacion(),
		"factor_piel_naranja_presion": _condiciones.factor_piel_naranja,
	})
	for nombre: String in parametros:
		_material.set_shader_parameter(nombre, parametros[nombre])
	# Solo en las superficies con UV pintables: el resto (trasera y cantos de las
	# piezas de pieces/) conserva su material.
	for superficie: int in _geometria.superficies_pintables:
		_malla_instancia.set_surface_override_material(superficie, _material)


## Parámetros del material de acabado (shaders/acabado_pieza.gdshader) que salen de las
## fichas: el producto, su poder cubriente, el fondo que deja ver (FichaProducto.capa_anterior_id
## o el aluminio) y el aspecto de data/ajustes_pintura/. Sin las texturas.
static func parametros_material(a: AjustesPintura, producto_: FichaProducto, ficha_pieza_: FichaPieza) -> Dictionary:
	var fondo := a.fondo(producto_)
	return {
		"usar_uv2": a.canal_uv == 1,
		"color_pintura": producto_.color,
		"color_fondo": fondo["color"],
		"rugosidad_fondo": fondo["rugosidad"],
		"metalico_fondo": fondo["metalico"],
		"fraccion_solidos": producto_.solidos_volumen_pct / 100.0,
		"espesor_seco_objetivo_um": ficha_pieza_.objetivo_seco_um(producto_),
		"espesor_cubricion_total_um": producto_.espesor_cubricion_total_um,
		"opacidad_maxima": producto_.opacidad_maxima,
		"forma_curva_cubricion": a.forma_curva_cubricion,
		"rugosidad_seca": a.rugosidad_seca(producto_),
		"rugosidad_humeda": a.rugosidad_humeda,
		"rugosidad_poco_espesor": a.rugosidad_poco_espesor,
		"ratio_mate": a.ratio_mate,
		"ratio_brillo": a.ratio_brillo,
		"porosidad_maxima": a.porosidad_maxima,
		"oscurecimiento_humedo": a.oscurecimiento_humedo,
		"exageracion_relieve": a.exageracion_relieve,
		"piel_naranja_amplitud_um": a.piel_naranja_amplitud_um,
		"piel_naranja_longitud_onda_m": a.piel_naranja_longitud_onda_m,
		"piel_naranja_ganancia_gradiente": a.piel_naranja_ganancia_gradiente,
		"piel_naranja_factor_humedo": a.piel_naranja_factor_humedo,
		"clearcoat_seco": a.clearcoat_seco(producto_),
		"clearcoat_rugosidad": a.clearcoat_rugosidad,
		"rugosidad_pulverizado_seco": a.rugosidad_pulverizado_seco,
		"aclarado_pulverizado_seco": a.aclarado_pulverizado_seco,
		"arena_amplitud_um": a.arena_amplitud_um,
		"arena_longitud_onda_m": a.arena_longitud_onda_m,
	}


## Niebla de overspray detrás de la pieza, si la plataforma la tiene activada. La
## malla de la pieza pasa a su propia capa de render para que la niebla no la pinte.
func _crear_niebla() -> void:
	if not calidad.niebla_overspray_activada:
		return
	_niebla = NieblaOverspray.new()
	_niebla.name = "NieblaOverspray"
	add_child(_niebla)
	_niebla.configurar(ajustes, _modelo, _geometria, calidad, producto)
	_capas_render_originales = _malla_instancia.layers
	_malla_instancia.layers = 1 << (NieblaOverspray.CAPA_PIEZA - 1)


## Id del preset del autoload Calidad de core/ ("" si no está).
func _id_preset_calidad() -> String:
	var autoload := get_node_or_null(^"/root/Calidad")
	if autoload == null:
		return ""
	var preset: Variant = autoload.get(&"preset_actual")
	return String(preset.get(&"id")) if preset is Resource else ""


## Tope de resolución del preset de calidad de la plataforma (autoload Calidad de core/).
func _maximo_plataforma(ficha: FichaPieza) -> int:
	var autoload := get_node_or_null(^"/root/Calidad")
	if autoload != null and autoload.has_method(&"resolucion_mapa_pintura"):
		return int(autoload.call(&"resolucion_mapa_pintura", ficha))
	return ficha.resolucion_mapa_espesor


## Geometría de la malla a esa resolución: la horneada por adelantado si es la de
## ahora; si se está horneando, se espera a que acabe; si no, de la caché o se
## hornea aquí (parando la imagen: solo pasa sin horneado por adelantado).
func _geometria_para(instancia: MeshInstance3D, lado: int) -> MapaGeometria:
	var datos := _datos_de_horneado(instancia, lado)
	if _geometria_preparada != null and datos == _datos_preparada:
		return _geometria_preparada
	if _horneado != null and datos == _datos_horneado:
		var esperada := _horneado.esperar()
		if esperada != null:
			return esperada
	var geometria := HorneadoPieza.hornear_ya(instancia.mesh, instancia.global_transform, lado, lado,
			ajustes.canal_uv, ajustes.margen_texels)
	if geometria != null:
		_geometria_preparada = geometria
		_datos_preparada = datos
	return geometria


## Lo que determina la geometría horneada: la malla, dónde está, la resolución, el
## canal UV y el margen. Si algo cambia, hay que volver a hornear.
func _datos_de_horneado(instancia: MeshInstance3D, lado: int) -> Array:
	return [instancia.mesh.get_instance_id(), instancia.global_transform, lado, ajustes.canal_uv,
			ajustes.margen_texels]


## Los datos de horneado de ficha_prevista tal como está ahora la malla (vacío si no hay malla).
func _datos_previstos(instancia: MeshInstance3D) -> Array:
	if instancia == null or instancia.mesh == null:
		return []
	if ajustes == null:
		ajustes = AjustesPintura.por_defecto()
	var gpu := not forzar_cpu and MotorPinturaGPU.disponible()
	return _datos_de_horneado(instancia,
			ajustes.resolucion_mapa(ficha_prevista, gpu, _maximo_plataforma(ficha_prevista)))


## Con la pieza en el menú: si la geometría que hay no es la de la pieza tal como
## está ahora (recién montada, o se ha cambiado la altura), la hornea en otro hilo.
## Uno cada vez: si se mueve mientras tanto, al acabar se lanza otro.
func _preparar_por_adelantado() -> void:
	if _horneado != null:
		return
	var instancia := get_node_or_null(malla) as MeshInstance3D
	var datos := _datos_previstos(instancia)
	if datos.is_empty() or datos == _datos_preparada or datos == _datos_fallidos:
		_avisar_preparando(false)
		return
	_avisar_preparando(true)
	_datos_horneado = datos
	_horneado = HorneadoPieza.lanzar(instancia.mesh, instancia.global_transform, datos[2], datos[2],
			ajustes.canal_uv, ajustes.margen_texels)
	_serie_horneado += 1
	_horneado.terminado.connect(_al_hornear.bind(_serie_horneado))


func _al_hornear(geometria: MapaGeometria, serie: int) -> void:
	if _horneado == null or serie != _serie_horneado:
		return
	_horneado = null
	if geometria != null:
		_geometria_preparada = geometria
		_datos_preparada = _datos_horneado
	else:
		# Sin nada que pintar: al empezar, inicializar() vuelve a probar y avisa.
		_datos_fallidos = _datos_horneado


func _avisar_preparando(preparando: bool) -> void:
	if preparando == _avisado_preparando:
		return
	_avisado_preparando = preparando
	EventBus.preparacion_pintura.emit(get_instance_id(), preparando)


func _anotar(nombre: String, inicio_us: int) -> void:
	var rendimiento := get_node_or_null(^"/root/Rendimiento")
	if rendimiento != null:
		rendimiento.anotar(nombre, inicio_us)


func _reiniciar_contabilidad() -> void:
	_generacion += 1
	_emitida_ml = 0.0
	_depositada_ml = 0.0
	_presion_por_ml = 0.0
	_presion_maxima_bar = 0.0
	_anterior = null
	_ultimo_deposito_s = -INF
	_acabado_pendiente = false


func _liberar_motor() -> void:
	if _motor != null:
		_motor.liberar()
		_motor = null
	if _niebla != null:
		_niebla.queue_free()
		_niebla = null
	if _capas_render_originales >= 0 and is_instance_valid(_malla_instancia):
		_malla_instancia.layers = _capas_render_originales
	_capas_render_originales = -1
