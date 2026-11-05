class_name GeneradorSonidos
extends RefCounted
## Sintetiza por código todos los sonidos del simulador (sin ficheros de audio):
## no hay licencias de terceros y el resultado es siempre el mismo (semilla fija).
##
## Cada sonido es un AudioStreamWAV mono de 16 bits. Los de fondo y los de la
## pistola son bucles sin costura: el ruido se filtra "en círculo" (el filtro se
## calienta con el final del bucle) y todo lo periódico da un número entero de
## vueltas en la duración del bucle.
##
##   aire        siseo del aire comprimido saliendo por el casquillo: ruido agudo
##               con un poco de cuerpo grave y la turbulencia lenta del chorro.
##   pintura     pulverización: siseo medio, más "húmedo", con el crepitar de las
##               gotas (impulsos sueltos que resuenan en agudos).
##   compresor   compresor de pistón de transmisión directa en otra sala: golpes de
##               los pistones a 25 Hz, zumbido eléctrico de 100 Hz y traqueteo,
##               todo apagado (filtrado) porque llega a través de la pared.
##   extraccion  ventilador de la cabina y aire pasando por los filtros: retumbo
##               grave, soplido medio y el tono de las palas.
##   clic        clic mecánico corto de un pulsador (no es un bucle).
##
## La receta de cada sonido (frecuencias de los filtros, mezclas) es diseño de
## sonido, no un valor técnico de pintura: está aquí, explicada. Los volúmenes y
## cómo cambia el sonido con el gatillo están en data/audio/por_defecto.tres.
##
## Generar todos tarda unas décimas de segundo en un PC; por eso se guardan en
## memoria la primera vez (obtener()) y se reutilizan.

const AIRE := &"aire"
const PINTURA := &"pintura"
const COMPRESOR := &"compresor"
const EXTRACCION := &"extraccion"
const CLIC := &"clic"
const NOMBRES: Array[StringName] = [AIRE, PINTURA, COMPRESOR, EXTRACCION, CLIC]

## Frecuencias de muestreo (Hz). Los de fondo no tienen nada útil por encima de
## 8 kHz y se generan a la mitad para tardar la mitad.
const FRECUENCIA_PISTOLA := 44100
const FRECUENCIA_FONDO := 22050

## Duración de cada bucle (s).
const DURACION_AIRE_S := 2.0
const DURACION_PINTURA_S := 2.0
const DURACION_COMPRESOR_S := 2.0
const DURACION_EXTRACCION_S := 4.0
const DURACION_CLIC_S := 0.05

## Nivel eficaz (RMS) al que se normaliza cada sonido (≈ −17 dBFS). Así todos
## salen igual de fuertes y el volumen relativo se decide solo en data/.
const RMS_OBJETIVO := 0.14
## Pico máximo tras normalizar: los picos por encima se redondean (sin recortes bruscos).
const PICO_MAXIMO := 0.95

## Muestras con las que se "calienta" cada filtro antes del bucle.
const _CALENTAMIENTO := 4096
## Cada cuántas muestras se calcula la modulación lenta de amplitud.
const _PASO_MODULACION := 32

## Sonidos ya generados: nombre -> AudioStreamWAV.
static var _generados: Dictionary = {}


## El sonido pedido (uno de NOMBRES), generado la primera vez y reutilizado después.
## Solo desde el hilo principal.
static func obtener(nombre: StringName) -> AudioStreamWAV:
	if not _generados.has(nombre):
		var sonido := generar(nombre)
		if sonido == null:
			return null
		_generados[nombre] = sonido
	return _generados[nombre]


## true si todos los sonidos están ya generados y guardados en memoria.
static func todos_en_memoria() -> bool:
	for nombre in NOMBRES:
		if not _generados.has(nombre):
			return false
	return true


