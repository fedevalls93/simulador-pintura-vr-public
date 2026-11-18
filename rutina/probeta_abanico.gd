class_name ProbetaAbanico
extends RefCounted
## Prueba de abanico en la probeta (paso 4 de docs/propuesta-fase-3d.md): un papel de enmascarar en un soporte vertical donde se hace una
## pasada o un disparo corto para ver la forma del abanico. Si la boquilla está sucia, la mancha sale torcida (un lado cargado).
##
## NO usa el pintor de la GPU: la mancha se calcula en la CPU y EN OTRO HILO (TareaSegundoPlano), con el MISMO modelo de depósito
## (ModeloPulverizacion: gaussiana elíptica, con la asimetría de la boquilla sucia) sobre una rejilla pequeña (64 × 32 celdas de ~5 mm) y
## solo en las celdas que toca el abanico de cada muestra. El hilo principal solo apunta las muestras (unos floats) y, cada
## `periodo_textura_probeta_s`, lanza el cálculo del lote y suma lo que llega; la mancha sube a una textura de 8 KB (imagen()). Así el
## cálculo (unos ms por segundo de disparo en un PC, más en las Pico) no para el hilo de las gafas. Es lógica pura (sin nodos).
##
## Una PRUEBA es un disparo o una pasada separados de la siguiente por `segundos_entre_pruebas_probeta`. Cuenta como hecha si
## echa al menos `ml_minimos_probeta` sobre el papel a una distancia entre la mínima y la máxima de data/rutina/ y con la pistola a menos
## del ángulo máximo de la perpendicular. Al contar, mide si la mancha sale torcida (reparto desigual entre sus dos lados).

## Una prueba cuenta como hecha: distancia media (m), reparto desigual (−1…1, con signo) y si sale torcida.
signal prueba_hecha(distancia_m: float, desviacion: float, torcida: bool)
## Ha llegado un lote de cálculo a la mancha (la textura hay que subirla).
signal mancha_actualizada

## Floats por muestra en el lote que se manda al hilo: boquilla (3), eje (3), eje mayor (3), caudal, semieje de referencia, aspecto,
## delta (s) y factor de eficiencia de la presión.
const FLOATS_POR_MUESTRA := 14

## Espesor húmedo (µm) de cada celda, fila a fila (la fila 0 es la de arriba).
var espesor_um := PackedFloat32Array()
var veces: int = 0
var distancia_m: float = 0.0
var desviacion: float = 0.0
var torcida: bool = false
## ml que han caído de verdad sobre el papel y han salido hacia él en la prueba en curso.
var ml_en_papel: float = 0.0

var _cfg: ConfiguracionRutina = null
var _modelo: ModeloPulverizacion = null
var _modelo_hilo: ModeloPulverizacion = null
var _condiciones: CondicionesPulverizacion = null
var _centro := Vector3.ZERO
var _base := Basis.IDENTITY
var _sin_disparar_s: float = 1.0e9
var _prueba_ml: float = 0.0
var _prueba_distancia_ml: float = 0.0
var _prueba_contada: bool = false
## Lote de muestras por calcular, el cálculo en marcha, cuánto hace que se lanzó el último y qué generación de papel es (un cálculo
## de un papel anterior se descarta).
var _lote := PackedFloat32Array()
var _tarea: TareaSegundoPlano = null
var _desde_lanzamiento_s: float = 0.0
var _generacion: int = 0
var _medir_pendiente: bool = false
var _asimetria: float = 0.0
var _eje_plano := Vector2.RIGHT
var _hay_eje: bool = false
## Último impacto sobre el papel (coordenadas locales, m) y semiejes del abanico ahí (m) para dibujar la elipse ideal.
var _impacto := Vector2.ZERO
var _semiejes := Vector2.ZERO
var _hay_impacto: bool = false


func _init(cfg: ConfiguracionRutina, modelo: ModeloPulverizacion) -> void:
	_cfg = cfg
	_modelo = modelo
	_condiciones = modelo.condiciones(modelo.presion_recomendada_bar)
	espesor_um.resize(cfg.rejilla_probeta.x * cfg.rejilla_probeta.y)


## Dónde está el papel: `centro` (global) y su orientación `base`: x = ancho, y = alto (arriba), z = la normal hacia quien dispara.
func colocar(centro: Vector3, base: Basis) -> void:
	_centro = centro
	_base = base.orthonormalized()


## La asimetría del abanico de la boquilla de este intento (0 = limpia).
func establecer_asimetria(asimetria: float) -> void:
	_asimetria = asimetria
	_modelo.asimetria_abanico = asimetria


## La presión de entrada (bar): cambia el ancho del abanico como al pintar.
func establecer_presion(presion_bar: float) -> void:
	_condiciones = _modelo.condiciones(presion_bar)


