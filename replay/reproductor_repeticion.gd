class_name ReproductorRepeticion
extends RefCounted
## Reloj de la repetición: dónde está la reproducción, si va o está en pausa, a
## qué velocidad, saltos y qué muestras faltan por pintar. Sin nodos ni dibujo
## (lo prueba tests/replay/ en headless); el nodo Repeticion lo usa cada frame.
##
## Pintura: en el instante t deben estar pintadas todas las muestras con tiempo ≤ t,
## en orden (cada depósito cubre el intervalo desde la muestra anterior, como en la
## práctica). Hacia delante solo se pintan las que faltan; hacia atrás no se puede
## "despintar": se avisa con `pintura_reiniciada` (la pieza se limpia) y se vuelven a
## pintar desde la primera. Quien pinta pide las pendientes con tomar_pendientes().
## Si tras un salto faltan muchas, el reloj se para hasta terminar (reconstruyendo()).
##
## Los tiempos son los de la telemetría (s desde el inicio de la práctica).

## La pieza se ha quedado sin pintura: hay que limpiarla y volver a pintar desde la primera muestra.
signal pintura_reiniciada
## La reproducción se ha parado sola en el momento de la marca (defecto) k.
signal marca_alcanzada(indice: int)
## La reproducción ha llegado al final.
signal fin_alcanzado
## Cambio de estado: reproducir/pausa, velocidad, salto o marca elegida (para la interfaz).
signal cambiado

## Tras un salto que obliga a pintar más muestras que estas, el reloj espera a que
## la pintura se ponga al día (½ s de práctica a 90 Hz).
const MUESTRAS_SIN_ESPERA := 45

var grabacion: GrabacionRepeticion = null
## Instante que se está viendo (s, en el tiempo de la telemetría).
var tiempo_s: float = 0.0
## 1 = tiempo real.
var velocidad: float = 1.0
var reproduciendo: bool = false
## Marca (defecto) elegida; −1 = ninguna.
var marca_seleccionada: int = -1
## Marca en cuyo momento se parará la reproducción sola; −1 = ninguna.
var marca_pendiente: int = -1

## Muestras ya pintadas (siempre las primeras, en orden).
var _pintadas: int = 0
## Muestras que deben estar pintadas en tiempo_s.
var _objetivo: int = 0
var _reconstruyendo: bool = false
## _pintadas al empezar la reconstrucción actual (para el porcentaje).
var _inicio_reconstruccion: int = 0


## Empieza a ver una grabación desde el principio, en pausa. La pieza debe empezar limpia.
func cargar(nueva: GrabacionRepeticion) -> void:
	grabacion = nueva
	reproduciendo = false
	marca_seleccionada = -1
	marca_pendiente = -1
	_pintadas = 0
	_objetivo = 0
	_reconstruyendo = false
	tiempo_s = inicio_s()
	pintura_reiniciada.emit()
	_actualizar_objetivo()
	cambiado.emit()


func esta_cargada() -> bool:
	return grabacion != null and not grabacion.esta_vacia()


func inicio_s() -> float:
	return grabacion.inicio_s() if grabacion != null else 0.0


func fin_s() -> float:
	return grabacion.fin_s() if grabacion != null else 0.0


## Fracción de la práctica ya vista (0–1).
func fraccion() -> float:
	var duracion := fin_s() - inicio_s()
	return clampf((tiempo_s - inicio_s()) / duracion, 0.0, 1.0) if duracion > 0.0 else 0.0


func reproducir() -> void:
	if not esta_cargada():
		return
	if tiempo_s >= fin_s():
		_colocar(inicio_s())
	reproduciendo = true
	cambiado.emit()


func pausar() -> void:
	if not reproduciendo:
		return
	reproduciendo = false
	cambiado.emit()


func alternar() -> void:
	if reproduciendo:
		pausar()
	else:
		reproducir()


func establecer_velocidad(nueva: float) -> void:
	if nueva <= 0.0 or is_equal_approx(nueva, velocidad):
		return
	velocidad = nueva
	cambiado.emit()


## Va al instante t (limitado a la grabación). Anula la parada pendiente en una marca.
func saltar_a(t: float) -> void:
	if not esta_cargada():
		return
	marca_pendiente = -1
	_colocar(t)
	cambiado.emit()