## Genera todos los sonidos en `destino` (nombre -> AudioStreamWAV) sin tocar la
## memoria compartida: es lo que se ejecuta en otro hilo (quien lo lanza no debe
## tocar `destino` hasta que acabe).
static func generar_todos_en(destino: Dictionary) -> void:
	for nombre in NOMBRES:
		destino[nombre] = generar(nombre)


## Guarda en memoria sonidos ya generados (p. ej. por generar_todos_en() en otro hilo),
## sin cambiar los que ya hubiera. Solo desde el hilo principal.
static func guardar_en_memoria(sonidos: Dictionary) -> void:
	for nombre: StringName in sonidos:
		if not _generados.has(nombre) and sonidos[nombre] is AudioStreamWAV:
			_generados[nombre] = sonidos[nombre]


## Genera un sonido nuevo (sin usar los guardados). semilla = 0: la de siempre.
static func generar(nombre: StringName, semilla: int = 0) -> AudioStreamWAV:
	match nombre:
		AIRE:
			return aire(semilla if semilla != 0 else 1101)
		PINTURA:
			return pintura(semilla if semilla != 0 else 2202)
		COMPRESOR:
			return compresor(semilla if semilla != 0 else 3303)
		EXTRACCION:
			return extraccion(semilla if semilla != 0 else 4404)
		CLIC:
			return clic(semilla if semilla != 0 else 5505)
	push_error("GeneradorSonidos: sonido desconocido '%s'." % nombre)
	return null


## Olvida los sonidos guardados (los tests lo usan para medir la generación).
static func vaciar_memoria() -> void:
	_generados.clear()


# --- Recetas -------------------------------------------------------------------

## Siseo del aire comprimido por el casquillo de una pistola HVLP.
static func aire(semilla: int) -> AudioStreamWAV:
	var fs := FRECUENCIA_PISTOLA
	var n := roundi(DURACION_AIRE_S * fs)
	var rng := _rng(semilla)
	# Siseo: banda ancha centrada en 4,5 kHz (el chorro rompiendo contra el aire
	# quieto), sin los agudos extremos que lo harían chirriante.
	var siseo := _filtrar(_ruido_blanco(rng, n), _coef_paso_banda(4500.0, 0.7, fs))
	siseo = _filtrar(siseo, _coef_paso_alto(1500.0, 0.7, fs))
	siseo = _normalizar_rms(_filtrar(siseo, _coef_paso_bajo(11000.0, 0.7, fs)))
	# Cuerpo: soplido medio-grave, con otro ruido para que no vaya a la par del siseo.
	var cuerpo := _filtrar(_ruido_blanco(rng, n), _coef_paso_banda(700.0, 0.7, fs))
	cuerpo = _normalizar_rms(cuerpo)
	var mezcla := _mezclar([siseo, cuerpo], [1.0, 0.4])
	# Turbulencia: el chorro "respira" un poco (±10 %), sin periodo audible.
	mezcla = _modular(mezcla, [3, 7, 11], [0.05, 0.035, 0.02], rng)
	return _a_wav(mezcla, fs, true)


## Pulverización de la pintura: siseo medio y crepitar de las gotas.
static func pintura(semilla: int) -> AudioStreamWAV:
	var fs := FRECUENCIA_PISTOLA
	var n := roundi(DURACION_PINTURA_S * fs)
	var rng := _rng(semilla)
	# Siseo húmedo: más grave y más estrecho que el del aire.
	var siseo := _filtrar(_ruido_blanco(rng, n), _coef_paso_banda(2000.0, 0.9, fs))
	# Crepitar: impulsos sueltos (unos 900 por segundo, de intensidad al azar) que
	# hacen sonar un resonador: cada gota que revienta es un "tic" corto.
	var impulsos := PackedFloat32Array()
	impulsos.resize(n)
	var por_muestra := 900.0 / fs
	for i in n:
		if rng.randf() < por_muestra:
			impulsos[i] = rng.randf_range(-1.0, 1.0) * (0.4 + 0.6 * rng.randf())
	var crepitar := _filtrar(impulsos, _coef_paso_banda(3200.0, 2.5, fs))
	crepitar = _filtrar(crepitar, _coef_paso_alto(1500.0, 0.7, fs))
	var mezcla := _mezclar([_normalizar_rms(siseo), _normalizar_rms(crepitar)], [1.0, 0.6])
	mezcla = _modular(mezcla, [5, 9, 13], [0.06, 0.04, 0.03], rng)
	return _a_wav(mezcla, fs, true)