## Papel nuevo (otro intento): sin mancha y sin pruebas.
func reiniciar() -> void:
	_descartar_calculos()
	espesor_um.fill(0.0)
	veces = 0
	distancia_m = 0.0
	desviacion = 0.0
	torcida = false
	ml_en_papel = 0.0
	_sin_disparar_s = 1.0e9
	_prueba_ml = 0.0
	_prueba_distancia_ml = 0.0
	_prueba_contada = false
	_hay_eje = false
	_hay_impacto = false


## Papel limpio sin tocar el número de pruebas (se pone un papel nuevo).
func limpiar_papel() -> void:
	_descartar_calculos()
	_sin_disparar_s = 1.0e9
	_prueba_ml = 0.0
	_prueba_distancia_ml = 0.0
	_prueba_contada = false
	espesor_um.fill(0.0)
	_hay_eje = false
	_hay_impacto = false


## Lo que está por calcular o calculándose se tira (otro papel).
func _descartar_calculos() -> void:
	_generacion += 1
	_lote.clear()
	_tarea = null
	_medir_pendiente = false
	_desde_lanzamiento_s = 0.0


## Espera (bloqueando) a que se calcule todo lo que hay en cola y lo suma a la mancha. Solo para los tests y al cerrar la mesa: en juego
## el cálculo llega solo, unos fotogramas después.
func sincronizar() -> void:
	if _tarea != null:
		_tarea.esperar()
	if not _lote.is_empty():
		_lanzar()
		if _tarea != null:
			_tarea.esperar()


## Un fotograma de la pistola.
func procesar(delta: float, muestra: TelemetriaPistola) -> void:
	if muestra == null or delta <= 0.0:
		return
	_desde_lanzamiento_s += delta
	if _tarea == null and not _lote.is_empty() and _desde_lanzamiento_s >= _cfg.periodo_textura_probeta_s:
		_lanzar()
	var dispara := muestra.gatillo_pulsado and muestra.caudal_ml_min > 0.0 and not muestra.sin_pintura
	if not dispara:
		_sin_disparar_s += delta
		if _sin_disparar_s > _cfg.segundos_entre_pruebas_probeta:
			_prueba_ml = 0.0
			_prueba_distancia_ml = 0.0
			_prueba_contada = false
		return
	if _sin_disparar_s > _cfg.segundos_entre_pruebas_probeta:
		_prueba_ml = 0.0
		_prueba_distancia_ml = 0.0
		_prueba_contada = false
	_sin_disparar_s = 0.0
	var direccion := muestra.direccion.normalized()
	var normal := _base.z
	var denominador := direccion.dot(normal)
	if denominador >= -1e-4:
		return
	var t := (_centro - muestra.posicion_boquilla_m).dot(normal) / denominador
	if t <= 0.0:
		return
	var impacto := muestra.posicion_boquilla_m + direccion * t
	var local := _base.inverse() * (impacto - _centro)
	var mitad := _cfg.tamano_probeta_m * 0.5
	if absf(local.x) > mitad.x or absf(local.y) > mitad.y:
		return
	var angulo := rad_to_deg(acos(clampf(-denominador, 0.0, 1.0)))
	var sale_ml := muestra.caudal_ml_min / 60.0 * delta
	_anotar(delta, muestra, direccion, t, local)
	_impacto = Vector2(local.x, local.y)
	_hay_impacto = true
	if t >= _cfg.distancia_minima_probeta_m and t <= _cfg.distancia_maxima_probeta_m and angulo <= _cfg.angulo_maximo_probeta_grados:
		_prueba_ml += sale_ml
		_prueba_distancia_ml += sale_ml * t
		if not _prueba_contada and _prueba_ml >= _cfg.ml_minimos_probeta:
			_prueba_contada = true
			veces += 1
			distancia_m = _prueba_distancia_ml / _prueba_ml
			# La desviación de la mancha se mide cuando llega el cálculo (_al_terminar_calculo), con la mancha ya sumada.
			_medir_pendiente = true


## Apunta la muestra en el lote para el hilo (el cálculo no se hace aquí).
func _anotar(delta: float, muestra: TelemetriaPistola, direccion: Vector3, t: float, local: Vector3) -> void:
	var abanico := _modelo.abanico_de(muestra)
	abanico.x *= _condiciones.factor_abanico
	var eje_mayor := ModeloPulverizacion.eje_mayor_de(muestra.eje_abanico, direccion)
	var semieje := _modelo.semieje_mayor_m(t, abanico.x)
	_semiejes = Vector2(semieje, semieje * abanico.y)
	if not _hay_eje:
		var plano := _base.inverse() * eje_mayor
		var e := Vector2(plano.x, plano.y)
		if e.length() > 1e-3:
			_eje_plano = e.normalized()
			_hay_eje = true
	var b := muestra.posicion_boquilla_m
	_lote.append_array(PackedFloat32Array([b.x, b.y, b.z, direccion.x, direccion.y, direccion.z, eje_mayor.x, eje_mayor.y, eje_mayor.z,
			muestra.caudal_ml_min, abanico.x, abanico.y, delta, _condiciones.factor_eficiencia]))