## Avanza (positivo) o retrocede (negativo) unos segundos.
func saltar(desplazamiento_s: float) -> void:
	saltar_a(tiempo_s + desplazamiento_s)


## Va a la marca (defecto) k: empieza `antelacion_s` antes de su momento y, si
## pausar_en_marca, reproduce y se para sola en el momento exacto. Devuelve false
## si la marca no existe o no se sabe cuándo se produjo.
func ir_a_marca(k: int, antelacion_s: float, pausar_en_marca: bool) -> bool:
	if not esta_cargada():
		return false
	var momento := grabacion.momento_marca(k)
	if momento < 0.0:
		return false
	momento = clampf(momento, inicio_s(), fin_s())
	marca_seleccionada = k
	marca_pendiente = -1
	_colocar(maxf(momento - maxf(antelacion_s, 0.0), inicio_s()))
	if not pausar_en_marca:
		reproduciendo = true
	elif tiempo_s < momento:
		marca_pendiente = k
		reproduciendo = true
	else:
		reproduciendo = false
	cambiado.emit()
	return true


## Avanza el reloj delta_real segundos de reloj de pared (× velocidad). Lo llama
## el nodo Repeticion cada frame; los tests, a mano.
func avanzar(delta_real: float) -> void:
	if not esta_cargada() or not reproduciendo or _reconstruyendo:
		return
	var nuevo := tiempo_s + maxf(delta_real, 0.0) * velocidad
	if marca_pendiente >= 0:
		var momento := clampf(grabacion.momento_marca(marca_pendiente), inicio_s(), fin_s())
		if nuevo >= momento:
			var k := marca_pendiente
			marca_pendiente = -1
			reproduciendo = false
			_colocar(momento)
			marca_alcanzada.emit(k)
			cambiado.emit()
			return
	if nuevo >= fin_s():
		reproduciendo = false
		_colocar(fin_s())
		fin_alcanzado.emit()
		cambiado.emit()
		return
	_colocar(nuevo)


## Muestras que faltan por pintar para llegar a tiempo_s.
func pendientes() -> int:
	return maxi(_objetivo - _pintadas, 0)


## Muestras ya pintadas.
func pintadas() -> int:
	return _pintadas


## true mientras se pone al día la pintura tras un salto (el reloj no avanza).
func reconstruyendo() -> bool:
	return _reconstruyendo


## Avance de la reconstrucción actual (0–1; 1 si no hay ninguna).
func progreso_reconstruccion() -> float:
	if not _reconstruyendo:
		return 1.0
	var total := _objetivo - _inicio_reconstruccion
	return clampf(float(_pintadas - _inicio_reconstruccion) / total, 0.0, 1.0) if total > 0 else 1.0


## Entrega las siguientes muestras que hay que pintar (como mucho `maximo`) y las da
## por pintadas: Vector2i(desde, hasta), índices [desde, hasta). Vacío si no falta ninguna.
func tomar_pendientes(maximo: int) -> Vector2i:
	var desde := _pintadas
	var hasta := mini(_objetivo, desde + maxi(maximo, 0))
	if hasta < desde:
		hasta = desde
	_pintadas = hasta
	if _reconstruyendo and _pintadas >= _objetivo:
		_reconstruyendo = false
		cambiado.emit()
	return Vector2i(desde, hasta)


## La pistola en el instante actual (interpolada). null si no hay grabación.
func muestra_actual() -> TelemetriaPistola:
	return grabacion.muestra_en(tiempo_s) if esta_cargada() else null


func _colocar(t: float) -> void:
	tiempo_s = clampf(t, inicio_s(), fin_s())
	_actualizar_objetivo()


func _actualizar_objetivo() -> void:
	if grabacion == null:
		_objetivo = 0
		return
	_objetivo = grabacion.muestras_hasta(tiempo_s)
	if _objetivo < _pintadas:
		# Hacia atrás: la pieza se limpia y se vuelve a pintar desde la primera muestra.
		_pintadas = 0
		pintura_reiniciada.emit()
	if not _reconstruyendo and _objetivo - _pintadas > MUESTRAS_SIN_ESPERA:
		_reconstruyendo = true
		_inicio_reconstruccion = _pintadas
	elif _reconstruyendo and _pintadas == 0:
		_inicio_reconstruccion = 0