## Compresor de pistón (dos cilindros, motor directo a 1500 rpm) en otra sala.
static func compresor(semilla: int) -> AudioStreamWAV:
	var fs := FRECUENCIA_FONDO
	var n := roundi(DURACION_COMPRESOR_S * fs)
	var rng := _rng(semilla)
	var vuelta_hz := 25.0 # 1500 rpm: 50 vueltas en los 2 s del bucle.
	var traqueteo := _filtrar(_ruido_blanco(rng, n), _coef_paso_banda(900.0, 1.2, fs))
	traqueteo = _normalizar_rms(traqueteo)
	var retumbo := _filtrar(_ruido_blanco(rng, n), _coef_paso_bajo(150.0, 0.8, fs))
	retumbo = _normalizar_rms(retumbo)
	var salida := PackedFloat32Array()
	salida.resize(n)
	for i in n:
		var t := float(i) / fs
		# Fase dentro de la vuelta (0–1). Cada vuelta, dos golpes (un cilindro en
		# cada media vuelta), el segundo algo más flojo.
		var fase := fmod(t * vuelta_hz, 1.0)
		var media := fmod(fase * 2.0, 1.0)
		var fuerza := 1.0 if fase < 0.5 else 0.75
		var golpe := fuerza * exp(-media / 0.15)
		var muestra := 0.0
		# Golpe grave del pistón (una sinusoide de 75 Hz que se apaga en cada golpe).
		muestra += 1.0 * golpe * sin(TAU * 75.0 * t)
		# Traqueteo de válvulas y bielas, al ritmo de los golpes.
		muestra += 0.35 * (0.15 + golpe) * traqueteo[i]
		# Zumbido eléctrico del motor (100 Hz y armónicos) y retumbo de la bancada.
		muestra += 0.22 * sin(TAU * 100.0 * t) + 0.08 * sin(TAU * 200.0 * t) + 0.06 * sin(TAU * 50.0 * t)
		muestra += 0.15 * retumbo[i]
		salida[i] = muestra
	# A través de la pared: casi sin agudos.
	salida = _filtrar(salida, _coef_paso_bajo(1400.0, 0.7, fs))
	return _a_wav(salida, fs, true)


## Extracción de la cabina: ventilador y aire atravesando los filtros.
static func extraccion(semilla: int) -> AudioStreamWAV:
	var fs := FRECUENCIA_FONDO
	var n := roundi(DURACION_EXTRACCION_S * fs)
	var rng := _rng(semilla)
	# Retumbo: ruido muy grave (dos filtros seguidos, caída fuerte por encima de 200 Hz).
	var retumbo := _filtrar(_ruido_blanco(rng, n), _coef_paso_bajo(200.0, 0.7, fs))
	retumbo = _normalizar_rms(_filtrar(retumbo, _coef_paso_bajo(200.0, 0.7, fs)))
	# Soplido del aire por los filtros y conductos.
	var soplido := _normalizar_rms(_filtrar(_ruido_blanco(rng, n), _coef_paso_banda(700.0, 0.5, fs)))
	var salida := PackedFloat32Array()
	salida.resize(n)
	# Tono de paso de las palas: 1450 rpm × 6 palas ≈ 145 Hz (580 vueltas en 4 s).
	var palas_hz := 145.0
	for i in n:
		var t := float(i) / fs
		var tono := 0.12 * sin(TAU * palas_hz * t) + 0.05 * sin(TAU * 2.0 * palas_hz * t + 0.7)
		salida[i] = retumbo[i] + 0.35 * soplido[i] + tono
	salida = _modular(salida, [2, 5, 7], [0.05, 0.03, 0.02], rng)
	return _a_wav(salida, fs, true)