## Lanza el cálculo del lote en otro hilo (un solo cálculo a la vez: carril «probeta»).
func _lanzar() -> void:
	if _lote.is_empty():
		return
	# El modelo del hilo es una copia hecha una vez (copiar() recorre todas las variables): solo se cambia la asimetría, y aquí no hay
	# ningún cálculo en marcha (solo se lanza uno cuando el anterior ha terminado).
	if _modelo_hilo == null:
		_modelo_hilo = _modelo.copiar()
	_modelo_hilo.asimetria_abanico = _asimetria
	var trabajo := _calcular_lote(_modelo_hilo, _lote.duplicate(), _centro, _base, _cfg.rejilla_probeta, _cfg.tamano_probeta_m)
	_lote.clear()
	_desde_lanzamiento_s = 0.0
	var generacion := _generacion
	_tarea = TareaSegundoPlano.lanzar(trabajo, "probeta", "probeta")
	_tarea.terminada.connect(_al_terminar_calculo.bind(generacion))


## Lo que llega del hilo: se suma a la mancha. Si se mide una prueba pendiente, sale con la mancha tal cual está.
func _al_terminar_calculo(resultado: Variant, generacion: int) -> void:
	if generacion != _generacion:
		return
	_tarea = null
	if resultado is Dictionary:
		var um: PackedFloat32Array = resultado["um"]
		for i in um.size():
			espesor_um[i] += um[i]
		ml_en_papel += float(resultado["ml"])
		mancha_actualizada.emit()
	if _medir_pendiente:
		_medir_pendiente = false
		desviacion = desviacion_reparto()
		torcida = absf(desviacion) > _cfg.desviacion_mancha_torcida
		prueba_hecha.emit(distancia_m, desviacion, torcida)


## El trabajo del hilo (estático, sin tocar nada del objeto): suma lo que echa el abanico de cada muestra del lote en las celdas que toca.
## Devuelve {"um": suma por celda (µm), "ml": pintura que ha caído en el papel}.
static func _calcular_lote(modelo: ModeloPulverizacion, lote: PackedFloat32Array, centro: Vector3, base: Basis, rejilla: Vector2i,
		tamano: Vector2) -> Callable:
	return func() -> Dictionary:
		var nx := rejilla.x
		var ny := rejilla.y
		var um := PackedFloat32Array()
		um.resize(nx * ny)
		var ml := 0.0
		var normal := base.z
		var inversa := base.inverse()
		var area_celda := (tamano.x / nx) * (tamano.y / ny)
		for k in lote.size() / FLOATS_POR_MUESTRA:
			var o := k * FLOATS_POR_MUESTRA
			var boquilla := Vector3(lote[o], lote[o + 1], lote[o + 2])
			var direccion := Vector3(lote[o + 3], lote[o + 4], lote[o + 5])
			var eje_mayor := Vector3(lote[o + 6], lote[o + 7], lote[o + 8])
			var caudal := lote[o + 9]
			var semieje_ref := lote[o + 10]
			var aspecto := lote[o + 11]
			var delta := lote[o + 12]
			var factor := lote[o + 13]
			var denominador := direccion.dot(normal)
			if denominador >= -1e-4:
				continue
			var t := (centro - boquilla).dot(normal) / denominador
			if t <= 0.0:
				continue
			var local := inversa * (boquilla + direccion * t - centro)
			var semieje := modelo.semieje_mayor_m(t, semieje_ref)
			var radio := semieje / maxf(-denominador, 0.3) * 1.05
			var ix0 := maxi(floori((local.x - radio + tamano.x * 0.5) / tamano.x * nx), 0)
			var ix1 := mini(ceili((local.x + radio + tamano.x * 0.5) / tamano.x * nx), nx - 1)
			var iy0 := maxi(floori((tamano.y * 0.5 - local.y - radio) / tamano.y * ny), 0)
			var iy1 := mini(ceili((tamano.y * 0.5 - local.y + radio) / tamano.y * ny), ny - 1)
			for iy in range(iy0, iy1 + 1):
				for ix in range(ix0, ix1 + 1):
					var punto := centro + base * Vector3(((ix + 0.5) / nx - 0.5) * tamano.x, (0.5 - (iy + 0.5) / ny) * tamano.y, 0.0)
					var tasa := modelo.tasa_um_s(punto, normal, boquilla, direccion, eje_mayor, caudal, semieje_ref, aspecto, factor)
					if tasa > 0.0:
						um[iy * nx + ix] += tasa * delta
						ml += tasa * delta * area_celda
		return {"um": um, "ml": ml}


## Centro de la celda (ix, iy) en coordenadas del papel (m): x a lo ancho, y hacia arriba.
func _posicion_de_celda(ix: int, iy: int) -> Vector3:
	var nx := _cfg.rejilla_probeta.x
	var ny := _cfg.rejilla_probeta.y
	return Vector3(((ix + 0.5) / nx - 0.5) * _cfg.tamano_probeta_m.x, (0.5 - (iy + 0.5) / ny) * _cfg.tamano_probeta_m.y, 0.0)


## Cuánto se reparte desigual la mancha entre sus dos lados a lo largo del eje mayor del abanico: (M₊ − M₋) ÷ (M₊ + M₋), con las
## masas a cada lado del centro geométrico de la mancha. 0 = simétrica (boquilla limpia). Con signo: + hacia el lado que carga más.
func desviacion_reparto() -> float:
	var maximo := 0.0
	for um in espesor_um:
		maximo = maxf(maximo, um)
	if maximo <= 0.0 or not _hay_eje:
		return 0.0
	var nx := _cfg.rejilla_probeta.x
	var ny := _cfg.rejilla_probeta.y
	var corte := maximo * 0.01
	var s_min := INF
	var s_max := -INF
	for iy in ny:
		for ix in nx:
			if espesor_um[iy * nx + ix] >= corte:
				var p := _posicion_de_celda(ix, iy)
				var s := Vector2(p.x, p.y).dot(_eje_plano)
				s_min = minf(s_min, s)
				s_max = maxf(s_max, s)
	var centro := (s_min + s_max) * 0.5
	var mas := 0.0
	var menos := 0.0
	for iy in ny:
		for ix in nx:
			var um := espesor_um[iy * nx + ix]
			if um > 0.0:
				var p := _posicion_de_celda(ix, iy)
				var s := Vector2(p.x, p.y).dot(_eje_plano)
				if s > centro:
					mas += um
				elif s < centro:
					menos += um
	return (mas - menos) / (mas + menos) if mas + menos > 0.0 else 0.0


## Posición (m, en el papel) del centro de masas de la mancha; el centro del papel si está vacío.
func centro_de_masas() -> Vector2:
	var suma := 0.0
	var sx := 0.0
	var sy := 0.0
	var nx := _cfg.rejilla_probeta.x
	for i in espesor_um.size():
		var um := espesor_um[i]
		if um > 0.0:
			var p := _posicion_de_celda(i % nx, i / nx)
			suma += um
			sx += um * p.x
			sy += um * p.y
	return Vector2(sx / suma, sy / suma) if suma > 0.0 else Vector2.ZERO


## Lo que se ve en el papel (RGBA8 de rejilla_probeta): el papel con la mancha del color de la pintura (más oscura donde hay más
## espesor). Con ayuda (Fácil), la elipse ideal del abanico se dibuja en verde alrededor del último impacto.
func imagen(color_pintura: Color, con_elipse_ideal: bool) -> Image:
	var nx := _cfg.rejilla_probeta.x
	var ny := _cfg.rejilla_probeta.y
	var maximo := 0.0
	for um in espesor_um:
		maximo = maxf(maximo, um)
	var papel := Color(0.93, 0.9, 0.82)
	var datos := PackedByteArray()
	datos.resize(nx * ny * 4)
	for iy in ny:
		for ix in nx:
			var color := papel
			var um := espesor_um[iy * nx + ix]
			if maximo > 0.0 and um > 0.0:
				color = papel.lerp(color_pintura.darkened(0.15), clampf(um / maximo, 0.0, 1.0) * 0.9)
			if con_elipse_ideal and _hay_impacto and _semiejes.x > 0.0:
				var p := _posicion_de_celda(ix, iy)
				var rho := sqrt(pow((p.x - _impacto.x) / _semiejes.x, 2.0) + pow((p.y - _impacto.y) / maxf(_semiejes.y, 1e-4), 2.0))
				if rho >= 0.9 and rho <= 1.05:
					color = Color(0.1, 0.75, 0.2)
			var b := (iy * nx + ix) * 4
			datos[b] = int(color.r8)
			datos[b + 1] = int(color.g8)
			datos[b + 2] = int(color.b8)
			datos[b + 3] = 255
	return Image.create_from_data(nx, ny, false, Image.FORMAT_RGBA8, datos)