## Clic corto de un pulsador.
static func clic(semilla: int) -> AudioStreamWAV:
	var fs := FRECUENCIA_PISTOLA
	var n := roundi(DURACION_CLIC_S * fs)
	var rng := _rng(semilla)
	var ruido := _filtrar(_ruido_blanco(rng, n), _coef_paso_alto(3000.0, 0.7, fs))
	var salida := PackedFloat32Array()
	salida.resize(n)
	for i in n:
		var t := float(i) / fs
		# Chasquido inicial (ruido agudo que dura menos de 1 ms) y el "cuerpo" del
		# pulsador: dos resonancias que se apagan en pocos milisegundos.
		var chasquido := ruido[i] * exp(-t / 0.0008)
		var cuerpo := 0.6 * sin(TAU * 1900.0 * t) * exp(-t / 0.003) + 0.35 * sin(TAU * 4300.0 * t) * exp(-t / 0.0015)
		# Fundido al final para que no acabe en seco.
		var fin := clampf((DURACION_CLIC_S - t) / 0.01, 0.0, 1.0)
		salida[i] = (2.5 * chasquido + cuerpo) * fin
	return _a_wav(salida, fs, false, false)


# --- Utilidades -------------------------------------------------------------------

static func _rng(semilla: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	return rng


static func _ruido_blanco(rng: RandomNumberGenerator, n: int) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	x.resize(n)
	for i in n:
		x[i] = rng.randf_range(-1.0, 1.0)
	return x


## Filtro biquad (forma directa II traspuesta) aplicado en círculo: antes de
## filtrar se pasan por el filtro las últimas muestras del bucle, para que el
## final empalme con el principio sin chasquido.
## coef = [b0, b1, b2, a1, a2], ya divididos por a0.
static func _filtrar(x: PackedFloat32Array, coef: PackedFloat64Array) -> PackedFloat32Array:
	var b0 := coef[0]
	var b1 := coef[1]
	var b2 := coef[2]
	var a1 := coef[3]
	var a2 := coef[4]
	var z1 := 0.0
	var z2 := 0.0
	var n := x.size()
	for i in range(maxi(0, n - _CALENTAMIENTO), n):
		var e: float = x[i]
		var s := b0 * e + z1
		z1 = b1 * e - a1 * s + z2
		z2 = b2 * e - a2 * s
	var y := PackedFloat32Array()
	y.resize(n)
	for i in n:
		var e: float = x[i]
		var s := b0 * e + z1
		z1 = b1 * e - a1 * s + z2
		z2 = b2 * e - a2 * s
		y[i] = s
	return y


# Coeficientes de los filtros (fórmulas de R. Bristow-Johnson, "Audio EQ Cookbook").

static func _coef_paso_bajo(f0: float, q: float, fs: int) -> PackedFloat64Array:
	var w := TAU * f0 / fs
	var c := cos(w)
	var alfa := sin(w) / (2.0 * q)
	return _normalizar_coef((1.0 - c) / 2.0, 1.0 - c, (1.0 - c) / 2.0, 1.0 + alfa, -2.0 * c, 1.0 - alfa)


static func _coef_paso_alto(f0: float, q: float, fs: int) -> PackedFloat64Array:
	var w := TAU * f0 / fs
	var c := cos(w)
	var alfa := sin(w) / (2.0 * q)
	return _normalizar_coef((1.0 + c) / 2.0, -(1.0 + c), (1.0 + c) / 2.0, 1.0 + alfa, -2.0 * c, 1.0 - alfa)


## Paso banda con ganancia 1 en la frecuencia central.
static func _coef_paso_banda(f0: float, q: float, fs: int) -> PackedFloat64Array:
	var w := TAU * f0 / fs
	var c := cos(w)
	var alfa := sin(w) / (2.0 * q)
	return _normalizar_coef(alfa, 0.0, -alfa, 1.0 + alfa, -2.0 * c, 1.0 - alfa)


static func _normalizar_coef(b0: float, b1: float, b2: float, a0: float, a1: float, a2: float) -> PackedFloat64Array:
	return PackedFloat64Array([b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0])


## Suma de señales del mismo tamaño, cada una con su peso.
static func _mezclar(senales: Array, pesos: Array) -> PackedFloat32Array:
	var n: int = (senales[0] as PackedFloat32Array).size()
	var y := PackedFloat32Array()
	y.resize(n)
	for k in senales.size():
		var x: PackedFloat32Array = senales[k]
		var peso: float = pesos[k]
		for i in n:
			y[i] += peso * x[i]
	return y


## Modulación lenta de amplitud: suma de senos que dan un número entero de vueltas
## en el bucle (vueltas[k]), con fase al azar, para que empalme sin costura.
## La ganancia se calcula cada _PASO_MODULACION muestras y se interpola en medio
## (cambia a menos de 10 Hz: no hace falta calcularla en cada muestra).
static func _modular(x: PackedFloat32Array, vueltas: Array, profundidades: Array, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := x.size()
	var fases := PackedFloat64Array()
	for k in vueltas.size():
		fases.append(rng.randf() * TAU)
	# Ganancia en los puntos de control (el último coincide con el primero: bucle).
	var puntos := ceili(float(n) / _PASO_MODULACION) + 1
	var ganancia := PackedFloat64Array()
	ganancia.resize(puntos)
	for p in puntos:
		var posicion := float(p * _PASO_MODULACION) / n
		var g := 1.0
		for k in vueltas.size():
			g += float(profundidades[k]) * sin(TAU * float(vueltas[k]) * posicion + fases[k])
		ganancia[p] = g
	var y := PackedFloat32Array()
	y.resize(n)
	for i in n:
		@warning_ignore("integer_division")
		var p := i / _PASO_MODULACION
		var f := float(i - p * _PASO_MODULACION) / _PASO_MODULACION
		y[i] = x[i] * lerpf(ganancia[p], ganancia[p + 1], f)
	return y


static func _rms(x: PackedFloat32Array) -> float:
	if x.is_empty():
		return 0.0
	var suma := 0.0
	for v in x:
		suma += v * v
	return sqrt(suma / x.size())


static func _normalizar_rms(x: PackedFloat32Array, objetivo: float = 1.0) -> PackedFloat32Array:
	var rms := _rms(x)
	if rms <= 0.0:
		return x
	var factor := objetivo / rms
	var y := PackedFloat32Array()
	y.resize(x.size())
	for i in x.size():
		y[i] = x[i] * factor
	return y


## Normaliza (al RMS objetivo, o al pico si normalizar_rms = false), redondea los
## picos y convierte a un AudioStreamWAV mono de 16 bits.
static func _a_wav(x: PackedFloat32Array, fs: int, bucle: bool, normalizar_rms: bool = true) -> AudioStreamWAV:
	var n := x.size()
	var factor := 1.0
	if normalizar_rms:
		var rms := _rms(x)
		factor = RMS_OBJETIVO / rms if rms > 0.0 else 1.0
	else:
		var pico := 0.0
		for v in x:
			pico = maxf(pico, absf(v))
		factor = PICO_MAXIMO / pico if pico > 0.0 else 1.0
	# Limitador suave: por encima del 70 % del pico máximo, curva tanh hasta el pico.
	var umbral := 0.7 * PICO_MAXIMO
	var resto := PICO_MAXIMO - umbral
	var datos := PackedByteArray()
	datos.resize(n * 2)
	for i in n:
		var v := x[i] * factor
		if absf(v) > umbral:
			v = signf(v) * (umbral + resto * tanh((absf(v) - umbral) / resto))
		datos.encode_s16(i * 2, clampi(roundi(v * 32767.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = fs
	wav.stereo = false
	wav.data = datos
	if bucle:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav
